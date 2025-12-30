package com.example.dav_flutter_sdk

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationManager
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.Color
import android.location.Location
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.annotation.NonNull
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.work.*
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import com.google.android.gms.location.*
import com.google.android.gms.tasks.CancellationTokenSource
import kotlinx.coroutines.*
import org.json.JSONObject
import java.io.*
import java.text.SimpleDateFormat
import java.util.*
import android.util.Base64
import kotlin.math.min
import java.util.concurrent.TimeUnit
import com.pdl.addressverificationsdk.*
/**
 * DavFlutterSdkPlugin - Service-Based Implementation
 * 
 * Uses LocationVerificationService to handle all verification logic.
 * Plugin acts as a bridge between Flutter and the native service.
 */
class DavFlutterSdkPlugin: FlutterPlugin, MethodCallHandler, ActivityAware {
    private lateinit var channel: MethodChannel
    private lateinit var appContext: Context
    private var activity: Activity? = null
    private val logger = LocationVerificationLogger.getInstance()
    private var ioScope: CoroutineScope? = null

    // State fields
    private var isInitialized: Boolean = false
    private var verificationSettings: Map<String, Any>? = null

    private lateinit var apiClient: ApiClient
    private lateinit var secureStorage: SecureStorage

    // Location client
    private val fusedLocationClient: FusedLocationProviderClient by lazy {
        LocationServices.getFusedLocationProviderClient(appContext)
    }

    // Pending results for async flows
    private var pendingPermissionResult: Result? = null
    private var currentMediaResult: Result? = null
    private var currentPhotoUri: Uri? = null
    private var currentPickerLimit: Int = 1
    private var currentCameraOptions: Map<String, Any>? = null
    private var currentPickerOptions: Map<String, Any>? = null

    // Request codes
    private val REQ_CAMERA = 4001
    private val REQ_GALLERY = 4002
    private val REQ_CAMERA_PERMISSION = 2001
    private val REQ_STORAGE_PERMISSION = 2002
    private val REQ_LOCATION_PERMISSION = 1001
    private val REQ_BACKGROUND_LOCATION_PERMISSION = 1002
    private val REQ_NOTIFICATION_PERMISSION = 1003

    // ---------- FlutterPlugin lifecycle ----------
    override fun onAttachedToEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "dav_flutter_sdk")
        channel.setMethodCallHandler(this)

        secureStorage = SecureStorage.getInstance(appContext)
        apiClient = ApiClient(appContext, secureStorage)

        logger.setMethodChannel(channel)
        logger.infoLog("DAV Flutter SDK Plugin registered successfully (Service-based)")

        // Provide channel to service early
        try { 
            LocationVerificationService.setMethodChannel(channel) 
        } catch (e: Exception) {
            logger.warningLog("Failed to set method channel on service at attach: ${e.message}")
        }

    // Auto-resume check on startup (Phase 4)
    autoResumeVerificationIfActive()

        android.util.Log.d("DAV_PLUGIN", "onAttachedToEngine called - service-based implementation")
    }
    
    /**
     * Get or create IO scope for async operations
     * Automatically recreates if cancelled
     */
    private fun getIoScope(): CoroutineScope {
        if (ioScope == null || !ioScope!!.isActive) {
            ioScope = CoroutineScope(Dispatchers.IO + SupervisorJob())
        }
        return ioScope!!
    }

    override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        logger.infoLog("Cleaning up plugin resources")
        
        // Cancel all coroutines with grace period
        ioScope?.let { scope ->
            scope.coroutineContext.cancelChildren()
            scope.cancel()
        }
        ioScope = null
        
        // Clear method channel
        channel.setMethodCallHandler(null)
        
        // Clear all pending references that could leak
        pendingPermissionResult = null
        currentMediaResult = null
        currentPhotoUri = null
        currentCameraOptions = null
        currentPickerOptions = null
        
        logger.infoLog("Plugin cleanup complete")
    }

    // ---------- ActivityAware ----------
    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        try { VerificationStateManager(appContext).setAppInForeground(true) } catch (_: Exception) {}

        binding.addActivityResultListener { requestCode, resultCode, data ->
            when (requestCode) {
                REQ_CAMERA -> {
                    handleCameraActivityResult(resultCode)
                    true
                }
                REQ_GALLERY -> {
                    handleGalleryActivityResult(resultCode, data?.data, data)
                    true
                }
                else -> false
            }
        }

        binding.addRequestPermissionsResultListener { requestCode, permissions, grantResults ->
            when (requestCode) {
                REQ_CAMERA_PERMISSION -> {
                    val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
                    pendingPermissionResult?.let { r ->
                        r.success(granted)
                        pendingPermissionResult = null
                    }
                    true
                }
                REQ_STORAGE_PERMISSION -> {
                    val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
                    pendingPermissionResult?.let { r ->
                        r.success(granted)
                        pendingPermissionResult = null
                    }
                    true
                }
                REQ_LOCATION_PERMISSION -> {
                    val anyGranted = grantResults.isNotEmpty() && grantResults.any { it == PackageManager.PERMISSION_GRANTED }
                    pendingPermissionResult?.let { r ->
                        val map = mapOf(
                            "granted" to anyGranted,
                            "status" to if (anyGranted) "authorized_when_in_use" else "denied",
                            "canAskAgain" to true
                        )
                        r.success(map)
                        pendingPermissionResult = null
                    }
                    true
                }
                REQ_BACKGROUND_LOCATION_PERMISSION -> {
                    val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
                    pendingPermissionResult?.let { r ->
                        val map = mapOf(
                            "granted" to granted,
                            "status" to if (granted) "authorized_always" else "denied",
                            "canAskAgain" to true
                        )
                        r.success(map)
                        pendingPermissionResult = null
                    }
                    true
                }
                REQ_NOTIFICATION_PERMISSION -> {
                    val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
                    pendingPermissionResult?.let { r ->
                        val map = mapOf(
                            "granted" to granted,
                            "status" to if (granted) "authorized" else "denied",
                            "alert" to granted,
                            "badge" to granted,
                            "sound" to granted
                        )
                        r.success(map)
                        pendingPermissionResult = null
                    }
                    true
                }
                else -> false
            }
        }
    }

    override fun onDetachedFromActivityForConfigChanges() { 
        activity = null 
    }
    
    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) { 
        onAttachedToActivity(binding) 
    }
    
    override fun onDetachedFromActivity() { 
        logger.infoLog("Detaching from activity - cleaning up references")
        
        // Clear activity reference
        activity = null
        
        // Clear pending results that hold activity references
        pendingPermissionResult?.error("ACTIVITY_DETACHED", "Activity detached", null)
        pendingPermissionResult = null
        
        currentMediaResult?.error("ACTIVITY_DETACHED", "Activity detached", null)
        currentMediaResult = null
        currentPhotoUri = null
        
        // Update app foreground state
        try { 
            VerificationStateManager(appContext).setAppInForeground(false) 
        } catch (_: Exception) {}
        
        logger.infoLog("Activity cleanup complete")
    }

    // ---------- MethodCallHandler ----------
    override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: Result) {
        logger.debugLog("Received method call: ${call.method}")
        try {
            when (call.method) {
                "initialize" -> handleInitialize(call, result)
                "isInitialized" -> handleIsInitialized(result)
                "setVerificationSettings" -> handleSetVerificationSettings(call, result)
                "isNativeVerificationActive" -> handleIsNativeVerificationActive(result)
                "startVerification" -> handleStartVerification(call, result)
                "startVerificationWithAccount" -> handleStartVerificationWithAccount(call, result)
                "stopVerification" -> handleStopVerification(result)
                "continueVerification" -> handleContinueVerification(result)
                "checkAndResumeVerification" -> handleCheckAndResumeVerification(result)
                "getVerificationStatus" -> handleGetVerificationStatus(result)
                "getGoogleMapsApiKey" -> handleGetGoogleMapsApiKey(result)
                "requestLocationPermission" -> requestLocationPermission(result)
                "requestBackgroundLocationPermission" -> requestBackgroundLocationPermission(result)
                "requestNotificationPermission" -> requestNotificationPermission(result)
                "checkPermissions" -> checkPermissions(result)
                "openAppSettings" -> openAppSettings(call, result)
                "scheduleBackendUpdateRetry" -> handleScheduleBackendUpdateRetry(result)
                "getRetryStatus" -> handleGetRetryStatus(result)
                "clearPendingRetries" -> handleClearPendingRetries(result)
                "requestBatteryOptimizationExemption" -> handleRequestBatteryOptimizationExemption(result)

                // Camera / media methods
                "openCamera" -> openCamera(call, result)
                "openImagePicker" -> openImagePicker(call, result)
                "requestCameraPermission" -> requestCameraPermission(result)
                "requestPhotoLibraryPermission" -> requestPhotoLibraryPermission(result)
                "checkCameraPermission" -> checkCameraPermission(result)
                "checkPhotoLibraryPermission" -> checkPhotoLibraryPermission(result)

                // Location
                "getCurrentLocation" -> getCurrentLocation(result)
                "isLocationServicesEnabled" -> isLocationServicesEnabled(result)

                // API methods
                "fetchAccountInfo" -> handleFetchAccountInfo(call, result)
                "getUserAccountStatus" -> handleGetUserAccountStatus(call, result)
                "reverseGeocode" -> handleReverseGeocode(call, result)
                "getPlaceFromPlaceId" -> handleGetPlaceFromPlaceId(call, result)
                "placeAutocomplete" -> handlePlaceAutocomplete(call, result)
                "syncVerificationState" -> handleSyncVerificationState(call, result)

                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            logger.errorLog("Method ${call.method} threw: ${e.message}")
            result.error("ERROR", e.message, null)
        }
    }

    // ---------- Core handlers ----------
    private fun handleInitialize(call: MethodCall, result: Result) {
        val args = call.arguments as? Map<String, Any>
        if (args == null) {
            result.error("INVALID_ARGUMENTS", "Invalid arguments for initialize", null)
            return
        }
        
        val prefs = appContext.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
        val stateManager = VerificationStateManager(appContext)
        
        // IMPORTANT: Store API key FIRST before making any backend calls
        val clientKey = args["clientKey"] as? String
        if (!clientKey.isNullOrEmpty()) {
            if(secureStorage.saveString(SecureStorage.KEY_API_KEY, clientKey)) {
                logger.infoLog("Stored clientKey as API key")
            } else {
                logger.errorLog("Failed to store clientKey in secure storage")
                result.error("STORAGE_ERROR", "Failed to store API key securely", null)
                return
            }
        } else {
            logger.warningLog("No API key provided in initialization")
        }

        // Store base URL in secure storage if provided
        val baseUrl = args["baseUrl"] as? String
        if (!baseUrl.isNullOrEmpty()) {
            secureStorage.saveString(SecureStorage.KEY_BASE_URL, baseUrl)
            logger.infoLog("Stored custom base URL in secure storage")
        }
        
        // Extract referenceId from userInformation
        val userInfo = args["userInformation"] as? Map<String, Any>
        val newReferenceId = userInfo?.get("userRefId") as? String
        
        if (newReferenceId == null) {
            logger.warningLog("No userRefId provided in initialize - cannot perform conflict checks")
            // Continue with basic initialization
            performBasicInitialization(args, prefs, stateManager)
            isInitialized = true
            result.success(null)
            return
        }
        
        logger.infoLog("Initialize called with userRefId: $newReferenceId")
        
        // Check for account switch if local verification is active
        if (stateManager.isVerificationActive()) {
            val storedReferenceId = stateManager.getReferenceId()
            
            // Detect account switch
            if (storedReferenceId != null && newReferenceId != storedReferenceId) {
                logger.warningLog("⚠️ Account switch detected!")
                logger.warningLog("   Stored: $storedReferenceId")
                logger.warningLog("   New: $newReferenceId")
                logger.warningLog("   Stopping verification for old account...")
                
                handleAccountSwitch(stateManager, storedReferenceId, newReferenceId)
            } else {
                logger.successLog("✓ Same account detected ($newReferenceId) - continuing with existing verification")
            }
        } else {
            logger.debugLog("No local verification active - checking backend for pending verification...")
            
            // Check if there's a stored accountId from a previous verification on this device
            val previousAccountId = stateManager.getAccountId()
            
            // NEW: Check if backend has pending verification for this account
            // This handles the case of a new device login with existing verification
            apiClient.fetchAccountInfo(newReferenceId) { accountResult ->
                if (accountResult.isSuccess) {
                    val accountResponse = accountResult.getOrNull()
                    val backendStatus = accountResponse?.status
                    val backendId = accountResponse?.id
                    
                    logger.infoLog("Backend account status: $backendStatus, id: $backendId")
                    logger.infoLog("Previous accountId on this device: $previousAccountId")
                    
                    // Only fail backend verification if:
                    // 1. Backend has PENDING status
                    // 2. There's NO previous accountId stored (meaning verification wasn't started here)
                    //    OR the backend accountId is DIFFERENT from what we have stored
                    if (backendStatus == "PENDING" && backendId != null) {
                        // Check if this verification was started on THIS device
                        val isVerificationFromThisDevice = (previousAccountId == backendId)
                        
                        if (!isVerificationFromThisDevice) {
                            logger.warningLog("⚠️ Backend has PENDING verification for this account!")
                            logger.warningLog("   This is a new device login with existing verification")
                            logger.warningLog("   Previous accountId: $previousAccountId, Backend accountId: $backendId")
                            logger.warningLog("   Failing the backend verification...")
                            
                            // Fail the backend verification
                            failPendingVerification(backendId, "Device switch detected - verification failed")
                            
                            // Notify Flutter
                            Handler(Looper.getMainLooper()).post {
                                channel.invokeMethod("verification_failed_on_backend", mapOf(
                                    "event" to "verification_failed_on_backend",
                                    "reason" to "device_switch",
                                    "message" to "Existing verification was cancelled because you logged in on a new device",
                                    "referenceId" to newReferenceId
                                ))
                            }
                        } else {
                            logger.infoLog("✓ PENDING verification found, but it was started on THIS device - allowing to continue")
                            logger.infoLog("   AccountId matches: $backendId = $previousAccountId")
                        }
                    }
                    
                    // Store accountId for future use
                    if (backendId != null) {
                        stateManager.setAccountId(backendId)
                        logger.infoLog("Stored accountId from backend: $backendId")
                    }
                } else {
                    logger.warningLog("Could not fetch account info from backend: ${accountResult.exceptionOrNull()?.message}")
                }
            }
        }
        
        // Store new referenceId
        stateManager.setReferenceId(newReferenceId)
        logger.infoLog("Stored new referenceId: $newReferenceId")
        
        // Continue with basic initialization
        performBasicInitialization(args, prefs, stateManager)
        
        isInitialized = true
        result.success(null)
    }
    
    private fun handleAccountSwitch(
        stateManager: VerificationStateManager,
        oldReferenceId: String,
        newReferenceId: String
    ) {
        // Stop the service
        try {
            val stopIntent = Intent(appContext, LocationVerificationService::class.java).apply {
                action = LocationVerificationService.ACTION_STOP_VERIFICATION
            }
            appContext.startService(stopIntent)
            logger.infoLog("Stop verification service intent sent")
        } catch (e: Exception) {
            logger.errorLog("Failed to stop service on account switch: ${e.message}")
        }
        
        // Get verification details before clearing
        val coveredDuration = stateManager.getCoveredDuration()
        val durationHours = coveredDuration / (1000 * 60 * 60)
        val durationMinutes = (coveredDuration % (1000 * 60 * 60)) / (1000 * 60)
        
        // Clear old state
        stateManager.clearVerificationData()
        
        // Show native notification to inform user
        showDeviceSwitchNotification(
            title = "Verification Stopped",
            message = "Your verification was stopped because you switched to a different account. Verification progress: ${durationHours}h ${durationMinutes}m."
        )
        
        // Notify Flutter with detailed information
        Handler(Looper.getMainLooper()).post {
            channel.invokeMethod("verification_stopped", mapOf(
                "event" to "verification_stopped",
                "reason" to "account_switched",
                "message" to "Verification stopped because you switched to a different account",
                "oldAccount" to oldReferenceId,
                "newAccount" to newReferenceId,
                "coveredDuration" to coveredDuration,
                "formattedDuration" to "${durationHours}h ${durationMinutes}m"
            ))
        }
        
        logger.successLog("✓ Old verification cleared - ready for new account")
    }
    
    private fun failPendingVerification(accountId: String, reason: String) {
        logger.warningLog("🚨 Failing pending verification - Reason: $reason")
        
        apiClient.updateVerificationStatus(
            accountId = accountId,
            status = "FAILED",
            duration = 0,
            startTime = "",
            endTime = "",
            callback = { success ->
                if (success) {
                    logger.successLog("Successfully failed pending verification on backend")
                } else {
                    logger.errorLog("Failed to update backend verification status")
                }
            }
        )
        
        // Show native notification to inform user
        showDeviceSwitchNotification(
            title = "Verification Cancelled",
            message = "Your previous verification was cancelled because you logged in on a new device. You can start a new verification if needed."
        )
    }
    
    /**
     * Shows a native Android notification to inform user about verification events
     * This ensures user sees feedback even if Flutter is not ready yet
     */
    private fun showDeviceSwitchNotification(title: String, message: String) {
        // Check notification permission for Android 13+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                appContext, 
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            
            if (!granted) {
                logger.warningLog("POST_NOTIFICATIONS permission not granted - notification skipped")
                return
            }
        }

        try {
            val prefs = appContext.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
            val configString = prefs.getString("DAV_NOTIFICATION_CONFIG", null)
            
            // Safely parse config to get channel key
            val baseKey = DataValidator.safeParseJSON(configString)
                ?.optString("channelKey", "dav_verification")
                ?: "dav_verification"
            
            val alertChannelId = "${baseKey}_alerts"
            
            val builder = NotificationCompat.Builder(appContext, alertChannelId)
                .setContentTitle(title)
                .setContentText(message)
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .setAutoCancel(true)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setCategory(NotificationCompat.CATEGORY_STATUS)
                .setStyle(NotificationCompat.BigTextStyle().bigText(message))
            
            val notificationManager = appContext.getSystemService(Context.NOTIFICATION_SERVICE) 
                as NotificationManager
            
            val notificationId = title.hashCode()
            notificationManager.notify(notificationId, builder.build())
            
            logger.successLog("Device switch notification shown: $title")
            
        } catch (e: Exception) {
            logger.errorLog("Failed to show device switch notification: ${e.message}")
        }
    }
    
    private fun performBasicInitialization(
        args: Map<String, Any>,
        prefs: android.content.SharedPreferences,
        stateManager: VerificationStateManager
    ) {
        // API key is already stored in handleInitialize() before this method is called
        
        val notificationConfig = args["notification"]
        if (notificationConfig is Map<*, *>) {
            try {
                // Validate notification config before storing
                val validatedJson = DataValidator.validateNotificationConfig(notificationConfig as Map<String, Any>)
                
                if (validatedJson != null) {
                    prefs.edit().putString("DAV_NOTIFICATION_CONFIG", validatedJson.toString()).apply()
                    logger.successLog("Stored validated notification config")
                } else {
                    logger.warningLog("Invalid notification config - using defaults")
                }
            } catch (e: Exception) {
                logger.errorLog("Failed to store notification config: ${e.message}")
            }
        }
        
        val backendUpdateUrl = args["backendUpdateUrl"] as? String
        if (!backendUpdateUrl.isNullOrEmpty()) {
            prefs.edit().putString("BACKEND_UPDATE_URL", backendUpdateUrl).apply()
            logger.infoLog("Stored backendUpdateUrl")
        }

        // Set method channel to service
        try { 
            LocationVerificationService.setMethodChannel(channel) 
        } catch (e: Exception) {
            logger.warningLog("Failed to set method channel on service: ${e.message}")
        }
    }

    // Phase 5: Battery optimization exemption API
    private fun handleRequestBatteryOptimizationExemption(result: Result) {
        try {
            val pm = appContext.getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
            val pkg = appContext.packageName
            val prefs = appContext.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
            val alreadyPrompted = prefs.getBoolean("BATTERY_OPT_PROMPTED", false)

            val isIgnoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                pm.isIgnoringBatteryOptimizations(pkg)
            } else true

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !isIgnoring && !alreadyPrompted) {
                try {
                    val intent = Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                        data = android.net.Uri.parse("package:$pkg")
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    appContext.startActivity(intent)
                    prefs.edit().putBoolean("BATTERY_OPT_PROMPTED", true).apply()
                } catch (e: Exception) {
                    // Fallback: open battery optimization settings
                    val intent = Intent(android.provider.Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    appContext.startActivity(intent)
                    prefs.edit().putBoolean("BATTERY_OPT_PROMPTED", true).apply()
                }
            }

            // Return the current state (after potential prompt)
            val finalIgnoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) pm.isIgnoringBatteryOptimizations(pkg) else true
            result.success(finalIgnoring)
        } catch (e: Exception) {
            logger.errorLog("Battery optimization exemption failed: ${e.message}")
            result.error("ERROR", e.message, null)
        }
    }

    private fun handleIsInitialized(result: Result) {
        logger.debugLog("isInitialized check: $isInitialized")
        result.success(isInitialized)
    }

    private fun handleSetVerificationSettings(call: MethodCall, result: Result) {
        val args = call.arguments as? Map<String, Any>
        if (args == null) {
            result.error("INVALID_ARGUMENTS", "Invalid arguments for setVerificationSettings", null)
            return
        }
        
        try {
            // Validate settings before storing
            val validatedJson = DataValidator.validateVerificationSettings(args)
            
            if (validatedJson != null) {
                verificationSettings = args
                
                val prefs = appContext.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
                prefs.edit().putString("VERIFICATION_SETTINGS", validatedJson.toString()).apply()
                
                logger.successLog("Stored validated verification settings")
                result.success(null)
            } else {
                logger.errorLog("Invalid verification settings provided")
                result.error("INVALID_SETTINGS", "Verification settings validation failed", null)
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to set verification settings: ${e.message}")
            result.error("ERROR", "Failed to set verification settings: ${e.message}", null)
        }
    }

    private fun handleIsNativeVerificationActive(result: Result) {
        try {
            val stateManager = VerificationStateManager(appContext)
            val isActive = stateManager.isVerificationActive()
            result.success(isActive)
        } catch (e: Exception) {
            result.error("ERROR", "Failed to read native verification state: ${e.message}", null)
        }
    }

    private fun handleStartVerification(call: MethodCall, result: Result) {
        val args = call.arguments as? Map<String, Any>
        val account = args?.get("account") as? String
        val settings = args?.get("settings") as? String
        
        if (account == null || settings == null) {
            result.error("INVALID_ARGS", "Missing account or settings", null)
            return
        }

        try {
            // Set method channel for service
            LocationVerificationService.setMethodChannel(channel)
            
            // Start the foreground service
            val intent = Intent(appContext, LocationVerificationService::class.java).apply {
                action = LocationVerificationService.ACTION_START_VERIFICATION
                putExtra("account_data", account)
                putExtra("settings_data", settings)
            }
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                appContext.startForegroundService(intent)
            } else {
                appContext.startService(intent)
            }
            
            logger.successLog("Verification service start intent sent")
            result.success(true)
            
        } catch (e: Exception) {
            logger.errorLog("Failed to start verification: ${e.message}")
            result.error("START_ERROR", "Failed to start verification: ${e.message}", null)
        }
    }

    private fun handleStartVerificationWithAccount(call: MethodCall, result: Result) {
        val args = call.arguments as? Map<String, Any>
        if (args == null) {
            result.error("INVALID_ARGS", "Missing arguments", null)
            return
        }

        // Extract account data
        val accountData = args["account"] as? Map<String, Any>
        val addressData = args["address"] as? Map<String, Any>
        val identityData = args["identity"] as? Map<String, Any>
        val customSettings = args["customSettings"] as? Map<String, Any>

        if (accountData == null || addressData == null) {
            result.error("INVALID_ARGS", "Missing account or address data", null)
            return
        }

        // Check permissions first
        val fineGranted = ActivityCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val bgGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
            ActivityCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_BACKGROUND_LOCATION) == PackageManager.PERMISSION_GRANTED
        else true

        if (!fineGranted || !bgGranted) {
            logger.errorLog("Cannot start verification: Background location permission not granted.")
            result.error("PERMISSION_DENIED", "Background location permission is required.", null)
            return
        }

        logger.infoLog("Starting verification with account creation")

        getIoScope().launch {
            try {
                // Parse request data
                val accountRequest = AccountRequestData(
                    referenceId = accountData["referenceId"] as? String,
                    firstname = accountData["firstname"] as? String,
                    lastname = accountData["lastname"] as? String,
                    dateOfBirth = accountData["dateOfBirth"] as? String,
                    phoneNumber = accountData["phoneNumber"] as? String,
                    email = accountData["email"] as? String,
                    gender = accountData["gender"] as? String,
                    passportPath = accountData["passportPath"] as? String
                )

                val addressRequest = AddressRequestData(
                    houseNumber = addressData["houseNumber"] as? String,
                    streetName = addressData["streetName"] as? String,
                    areaName = addressData["areaName"] as? String,
                    lga = addressData["lga"] as? String,
                    state = addressData["state"] as? String,
                    nearestBusStop = addressData["nearestBusStop"] as? String,
                    type = addressData["type"] as? String,
                    latitude = (addressData["latitude"] as? Number)?.toDouble() ?: 0.0,
                    longitude = (addressData["longitude"] as? Number)?.toDouble() ?: 0.0,
                    housePicturePath = addressData["housePicturePath"] as? String,
                    utilityBillPicturePath = addressData["utilityBillPicturePath"] as? String
                )

                val identityRequest = identityData?.let {
                    IdentityRequestData(
                        idNumber = it["idNumber"] as? String,
                        idType = it["idType"] as? String,
                        idPicturePath = it["idPicturePath"] as? String
                    )
                }

                // Step 1: Create account via API
                logger.infoLog("Creating account with backend...")
                
                var accountResponse: AccountResponse? = null
                var creationError: Exception? = null
                val creationComplete = CompletableDeferred<Unit>()

                apiClient.createAccount(accountRequest, addressRequest, identityRequest) { apiResult ->
                    if (apiResult.isSuccess) {
                        accountResponse = apiResult.getOrNull()
                    } else {
                        creationError = apiResult.exceptionOrNull() as? Exception
                    }
                    creationComplete.complete(Unit)
                }

                // Wait for completion
                creationComplete.await()

                if (creationError != null || accountResponse == null) {
                    logger.errorLog("Account creation failed: ${creationError?.message}")
                    withContext(Dispatchers.Main) {
                        result.error("ACCOUNT_CREATION_FAILED", creationError?.message ?: "Unknown error", null)
                    }
                    return@launch
                }

                logger.successLog("Account created successfully: ${accountResponse!!.id}")

                // Step 2: Prepare account and settings JSON
                val accountJson = JSONObject().apply {
                    put("id", accountResponse!!.id)
                    put("referenceId", accountResponse!!.referenceId ?: "")
                    put("email", accountResponse!!.email ?: "")
                    put("phoneNumber", accountResponse!!.phoneNumber ?: "")
                    put("firstname", accountResponse!!.firstname ?: "")
                    put("lastname", accountResponse!!.lastname ?: "")
                    put("latitude", accountResponse!!.latitude ?: addressRequest.latitude)
                    put("longitude", accountResponse!!.longitude ?: addressRequest.longitude)
                }

                // Use custom settings if provided, otherwise use backend settings
                val settingsJson = if (customSettings != null) {
                    JSONObject(customSettings as Map<*, *>)
                } else if (accountResponse!!.settings != null) {
                    JSONObject().apply {
                        put("verificationWindow", accountResponse!!.settings!!.verificationWindow)
                        put("verificationThreshold", accountResponse!!.settings!!.verificationThreshold)
                        put("bufferRadius", accountResponse!!.settings!!.bufferRadius)
                    }
                } else {
                    // Default settings
                    JSONObject().apply {
                        put("verificationWindow", 1440 * 60000L) // 24 hours
                        put("verificationThreshold", 360 * 60000L) // 6 hours
                        put("bufferRadius", 100.0)
                    }
                }

                // Step 3: Set method channel and start service
                LocationVerificationService.setMethodChannel(channel)

                val intent = Intent(appContext, LocationVerificationService::class.java).apply {
                    action = LocationVerificationService.ACTION_START_VERIFICATION
                    putExtra("account_data", accountJson.toString())
                    putExtra("settings_data", settingsJson.toString())
                }

                withContext(Dispatchers.Main) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        appContext.startForegroundService(intent)
                    } else {
                        appContext.startService(intent)
                    }
                }

                logger.successLog("Verification service started for account ${accountResponse!!.id}")
                
                // Return account response to Flutter
                withContext(Dispatchers.Main) {
                    result.success(mapOf(
                        "accountId" to accountResponse!!.id,
                        "status" to accountResponse!!.status,
                        "success" to true
                    ))
                }
            } catch (e: Exception) {
                logger.errorLog("Failed to start verification with account: ${e.message}")
                withContext(Dispatchers.Main) {
                    result.error("START_FAILED", "Could not start verification: ${e.message}", null)
                }
            }
        }
    }

    private fun handleStopVerification(result: Result) {
        try {
            val intent = Intent(appContext, LocationVerificationService::class.java).apply {
                action = LocationVerificationService.ACTION_STOP_VERIFICATION
            }
            // Use startService (not startForegroundService) for stop action
            appContext.startService(intent)
            
            logger.infoLog("Verification service stop intent sent")
            result.success(true)
            
        } catch (e: Exception) {
            logger.errorLog("Failed to stop verification: ${e.message}")
            result.error("STOP_ERROR", "Failed to stop verification: ${e.message}", null)
        }
    }

    private fun handleContinueVerification(result: Result) {
        try {
            LocationVerificationService.setMethodChannel(channel)
            
            val intent = Intent(appContext, LocationVerificationService::class.java).apply {
                action = LocationVerificationService.ACTION_CONTINUE_VERIFICATION
            }
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                appContext.startForegroundService(intent)
            } else {
                appContext.startService(intent)
            }
            
            logger.infoLog("Verification service continue intent sent")
            result.success(true)
            
        } catch (e: Exception) {
            logger.errorLog("Failed to continue verification: ${e.message}")
            result.error("CONTINUE_ERROR", "Failed to continue verification: ${e.message}", null)
        }
    }

    private fun handleCheckAndResumeVerification(result: Result) {
        try {
            logger.infoLog("Checking for active verification")
            val stateManager = VerificationStateManager(appContext)
            val isActive = stateManager.isVerificationActive()
            
            if (isActive) {
                logger.infoLog("Found active verification - attempting to resume")
                
                // Phase 3: If paused by user, clear paused state and reset dismissal counters when app asks to resume
                if (stateManager.isPausedByUser()) {
                    logger.infoLog("Clearing paused state and dismissal counters on app-triggered resume")
                    stateManager.setPausedByUser(false)
                    stateManager.resetDismissals()
                    stateManager.setWarningMode(false)
                }

                LocationVerificationService.setMethodChannel(channel)
                
                val intent = Intent(appContext, LocationVerificationService::class.java).apply {
                    action = LocationVerificationService.ACTION_CONTINUE_VERIFICATION
                }
                
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    appContext.startForegroundService(intent)
                } else {
                    appContext.startService(intent)
                }
                
                result.success(true)
            } else {
                logger.debugLog("No active verification found")
                result.success(false)
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to check/resume verification: ${e.message}")
            result.error("ERROR", "Failed to check/resume verification: ${e.message}", null)
        }
    }

    private fun autoResumeVerificationIfActive() {
        try {
            logger.infoLog("Auto-checking for active verification on app startup")
            val stateManager = VerificationStateManager(appContext)
            val isActive = stateManager.isVerificationActive()
            
            if (!isActive) {
                logger.debugLog("No active verification found - nothing to resume")
                return
            }
            
            logger.infoLog("Found active verification - validating with backend before resuming...")
            logger.debugLog("Restored state: Duration=${stateManager.getCoveredDuration()}ms, InGeofence=${stateManager.isInGeofence()}, StartTime=${stateManager.getVerificationStartTime()}")
            
            // Get stored account info
            var storedAccountId = stateManager.getAccountId()
            val storedReferenceId = stateManager.getReferenceId()
            
            if (storedReferenceId == null) {
                logger.warningLog("No referenceId found in local state - cannot validate")
                stateManager.clearVerificationData()
                return
            }
            
            // If we don't have accountId stored, fetch it from backend
            if (storedAccountId == null) {
                logger.infoLog("AccountId not stored locally - fetching from backend...")
                
                apiClient.fetchAccountInfo(storedReferenceId) { accountResult ->
                    if (accountResult.isSuccess) {
                        val accountResponse = accountResult.getOrNull()
                        val fetchedAccountId = accountResponse?.id
                        
                        if (fetchedAccountId != null) {
                            stateManager.setAccountId(fetchedAccountId)
                            logger.successLog("Fetched and stored accountId: $fetchedAccountId")
                            
                            // Now check backend status with accountId
                            checkBackendAndResumeVerification(fetchedAccountId, stateManager)
                        } else {
                            logger.errorLog("Backend returned null accountId - cannot validate")
                            // Resume anyway - network error shouldn't stop ongoing verification
                            performServiceResume(stateManager)
                        }
                    } else {
                        logger.warningLog("Failed to fetch accountId from backend: ${accountResult.exceptionOrNull()?.message}")
                        // Resume anyway - network error shouldn't stop ongoing verification
                        performServiceResume(stateManager)
                    }
                }
                return
            }
            
            // We have accountId - check backend directly
            checkBackendAndResumeVerification(storedAccountId, stateManager)
            
        } catch (e: Exception) {
            logger.errorLog("Error during auto-resume: ${e.message}")
        }
    }
    
    private fun checkBackendAndResumeVerification(accountId: String, stateManager: VerificationStateManager) {
        // Get referenceId for backend check (API uses referenceId, not accountId)
        val referenceId = stateManager.getReferenceId()
        
        if (referenceId == null) {
            logger.warningLog("No referenceId available for backend check - resuming without validation")
            performServiceResume(stateManager)
            return
        }
        
        // Check backend status before resuming (using referenceId)
        apiClient.syncVerificationState(referenceId) { shouldContinue ->
            if (!shouldContinue) {
                logger.warningLog("Backend says verification should NOT continue - stopping local tracking")
                
                // Get the actual status for better messaging
                apiClient.getUserAccountStatus(referenceId) { statusResult ->
                    val status = if (statusResult.isSuccess) {
                        statusResult.getOrNull() ?: "UNKNOWN"
                    } else {
                        "UNKNOWN"
                    }
                    
                    logger.infoLog("Backend status: $status")
                    
                    // Stop service if running
                    try {
                        val stopIntent = Intent(appContext, LocationVerificationService::class.java).apply {
                            action = LocationVerificationService.ACTION_STOP_VERIFICATION
                        }
                        appContext.startService(stopIntent)
                    } catch (e: Exception) {
                        logger.errorLog("Failed to stop service: ${e.message}")
                    }
                    
                    // Clear local state
                    stateManager.clearVerificationData()
                    
                    // Notify Flutter with status-specific message
                    Handler(Looper.getMainLooper()).post {
                        val message = when (status) {
                            "VERIFIED" -> "Verification completed successfully"
                            "FAILED" -> "Verification failed"
                            else -> "Verification is no longer active"
                        }
                        
                        channel.invokeMethod("verification_stopped_remotely", mapOf(
                            "event" to "verification_stopped_remotely",
                            "reason" to status.lowercase(),
                            "status" to status,
                            "message" to message,
                            "accountId" to accountId
                        ))
                    }
                }
                
                return@syncVerificationState
            }
            
            // Backend says continue - resume normally
            logger.successLog("Backend confirmed verification should continue - resuming")
            performServiceResume(stateManager)
        }
    }
    
    private fun performServiceResume(stateManager: VerificationStateManager) {
        // Phase 3: auto-resume should also clear paused and reset counters on app start
        if (stateManager.isPausedByUser()) {
            logger.infoLog("Auto-resume: clearing paused state and dismissal counters")
            stateManager.setPausedByUser(false)
            stateManager.resetDismissals()
            stateManager.setWarningMode(false)
        }

        LocationVerificationService.setMethodChannel(channel)
        
        val intent = Intent(appContext, LocationVerificationService::class.java).apply {
            action = LocationVerificationService.ACTION_CONTINUE_VERIFICATION
        }
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            appContext.startForegroundService(intent)
        } else {
            appContext.startService(intent)
        }
        
        logger.successLog("Verification service auto-resumed successfully")
    }

    private fun handleGetVerificationStatus(result: Result) {
        val stateManager = VerificationStateManager(appContext)
        val status = mapOf(
            "isActive" to stateManager.isVerificationActive(),
            "inGeofence" to stateManager.isInGeofence(),
            "coveredDuration" to stateManager.getCoveredDuration(),
            "timestamp" to (System.currentTimeMillis() / 1000.0)
        )
        result.success(status)
    }

    private fun handleGetGoogleMapsApiKey(result: Result) {
        try {
            val ai = appContext.packageManager.getApplicationInfo(appContext.packageName, PackageManager.GET_META_DATA)
            val apiKey = ai.metaData?.getString("com.google.android.geo.API_KEY")
            if (apiKey != null) {
                result.success(apiKey)
            } else {
                result.error("NO_API_KEY", "Google Maps API key not found", null)
            }
        } catch (e: Exception) {
            result.error("ERROR", e.message, null)
        }
    }

    private fun handleScheduleBackendUpdateRetry(result: Result) {
        try {
            if (!isInitialized) {
                result.error("NOT_INITIALIZED", "Plugin is not initialized", null)
                return
            }
            
            logger.infoLog("Scheduling backend update retry via WorkManager")
            
            val resultStorage = VerificationResultStorage(appContext)
            val pendingResults = resultStorage.getPendingResults()
            
            if (pendingResults.isEmpty()) {
                logger.infoLog("No pending results to retry")
                result.success(mapOf("scheduled" to 0))
                return
            }
            
            var scheduledCount = 0
            
            pendingResults.forEach { pendingResult ->
                try {
                    val baseDelay = 60_000L // 1 minute
                    val delay = baseDelay * (1L shl pendingResult.retryCount.coerceAtMost(6))
                    
                    val retryWork = OneTimeWorkRequestBuilder<BackendRetryWorker>()
                        .setInitialDelay(delay, TimeUnit.MILLISECONDS)
                        .setInputData(
                            Data.Builder()
                                .putString("resultId", pendingResult.id)
                                .build()
                        )
                        .setConstraints(
                            Constraints.Builder()
                                .setRequiredNetworkType(NetworkType.CONNECTED)
                                .build()
                        )
                        .build()
                    
                    WorkManager.getInstance(appContext).enqueue(retryWork)
                    scheduledCount++
                    
                    logger.debugLog("Scheduled retry for result: ${pendingResult.id} in ${delay / 1000}s")
                    
                } catch (e: Exception) {
                    logger.errorLog("Failed to schedule retry for ${pendingResult.id}: ${e.message}")
                }
            }
            
            logger.successLog("Scheduled $scheduledCount backend update retries")
            
            result.success(mapOf(
                "scheduled" to scheduledCount,
                "total_pending" to pendingResults.size
            ))
            
        } catch (e: Exception) {
            logger.errorLog("Failed to schedule backend update retries: ${e.message}")
            result.error("RETRY_ERROR", "Failed to schedule retries: ${e.message}", null)
        }
    }

    private fun handleGetRetryStatus(result: Result) {
        try {
            val resultStorage = VerificationResultStorage(appContext)
            val pendingResults = resultStorage.getPendingResults()
            
            val status = mapOf(
                "pending_count" to pendingResults.size,
                "pending_results" to pendingResults.map { pendingResult ->
                    mapOf(
                        "id" to pendingResult.id,
                        "account_id" to pendingResult.accountId,
                        "status" to pendingResult.status,
                        "retry_count" to pendingResult.retryCount,
                        "first_attempt" to pendingResult.firstAttemptTime,
                        "last_attempt" to pendingResult.lastAttemptTime
                    )
                }
            )
            
            result.success(status)
            
        } catch (e: Exception) {
            logger.errorLog("Failed to get retry status: ${e.message}")
            result.error("ERROR", "Failed to get retry status: ${e.message}", null)
        }
    }

    private fun handleClearPendingRetries(result: Result) {
        try {
            val resultStorage = VerificationResultStorage(appContext)
            val cleared = resultStorage.clearAll()
            
            if (cleared) {
                logger.infoLog("Cleared all pending retry results")
                result.success(true)
            } else {
                result.error("CLEAR_FAILED", "Failed to clear pending results", null)
            }
            
        } catch (e: Exception) {
            logger.errorLog("Failed to clear pending retries: ${e.message}")
            result.error("ERROR", "Failed to clear pending retries: ${e.message}", null)
        }
    }

    // -------------------- Camera & ImagePicker --------------------
    private fun openCamera(call: MethodCall, result: Result) {
        currentCameraOptions = call.arguments as? Map<String, Any>
        
        when {
            !hasCameraPermission() -> {
                result.error("CAMERA_PERMISSION_DENIED", "Camera permission required", null)
            }
            else -> {
                launchCamera(result)
            }
        }
    }

    private fun launchCamera(result: Result) {
        val act = activity
        if (act == null) {
            result.error("NO_ACTIVITY", "No activity available", null)
            return
        }
        
        try {
            val takePictureIntent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
            if (takePictureIntent.resolveActivity(appContext.packageManager) == null) {
                result.error("CAMERA_UNAVAILABLE", "No camera app available", null)
                return
            }
            
            val photoFile = try {
                createImageFile()
            } catch (e: IOException) {
                result.error("FILE_CREATION_ERROR", "Failed to create image file: ${e.message}", null)
                return
            }
            
            val photoUri = try {
                // Authority must match the <provider> authority declared in AndroidManifest.xml
                val authority = "${appContext.packageName}.dav_flutter_sdk.fileprovider"
                FileProvider.getUriForFile(
                    appContext,
                    authority,
                    photoFile
                )
            } catch (e: IllegalArgumentException) {
                result.error("FILEPROVIDER_ERROR", "FileProvider configuration error: ${e.message}", null)
                return
            }
            
            takePictureIntent.putExtra(MediaStore.EXTRA_OUTPUT, photoUri)
            takePictureIntent.addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            takePictureIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)

            // Grant URI permissions to camera apps
            val resInfoList = appContext.packageManager.queryIntentActivities(takePictureIntent, 0)
            for (resolveInfo in resInfoList) {
                val packageName = resolveInfo.activityInfo.packageName
                appContext.grantUriPermission(
                    packageName,
                    photoUri,
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
            }
            
            currentPhotoUri = photoUri
            currentMediaResult = result
            
            act.startActivityForResult(takePictureIntent, REQ_CAMERA)
            
        } catch (e: Exception) {
            resetMediaState()
            result.error("CAMERA_ERROR", "Failed to launch camera: ${e.message}", null)
        }
    }

    private fun handleCameraActivityResult(resultCode: Int) {
        val r = currentMediaResult ?: return
        if (resultCode != Activity.RESULT_OK) {
            r.error("user_cancelled", "User cancelled camera", null)
            resetMediaState()
            return
        }
        
        val uri = currentPhotoUri
        if (uri == null) {
            r.error("image_processing_failed", "Failed to get camera image", null)
            resetMediaState()
            return
        }
        
        getIoScope().launch {
            try {
                val bitmap = loadBitmapFromUri(uri)
                val processed = processBitmap(bitmap, currentCameraOptions)
                val imageResult = createImageResult(processed, currentCameraOptions)
                withContext(Dispatchers.Main) {
                    r.success(imageResult)
                }
            } catch (e: Exception) {
                withContext(Dispatchers.Main) { 
                    r.error("image_processing_failed", e.message, null) 
                }
            } finally {
                resetMediaState()
            }
        }
    }

    private fun openImagePicker(call: MethodCall, result: Result) {
        currentPickerOptions = call.arguments as? Map<String, Any>
        currentPickerLimit = (currentPickerOptions?.get("selectionLimit") as? Number)?.toInt() ?: 1
        
        if (!hasStoragePermission()) {
            result.error("STORAGE_PERMISSION_DENIED", "Storage permission required", null)
            return
        }
        
        val act = activity
        if (act == null) {
            result.error("NO_ACTIVITY", "No activity available", null)
            return
        }
        
        try {
            val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                type = "image/*"
                addCategory(Intent.CATEGORY_OPENABLE)
                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, currentPickerLimit > 1)
            }
            currentMediaResult = result
            act.startActivityForResult(Intent.createChooser(intent, "Select images"), REQ_GALLERY)
        } catch (e: Exception) {
            result.error("gallery_error", e.message, null)
            resetMediaState()
        }
    }

    private fun handleGalleryActivityResult(resultCode: Int, singleData: Uri?, fullIntent: Intent?) {
        val r = currentMediaResult ?: return
        if (resultCode != Activity.RESULT_OK) {
            r.error("user_cancelled", "User cancelled image selection", null)
            resetMediaState()
            return
        }
        
        getIoScope().launch {
            try {
                val results = mutableListOf<Map<String, Any>>()
                if (fullIntent?.clipData != null && currentPickerLimit > 1) {
                    val clip = fullIntent.clipData
                    val count = min(clip!!.itemCount, currentPickerLimit)
                    for (i in 0 until count) {
                        val uri = clip.getItemAt(i).uri
                        val bitmap = loadBitmapFromUri(uri)
                        val processed = processBitmap(bitmap, currentPickerOptions)
                        results.add(createImageResult(processed, currentPickerOptions))
                    }
                } else {
                    val uri = singleData ?: fullIntent?.data
                    if (uri != null) {
                        val bitmap = loadBitmapFromUri(uri)
                        val processed = processBitmap(bitmap, currentPickerOptions)
                        results.add(createImageResult(processed, currentPickerOptions))
                    }
                }
                withContext(Dispatchers.Main) {
                    r.success(results)
                }
            } catch (e: Exception) {
                withContext(Dispatchers.Main) { 
                    r.error("image_processing_failed", e.message, null) 
                }
            } finally {
                resetMediaState()
            }
        }
    }

    private fun resetMediaState() {
        currentMediaResult = null
        currentPhotoUri = null
        currentCameraOptions = null
        currentPickerOptions = null
        currentPickerLimit = 1
    }

    @Throws(IOException::class)
    private fun createImageFile(): File {
        val timeStamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val imageFileName = "DAVSDK_$timeStamp"
        val storageDir = File(appContext.cacheDir, "davsdk_camera")
        if (!storageDir.exists()) storageDir.mkdirs()
        return File.createTempFile(imageFileName, ".jpg", storageDir)
    }

    private fun loadBitmapFromUri(uri: Uri): Bitmap {
        val resolver: ContentResolver = appContext.contentResolver
        resolver.openInputStream(uri).use { input ->
            return BitmapFactory.decodeStream(input) ?: throw IOException("Failed to decode image")
        }
    }

    private fun processBitmap(bitmap: Bitmap, options: Map<String, Any>?): Bitmap {
        var processed = bitmap
        options?.let { opts ->
            val maxW = (opts["maxWidth"] as? Number)?.toInt()
            val maxH = (opts["maxHeight"] as? Number)?.toInt()
            if (maxW != null && maxH != null) {
                processed = resizeBitmap(processed, maxW, maxH)
            }
            
            val includeOverlay = (opts["includeLocationOverlay"] as? Boolean) ?: false
            if (includeOverlay) {
                try {
                    processed = addLocationOverlayToBitmap(processed)
                } catch (e: Exception) {
                    logger.warningLog("addLocationOverlay failed: ${e.message}")
                }
            }
        }
        return processed
    }

    private fun resizeBitmap(bitmap: Bitmap, maxWidth: Int, maxHeight: Int): Bitmap {
        val w = bitmap.width
        val h = bitmap.height
        if (w <= maxWidth && h <= maxHeight) return bitmap
        
        val ratio = min(maxWidth.toFloat() / w, maxHeight.toFloat() / h)
        val newW = (w * ratio).toInt()
        val newH = (h * ratio).toInt()
        return Bitmap.createScaledBitmap(bitmap, newW, newH, true)
    }

    private fun createImageResult(bitmap: Bitmap, options: Map<String, Any>?): Map<String, Any> {
        val baos = ByteArrayOutputStream()
        val quality = ((options?.get("quality") as? Number)?.toFloat() ?: 0.8f) * 100.0f
        val q = quality.toInt().coerceIn(0, 100)
        bitmap.compress(Bitmap.CompressFormat.JPEG, q, baos)
        
        val data = baos.toByteArray()
        val fileName = "davsdk_${System.currentTimeMillis()}.jpg"
        val dest = File(appContext.cacheDir, fileName)
        FileOutputStream(dest).use { it.write(data) }
        
        val map = mutableMapOf<String, Any>(
            "uri" to "file://${dest.absolutePath}",
            "width" to bitmap.width.toDouble(),
            "height" to bitmap.height.toDouble(),
            "fileSize" to data.size.toDouble(),
            "fileName" to fileName,
            "type" to "image/jpeg"
        )
        
        if ((options?.get("includeBase64") as? Boolean) == true) {
            map["base64"] = Base64.encodeToString(data, Base64.DEFAULT)
        }
        
        return map
    }

    private fun addLocationOverlayToBitmap(originalBitmap: Bitmap): Bitmap {
        val mutableBitmap = originalBitmap.copy(Bitmap.Config.ARGB_8888, true)
        val canvas = Canvas(mutableBitmap)

        var locationText = "Location unavailable"
        val timestampText = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault()).format(Date())

        try {
            val loc = getCurrentLocationSync()
            if (loc != null) {
                val lat = String.format(Locale.US, "%.6f", loc.latitude)
                val lng = String.format(Locale.US, "%.6f", loc.longitude)
                locationText = "GPS: Lat: $lat, Lng: $lng"
            }
        } catch (e: Exception) {
            logger.warningLog("Failed to get location for overlay: ${e.message}")
        }

        val overlayHeight = (mutableBitmap.height * 0.08f).coerceAtLeast(80f)
        val overlayTop = mutableBitmap.height - overlayHeight

        val backgroundPaint = Paint().apply {
            color = Color.parseColor("#B3000000")
            style = Paint.Style.FILL
        }
        canvas.drawRect(0f, overlayTop, mutableBitmap.width.toFloat(), mutableBitmap.height.toFloat(), backgroundPaint)

        val textSize = (mutableBitmap.width / 25f).coerceAtLeast(14f).coerceAtMost(24f)
        val textPaint = Paint().apply {
            color = Color.WHITE
            this.textSize = textSize
            typeface = Typeface.DEFAULT_BOLD
            isAntiAlias = true
        }

        val padding = 15f
        val lineHeight = textSize + 8f
        val locationY = overlayTop + padding + textSize
        canvas.drawText(locationText, padding, locationY, textPaint)
        val timestampY = locationY + lineHeight
        canvas.drawText(timestampText, padding, timestampY, textPaint)

        return mutableBitmap
    }

    private fun getCurrentLocationSync(): Location? {
        try {
            val fineGranted = ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
            val coarseGranted = ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
            if (!fineGranted && !coarseGranted) return null

            val lm = appContext.getSystemService(Context.LOCATION_SERVICE) as LocationManager
            var last: Location? = null
            
            try {
                if (fineGranted) {
                    last = lm.getLastKnownLocation(LocationManager.GPS_PROVIDER) 
                        ?: lm.getLastKnownLocation(LocationManager.NETWORK_PROVIDER)
                } else if (coarseGranted) {
                    last = lm.getLastKnownLocation(LocationManager.NETWORK_PROVIDER)
                }
            } catch (_: Exception) {}

            if (last != null && (System.currentTimeMillis() - last.time) < 5 * 60 * 1000) {
                return last
            }

            val cts = CancellationTokenSource()
            val deferred = CompletableDeferred<Location?>()
            
            fusedLocationClient.getCurrentLocation(Priority.PRIORITY_HIGH_ACCURACY, cts.token)
                .addOnSuccessListener { loc: Location? -> deferred.complete(loc) }
                .addOnFailureListener { ex: Exception -> deferred.completeExceptionally(ex) }

            return runBlocking {
                withTimeoutOrNull(2000) { deferred.await() }
            } ?: last

        } catch (e: Exception) {
            logger.warningLog("getCurrentLocationSync failed: ${e.message}")
            return null
        }
    }

    // -------------------- Permissions --------------------
    private fun hasCameraPermission(): Boolean =
        ContextCompat.checkSelfPermission(appContext, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

    private fun hasStoragePermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(appContext, Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(appContext, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun requestCameraPermission(result: Result) {
        val act = activity
        if (act == null) { 
            result.success(false)
            return 
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(act, arrayOf(Manifest.permission.CAMERA), REQ_CAMERA_PERMISSION)
    }

    private fun requestPhotoLibraryPermission(result: Result) {
        val act = activity
        if (act == null) { 
            result.success(false)
            return 
        }
        pendingPermissionResult = result
        val perms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            arrayOf(Manifest.permission.READ_MEDIA_IMAGES)
        } else {
            arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
        ActivityCompat.requestPermissions(act, perms, REQ_STORAGE_PERMISSION)
    }

    private fun checkCameraPermission(result: Result) {
        result.success(hasCameraPermission())
    }

    private fun checkPhotoLibraryPermission(result: Result) {
        result.success(hasStoragePermission())
    }

    private fun requestLocationPermission(result: Result) {
        val act = activity
        if (act == null) {
            val map = mapOf("granted" to false, "status" to "not_determined")
            result.success(map)
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            act, 
            arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), 
            REQ_LOCATION_PERMISSION
        )
    }

    private fun requestBackgroundLocationPermission(result: Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val map = mapOf("granted" to true, "status" to "authorized_always")
            result.success(map)
            return
        }
        
        val act = activity
        if (act == null) {
            result.error("NO_ACTIVITY", "No activity available", null)
            return
        }

        val backgroundLocationGranted = ContextCompat.checkSelfPermission(
            act, 
            Manifest.permission.ACCESS_BACKGROUND_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        
        if (backgroundLocationGranted) {
            val map = mapOf("granted" to true, "status" to "authorized_always")
            result.success(map)
            return
        }

        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            act, 
            arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION), 
            REQ_BACKGROUND_LOCATION_PERMISSION
        )
    }

    private fun requestNotificationPermission(result: Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            val res = mapOf("granted" to true, "status" to "authorized")
            result.success(res)
            return
        }
        
        val act = activity
        if (act == null) {
            result.error("NO_ACTIVITY", "No activity available", null)
            return
        }
        
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            act, 
            arrayOf(Manifest.permission.POST_NOTIFICATIONS), 
            REQ_NOTIFICATION_PERMISSION
        )
    }

    private fun checkPermissions(result: Result) {
        val lm = appContext.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        val locationServicesEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            lm?.isLocationEnabled == true
        } else {
            val gps = lm?.isProviderEnabled(LocationManager.GPS_PROVIDER) == true
            val network = lm?.isProviderEnabled(LocationManager.NETWORK_PROVIDER) == true
            gps || network
        }

        val fineGranted = ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val coarseGranted = ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val hasBasicLocation = fineGranted || coarseGranted

        val bgGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_BACKGROUND_LOCATION) == PackageManager.PERMISSION_GRANTED
        } else true

        val notificationsEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(appContext, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else true

        val missing = mutableListOf<String>()
        if (!hasBasicLocation) missing.add("location")
        if (!bgGranted && hasBasicLocation) missing.add("background_location")
        if (!notificationsEnabled) missing.add("notifications")
        if (!locationServicesEnabled) missing.add("location_services")

        val locationStatus = when {
            hasBasicLocation -> if (bgGranted) "authorized_always" else "authorized_when_in_use"
            else -> "denied"
        }

        val notificationStatus = if (notificationsEnabled) "authorized" else "denied"

        val locationInfo = mapOf(
            "hasBasicLocation" to hasBasicLocation,
            "hasBackgroundLocation" to bgGranted,
            "locationServicesEnabled" to locationServicesEnabled,
            "canRequestBasicLocation" to true,
            "canRequestBackgroundLocation" to (hasBasicLocation && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q),
            "status" to locationStatus
        )
        
        val notificationInfo = mapOf(
            "enabled" to notificationsEnabled,
            "canRequest" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU),
            "status" to notificationStatus,
            "alert" to notificationsEnabled,
            "badge" to notificationsEnabled,
            "sound" to notificationsEnabled
        )
        
        val resultMap = mapOf(
            "location" to locationInfo,
            "notifications" to notificationInfo,
            "missingPermissions" to missing,
            "allPermissionsGranted" to missing.isEmpty()
        )
        
        result.success(resultMap)
    }

    private fun openAppSettings(call: MethodCall, result: Result) {
        try {
            val args = call.arguments as? Map<String, Any>
            val type = args?.get("type") as? String ?: "app"
            
            logger.infoLog("Opening app settings for type: $type")
            
            val intent = when (type.lowercase()) {
                "location" -> {
                    Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", appContext.packageName, null)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                }
                
                "notifications" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                            putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, appContext.packageName)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    } else {
                        Intent("android.settings.NOTIFICATION_LISTENER_SETTINGS").apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    }
                }
                
                "app", "general" -> {
                    Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", appContext.packageName, null)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                }
                
                else -> {
                    Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", appContext.packageName, null)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                }
            }
            
            if (intent.resolveActivity(appContext.packageManager) != null) {
                appContext.startActivity(intent)
                logger.infoLog("Successfully opened $type settings")
                result.success(true)
            } else {
                result.error("NO_SETTINGS_APP", "No app found to handle $type settings", null)
            }
            
        } catch (e: Exception) {
            logger.errorLog("Failed to open app settings: ${e.message}")
            result.error("SETTINGS_ERROR", "Failed to open settings: ${e.message}", null)
        }
    }

    private fun getCurrentLocation(result: Result) {
        val fineGranted = ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val coarseGranted = ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        
        if (!fineGranted && !coarseGranted) {
            result.error("PERMISSION_DENIED", "Location permission not granted", null)
            return
        }

        val cts = CancellationTokenSource()
        val handler = Handler(Looper.getMainLooper())
        val timeoutRunnable = Runnable {
            cts.cancel()
            fusedLocationClient.lastLocation.addOnSuccessListener { last ->
                if (last != null) {
                    result.success(locationToMap(last))
                } else {
                    result.error("NO_LOCATION", "Unable to retrieve location", null)
                }
            }.addOnFailureListener { ex -> 
                result.error("LOCATION_ERROR", ex.message, null) 
            }
        }
        
        handler.postDelayed(timeoutRunnable, 30000L)

        fusedLocationClient.getCurrentLocation(Priority.PRIORITY_HIGH_ACCURACY, cts.token)
            .addOnSuccessListener { loc: Location? ->
                handler.removeCallbacks(timeoutRunnable)
                if (loc != null) {
                    result.success(locationToMap(loc))
                } else {
                    fusedLocationClient.lastLocation.addOnSuccessListener { last: Location? ->
                        if (last != null) {
                            result.success(locationToMap(last))
                        } else {
                            result.error("NO_LOCATION", "Unable to retrieve location", null)
                        }
                    }.addOnFailureListener { ex: Exception -> 
                        result.error("LOCATION_ERROR", ex.message, null) 
                    }
                }
            }
            .addOnFailureListener { ex: Exception ->
                handler.removeCallbacks(timeoutRunnable)
                result.error("LOCATION_ERROR", ex.message, null)
            }
    }

    private fun isLocationServicesEnabled(result: Result) {
        val lm = appContext.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        val enabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            lm?.isLocationEnabled == true
        } else {
            val gps = lm?.isProviderEnabled(LocationManager.GPS_PROVIDER) == true
            val network = lm?.isProviderEnabled(LocationManager.NETWORK_PROVIDER) == true
            gps || network
        }
        result.success(enabled)
    }

    private fun locationToMap(loc: Location): Map<String, Any> {
        return mapOf(
            "latitude" to loc.latitude,
            "longitude" to loc.longitude,
            "accuracy" to loc.accuracy.toDouble(),
            "altitude" to if (loc.hasAltitude()) loc.altitude else 0.0,
            "altitudeAccuracy" to 0.0,
            "heading" to if (loc.hasBearing()) loc.bearing.toDouble() else 0.0,
            "speed" to if (loc.hasSpeed()) loc.speed.toDouble() else 0.0,
            "timestamp" to loc.time / 1000.0,
            "isFromMockProvider" to (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN_MR2) loc.isFromMockProvider else false)
        )
    }

    // -------------------- API Methods --------------------
    private fun handleFetchAccountInfo(call: MethodCall, result: Result) {
        val referenceId = call.argument<String>("referenceId")
        if (referenceId == null) {
            result.error("INVALID_ARGS", "Missing referenceId", null)
            return
        }
        
        logger.infoLog("Fetching account info for: $referenceId")
        
        apiClient.fetchAccountInfo(referenceId) { apiResult ->
            if (apiResult.isSuccess) {
                val account = apiResult.getOrNull()
                Handler(Looper.getMainLooper()).post {
                    // Build settings map if available
                    val settingsMap = account?.settings?.let { settings ->
                        mapOf(
                            "verificationWindow" to settings.verificationWindow,
                            "verificationThreshold" to settings.verificationThreshold,
                            "bufferRadius" to settings.bufferRadius
                        )
                    }
                    
                    result.success(mapOf(
                        "id" to account?.id,
                        "referenceId" to account?.referenceId,
                        "email" to account?.email,
                        "phoneNumber" to account?.phoneNumber,
                        "firstname" to account?.firstname,
                        "lastname" to account?.lastname,
                        "status" to account?.status,
                        "latitude" to account?.latitude,
                        "longitude" to account?.longitude,
                        "settings" to settingsMap
                    ))
                }
            } else {
                val error = apiResult.exceptionOrNull()
                Handler(Looper.getMainLooper()).post {
                    result.error("FETCH_FAILED", error?.message ?: "Unknown error", null)
                }
            }
        }
    }

    private fun handleGetUserAccountStatus(call: MethodCall, result: Result) {
        val referenceId = call.argument<String>("referenceId")
        if (referenceId == null) {
            result.error("INVALID_ARGS", "Missing referenceId", null)
            return
        }
        
        logger.infoLog("Fetching account status for: $referenceId")
        
        apiClient.getUserAccountStatus(referenceId) { apiResult ->
            if (apiResult.isSuccess) {
                val status = apiResult.getOrNull() ?: "NOT_STARTED"
                Handler(Looper.getMainLooper()).post {
                    result.success(status)
                }
            } else {
                Handler(Looper.getMainLooper()).post {
                    result.success("NOT_STARTED")
                }
            }
        }
    }

    private fun handleReverseGeocode(call: MethodCall, result: Result) {
        val latitude = call.argument<Double>("latitude")
        val longitude = call.argument<Double>("longitude")
        
        if (latitude == null || longitude == null) {
            result.error("INVALID_ARGS", "Missing latitude or longitude", null)
            return
        }
        
        logger.infoLog("Reverse geocoding: $latitude, $longitude")
        
        apiClient.reverseGeocode(latitude, longitude) { apiResult ->
            if (apiResult.isSuccess) {
                val address = apiResult.getOrNull()
                Handler(Looper.getMainLooper()).post {
                    result.success(mapOf(
                        "streetNumber" to address?.streetNumber,
                        "route" to address?.route,
                        "administrativeAreaLevel2" to address?.administrativeAreaLevel2,
                        "administrativeAreaLevel1" to address?.administrativeAreaLevel1,
                        "neighborhood" to address?.neighborhood,
                        "country" to address?.country,
                        "latitude" to address?.latitude,
                        "longitude" to address?.longitude
                    ))
                }
            } else {
                val error = apiResult.exceptionOrNull()
                Handler(Looper.getMainLooper()).post {
                    result.error("GEOCODE_FAILED", error?.message ?: "Unknown error", null)
                }
            }
        }
    }

    private fun handleGetPlaceFromPlaceId(call: MethodCall, result: Result) {
        val placeId = call.argument<String>("placeId")
        
        if (placeId == null) {
            result.error("INVALID_ARGS", "Missing placeId", null)
            return
        }
        
        logger.infoLog("Getting place from ID: $placeId")
        
        apiClient.getPlaceFromPlaceId(placeId) { apiResult ->
            if (apiResult.isSuccess) {
                val address = apiResult.getOrNull()
                Handler(Looper.getMainLooper()).post {
                    result.success(mapOf(
                        "streetNumber" to address?.streetNumber,
                        "route" to address?.route,
                        "administrativeAreaLevel2" to address?.administrativeAreaLevel2,
                        "administrativeAreaLevel1" to address?.administrativeAreaLevel1,
                        "neighborhood" to address?.neighborhood,
                        "country" to address?.country,
                        "latitude" to address?.latitude,
                        "longitude" to address?.longitude
                    ))
                }
            } else {
                val error = apiResult.exceptionOrNull()
                Handler(Looper.getMainLooper()).post {
                    result.error("PLACE_FAILED", error?.message ?: "Unknown error", null)
                }
            }
        }
    }

    private fun handlePlaceAutocomplete(call: MethodCall, result: Result) {
        val input = call.argument<String>("input")
        @Suppress("UNCHECKED_CAST")
        val countries = call.argument<List<String>>("countries")
        
        if (input.isNullOrBlank()) {
            result.error("INVALID_ARGS", "Missing input", null)
            return
        }
        
        apiClient.placeAutocomplete(input, countries) { apiResult ->
            Handler(Looper.getMainLooper()).post {
                if (apiResult.isSuccess) {
                    val list = apiResult.getOrNull() ?: emptyList()
                    val mapped = list.map { 
                        mapOf(
                            "description" to it.description, 
                            "placeId" to it.placeId
                        ) 
                    }
                    result.success(mapped)
                } else {
                    result.error("AUTOCOMPLETE_ERROR", apiResult.exceptionOrNull()?.message, null)
                }
            }
        }
    }

    private fun handleSyncVerificationState(call: MethodCall, result: Result) {
        val accountId = call.argument<String>("accountId")
        
        if (accountId == null) {
            result.error("INVALID_ARGS", "Missing accountId", null)
            return
        }
        
        logger.infoLog("Syncing verification state for: $accountId")
        
        apiClient.syncVerificationState(accountId) { shouldContinue ->
            Handler(Looper.getMainLooper()).post {
                result.success(mapOf(
                    "shouldContinue" to shouldContinue,
                    "message" to if (shouldContinue) "Verification should continue" else "Verification completed on backend"
                ))
            }
        }
    }
}