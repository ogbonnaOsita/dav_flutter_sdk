package com.example.dav_flutter_sdk

import android.Manifest
import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import androidx.work.*
import com.google.android.gms.location.*
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*
import kotlin.coroutines.resume
import org.json.JSONObject
import okhttp3.*
import java.io.IOException
import java.lang.ref.WeakReference
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.*
import okhttp3.MediaType.Companion.toMediaType

/**
 * LocationVerificationService - Native Android implementation for Flutter
 * Package: com.example.dav_flutter_sdk
 * 
 * COMPLETE FIXED VERSION - Addresses all 3 issues:
 * 1. False "not in geofence" reports - Fixed with smart accuracy tolerance
 * 2. Duration stays at 0 - Fixed duration accumulation logic
 * 3. Duration stops accumulating - Auto-restart location tracking when it fails
 */
class LocationVerificationService : Service() {
    private var apiKey: String? = null
    private var notificationConfig: JSONObject? = null

    companion object {
        const val NOTIFICATION_ID = 888

        private const val DEFAULT_BASE_KEY = "dav_verification"
        private var persistentChannelId: String = "${DEFAULT_BASE_KEY}_persistent"
        private var alertChannelId: String = "${DEFAULT_BASE_KEY}_alerts"

        const val ACTION_START_VERIFICATION = "start_verification"
        const val ACTION_STOP_VERIFICATION = "stop_verification"
        const val ACTION_CONTINUE_VERIFICATION = "continue_verification"
        const val ACTION_REPOST_WARNING = "repost_warning"
        const val ACTION_PAUSE_BY_USER = "pause_by_user"

        const val PREFS_NAME = "dav_verification"
        const val KEY_VERIFICATION_IS_ACTIVE = "VERIFICATION_IS_ACTIVE"
        const val KEY_ACCOUNT_KEY = "ACCOUNT_KEY"
        const val KEY_VERIFICATION_SETTINGS = "VERIFICATION_SETTINGS_KEY"
        const val KEY_COVERED_DURATION = "COVERED_DURATION"
        const val KEY_IS_IN_GEOFENCE = "IS_IN_GEOFENCE"
        const val KEY_VERIFICATION_START_TIME = "VERIFICATION_START_TIME"
        const val KEY_ENTRY_TIME = "ENTRY_TIME"

        private var staticMethodChannelRef: WeakReference<MethodChannel>? = null

        fun setMethodChannel(channel: MethodChannel?) {
            staticMethodChannelRef = if (channel != null) {
                WeakReference(channel)
            } else {
                null
            }
        }

        fun getMethodChannel(): MethodChannel? = staticMethodChannelRef?.get()

        private val ALERT_ID_COUNTER = AtomicInteger(1)
    }

    private val logger = LocationVerificationLogger.getInstance()
    private lateinit var stateManager: VerificationStateManager
    private lateinit var locationManager: LocationVerificationManager
    private lateinit var resultStorage: VerificationResultStorage
    private lateinit var apiClient: ApiClient
    private var serviceScope: CoroutineScope? = null
    private lateinit var secureStorage: SecureStorage

    private var isForegroundStarted = false

    private var periodicUpdateHandler: Handler? = null
    private var periodicUpdateRunnable: Runnable? = null

    private val isVerificationActive: Boolean
        get() = stateManager.isVerificationActive()

    override fun onCreate() {
        super.onCreate()
        logger.infoLog("LocationVerificationService created")

        secureStorage = SecureStorage.getInstance(this)
        stateManager = VerificationStateManager(this)
        locationManager = LocationVerificationManager(this, stateManager, logger)
        resultStorage = VerificationResultStorage(this)
        apiClient = ApiClient(this, secureStorage)

        loadPrefsAndChannels()
    }
    
    private fun getServiceScope(): CoroutineScope {
        if (serviceScope == null || !serviceScope!!.isActive) {
            serviceScope = CoroutineScope(Dispatchers.Main + SupervisorJob())
        }
        return serviceScope!!
    }

    private fun loadPrefsAndChannels() {
        try {
            apiKey = secureStorage.getString(SecureStorage.KEY_API_KEY)
            
            if (apiKey.isNullOrEmpty()) {
                logger.warningLog("API key not found in secure storage")
                val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                apiKey = prefs.getString("DAV_API_KEY", null)
                
                if (!apiKey.isNullOrEmpty()) {
                    logger.infoLog("Found API key in fallback storage, migrating...")
                    secureStorage.saveString(SecureStorage.KEY_API_KEY, apiKey!!)
                }
            } else {
                logger.successLog("API key loaded from secure storage")
            }
            
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val configString = prefs.getString("DAV_NOTIFICATION_CONFIG", null)
            
            notificationConfig = DataValidator.safeParseJSON(configString)
            
            if (notificationConfig != null) {
                if (DataValidator.needsMigration(notificationConfig)) {
                    logger.infoLog("Migrating notification config to new schema")
                    notificationConfig = DataValidator.migrateData(notificationConfig, "notification")
                }
                logger.successLog("Loaded and validated notification config")
            } else if (configString != null) {
                logger.warningLog("Invalid notification config found - using defaults")
            } else {
                logger.infoLog("No notification config found - using defaults")
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to load preferences: ${e.message}")
        }

        try {
            val baseKey = notificationConfig?.optString("channelKey")?.takeIf { it.isNotBlank() } 
                ?: DEFAULT_BASE_KEY
            persistentChannelId = "${baseKey}_persistent"
            alertChannelId = "${baseKey}_alerts"
            
            createNotificationChannels()
        } catch (e: Exception) {
            logger.errorLog("Failed to setup notification channels: ${e.message}")
        }
    }
    
    private fun createMinimalNotification(): Notification {
        return NotificationCompat.Builder(this, persistentChannelId)
            .setContentTitle("Address Verification")
            .setContentText("Initializing...")
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }
    
    private fun startForegroundSafely(): Boolean {
        if (isForegroundStarted) {
            logger.debugLog("Foreground already started, skipping")
            return true
        }
        
        return try {
            val notification = createMinimalNotification()
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ServiceCompat.startForeground(
                    this,
                    NOTIFICATION_ID,
                    notification,
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                    } else {
                        0x00000008
                    }
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            
            isForegroundStarted = true
            logger.successLog("✅ Foreground service started successfully")
            true
        } catch (e: ForegroundServiceStartNotAllowedException) {
            logger.errorLog("❌ Cannot start foreground service: ${e.message}")
            false
        } catch (e: Exception) {
            logger.errorLog("❌ Failed to start foreground: ${e.message}")
            e.printStackTrace()
            false
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        logger.debugLog("onStartCommand received - action: ${intent?.action}")
        
        if (!isForegroundStarted) {
            val success = startForegroundSafely()
            if (!success) {
                logger.errorLog("Failed to start foreground service - stopping")
                stopSelf()
                return START_NOT_STICKY
            }
        }
        
        val fineLocation = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val coarseLocation = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val foregroundServiceLocation = if (Build.VERSION.SDK_INT >= 34) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.FOREGROUND_SERVICE_LOCATION) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        
        logger.debugLog("Permission check - FINE: $fineLocation, COARSE: $coarseLocation, FOREGROUND_SERVICE: $foregroundServiceLocation")

        if (!fineLocation && !coarseLocation) {
            logger.errorLog("Location permissions not granted")
            try {
                val errorNotification = NotificationCompat.Builder(this, alertChannelId)
                    .setContentTitle("Permission Required")
                    .setContentText("Location permission is needed for address verification")
                    .setSmallIcon(android.R.drawable.ic_dialog_alert)
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setAutoCancel(true)
                    .build()
                
                val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                notificationManager.notify(ALERT_ID_COUNTER.incrementAndGet(), errorNotification)
            } catch (e: Exception) {
                logger.errorLog("Failed to show permission error notification: ${e.message}")
            }
            
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }
        
        if (Build.VERSION.SDK_INT >= 34 && !foregroundServiceLocation) {
            logger.errorLog("FOREGROUND_SERVICE_LOCATION permission not granted on Android 14+")
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }
        
        try {
            val notification = createPersistentNotification()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ServiceCompat.startForeground(
                    this,
                    NOTIFICATION_ID,
                    notification,
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                    } else {
                        0x00000008
                    }
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            logger.successLog("Updated to full notification")
        } catch (e: Exception) {
            logger.errorLog("Failed to update notification: ${e.message}")
        }

        val action = intent?.action
        logger.debugLog("Processing action: $action")

        val isActive = stateManager.isVerificationActive()

        when (action) {
            ACTION_START_VERIFICATION -> {
                if (isActive) {
                    logger.infoLog("Verification already active, continuing")
                    continueVerificationProcess()
                } else {
                    val accountData = intent.getStringExtra("account_data")
                    val settingsData = intent.getStringExtra("settings_data")
                    if (accountData != null && settingsData != null) {
                        startVerificationProcess(accountData, settingsData)
                    } else {
                        logger.errorLog("Missing account or settings data")
                        stopSelf()
                    }
                }
            }

            ACTION_CONTINUE_VERIFICATION -> {
                if (isActive) {
                    if (stateManager.isPausedByUser()) {
                        logger.infoLog("Verification is paused by user")
                        stopForeground(true)
                        stopSelf()
                    } else {
                        logger.infoLog("Resuming active verification")
                        val ok = continueVerificationProcess()
                        if (ok) {
                            sendVerificationResumedToFlutter()
                        }
                    }
                } else {
                    logger.warningLog("No active verification found")
                }
            }

            ACTION_STOP_VERIFICATION -> {
                stopVerificationProcessManually()
            }

            ACTION_REPOST_WARNING -> {
                logger.infoLog("Refreshing notification with warning")
                try {
                    val notification = createPersistentNotification()
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        startForeground(NOTIFICATION_ID, notification, 0x00000008)
                    } else {
                        startForeground(NOTIFICATION_ID, notification)
                    }
                } catch (e: Exception) {
                    logger.errorLog("Failed to refresh notification: ${e.message}")
                }
            }

            ACTION_PAUSE_BY_USER -> {
                logger.infoLog("Pausing verification")
                try {
                    getServiceScope().coroutineContext.cancelChildren()
                    locationManager.stopLocationTracking()
                    stateManager.setPausedByUser(true)
                    stopForeground(true)
                    stopSelf()
                } catch (e: Exception) {
                    logger.errorLog("Error pausing verification: ${e.message}")
                    stopForeground(true)
                    stopSelf()
                }
            }

            else -> {
                if (isActive) {
                    if (stateManager.isPausedByUser()) {
                        logger.infoLog("Service restart but verification is paused")
                        stopForeground(true)
                        stopSelf()
                    } else {
                        logger.infoLog("Service restarted by system, resuming")
                        continueVerificationProcess()
                    }
                } else {
                    logger.debugLog("Service restarted but no active verification")
                    stopSelf()
                }
            }
        }

        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        logger.infoLog("Service destroying - cleaning up")
        
        isForegroundStarted = false
        
        try {
            locationManager.stopLocationTracking()
            logger.successLog("Location tracking stopped")
        } catch (e: Exception) {
            logger.errorLog("Error stopping location: ${e.message}")
        }
        
        try {
            periodicUpdateHandler?.removeCallbacksAndMessages(null)
            periodicUpdateHandler = null
            periodicUpdateRunnable = null
            logger.successLog("Periodic updates cancelled")
        } catch (e: Exception) {
            logger.errorLog("Error cancelling updates: ${e.message}")
        }
        
        serviceScope?.let { scope ->
            try {
                scope.coroutineContext.cancelChildren()
                runBlocking {
                    withTimeoutOrNull(1000) {
                        scope.coroutineContext[Job]?.children?.forEach { it.join() }
                    }
                }
                scope.cancel()
                serviceScope = null
                logger.successLog("Service scope cancelled")
            } catch (e: Exception) {
                logger.errorLog("Error cancelling scope: ${e.message}")
            }
        }
        
        try {
            LocationVerificationService.setMethodChannel(null)
        } catch (e: Exception) {
            logger.errorLog("Error clearing method channel: ${e.message}")
        }
        
        try {
            val nm = getSystemService(NotificationManager::class.java)
            nm?.cancel(NOTIFICATION_ID)
            logger.successLog("Notification cancelled")
        } catch (e: Exception) {
            logger.errorLog("Failed to cancel notification: ${e.message}")
        }

        logger.infoLog("Service cleanup complete")
        super.onDestroy()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)

        if (isVerificationActive) {
            logger.infoLog("App terminated but verification active")
            updateNotification("Verification continues in background")
            scheduleServiceRestart()
        } else {
            logger.infoLog("No active verification - stopping")
            stopSelf()
        }
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NotificationManager::class.java) ?: return

            val persistentChannel = NotificationChannel(
                persistentChannelId,
                "Address Verification (Persistent)",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Continuous address verification in progress"
                setShowBadge(false)
                enableLights(false)
                enableVibration(false)
                lockscreenVisibility = Notification.VISIBILITY_PRIVATE
            }
            nm.createNotificationChannel(persistentChannel)

            val alertsChannel = NotificationChannel(
                alertChannelId,
                "Address Verification Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Important verification alerts"
                setShowBadge(true)
                enableLights(true)
                enableVibration(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(alertsChannel)
        }
    }

    private fun createPersistentNotification(): Notification {
        val launchIntent = try {
            packageManager.getLaunchIntentForPackage(packageName)?.apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
            } ?: Intent(this, tryResolveMainActivity() ?: Intent::class.java).apply {
                setPackage(packageName)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
            }
        } catch (_: Exception) {
            Intent().apply { setPackage(packageName) }
        }

        val pendingIntent = PendingIntent.getActivity(
            this, 0, launchIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        val deleteIntent = Intent(this, NotificationDismissedReceiver::class.java).apply {
            action = "com.example.dav_flutter_sdk.NOTIFICATION_DISMISSED"
        }
        val deletePendingIntent = PendingIntent.getBroadcast(
            this,
            0,
            deleteIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        val stopIntent = Intent(this, LocationVerificationService::class.java).apply { 
            action = ACTION_STOP_VERIFICATION 
        }
        val stopPendingIntent = PendingIntent.getService(
            this,
            101,
            stopIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        val warningMode = stateManager.isWarningMode()
        val title = if (warningMode) "⚠️ Warning: Verification Active" else "Address Verification"
        val contentText = if (warningMode) {
            "Dismissing this notification will pause the verification."
        } else {
            "Verification in progress"
        }

        val builder = NotificationCompat.Builder(this, persistentChannelId)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentTitle(title)
            .setContentText(contentText)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setDeleteIntent(deletePendingIntent)
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                notificationConfig?.optString("stopActionLabel") ?: "Stop",
                stopPendingIntent
            )

        return builder.build()
    }

    private fun tryResolveMainActivity(): Class<*>? {
        return try {
            Class.forName("$packageName.MainActivity")
        } catch (e: Exception) {
            logger.warningLog("MainActivity not found: ${e.message}")
            null
        }
    }

    private fun updateNotification(text: String) {
        val notification = createPersistentNotification()
        val notificationManager = getSystemService(NotificationManager::class.java)
        notificationManager?.notify(NOTIFICATION_ID, notification)
    }

    private fun startVerificationProcess(accountData: String, settingsData: String) {
        try {
            stateManager.setAccountData(accountData)
            stateManager.setVerificationSettings(settingsData)
            stateManager.setVerificationActive(true)
            stateManager.setVerificationStartTime(System.currentTimeMillis())

            stateManager.resetDismissals()
            stateManager.setWarningMode(false)
            stateManager.setPausedByUser(false)

            stateManager.setCoveredDuration(0)
            stateManager.setInGeofence(false)
            stateManager.setEntryTime(0)

            locationManager.startLocationTracking { location ->
                processLocationUpdate(location)
            }

            logger.successLog("Verification process started")

            showVerificationNotification(
                title = notificationConfig?.optString("startedTitle") ?: "Verification Started",
                message = notificationConfig?.optString("startedBody") ?: "Address verification is in progress."
            )

            schedulePeriodicUpdates()

        } catch (e: Exception) {
            logger.errorLog("Failed to start verification: ${e.message}")
            stopSelf()
        }
    }

    private fun stopVerificationProcess() {
        logger.infoLog("stopVerificationProcess() called")
        
        try {
            getServiceScope().coroutineContext.cancelChildren()
            locationManager.stopLocationTracking()
            
            stateManager.setVerificationActive(false)
            stateManager.clearVerificationData()
            
            logger.infoLog("Verification process stopped")
            
            stopSelf()
            
        } catch (e: Exception) {
            logger.errorLog("Error in stopVerificationProcess: ${e.message}")
            stopSelf()
        }
    }

    private fun stopVerificationProcessManually() {
        logger.infoLog("Manual stop requested")
        
        try {
            // DON'T cancel children yet - we need to send the backend update first
            locationManager.stopLocationTracking()
            
            val accountData = stateManager.getAccountData()
            if (accountData.isNotEmpty()) {
                try {
                    val accountJson = DataValidator.safeParseJSON(accountData)
                    if (accountJson != null) {
                        val coveredDuration = stateManager.getCoveredDuration()
                        val failedDate = getCurrentISODate()
                        val accountId = getAccountId(accountJson)
                        
                        logger.infoLog("Sending FAILED verification due to manual stop")
                        
                        // Send backend update BEFORE cleaning up
                        sendVerificationResultToBackend(
                            status = "FAILED",
                            duration = coveredDuration,
                            date = failedDate,
                            accountId = accountId,
                            onSuccess = {
                                logger.successLog("✅ Manual stop backend update sent successfully")
                                sendToFlutter("verificationCompleted", mapOf(
                                    "status" to "STOPPED",
                                    "reason" to "MANUAL_STOP",
                                    "duration" to coveredDuration,
                                    "stoppedDate" to failedDate,
                                    "accountId" to accountId
                                ))
                                
                                // NOW cancel coroutines and stop the process
                                getServiceScope().coroutineContext.cancelChildren()
                                stopVerificationProcess()
                            }
                        )
                        
                        // Don't proceed to stopVerificationProcess() immediately
                        // Let the backend update complete via onSuccess callback
                        return
                    }
                } catch (e: Exception) {
                    logger.errorLog("Failed to send stop result: ${e.message}")
                }
            }
            
            // If we get here, no backend update was needed, so stop immediately
            getServiceScope().coroutineContext.cancelChildren()
            stopVerificationProcess()
            
        } catch (e: Exception) {
            logger.errorLog("Error in manual stop: ${e.message}")
            stopSelf()
        }
    }

    private fun continueVerificationProcess(): Boolean {
        val accountData = stateManager.getAccountData()
        val settingsData = stateManager.getVerificationSettings()

        return if (accountData.isNotEmpty() && settingsData.isNotEmpty()) {
            logger.infoLog("Continuing existing verification")
            logger.debugLog("Restored state: Duration=${stateManager.getCoveredDuration()}ms")

            locationManager.startLocationTracking { location ->
                processLocationUpdate(location)
            }

            schedulePeriodicUpdates()

            // Don't send stale cached state to Flutter here
            // Let the first fresh location update from locationManager handle it
            // Periodic updates will also send updates every 15s as backup

            logger.successLog("Verification resumed - waiting for first location update")
            true
        } else {
            logger.warningLog("Cannot continue - missing data")
            false
        }
    }

    /**
     * ========================================
     * FIXED processLocationUpdate() METHOD
     * This is the core fix for all 3 issues
     * ========================================
     */
    private fun processLocationUpdate(location: Location) {
        logger.infoLog("🔴 [processLocationUpdate] CALLED with location: (${location.latitude}, ${location.longitude})")

        if (!isVerificationActive) {
            logger.warningLog("🔴 [processLocationUpdate] REJECTED - verification not active")
            return
        }

        val accountData = stateManager.getAccountData()
        val settingsData = stateManager.getVerificationSettings()

        if (accountData.isEmpty() || settingsData.isEmpty()) {
            logger.errorLog("Missing account or settings data")
            return
        }

        try {
            val accountJson = DataValidator.safeParseJSON(accountData)
            val settingsJson = DataValidator.safeParseJSON(settingsData)
            
            if (accountJson == null || settingsJson == null) {
                logger.errorLog("Invalid account or settings data")
                return
            }

            val targetLat = accountJson.getDouble("latitude")
            val targetLng = accountJson.getDouble("longitude")
            val bufferRadius = settingsJson.getDouble("bufferRadius")
            val verificationThreshold = settingsJson.getLong("verificationThreshold")
            val verificationWindow = settingsJson.getLong("verificationWindow")

            // Calculate distance
            val distance = calculateDistance(
                location.latitude, 
                location.longitude, 
                targetLat, 
                targetLng
            )
            
            // ========================================
            // FIX #1: Smart Geofence Detection for 100m Buffer
            // ========================================
            
            val accuracy = location.accuracy
            
            // Add tolerance based on accuracy
            val accuracyTolerance = when {
                accuracy <= 50 -> 10f    // Excellent accuracy
                accuracy <= 100 -> 25f   // Good accuracy (typical)
                accuracy <= 150 -> 40f   // Fair accuracy
                else -> 50f              // Poor accuracy
            }
            
            val effectiveRadius = bufferRadius + accuracyTolerance
            val inGeofence = distance <= effectiveRadius
            
            logger.debugLog("""
                🎯 Geofence Check:
                └─ Distance: ${String.format("%.1f", distance)}m
                └─ Buffer: ${bufferRadius}m
                └─ Accuracy: ±${String.format("%.1f", accuracy)}m
                └─ Tolerance: +${String.format("%.1f", accuracyTolerance)}m
                └─ Effective: ${String.format("%.1f", effectiveRadius)}m
                └─ Result: ${if (inGeofence) "✅ IN GEOFENCE" else "❌ OUTSIDE"}
            """.trimIndent())

            val wasInGeofence = stateManager.isInGeofence()
            stateManager.setInGeofence(inGeofence)

            // Check verification window
            val startTime = stateManager.getVerificationStartTime()
            val elapsedTime = System.currentTimeMillis() - startTime

            if (elapsedTime > verificationWindow) {
                logger.warningLog("⏰ Verification window exceeded")
                failVerification(accountJson)
                return
            }

            if (stateManager.isPausedByUser()) {
                logger.debugLog("⏸️ Verification paused by user")
                return
            }

            // ========================================
            // FIX #2 & #3: Fixed Duration Calculation
            // ========================================
            
            val currentDuration = stateManager.getCoveredDuration()
            val entryTime = stateManager.getEntryTime()
            var newDuration = currentDuration
            
            logger.debugLog("""
                ⏱️ Duration State BEFORE:
                └─ Was in geofence: $wasInGeofence
                └─ Now in geofence: $inGeofence
                └─ Current duration: ${currentDuration}ms (${currentDuration/1000}s)
                └─ Entry time: ${if (entryTime > 0) "${System.currentTimeMillis() - entryTime}ms ago" else "not set"}
            """.trimIndent())

            when {
                // Case 1: Just ENTERED geofence
                inGeofence && !wasInGeofence -> {
                    val now = System.currentTimeMillis()
                    stateManager.setEntryTime(now)
                    
                    logger.infoLog("""
                        ✅ ENTERED GEOFENCE
                        └─ Entry time set: $now
                        └─ Starting duration timer
                    """.trimIndent())
                }
                
                // Case 2: STILL IN geofence (continuous)
                inGeofence && wasInGeofence && entryTime > 0 -> {
                    val now = System.currentTimeMillis()
                    val timeInGeofence = (now - entryTime).toInt()
                    newDuration = currentDuration + timeInGeofence
                    
                    logger.debugLog("""
                        ⏱️ STILL IN GEOFENCE
                        └─ Time since last update: ${timeInGeofence}ms (${timeInGeofence/1000}s)
                        └─ New total: ${newDuration}ms (${newDuration/1000}s)
                    """.trimIndent())
                    
                    // ✅ CRITICAL FIX: Update entry time for continuous tracking
                    stateManager.setEntryTime(now)
                    stateManager.setCoveredDuration(newDuration)
                }
                
                // Case 3: Just LEFT geofence
                !inGeofence && wasInGeofence && entryTime > 0 -> {
                    val now = System.currentTimeMillis()
                    val timeInGeofence = (now - entryTime).toInt()
                    newDuration = currentDuration + timeInGeofence
                    
                    logger.infoLog("""
                        ❌ LEFT GEOFENCE
                        └─ Final session: ${timeInGeofence}ms (${timeInGeofence/1000}s)
                        └─ Total: ${newDuration}ms (${newDuration/1000}s)
                    """.trimIndent())
                    
                    stateManager.setEntryTime(0)
                    stateManager.setCoveredDuration(newDuration)
                }
                
                // Case 4: STILL OUTSIDE geofence
                !inGeofence && !wasInGeofence -> {
                    logger.debugLog("""
                        📍 STILL OUTSIDE GEOFENCE
                        └─ Distance: ${String.format("%.1f", distance)}m
                        └─ Need: ${String.format("%.1f", distance - effectiveRadius)}m closer
                    """.trimIndent())
                }
                
                // Edge case: In geofence but no entry time
                inGeofence && entryTime == 0L -> {
                    val now = System.currentTimeMillis()
                    stateManager.setEntryTime(now)
                    
                    logger.warningLog("⚠️ In geofence but no entry time - setting now")
                }
            }

            logger.debugLog("""
                ⏱️ Duration State AFTER:
                └─ New duration: ${newDuration}ms (${newDuration/1000}s)
                └─ Threshold: ${verificationThreshold}ms (${verificationThreshold/1000}s)
                └─ Progress: ${String.format("%.1f", (newDuration.toFloat() / verificationThreshold) * 100)}%
            """.trimIndent())

            // Send immediate update to Flutter on EVERY location update
            // This ensures real-time feedback, especially critical after app restart
            logger.infoLog("🔵 [processLocationUpdate] Sending update: inGeofence=$inGeofence, duration=${newDuration}ms, distance=${String.format("%.1f", distance)}m")
            sendLocationUpdateToFlutter(newDuration, location.latitude, location.longitude, inGeofence)

            // Check if verification threshold reached
            if (newDuration >= verificationThreshold) {
                logger.successLog("""
                    🎉 VERIFICATION THRESHOLD REACHED!
                    └─ Duration: ${newDuration}ms (${newDuration/1000}s)
                    └─ Threshold: ${verificationThreshold}ms (${verificationThreshold/1000}s)
                """.trimIndent())
                
                passVerification(accountJson)
            }

        } catch (e: Exception) {
            logger.errorLog("❌ Error processing location: ${e.message}")
            e.printStackTrace()
        }
    }

    private fun calculateDistance(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Float {
        val results = FloatArray(1)
        Location.distanceBetween(lat1, lon1, lat2, lon2, results)
        return results[0]
    }

    private fun passVerification(accountJson: JSONObject) {
        val accountId = getAccountId(accountJson)
        val coveredDuration = stateManager.getCoveredDuration()
        val verifiedDate = getCurrentISODate()

        logger.successLog("VERIFICATION PASSED for account $accountId")

        stateManager.setVerificationActive(false)

        sendVerificationResultToBackend(
            status = "VERIFIED",
            duration = coveredDuration,
            date = verifiedDate,
            accountId = accountId,
            onSuccess = {
                showVerificationNotification(
                    title = notificationConfig?.optString("passedTitle") ?: "Verification Successful",
                    message = notificationConfig?.optString("passedBody") ?: "Your address has been verified."
                )
                
                sendToFlutter("verificationCompleted", mapOf(
                    "status" to "VERIFIED",
                    "duration" to coveredDuration,
                    "verifiedDate" to verifiedDate,
                    "accountId" to accountId
                ))
                
                stateManager.clearVerificationData()

                Handler(Looper.getMainLooper()).postDelayed({
                    stopVerificationProcess()
                }, 2000)
            }
        )
    }

    private fun failVerification(accountJson: JSONObject) {
        val accountId = getAccountId(accountJson)
        val coveredDuration = stateManager.getCoveredDuration()
        val failedDate = getCurrentISODate()

        logger.errorLog("VERIFICATION FAILED for account $accountId")

        stateManager.setVerificationActive(false)

        sendVerificationResultToBackend(
            status = "FAILED",
            duration = coveredDuration,
            date = failedDate,
            accountId = accountId,
            onSuccess = {
                showVerificationNotification(
                    title = notificationConfig?.optString("failedTitle") ?: "Verification Failed",
                    message = notificationConfig?.optString("failedBody") ?: "Address verification was not completed in time."
                )
                
                sendToFlutter("verificationCompleted", mapOf(
                    "status" to "FAILED",
                    "duration" to coveredDuration,
                    "failedDate" to failedDate,
                    "accountId" to accountId
                ))
                
                stateManager.clearVerificationData()

                Handler(Looper.getMainLooper()).postDelayed({
                    stopVerificationProcess()
                }, 2000)
            }
        )
    }

    private fun showVerificationNotification(title: String, message: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                logger.warningLog("POST_NOTIFICATIONS permission not granted")
                return
            }
        }

        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: run {
            logger.errorLog("Notification service unavailable")
            return
        }

        val builder = NotificationCompat.Builder(this, alertChannelId)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDefaults(Notification.DEFAULT_ALL)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setCategory(NotificationCompat.CATEGORY_STATUS)

        val notification = builder.build()
        val alertId = title.hashCode()
        
        try {
            notificationManager.notify(alertId, notification)
        } catch (e: Exception) {
            logger.errorLog("Failed to post notification: ${e.message}")
        }
    }

    private suspend fun checkBackendStatus(accountId: Any): String? {
        return try {
            val referenceId = stateManager.getReferenceId()
            if (referenceId.isNullOrEmpty()) {
                logger.errorLog("Cannot check backend status - no referenceId")
                return null
            }
            
            logger.infoLog("🔍 Checking backend status for account: $accountId")
            
            suspendCancellableCoroutine { continuation ->
                apiClient.fetchAccountInfo(referenceId) { result ->
                    when {
                        result.isSuccess -> {
                            val account = result.getOrNull()
                            val status = account?.status ?: ""
                            logger.infoLog("✅ Backend status: $status")
                            continuation.resume(status)
                        }
                        result.isFailure -> {
                            val errorMsg = result.exceptionOrNull()?.message ?: "Unknown error"
                            logger.warningLog("⚠️ Backend status check failed: $errorMsg")
                            continuation.resume(null)
                        }
                    }
                }
            }
        } catch (e: Exception) {
            logger.errorLog("❌ Error checking backend status: ${e.message}")
            null
        }
    }

    private fun silentCleanup() {
        logger.infoLog("🧹 Silent cleanup - backend status changed")
        
        try {
            locationManager.stopLocationTracking()
            stateManager.setVerificationActive(false)
            stateManager.clearVerificationData()
            stopVerificationProcess()
            
            sendToFlutter("statusChanged", mapOf(
                "source" to "backend_conflict",
                "reason" to "Backend status changed"
            ))
            
            logger.successLog("✅ Silent cleanup completed")
        } catch (e: Exception) {
            logger.errorLog("❌ Error during silent cleanup: ${e.message}")
        }
    }

    private fun sendVerificationResultToBackend(
        status: String,
        duration: Int,
        date: String,
        accountId: Any,
        onSuccess: (() -> Unit)? = null
    ) {
        getServiceScope().launch {
            logger.infoLog("🔄 Preparing to send verification result: $status")
            
            val backendStatus = checkBackendStatus(accountId)
            
            if (backendStatus != null && backendStatus != "PENDING") {
                logger.warningLog("🛑 Backend status is '$backendStatus' - aborting")
                silentCleanup()
                return@launch
            }
            
            if (backendStatus == null) {
                logger.warningLog("⚠️ Cannot verify backend status - proceeding optimistically")
            } else {
                logger.successLog("✅ Backend status confirmed as PENDING")
            }
            
            withContext(Dispatchers.Main) {
                val accountIdStr = accountIdForJson(accountId).toString()
                val startTime = if (stateManager.getVerificationStartTime() > 0) {
                    getISODateFromMillis(stateManager.getVerificationStartTime())
                } else {
                    date
                }
                
                val resultId = resultStorage.storeForRetry(
                    accountId = accountIdStr,
                    status = status,
                    duration = duration,
                    startTime = startTime,
                    endTime = date
                )
                
                attemptBackendUpdate(resultId, accountIdStr, status, duration, startTime, date, onSuccess)
            }
        }
    }
    
    private fun attemptBackendUpdate(
        resultId: String,
        accountId: String,
        status: String,
        duration: Int,
        startTime: String,
        endTime: String,
        onSuccess: (() -> Unit)? = null
    ) {
        logger.infoLog("🌐 Attempting backend update for result: $resultId")
        logger.infoLog("   → Account ID: $accountId")
        logger.infoLog("   → Status: $status")
        
        val client = OkHttpClient.Builder()
            .connectTimeout(30, TimeUnit.SECONDS)
            .writeTimeout(30, TimeUnit.SECONDS)
            .readTimeout(30, TimeUnit.SECONDS)
            .build()
        
        val verificationDuration = try {
            val startTimeMs = parseISODateToMillis(startTime)
            val endTimeMs = parseISODateToMillis(endTime)
            (endTimeMs - startTimeMs).toInt()
        } catch (e: Exception) {
            logger.errorLog("Failed to parse timestamps: ${e.message}")
            duration
        }
        
        logger.infoLog("   → Verification Duration: ${verificationDuration}ms")
        
        val payload = JSONObject().apply {
            put("accountId", parseAccountIdForJson(accountId))
            put("status", status)
            put("verificationDuration", verificationDuration)
            put("startTime", startTime)
            put("endTime", endTime)
        }
        
        val body = RequestBody.create("application/json; charset=utf-8".toMediaType(), payload.toString())
        val requestBuilder = Request.Builder()
            .url(getBackendUrl())
            .post(body)
            .addHeader("Content-Type", "application/json")
            .addHeader("Accept", "application/json")
        
        apiKey?.let {
            requestBuilder.addHeader("API-KEY", it)
        }
        
        val request = requestBuilder.build()
        logger.infoLog("🚀 Sending HTTP POST request")
        
        client.newCall(request).enqueue(object : Callback {
            override fun onFailure(call: Call, e: IOException) {
                handleBackendFailure(resultId, "Network error: ${e.message}")
            }
            
            override fun onResponse(call: Call, response: Response) {
                response.use { resp ->
                    val responseCode = resp.code
                    val responseBody = try {
                        resp.body?.string() ?: "No response body"
                    } catch (e: Exception) {
                        "Failed to read response: ${e.message}"
                    }
                    
                    if (resp.isSuccessful) {
                        handleBackendSuccess(resultId, responseCode, responseBody)
                        onSuccess?.invoke()
                    } else {
                        handleBackendFailure(resultId, "HTTP $responseCode: $responseBody")
                    }
                }
            }
        })
    }
    
    private fun handleBackendSuccess(resultId: String, responseCode: Int, responseBody: String) {
        logger.successLog("Backend update successful for result: $resultId")
        logger.infoLog("   → HTTP $responseCode")
        
        val removed = resultStorage.markAsSuccess(resultId)
        if (removed) {
            logger.infoLog("Removed result from local storage: $resultId")
        }
    }
    
    private fun handleBackendFailure(resultId: String, errorMessage: String) {
        logger.errorLog("Backend update failed for result: $resultId")
        logger.errorLog("   → Error: $errorMessage")
        
        resultStorage.updateRetryAttempt(resultId)
        scheduleBackendRetry(resultId)
    }
    
    private fun scheduleBackendRetry(resultId: String) {
        try {
            val pendingResults = resultStorage.getPendingResults()
            val result = pendingResults.find { it.id == resultId }
            
            if (result == null) {
                logger.errorLog("Cannot schedule retry - result not found: $resultId")
                return
            }
            
            val baseDelay = 60_000L
            val delay = minOf(baseDelay * (1L shl result.retryCount.coerceAtMost(8)), 4 * 60 * 60 * 1000L)
            
            logger.infoLog("Scheduling retry #${result.retryCount + 1} in ${delay / 1000}s")
            
            val retryWork = OneTimeWorkRequestBuilder<BackendRetryWorker>()
                .setInitialDelay(delay, TimeUnit.MILLISECONDS)
                .setInputData(
                    Data.Builder()
                        .putString("resultId", resultId)
                        .build()
                )
                .setConstraints(
                    Constraints.Builder()
                        .setRequiredNetworkType(NetworkType.CONNECTED)
                        .setRequiresBatteryNotLow(false)
                        .setRequiresDeviceIdle(false)
                        .build()
                )
                .addTag("dav_backend_retry")
                .build()
            
            WorkManager.getInstance(this).enqueue(retryWork)
            logger.infoLog("Retry work scheduled")
            
        } catch (e: Exception) {
            logger.errorLog("Failed to schedule retry: ${e.message}")
        }
    }

    private fun getBackendUrl(): String {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getString("BACKEND_UPDATE_URL", "https://test.polarisdigitech.net/dav/api/v1/customer/verify")
            ?: "https://test.polarisdigitech.net/dav/api/v1/customer/verify"
    }
    
    private fun parseAccountIdForJson(accountId: String): Any {
        return try {
            accountId.toLongOrNull() ?: accountId
        } catch (e: Exception) {
            accountId
        }
    }

    private fun getAccountId(accountJson: JSONObject): Any {
        return when {
            accountJson.has("id") -> {
                val id = accountJson.get("id")
                when (id) {
                    is String -> id
                    is Number -> id
                    else -> id.toString()
                }
            }
            accountJson.has("referenceId") -> {
                accountJson.get("referenceId")
            }
            else -> {
                logger.errorLog("❌ Account JSON missing 'id' or 'referenceId'")
                "unknown"
            }
        }
    }

    private fun accountIdForJson(id: Any): Any {
        return try {
            when (id) {
                is Int -> id
                is Long -> id
                is Double -> id
                is Float -> id
                is String -> id.toLongOrNull() ?: id
                else -> id.toString()
            }
        } catch (_: Exception) {
            id.toString()
        }
    }

    private fun getISODateFromMillis(ms: Long): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            java.time.Instant.ofEpochMilli(ms).toString()
        } else {
            java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", java.util.Locale.US).apply {
                timeZone = java.util.TimeZone.getTimeZone("UTC")
            }.format(java.util.Date(ms))
        }
    }

    private fun parseISODateToMillis(isoDate: String): Long {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            java.time.Instant.parse(isoDate).toEpochMilli()
        } else {
            java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", java.util.Locale.US).apply {
                timeZone = java.util.TimeZone.getTimeZone("UTC")
            }.parse(isoDate)?.time ?: throw IllegalArgumentException("Invalid ISO date: $isoDate")
        }
    }

    private fun getCurrentISODate(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            java.time.Instant.now().toString()
        } else {
            java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", java.util.Locale.US).apply {
                timeZone = java.util.TimeZone.getTimeZone("UTC")
            }.format(java.util.Date())
        }
    }

    private fun schedulePeriodicUpdates() {
        val updateInterval = 15_000L
        
        logger.infoLog("Scheduling periodic updates every 15 seconds")
        
        getServiceScope().launch {
            while (isVerificationActive) {
                delay(updateInterval)

                if (isVerificationActive) {
                    val coveredDuration = stateManager.getCoveredDuration()
                    val inGeofence = stateManager.isInGeofence()
                    val startTime = stateManager.getVerificationStartTime()
                    val elapsedTime = System.currentTimeMillis() - startTime

                    val settingsData = stateManager.getVerificationSettings()
                    if (settingsData.isNotEmpty()) {
                        try {
                            val settingsJson = DataValidator.safeParseJSON(settingsData)
                            if (settingsJson != null) {
                                val verificationWindow = settingsJson.getLong("verificationWindow")

                                if (elapsedTime > verificationWindow) {
                                    logger.warningLog("Verification window exceeded in periodic check")
                                    val accountData = stateManager.getAccountData()
                                    if (accountData.isNotEmpty()) {
                                        val accountJson = DataValidator.safeParseJSON(accountData)
                                        if (accountJson != null) {
                                            failVerification(accountJson)
                                            return@launch
                                        }
                                    }
                                }
                            }
                        } catch (e: Exception) {
                            logger.errorLog("Error checking verification window: ${e.message}")
                        }
                    }

                    // Get target coordinates from account data for logging
                    val accountData = stateManager.getAccountData()
                    var targetLat = 0.0
                    var targetLng = 0.0

                    if (accountData.isNotEmpty()) {
                        try {
                            val accountJson = DataValidator.safeParseJSON(accountData)
                            if (accountJson != null) {
                                targetLat = accountJson.optDouble("latitude", 0.0)
                                targetLng = accountJson.optDouble("longitude", 0.0)
                            }
                        } catch (e: Exception) {
                            logger.warningLog("Could not parse target coordinates: ${e.message}")
                        }
                    }

                    val lastLocation = locationManager.getLastReceivedLocation()
                    val currentLat = lastLocation?.latitude ?: 0.0
                    val currentLng = lastLocation?.longitude ?: 0.0

                    // Calculate distance to target for logging
                    val distanceToTarget = if (lastLocation != null && targetLat != 0.0 && targetLng != 0.0) {
                        val results = FloatArray(1)
                        android.location.Location.distanceBetween(
                            currentLat, currentLng,
                            targetLat, targetLng,
                            results
                        )
                        results[0]
                    } else {
                        -1f
                    }

                    logger.debugLog("""
                        📊 Verification Progress:
                        └─ Duration: ${coveredDuration}ms (${coveredDuration/1000}s)
                        └─ Elapsed: ${elapsedTime}ms (${elapsedTime/1000}s)
                        └─ InGeofence: $inGeofence
                        └─ Current: (${String.format("%.6f", currentLat)}, ${String.format("%.6f", currentLng)})
                        └─ Target:  (${String.format("%.6f", targetLat)}, ${String.format("%.6f", targetLng)})
                        └─ Distance: ${if (distanceToTarget >= 0) String.format("%.1f", distanceToTarget) + "m" else "N/A"}
                    """.trimIndent())

                    logger.infoLog("🟡 [scheduledPeriodicUpdate] Sending update: inGeofence=$inGeofence (cached), duration=${coveredDuration}ms, distance=${if (distanceToTarget >= 0) String.format("%.1f", distanceToTarget) + "m" else "N/A"}")

                    sendLocationUpdateToFlutter(
                        coveredDuration,
                        currentLat,
                        currentLng,
                        inGeofence
                    )
                }
            }
        }
    }

    private fun scheduleServiceRestart() {
        val restartWork = OneTimeWorkRequestBuilder<ServiceRestartWorker>()
            .setInitialDelay(10, TimeUnit.SECONDS)
            .build()

        WorkManager.getInstance(this).enqueue(restartWork)
    }

    private fun sendLocationUpdateToFlutter(duration: Int, lat: Double, lng: Double, inGeofence: Boolean) {
        val startTime = stateManager.getVerificationStartTime()
        val elapsedTime = if (startTime > 0) {
            System.currentTimeMillis() - startTime
        } else 0L

        val arguments = mapOf(
            "duration" to duration,
            "latitude" to lat,
            "longitude" to lng,
            "inBuffer" to inGeofence,
            "elapsedTime" to elapsedTime.toInt()
        )

        sendToFlutter("updateDurationCovered", arguments)
    }

    private fun sendVerificationResumedToFlutter() {
        val status = getVerificationStatus()
        sendToFlutter("verificationResumed", status)
    }

    private fun sendToFlutter(method: String, arguments: Map<String, Any>) {
        logger.infoLog("📱 Sending '$method' to Flutter with data: $arguments")
        Handler(Looper.getMainLooper()).post {
            val channel = getMethodChannel()
            if (channel != null) {
                logger.debugLog("✅ MethodChannel available, invoking method...")
                channel.invokeMethod(method, arguments)
            } else {
                logger.errorLog("❌ MethodChannel is null - Flutter not connected!")
            }
        }
    }

    fun getVerificationStatus(): Map<String, Any> {
        return mapOf(
            "isActive" to isVerificationActive,
            "inGeofence" to stateManager.isInGeofence(),
            "coveredDuration" to stateManager.getCoveredDuration(),
            "timestamp" to (System.currentTimeMillis() / 1000.0)
        )
    }
}

/**
 * ServiceRestartWorker - Ensures service persistence
 */
class ServiceRestartWorker(context: Context, params: WorkerParameters) : Worker(context, params) {

    override fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences(
            LocationVerificationService.PREFS_NAME,
            Context.MODE_PRIVATE
        )
        val isActive = prefs.getBoolean(LocationVerificationService.KEY_VERIFICATION_IS_ACTIVE, false)

        if (isActive) {
            Log.d("DAV_WORKER", "Restarting verification service")

            val intent = Intent(applicationContext, LocationVerificationService::class.java).apply {
                action = LocationVerificationService.ACTION_CONTINUE_VERIFICATION
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                applicationContext.startForegroundService(intent)
            } else {
                applicationContext.startService(intent)
            }
        }

        return Result.success()
    }
}