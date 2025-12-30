package com.pdl.addressverificationsdk

import android.os.Parcelable
import kotlinx.parcelize.Parcelize

/*
* Configuration for starting a location verification session
*/

data class VerificationConfig(
    val targetLatitude: Double,
    val targetLongitude: Double,
    val bufferRadius: Double = 100.0,
    val verificationThreshold: Long,
    val verificationWindow: Long,
    val accountId: String,
    val referenceId: String? = null,
    val locationInterval: Long = 15_000L,
    val notificationTitle: String = "Verification Active",
    val notificationMessage: String = "Address verification in progress",
    val notificationIcon: Int = android.R.drawable.ic_menu_mylocation
)

/* Current state of an active verification session*/

data class VerificationState(
    val isActive: Boolean,
    val isInsideGeofence: Boolean,
    val accumulatedTime: Long,
    val elapsedTime: Long,
    val remainingTime: Long,
    val currentLatitude: Double?,
    val currentLongitude: Double?,
    val distanceToTarget: Float?,
    val progressPercent: Int
) {
    companion object {
        val INACTIVE = VerificationState(
            isActive = false,
            isInsideGeofence = false,
            accumulatedTime = 0L,
            elapsedTime = 0L,
            remainingTime = 0L,
            currentLongitude = null,
            currentLatitude = null,
            distanceToTarget = null,
            progressPercent = 0
        )
    }
}

/* Result of a completed verification session */
data class VerificationResult(
    val status: Status,
    val accountId: String,
    val accumulatedDuration: Long,
    val startTime: Long,
    val endTime: Long,
    val syncedToBackend: Boolean = false
) {
    enum class Status {
        SUCCESS,
        FAILED,
        CANCELLED
    }
}

/* Errors that can occur during verification */
sealed class VerificationError(val message: String) {
    class PermissionDenied(message: String = "Location permission not granted") : VerificationError(message)
    class LocationUnavailable(message: String = "Unable to get location") : VerificationError(message)
    class ServiceStartFailed(message: String = "Failed to start verification service") : VerificationError(message)
    class ConfigurationError(message: String) : VerificationError(message)
    class NetworkError(message: String = "Network request failed") : VerificationError(message)
    class Unknown(message: String) : VerificationError(message)
}


/* Listening interface for verification events */
interface VerificationListener {
    fun onProgress(state: VerificationState)
    fun onComplete(result: VerificationResult)
    fun onError(error: VerificationError)
}

/* Internal constants used throughout the module */
internal object Constants {
    const val PREFS_NAME = "location_verification_prefs"
    const val NOTIFICATION_CHANNEL_ID = "location_verification_channel"
    const val NOTIFICATION_ID = 9001

    // Preference keys
    const val KEY_IS_ACTIVE = "is_active"
    const val KEY_TARGET_LAT = "target_lat"
    const val KEY_TARGET_LNG = "target_lng"
    const val KEY_BUFFER_RADIUS = "buffer_radius"
    const val KEY_THRESHOLD = "threshold"
    const val KEY_WINDOW = "window"
    const val KEY_ACCOUNT_ID = "account_id"
    const val KEY_REFERENCE_ID = "reference_id"
    const val KEY_START_TIME = "start_time"
    const val KEY_ACCUMULATED_TIME = "accumulated_time"
    const val KEY_LAST_INSIDE_TIME = "last_inside_time"
    const val KEY_IS_INSIDE = "is_inside"
    const val KEY_LOCATION_INTERVAL = "location_interval"
    const val KEY_NOTIFICATION_TITLE = "notification_title"
    const val KEY_NOTIFICATION_MESSAGE = "notification_message"
    const val KEY_API_KEY = "api_key"
    const val KEY_BASE_URL = "base_url"

    // Service actions
    const val ACTION_START = "com.pdl.addressverificationsdk.ACTION_START"
    const val ACTION_STOP = "com.pdl.addressverificationsdk.ACTION_STOP"
    const val ACTION_RESUME = "com.pdl.addressverificationsdk.ACTION_RESUME"

    // WorkManager
    const val WORK_SYNC_TAG = "verification_sync_work"
    const val WORK_KEY_ACCOUNT_ID = "account_id"
    const val WORK_KEY_STATUS = "status"
    const val WORK_KEY_DURATION = "duration"
    const val WORK_KEY_START_TIME = "start_time"
    const val WORK_KEY_END_TIME = "end_time"
}