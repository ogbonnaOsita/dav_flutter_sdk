package com.example.dav_flutter_sdk

import android.content.Context
import android.content.SharedPreferences

/**
 * VerificationStateManager - Native Android state management
 * Mirrors iOS UserDefaults functionality for state persistence
 */
class VerificationStateManager(private val context: Context) {
    
    companion object {
        private const val PREFS_NAME = "dav_verification"
        private const val KEY_VERIFICATION_IS_ACTIVE = "VERIFICATION_IS_ACTIVE"
        private const val KEY_ACCOUNT_KEY = "ACCOUNT_KEY"
        private const val KEY_REFERENCE_ID = "REFERENCE_ID"
        private const val KEY_ACCOUNT_ID = "ACCOUNT_ID"
        private const val KEY_VERIFICATION_SETTINGS = "VERIFICATION_SETTINGS_KEY"
        private const val KEY_COVERED_DURATION = "COVERED_DURATION"
        private const val KEY_IS_IN_GEOFENCE = "IS_IN_GEOFENCE"
        private const val KEY_VERIFICATION_START_TIME = "VERIFICATION_START_TIME"
        private const val KEY_ENTRY_TIME = "ENTRY_TIME"
        // Dismissal policy keys
        private const val KEY_DISMISSAL_COUNT = "DISMISSAL_COUNT"
        private const val KEY_DISMISSAL_WINDOW_START = "DISMISSAL_WINDOW_START"
        // Optional: warning mode flag (notification copy)
        private const val KEY_WARNING_MODE = "WARNING_MODE"
        private const val KEY_PAUSED_BY_USER = "PAUSED_BY_USER"
        private const val KEY_APP_IN_FOREGROUND = "APP_IN_FOREGROUND"
    }
    
    private val prefs: SharedPreferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    
    // Verification state management
    fun setVerificationActive(active: Boolean) {
        prefs.edit().putBoolean(KEY_VERIFICATION_IS_ACTIVE, active).apply()
    }
    
    fun isVerificationActive(): Boolean {
        return prefs.getBoolean(KEY_VERIFICATION_IS_ACTIVE, false)
    }
    
    // Account data management
    fun setAccountData(data: String) {
        prefs.edit().putString(KEY_ACCOUNT_KEY, data).apply()
    }
    
    fun getAccountData(): String {
        return prefs.getString(KEY_ACCOUNT_KEY, "") ?: ""
    }
    
    // Verification settings management
    fun setVerificationSettings(settings: String) {
        prefs.edit().putString(KEY_VERIFICATION_SETTINGS, settings).apply()
    }
    
    fun getVerificationSettings(): String {
        return prefs.getString(KEY_VERIFICATION_SETTINGS, "") ?: ""
    }
    
    // Duration tracking
    fun setCoveredDuration(duration: Int) {
        prefs.edit().putInt(KEY_COVERED_DURATION, duration).apply()
    }
    
    fun getCoveredDuration(): Int {
        return prefs.getInt(KEY_COVERED_DURATION, 0)
    }
    
    // Geofence status
    fun setInGeofence(inGeofence: Boolean) {
        prefs.edit().putBoolean(KEY_IS_IN_GEOFENCE, inGeofence).apply()
    }
    
    fun isInGeofence(): Boolean {
        return prefs.getBoolean(KEY_IS_IN_GEOFENCE, false)
    }
    
    // Timing management
    fun setVerificationStartTime(time: Long) {
        prefs.edit().putLong(KEY_VERIFICATION_START_TIME, time).apply()
    }
    
    fun getVerificationStartTime(): Long {
        return prefs.getLong(KEY_VERIFICATION_START_TIME, 0)
    }
    
    fun setEntryTime(time: Long) {
        prefs.edit().putLong(KEY_ENTRY_TIME, time).apply()
    }
    
    fun getEntryTime(): Long {
        return prefs.getLong(KEY_ENTRY_TIME, 0)
    }

    // Dismissal policy state
    fun getDismissalCount(): Int = prefs.getInt(KEY_DISMISSAL_COUNT, 0)

    fun setDismissalCount(count: Int) {
        prefs.edit().putInt(KEY_DISMISSAL_COUNT, count).apply()
    }

    fun getDismissalWindowStart(): Long = prefs.getLong(KEY_DISMISSAL_WINDOW_START, 0L)

    fun setDismissalWindowStart(startMillis: Long) {
        prefs.edit().putLong(KEY_DISMISSAL_WINDOW_START, startMillis).apply()
    }

    fun resetDismissals() {
        prefs.edit().apply {
            remove(KEY_DISMISSAL_COUNT)
            remove(KEY_DISMISSAL_WINDOW_START)
            apply()
        }
    }

    // Warning mode flag (used to render warning copy on notification)
    fun setWarningMode(enabled: Boolean) {
        prefs.edit().putBoolean(KEY_WARNING_MODE, enabled).apply()
    }

    fun isWarningMode(): Boolean = prefs.getBoolean(KEY_WARNING_MODE, false)

    // Pause state (Phase 2B)
    fun setPausedByUser(paused: Boolean) {
        prefs.edit().putBoolean(KEY_PAUSED_BY_USER, paused).apply()
    }

    fun isPausedByUser(): Boolean = prefs.getBoolean(KEY_PAUSED_BY_USER, false)

    // App foreground state (Activity lifecycle)
    fun setAppInForeground(inForeground: Boolean) {
        prefs.edit().putBoolean(KEY_APP_IN_FOREGROUND, inForeground).apply()
    }

    fun isAppInForeground(): Boolean = prefs.getBoolean(KEY_APP_IN_FOREGROUND, false)
    
    // Account identification for multi-device conflict detection
    fun setReferenceId(referenceId: String?) {
        if (referenceId != null) {
            prefs.edit().putString(KEY_REFERENCE_ID, referenceId).apply()
        } else {
            prefs.edit().remove(KEY_REFERENCE_ID).apply()
        }
    }
    
    fun getReferenceId(): String? {
        return prefs.getString(KEY_REFERENCE_ID, null)
    }
    
    fun setAccountId(accountId: String?) {
        if (accountId != null) {
            prefs.edit().putString(KEY_ACCOUNT_ID, accountId).apply()
        } else {
            prefs.edit().remove(KEY_ACCOUNT_ID).apply()
        }
    }
    
    fun getAccountId(): String? {
        return prefs.getString(KEY_ACCOUNT_ID, null)
    }
    
    // Utility methods
    fun clearVerificationData() {
        prefs.edit().apply {
            remove(KEY_VERIFICATION_IS_ACTIVE)
            remove(KEY_ACCOUNT_KEY)
            remove(KEY_REFERENCE_ID)
            remove(KEY_ACCOUNT_ID)
            remove(KEY_VERIFICATION_SETTINGS)
            remove(KEY_COVERED_DURATION)
            remove(KEY_IS_IN_GEOFENCE)
            remove(KEY_VERIFICATION_START_TIME)
            remove(KEY_ENTRY_TIME)
            remove(KEY_DISMISSAL_COUNT)
            remove(KEY_DISMISSAL_WINDOW_START)
            remove(KEY_WARNING_MODE)
            remove(KEY_PAUSED_BY_USER)
            // keep APP_IN_FOREGROUND as it's lifecycle-driven
            apply()
        }
    }
    
    fun getAllData(): Map<String, Any> {
        return mapOf(
            "isActive" to isVerificationActive(),
            "accountData" to getAccountData(),
            "settings" to getVerificationSettings(),
            "coveredDuration" to getCoveredDuration(),
            "inGeofence" to isInGeofence(),
            "startTime" to getVerificationStartTime(),
            "entryTime" to getEntryTime()
        )
    }
}
