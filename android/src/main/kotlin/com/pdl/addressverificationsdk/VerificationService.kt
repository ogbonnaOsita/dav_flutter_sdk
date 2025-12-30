package com.pdl.addressverificationsdk

import android.Manifest
import android.app.*
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.os.Build
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.work.*
import com.google.android.gms.location.*
import java.util.concurrent.TimeUnit

/**
 * Foreground Service that handles continuous location tracking for verification.
 *
 * Core responsibilities:
 * - Request and receive location updates via FusedLocationProviderClient
 * - Calculate distance to target geofence
 * - Accumulate time spent inside geofence
 * - Detect verification success/failure conditions
 * - Trigger backend sync on completion
 */
class VerificationService : Service() {

    companion object {
        private const val TAG = "VerificationService"

        @Volatile
        private var listener: VerificationListener? = null

        fun setListener(l: VerificationListener?) {
            listener = l
        }
    }

    private lateinit var stateManager: StateManager
    private lateinit var fusedLocationClient: FusedLocationProviderClient
    private var locationCallback: LocationCallback? = null
    private var isRunning = false

    // ========== Service Lifecycle ==========

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "Service created")

        stateManager = StateManager(this)
        fusedLocationClient = LocationServices.getFusedLocationProviderClient(this)

        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "onStartCommand: action=${intent?.action}")

        when (intent?.action) {
            Constants.ACTION_START -> {
                if (!isRunning) {
                    startVerification()
                }
            }
            Constants.ACTION_STOP -> {
                stopVerification(cancelled = true)
            }
            Constants.ACTION_RESUME -> {
                if (stateManager.isActive && !isRunning) {
                    resumeVerification()
                }
            }
            else -> {
                // System restart - check if we should resume
                if (stateManager.isActive && !isRunning) {
                    resumeVerification()
                }
            }
        }

        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        Log.d(TAG, "Service destroying")
        stopLocationUpdates()
        super.onDestroy()
    }

    // ========== Notification Management ==========

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                Constants.NOTIFICATION_CHANNEL_ID,
                "Location Verification",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows when location verification is active"
                setShowBadge(false)
            }

            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }

    private fun createNotification(): Notification {
        val title = stateManager.notificationTitle
        val message = stateManager.notificationMessage

        // Intent to open app when notification is tapped
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = launchIntent?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }

        // Stop action
        val stopIntent = Intent(this, VerificationService::class.java).apply {
            action = Constants.ACTION_STOP
        }
        val stopPendingIntent = PendingIntent.getService(
            this, 1, stopIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        return NotificationCompat.Builder(this, Constants.NOTIFICATION_CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(pendingIntent)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Stop", stopPendingIntent)
            .build()
    }

    private fun updateNotificationProgress(accumulated: Long, threshold: Long) {
        val progress = if (threshold > 0) ((accumulated * 100) / threshold).toInt().coerceIn(0, 100) else 0
        val message = "Progress: $progress% (${formatDuration(accumulated)} / ${formatDuration(threshold)})"

        val notification = NotificationCompat.Builder(this, Constants.NOTIFICATION_CHANNEL_ID)
            .setContentTitle(stateManager.notificationTitle)
            .setContentText(message)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setProgress(100, progress, false)
            .build()

        val manager = getSystemService(NotificationManager::class.java)
        manager?.notify(Constants.NOTIFICATION_ID, notification)
    }

    private fun formatDuration(millis: Long): String {
        val hours = millis / (1000 * 60 * 60)
        val minutes = (millis % (1000 * 60 * 60)) / (1000 * 60)
        return if (hours > 0) "${hours}h ${minutes}m" else "${minutes}m"
    }

    // ========== Verification Logic ==========

    private fun startVerification() {
        Log.d(TAG, "Starting verification")

        if (!hasLocationPermission()) {
            Log.e(TAG, "Location permission not granted")
            listener?.onError(VerificationError.PermissionDenied())
            stopSelf()
            return
        }

        // Start foreground service
        if (!startForegroundSafely()) {
            listener?.onError(VerificationError.ServiceStartFailed())
            stopSelf()
            return
        }

        isRunning = true
        startLocationUpdates()
    }

    private fun resumeVerification() {
        Log.d(TAG, "Resuming verification")

        // Check if verification window has expired
        val elapsed = System.currentTimeMillis() - stateManager.startTime
        if (elapsed >= stateManager.verificationWindow) {
            Log.d(TAG, "Verification window expired during pause")
            handleVerificationFailed()
            return
        }

        if (!hasLocationPermission()) {
            Log.e(TAG, "Location permission not granted on resume")
            listener?.onError(VerificationError.PermissionDenied())
            stopSelf()
            return
        }

        if (!startForegroundSafely()) {
            listener?.onError(VerificationError.ServiceStartFailed())
            stopSelf()
            return
        }

        isRunning = true
        startLocationUpdates()

        // Notify listener of resumed state
        notifyProgress(null)
    }

    private fun stopVerification(cancelled: Boolean) {
        Log.d(TAG, "Stopping verification, cancelled=$cancelled")

        stopLocationUpdates()
        isRunning = false

        if (cancelled) {
            val result = VerificationResult(
                status = VerificationResult.Status.CANCELLED,
                accountId = stateManager.accountId,
                accumulatedDuration = stateManager.accumulatedTime,
                startTime = stateManager.startTime,
                endTime = System.currentTimeMillis()
            )
            stateManager.clearSession()
            listener?.onComplete(result)
        }

        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun startForegroundSafely(): Boolean {
        return try {
            val notification = createNotification()

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    Constants.NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                )
            } else {
                startForeground(Constants.NOTIFICATION_ID, notification)
            }
            true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start foreground: ${e.message}")
            false
        }
    }

    // ========== Location Tracking ==========

    private fun startLocationUpdates() {
        val interval = stateManager.locationInterval

        val locationRequest = LocationRequest.Builder(Priority.PRIORITY_BALANCED_POWER_ACCURACY, interval)
            .setMinUpdateIntervalMillis(interval / 2)
            .setMaxUpdateDelayMillis(interval * 2)
            .setMinUpdateDistanceMeters(0f) // Get updates even when stationary
            .build()

        locationCallback = object : LocationCallback() {
            override fun onLocationResult(result: LocationResult) {
                result.lastLocation?.let { location ->
                    processLocation(location)
                }
            }

            override fun onLocationAvailability(availability: LocationAvailability) {
                if (!availability.isLocationAvailable) {
                    Log.w(TAG, "Location not available")
                }
            }
        }

        try {
            fusedLocationClient.requestLocationUpdates(
                locationRequest,
                locationCallback!!,
                Looper.getMainLooper()
            )
            Log.d(TAG, "Location updates started with interval=${interval}ms")
        } catch (e: SecurityException) {
            Log.e(TAG, "Security exception requesting location: ${e.message}")
            listener?.onError(VerificationError.PermissionDenied())
            stopVerification(cancelled = false)
        }
    }

    private fun stopLocationUpdates() {
        locationCallback?.let { callback ->
            try {
                fusedLocationClient.removeLocationUpdates(callback)
                Log.d(TAG, "Location updates stopped")
            } catch (e: Exception) {
                Log.e(TAG, "Error stopping location updates: ${e.message}")
            }
        }
        locationCallback = null
    }

    private fun processLocation(location: Location) {
        val now = System.currentTimeMillis()

        // Calculate distance to target
        val results = FloatArray(1)
        Location.distanceBetween(
            location.latitude, location.longitude,
            stateManager.targetLatitude, stateManager.targetLongitude,
            results
        )
        val distance = results[0]
        val isInside = distance <= stateManager.bufferRadius

        Log.d(TAG, "Location update: lat=${location.latitude}, lng=${location.longitude}, " +
                "distance=${distance}m, inside=$isInside, accuracy=${location.accuracy}m")

        // Update accumulated time
        updateAccumulatedTime(now, isInside)

        // Check completion conditions
        checkVerificationStatus(location, distance)
    }

    private fun updateAccumulatedTime(now: Long, isInside: Boolean) {
        val wasInside = stateManager.isInsideGeofence

        if (isInside) {
            if (wasInside && stateManager.lastInsideTime > 0) {
                // Continue accumulating
                val delta = now - stateManager.lastInsideTime
                val newAccumulated = stateManager.accumulatedTime + delta
                stateManager.accumulatedTime = newAccumulated
                Log.d(TAG, "Accumulated time: ${newAccumulated}ms (+${delta}ms)")
            }
            // Mark entry time for next update
            stateManager.lastInsideTime = now
            stateManager.isInsideGeofence = true
        } else {
            // User left geofence - pause accumulation
            if (wasInside) {
                Log.d(TAG, "Left geofence, pausing accumulation")
            }
            stateManager.isInsideGeofence = false
            stateManager.lastInsideTime = 0L
        }
    }

    private fun checkVerificationStatus(location: Location, distance: Float) {
        val now = System.currentTimeMillis()
        val elapsed = now - stateManager.startTime
        val accumulated = stateManager.accumulatedTime
        val threshold = stateManager.verificationThreshold
        val window = stateManager.verificationWindow

        // Update notification
        updateNotificationProgress(accumulated, threshold)

        // Notify listener
        notifyProgress(location, distance)

        // Check success condition
        if (accumulated >= threshold) {
            Log.d(TAG, "Verification SUCCESS: accumulated=$accumulated >= threshold=$threshold")
            handleVerificationSuccess()
            return
        }

        // Check failure condition (window expired)
        if (elapsed >= window) {
            Log.d(TAG, "Verification FAILED: elapsed=$elapsed >= window=$window")
            handleVerificationFailed()
            return
        }
    }

    private fun notifyProgress(location: Location?, distance: Float? = null) {
        val state = stateManager.buildState(
            currentLat = location?.latitude,
            currentLng = location?.longitude,
            distanceToTarget = distance
        )
        listener?.onProgress(state)
    }

    // ========== Completion Handlers ==========

    private fun handleVerificationSuccess() {
        val result = VerificationResult(
            status = VerificationResult.Status.SUCCESS,
            accountId = stateManager.accountId,
            accumulatedDuration = stateManager.accumulatedTime,
            startTime = stateManager.startTime,
            endTime = System.currentTimeMillis()
        )

        stopLocationUpdates()
        isRunning = false

        // Schedule backend sync
        scheduleBackendSync(result)

        // Clear state and notify
        stateManager.clearSession()
        listener?.onComplete(result)

        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun handleVerificationFailed() {
        val result = VerificationResult(
            status = VerificationResult.Status.FAILED,
            accountId = stateManager.accountId,
            accumulatedDuration = stateManager.accumulatedTime,
            startTime = stateManager.startTime,
            endTime = System.currentTimeMillis()
        )

        stopLocationUpdates()
        isRunning = false

        // Schedule backend sync
        scheduleBackendSync(result)

        // Clear state and notify
        stateManager.clearSession()
        listener?.onComplete(result)

        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    // ========== Backend Sync ==========

    private fun scheduleBackendSync(result: VerificationResult) {
        val inputData = Data.Builder()
            .putString(Constants.WORK_KEY_ACCOUNT_ID, result.accountId)
            .putString(Constants.WORK_KEY_STATUS, result.status.name)
            .putLong(Constants.WORK_KEY_DURATION, result.accumulatedDuration)
            .putLong(Constants.WORK_KEY_START_TIME, result.startTime)
            .putLong(Constants.WORK_KEY_END_TIME, result.endTime)
            .build()

        val syncRequest = OneTimeWorkRequestBuilder<BackendSyncWorker>()
            .setInputData(inputData)
            .setBackoffCriteria(
                BackoffPolicy.EXPONENTIAL,
                WorkRequest.MIN_BACKOFF_MILLIS,
                TimeUnit.MILLISECONDS
            )
            .setConstraints(
                Constraints.Builder()
                    .setRequiredNetworkType(NetworkType.CONNECTED)
                    .build()
            )
            .addTag(Constants.WORK_SYNC_TAG)
            .build()

        WorkManager.getInstance(this)
            .enqueueUniqueWork(
                "${Constants.WORK_SYNC_TAG}_${result.accountId}",
                ExistingWorkPolicy.REPLACE,
                syncRequest
            )

        Log.d(TAG, "Backend sync scheduled for account=${result.accountId}")
    }

    // ========== Helpers ==========

    private fun hasLocationPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION)
        val coarse = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION)
        return fine == PackageManager.PERMISSION_GRANTED || coarse == PackageManager.PERMISSION_GRANTED
    }
}
