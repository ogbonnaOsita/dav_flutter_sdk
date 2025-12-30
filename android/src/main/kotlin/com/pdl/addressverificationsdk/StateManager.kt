package com.pdl.addressverificationsdk

import android.content.Context
import android.content.SharedPreferences
import androidx.core.content.edit

/*
* Manages persistence of verification state to SharedPreferences
* Ensures verification survives app restarts and process termination
*/

internal class StateManager(context: Context) {
    private val prefs: SharedPreferences = context.getSharedPreferences(
        Constants.PREFS_NAME,
        Context.MODE_PRIVATE
    )

    // ========== Configuration Storage ==========
    var apiKey: String
    get() = prefs.getString(Constants.KEY_API_KEY, "") ?: ""
    set(value) = prefs.edit { putString(Constants.KEY_API_KEY, value)}

    var baseUrl: String
        get() = prefs.getString(Constants.KEY_BASE_URL, "") ?: ""
        set(value) = prefs.edit { putString(Constants.KEY_BASE_URL, value) }

    // ========== Verification State ==========
    var isActive: Boolean
        get() = prefs.getBoolean(Constants.KEY_IS_ACTIVE, false)
        set(value) = prefs.edit { putBoolean(Constants.KEY_IS_ACTIVE, value) }

    var targetLatitude: Double
        get() = prefs.getDouble(Constants.KEY_TARGET_LAT, 0.0)
        set(value) = prefs.edit { putDouble(Constants.KEY_TARGET_LAT, value) }

    var targetLongitude: Double
        get() = prefs.getDouble(Constants.KEY_TARGET_LNG, 0.0)
        set(value) = prefs.edit { putDouble(Constants.KEY_TARGET_LNG, value) }

    var bufferRadius: Double
        get() = prefs.getDouble(Constants.KEY_BUFFER_RADIUS, 100.0)
        set(value) = prefs.edit { putDouble(Constants.KEY_BUFFER_RADIUS, value) }

    var verificationThreshold: Long
        get() = prefs.getLong(Constants.KEY_THRESHOLD, 0L)
        set(value) = prefs.edit { putLong(Constants.KEY_THRESHOLD, value) }

    var verificationWindow: Long
        get() = prefs.getLong(Constants.KEY_WINDOW, 0L)
        set(value) = prefs.edit { putLong(Constants.KEY_WINDOW, value) }

    var accountId: String
        get() = prefs.getString(Constants.KEY_ACCOUNT_ID, "") ?: ""
        set(value) = prefs.edit { putString(Constants.KEY_ACCOUNT_ID, value) }

    var referenceId: String?
        get() = prefs.getString(Constants.KEY_REFERENCE_ID, null)
        set(value) = prefs.edit { putString(Constants.KEY_REFERENCE_ID, value) }

    var startTime: Long
        get() = prefs.getLong(Constants.KEY_START_TIME, 0L)
        set(value) = prefs.edit { putLong(Constants.KEY_START_TIME, value) }

    var accumulatedTime: Long
        get() = prefs.getLong(Constants.KEY_ACCUMULATED_TIME, 0L)
        set(value) = prefs.edit { putLong(Constants.KEY_ACCUMULATED_TIME, value) }

    var lastInsideTime: Long
        get() = prefs.getLong(Constants.KEY_LAST_INSIDE_TIME, 0L)
        set(value) = prefs.edit { putLong(Constants.KEY_LAST_INSIDE_TIME, value) }

    var isInsideGeofence: Boolean
        get() = prefs.getBoolean(Constants.KEY_IS_INSIDE, false)
        set(value) = prefs.edit { putBoolean(Constants.KEY_IS_INSIDE, value) }

    var locationInterval: Long
        get() = prefs.getLong(Constants.KEY_LOCATION_INTERVAL, 15_000L)
        set(value) = prefs.edit { putLong(Constants.KEY_LOCATION_INTERVAL, value) }

    var notificationTitle: String
        get() = prefs.getString(Constants.KEY_NOTIFICATION_TITLE, "Verification Active") ?: "Verification Active"
        set(value) = prefs.edit { putString(Constants.KEY_NOTIFICATION_TITLE, value) }

    var notificationMessage: String
        get() = prefs.getString(Constants.KEY_NOTIFICATION_MESSAGE, "Location verification in progress") ?: "Location verification in progress"
        set(value) = prefs.edit { putString(Constants.KEY_NOTIFICATION_MESSAGE, value) }

    // ========== Bulk Operations ==========
    /**
     * Save entire verification config to preferences.
     */
    fun saveConfig(config: VerificationConfig) {
        prefs.edit {
            putDouble(Constants.KEY_TARGET_LAT, config.targetLatitude)
            putDouble(Constants.KEY_TARGET_LNG, config.targetLongitude)
            putDouble(Constants.KEY_BUFFER_RADIUS, config.bufferRadius)
            putLong(Constants.KEY_THRESHOLD, config.verificationThreshold)
            putLong(Constants.KEY_WINDOW, config.verificationWindow)
            putString(Constants.KEY_ACCOUNT_ID, config.accountId)
            putString(Constants.KEY_REFERENCE_ID, config.referenceId)
            putLong(Constants.KEY_LOCATION_INTERVAL, config.locationInterval)
            putString(Constants.KEY_NOTIFICATION_TITLE, config.notificationTitle)
            putString(Constants.KEY_NOTIFICATION_MESSAGE, config.notificationMessage)
        }
    }

    /**
     * Start a new verification session.
     */
    fun startSession() {
        val now = System.currentTimeMillis()
        prefs.edit {
            putBoolean(Constants.KEY_IS_ACTIVE, true)
            putLong(Constants.KEY_START_TIME, now)
            putLong(Constants.KEY_ACCUMULATED_TIME, 0L)
            putLong(Constants.KEY_LAST_INSIDE_TIME, 0L)
            putBoolean(Constants.KEY_IS_INSIDE, false)
        }
    }

    /**
     * Clear all verification state.
     */
    fun clearSession() {
        prefs.edit {
            putBoolean(Constants.KEY_IS_ACTIVE, false)
            remove(Constants.KEY_TARGET_LAT)
            remove(Constants.KEY_TARGET_LNG)
            remove(Constants.KEY_BUFFER_RADIUS)
            remove(Constants.KEY_THRESHOLD)
            remove(Constants.KEY_WINDOW)
            remove(Constants.KEY_ACCOUNT_ID)
            remove(Constants.KEY_REFERENCE_ID)
            remove(Constants.KEY_START_TIME)
            remove(Constants.KEY_ACCUMULATED_TIME)
            remove(Constants.KEY_LAST_INSIDE_TIME)
            remove(Constants.KEY_IS_INSIDE)
            remove(Constants.KEY_LOCATION_INTERVAL)
            remove(Constants.KEY_NOTIFICATION_TITLE)
            remove(Constants.KEY_NOTIFICATION_MESSAGE)
        }
    }

    /**
     * Build current verification state for reporting.
     */
    fun buildState(currentLat: Double?, currentLng: Double?, distanceToTarget: Float?): VerificationState {
        if (!isActive) return VerificationState.INACTIVE

        val elapsed = System.currentTimeMillis() - startTime
        val threshold = verificationThreshold
//        val window = verificationWindow
        val accumulated = accumulatedTime

        val remaining = maxOf(0L, threshold - accumulated)
        val progress = if (threshold > 0) ((accumulated * 100) / threshold).toInt().coerceIn(0, 100) else 0

        return VerificationState(
            isActive = true,
            isInsideGeofence = isInsideGeofence,
            accumulatedTime = accumulated,
            elapsedTime = elapsed,
            remainingTime = remaining,
            currentLatitude = currentLat,
            currentLongitude = currentLng,
            distanceToTarget = distanceToTarget,
            progressPercent = progress
        )
    }

    // ========== Helper Extensions ==========

    private fun SharedPreferences.getDouble(key: String, default: Double): Double {
        return Double.fromBits(getLong(key, default.toRawBits()))
    }

    private fun SharedPreferences.Editor.putDouble(key: String, value: Double): SharedPreferences.Editor {
        return putLong(key, value.toRawBits())
    }
}