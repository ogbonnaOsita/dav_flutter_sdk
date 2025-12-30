package com.example.dav_flutter_sdk

import org.json.JSONException
import org.json.JSONObject

/**
 * DataValidator - Validates and sanitizes data before storage/after retrieval
 * Prevents crashes from corrupt or invalid data
 */
object DataValidator {
    
    private const val SCHEMA_VERSION = 1
    private const val KEY_SCHEMA_VERSION = "_schema_version"
    
    /**
     * Safely parse JSON string with validation
     * Returns null if invalid instead of crashing
     */
    fun safeParseJSON(jsonString: String?, defaultValue: JSONObject? = null): JSONObject? {
        if (jsonString.isNullOrBlank()) {
            return defaultValue
        }
        
        return try {
            val json = JSONObject(jsonString)
            
            // Validate it's actually a valid object
            if (json.length() == 0 && jsonString.trim() != "{}") {
                null
            } else {
                json
            }
        } catch (e: JSONException) {
            null
        } catch (e: Exception) {
            null
        }
    }
    
    /**
     * Validate and sanitize notification config
     */
    fun validateNotificationConfig(config: Map<String, Any>?): JSONObject? {
        if (config == null) return null
        
        return try {
            val json = JSONObject()
            
            // Pass through all notification text fields
            val textFields = listOf(
                "channelKey",
                "title",
                "message",
                "startedTitle",
                "startedBody",
                "passedTitle",
                "passedBody",
                "failedTitle",
                "failedBody"
            )
            
            for (field in textFields) {
                val value = config[field] as? String
                if (!value.isNullOrBlank()) {
                    json.put(field, value)
                }
            }
            
            // Add schema version
            json.put(KEY_SCHEMA_VERSION, SCHEMA_VERSION)
            
            json
        } catch (e: Exception) {
            null
        }
    }
    
    /**
     * Validate verification settings
     */
    fun validateVerificationSettings(settings: Map<String, Any>?): JSONObject? {
        if (settings == null) return null
        
        return try {
            val json = JSONObject()
            
            // Pass through values without imposing limits
            val window = (settings["verificationWindow"] as? Number)?.toLong()
            if (window != null) {
                json.put("verificationWindow", window)
            }
            
            val threshold = (settings["verificationThreshold"] as? Number)?.toLong()
            if (threshold != null) {
                json.put("verificationThreshold", threshold)
            }
            
            val radius = (settings["bufferRadius"] as? Number)?.toDouble()
            if (radius != null) {
                json.put("bufferRadius", radius)
            }
            
            // Add schema version
            json.put(KEY_SCHEMA_VERSION, SCHEMA_VERSION)
            
            json
        } catch (e: Exception) {
            null
        }
    }
    
    /**
     * Validate numeric value with bounds
     */
    fun validateLong(value: Long?, min: Long, max: Long, defaultValue: Long): Long {
        return when {
            value == null -> defaultValue
            value < min -> min
            value > max -> max
            else -> value
        }
    }
    
    /**
     * Validate double value with bounds
     */
    fun validateDouble(value: Double?, min: Double, max: Double, defaultValue: Double): Double {
        return when {
            value == null -> defaultValue
            value.isNaN() || value.isInfinite() -> defaultValue
            value < min -> min
            value > max -> max
            else -> value
        }
    }
    
    /**
     * Validate string with max length and pattern
     */
    fun validateString(value: String?, maxLength: Int, pattern: Regex? = null, defaultValue: String = ""): String {
        if (value.isNullOrBlank()) return defaultValue
        
        val trimmed = value.trim().take(maxLength)
        
        return if (pattern != null && !trimmed.matches(pattern)) {
            defaultValue
        } else {
            trimmed
        }
    }
    
    /**
     * Check if data needs migration based on schema version
     */
    fun needsMigration(json: JSONObject?): Boolean {
        if (json == null) return false
        
        val storedVersion = json.optInt(KEY_SCHEMA_VERSION, 0)
        return storedVersion < SCHEMA_VERSION
    }
    
    /**
     * Migrate old data format to new schema
     */
    fun migrateData(json: JSONObject?, dataType: String): JSONObject? {
        if (json == null) return null
        
        return try {
            // Add migration logic here as schema evolves
            // For now, just add schema version
            json.put(KEY_SCHEMA_VERSION, SCHEMA_VERSION)
            json
        } catch (e: Exception) {
            null
        }
    }
}
