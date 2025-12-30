package com.example.dav_flutter_sdk

import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey

/**
 * SecureStorage - Encrypted storage for sensitive data
 * 
 * Uses AndroidX Security library with AES256-GCM encryption.
 * Automatically falls back to standard SharedPreferences on older devices
 * where encrypted storage is not available.
 * 
 * @property context Application context
 */
class SecureStorage(private val context: Context) {
    
    companion object {
        private const val SECURE_PREFS_NAME = "dav_secure_storage"
        private const val FALLBACK_PREFS_NAME = "dav_verification"
        
        // Keys for sensitive data
        const val KEY_API_KEY = "DAV_API_KEY"
        const val KEY_BASE_URL = "DAV_BASE_URL"
        const val KEY_GOOGLE_MAPS_API_KEY = "GOOGLE_MAPS_API_KEY"
        
        @Volatile
        private var INSTANCE: SecureStorage? = null
        
        fun getInstance(context: Context): SecureStorage {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: SecureStorage(context.applicationContext).also { 
                    INSTANCE = it 
                }
            }
        }
    }
    
    private val logger = LocationVerificationLogger.getInstance()
    private var encryptedPrefs: SharedPreferences? = null
    private var fallbackPrefs: SharedPreferences? = null
    private var useEncryption = false
    
    init {
        initializeStorage()
    }
    
    /**
     * Initialize encrypted storage with fallback to standard storage
     */
    private fun initializeStorage() {
        try {
            // Try to create encrypted storage (requires API 23+)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val masterKey = MasterKey.Builder(context)
                    .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
                    .build()
                
                encryptedPrefs = EncryptedSharedPreferences.create(
                    context,
                    SECURE_PREFS_NAME,
                    masterKey,
                    EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
                    EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
                )
                
                useEncryption = true
                logger.successLog("Secure storage initialized with encryption")
                
                // Migrate existing keys from fallback storage if any exist
                migrateFromFallbackStorage()
            } else {
                // Device too old for encryption - use fallback
                initializeFallbackStorage()
                logger.warningLog("Device API level < 23: Using unencrypted fallback storage")
            }
        } catch (e: Exception) {
            // Encryption failed - use fallback
            logger.errorLog("Failed to initialize encrypted storage: ${e.message}")
            initializeFallbackStorage()
        }
    }
    
    /**
     * Initialize fallback (unencrypted) storage
     */
    private fun initializeFallbackStorage() {
        fallbackPrefs = context.getSharedPreferences(FALLBACK_PREFS_NAME, Context.MODE_PRIVATE)
        useEncryption = false
        logger.warningLog("Using fallback (unencrypted) storage")
    }
    
    /**
     * Migrate sensitive keys from old storage to encrypted storage
     */
    private fun migrateFromFallbackStorage() {
        try {
            val oldPrefs = context.getSharedPreferences(FALLBACK_PREFS_NAME, Context.MODE_PRIVATE)
            
            // Check if migration already done
            val migrationDone = encryptedPrefs?.getBoolean("migration_completed", false) ?: false
            if (migrationDone) {
                logger.debugLog("Migration already completed, skipping")
                return
            }
            
            var keysMigrated = 0
            
            // Migrate API key
            oldPrefs.getString(KEY_API_KEY, null)?.let { apiKey ->
                if (apiKey.isNotEmpty()) {
                    saveString(KEY_API_KEY, apiKey)
                    keysMigrated++
                    logger.infoLog("Migrated API key to secure storage")
                }
            }
            
            // Migrate Base URL
            oldPrefs.getString(KEY_BASE_URL, null)?.let { baseUrl ->
                if (baseUrl.isNotEmpty()) {
                    saveString(KEY_BASE_URL, baseUrl)
                    keysMigrated++
                }
            }
            
            // Migrate Google Maps API key
            oldPrefs.getString(KEY_GOOGLE_MAPS_API_KEY, null)?.let { mapsKey ->
                if (mapsKey.isNotEmpty()) {
                    saveString(KEY_GOOGLE_MAPS_API_KEY, mapsKey)
                    keysMigrated++
                }
            }
            
            if (keysMigrated > 0) {
                // Mark migration as complete
                encryptedPrefs?.edit()?.putBoolean("migration_completed", true)?.apply()
                
                // Remove old sensitive keys from fallback storage
                oldPrefs.edit().apply {
                    remove(KEY_API_KEY)
                    remove(KEY_BASE_URL)
                    remove(KEY_GOOGLE_MAPS_API_KEY)
                    apply()
                }
                
                logger.successLog("Migration completed: $keysMigrated keys migrated to secure storage")
            }
        } catch (e: Exception) {
            logger.errorLog("Migration failed: ${e.message}")
        }
    }
    
    // ========== Public API ==========
    
    /**
     * Save a string value securely
     */
    fun saveString(key: String, value: String): Boolean {
        return try {
            if (useEncryption) {
                encryptedPrefs?.edit()?.putString(key, value)?.apply()
                true
            } else {
                fallbackPrefs?.edit()?.putString(key, value)?.apply()
                true
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to save $key: ${e.message}")
            false
        }
    }
    
    /**
     * Get a string value from secure storage
     */
    fun getString(key: String, defaultValue: String = ""): String {
        return try {
            if (useEncryption) {
                encryptedPrefs?.getString(key, defaultValue) ?: defaultValue
            } else {
                fallbackPrefs?.getString(key, defaultValue) ?: defaultValue
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to read $key: ${e.message}")
            defaultValue
        }
    }
    
    /**
     * Save a boolean value securely
     */
    fun saveBoolean(key: String, value: Boolean): Boolean {
        return try {
            if (useEncryption) {
                encryptedPrefs?.edit()?.putBoolean(key, value)?.apply()
                true
            } else {
                fallbackPrefs?.edit()?.putBoolean(key, value)?.apply()
                true
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to save boolean $key: ${e.message}")
            false
        }
    }
    
    /**
     * Get a boolean value from secure storage
     */
    fun getBoolean(key: String, defaultValue: Boolean = false): Boolean {
        return try {
            if (useEncryption) {
                encryptedPrefs?.getBoolean(key, defaultValue) ?: defaultValue
            } else {
                fallbackPrefs?.getBoolean(key, defaultValue) ?: defaultValue
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to read boolean $key: ${e.message}")
            defaultValue
        }
    }
    
    /**
     * Remove a key from secure storage
     */
    fun remove(key: String): Boolean {
        return try {
            if (useEncryption) {
                encryptedPrefs?.edit()?.remove(key)?.apply()
                true
            } else {
                fallbackPrefs?.edit()?.remove(key)?.apply()
                true
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to remove $key: ${e.message}")
            false
        }
    }
    
    /**
     * Check if a key exists in secure storage
     */
    fun contains(key: String): Boolean {
        return try {
            if (useEncryption) {
                encryptedPrefs?.contains(key) ?: false
            } else {
                fallbackPrefs?.contains(key) ?: false
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to check $key: ${e.message}")
            false
        }
    }
    
    /**
     * Clear all secure storage (use with caution!)
     */
    fun clearAll(): Boolean {
        return try {
            if (useEncryption) {
                encryptedPrefs?.edit()?.clear()?.apply()
                true
            } else {
                fallbackPrefs?.edit()?.clear()?.apply()
                true
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to clear storage: ${e.message}")
            false
        }
    }
    
    /**
     * Get storage status for debugging
     */
    fun getStorageInfo(): Map<String, Any> {
        return mapOf(
            "encryption_enabled" to useEncryption,
            "api_level" to Build.VERSION.SDK_INT,
            "has_api_key" to contains(KEY_API_KEY),
            "has_base_url" to contains(KEY_BASE_URL),
            "has_maps_key" to contains(KEY_GOOGLE_MAPS_API_KEY)
        )
    }
}