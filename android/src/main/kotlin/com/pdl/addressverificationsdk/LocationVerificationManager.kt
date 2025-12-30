package com.pdl.addressverificationsdk

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import androidx.core.content.ContextCompat

class LocationVerificationManager private constructor(private val context: Context) {

    companion object {
        @Volatile
        private var instance: LocationVerificationManager? = null

        fun getInstance(context: Context): LocationVerificationManager {
            return instance ?: synchronized(this) {
                instance ?: LocationVerificationManager(context.applicationContext).also { instance = it }
            }
        }
    }

    private val stateManager = StateManager(context)
    private var listener: VerificationListener? = null

    //========== Configuration ===============

    // Configure API credentials for backend sync
    fun configure(apiKey: String, baseUrl: String) {
        stateManager.apiKey = apiKey
        stateManager.baseUrl = baseUrl
    }

    // Check if API is configured
    fun isConfigured(): Boolean {
        return stateManager.apiKey.isNotEmpty() && stateManager.baseUrl.isNotEmpty()
    }

    //============ Verification control =================
    /**
     * Start a new verification session.
     *
     * @param config Verification configuration
     * @param listener Callback for progress and completion events
     * @return true if started successfully, false if already running or error
     */

    fun startVerification(config: VerificationConfig, listener: VerificationListener): Boolean {
        // Check if already running
        if(stateManager.isActive) {
            listener.onError(VerificationError.ConfigurationError("Verification is already active"))
            return false
        }

        // Validate config
        if(!validateConfig(config, listener)) {
            return false
        }

        // Check permissions
        if(!hasRequiredPermissions()) {
            listener.onError(VerificationError.PermissionDenied(
                "Required permissions: When in use or Always location permission"
            ))
            return false
        }

        // save config and listener
        this.listener = listener
        stateManager.saveConfig(config)
        stateManager.startSession()

        // set listener on service
        VerificationService.setListener(listener)

        //Start service
        return try {
            val intent = Intent(context, VerificationService::class.java).apply {
                action = Constants.ACTION_START
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
            true
        } catch (e: Exception) {
            stateManager.clearSession()
            listener.onError(VerificationError.ServiceStartFailed(e.message ?: "Unknown error"))
            false
        }
    }

    // Stop the current verification session
    fun stopVerification() {
        if(!stateManager.isActive) return

        try {
            val intent = Intent(context, VerificationService::class.java).apply {
                action = Constants.ACTION_STOP
            }
            context.startService(intent)
        } catch (e: Exception) {
            // service might not be running
            Log.e("LocationVerificationManager","Service might not be running: ${e.message}")
        }
    }

    fun resumeIfActive(listener: VerificationListener): Boolean {
        if (!stateManager.isActive) return false

        this.listener = listener
        VerificationService.setListener(listener)

        return try {
            val intent = Intent(context, VerificationService::class.java).apply {
                action = Constants.ACTION_RESUME
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
            true
        } catch (e: Exception) {
            false
        }
    }

    // Check if verification is active
    fun isActive(): Boolean = stateManager.isActive

    // Get current verification state
    fun getStatus(): VerificationState {
        return stateManager.buildState(null, null, null)
    }

    // get detailed status as a map
    fun getStatusMap(): Map<String, Any?> {
        val state = getStatus()
        return mapOf(
            "isActive" to state.isActive,
            "isInsideGeofence" to state.isInsideGeofence,
            "accumulatedTime" to state.accumulatedTime,
            "elapsedTime" to state.elapsedTime,
            "remainingTime" to state.remainingTime,
            "progressPercent" to state.progressPercent,
            "currentLatitude" to state.currentLatitude,
            "currentLongitude" to state.currentLongitude,
            "distanceToTarget" to state.distanceToTarget
        )
    }

    fun hasRequiredPermissions(): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        val coarse = ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        return fine || coarse
    }

    fun hasBackgroundPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(
                context, Manifest.permission.ACCESS_BACKGROUND_LOCATION
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true // Not required before Android 10
        }
    }

    fun getRequiredPermissions(): List<String> {
        val permissions = mutableListOf<String>()

        if (!hasRequiredPermissions()) {
            permissions.add(Manifest.permission.ACCESS_FINE_LOCATION)
            permissions.add(Manifest.permission.ACCESS_COARSE_LOCATION)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !hasBackgroundPermission()) {
            permissions.add(Manifest.permission.ACCESS_BACKGROUND_LOCATION)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(
                    context, Manifest.permission.POST_NOTIFICATIONS
                ) != PackageManager.PERMISSION_GRANTED
            ) {
                permissions.add(Manifest.permission.POST_NOTIFICATIONS)
            }
        }

        return permissions
    }

    private fun validateConfig(config: VerificationConfig, listener: VerificationListener): Boolean {
        if (config.targetLatitude < -90 || config.targetLatitude > 90) {
            listener.onError(VerificationError.ConfigurationError("Invalid latitude"))
            return false
        }

        if (config.targetLongitude < -180 || config.targetLongitude > 180) {
            listener.onError(VerificationError.ConfigurationError("Invalid longitude"))
            return false
        }

        if (config.bufferRadius <= 0) {
            listener.onError(VerificationError.ConfigurationError("Buffer radius must be positive"))
            return false
        }

        if (config.verificationThreshold <= 0) {
            listener.onError(VerificationError.ConfigurationError("Verification threshold must be positive"))
            return false
        }

        if (config.verificationWindow <= config.verificationThreshold) {
            listener.onError(VerificationError.ConfigurationError(
                "Verification window must be greater than threshold"
            ))
            return false
        }

        if (config.accountId.isEmpty()) {
            listener.onError(VerificationError.ConfigurationError("Account ID is required"))
            return false
        }

        return true
    }
}