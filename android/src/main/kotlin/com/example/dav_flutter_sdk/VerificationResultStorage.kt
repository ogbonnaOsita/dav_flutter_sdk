package com.example.dav_flutter_sdk

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * VerificationResultStorage - Manages local persistence of verification results
 * for retry mechanism when backend updates fail
 */
class VerificationResultStorage(private val context: Context) {
    
    companion object {
        private const val PREFS_NAME = "dav_verification_results"
        private const val KEY_PENDING_RESULTS = "PENDING_RESULTS"
        private const val MAX_STORED_RESULTS = 50 // Prevent unlimited storage growth
    }
    
    private val prefs: SharedPreferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    private val logger = LocationVerificationLogger.getInstance()
    
    data class PendingVerificationResult(
        val id: String,
        val accountId: String,
        val status: String,
        val duration: Int,
        val startTime: String,
        val endTime: String,
        val retryCount: Int = 0,
        val firstAttemptTime: Long = System.currentTimeMillis(),
        val lastAttemptTime: Long = System.currentTimeMillis()
    ) {
        fun toJson(): JSONObject {
            return JSONObject().apply {
                put("id", id)
                put("accountId", accountId)
                put("status", status)
                put("duration", duration)
                put("startTime", startTime)
                put("endTime", endTime)
                put("retryCount", retryCount)
                put("firstAttemptTime", firstAttemptTime)
                put("lastAttemptTime", lastAttemptTime)
            }
        }
        
        companion object {
            fun fromJson(json: JSONObject): PendingVerificationResult {
                return PendingVerificationResult(
                    id = json.getString("id"),
                    accountId = json.getString("accountId"),
                    status = json.getString("status"),
                    duration = json.getInt("duration"),
                    startTime = json.getString("startTime"),
                    endTime = json.getString("endTime"),
                    retryCount = json.optInt("retryCount", 0),
                    firstAttemptTime = json.optLong("firstAttemptTime", System.currentTimeMillis()),
                    lastAttemptTime = json.optLong("lastAttemptTime", System.currentTimeMillis())
                )
            }
        }
    }
    
    /**
     * Store a verification result for retry
     */
    fun storeForRetry(
        accountId: String,
        status: String,
        duration: Int,
        startTime: String,
        endTime: String
    ): String {
        val resultId = generateResultId(accountId, endTime)
        val result = PendingVerificationResult(
            id = resultId,
            accountId = accountId,
            status = status,
            duration = duration,
            startTime = startTime,
            endTime = endTime
        )
        
        try {
            val pendingResults = getPendingResults().toMutableList()
            
            // Remove oldest results if we're at capacity
            while (pendingResults.size >= MAX_STORED_RESULTS) {
                pendingResults.removeAt(0)
                logger.warningLog("Removed oldest pending result due to storage limit")
            }
            
            pendingResults.add(result)
            savePendingResults(pendingResults)
            
            logger.infoLog("Stored verification result for retry: $resultId")
            return resultId
            
        } catch (e: Exception) {
            logger.errorLog("Failed to store verification result: ${e.message}")
            return resultId
        }
    }
    
    /**
     * Get all pending verification results
     */
    fun getPendingResults(): List<PendingVerificationResult> {
        return try {
            val jsonString = prefs.getString(KEY_PENDING_RESULTS, "[]") ?: "[]"
            val jsonArray = JSONArray(jsonString)
            val results = mutableListOf<PendingVerificationResult>()
            
            for (i in 0 until jsonArray.length()) {
                try {
                    val result = PendingVerificationResult.fromJson(jsonArray.getJSONObject(i))
                    results.add(result)
                } catch (e: Exception) {
                    logger.warningLog("Skipped corrupted pending result at index $i: ${e.message}")
                }
            }
            
            results
        } catch (e: Exception) {
            logger.errorLog("Failed to get pending results: ${e.message}")
            emptyList()
        }
    }
    
    /**
     * Update retry count and last attempt time for a result
     */
    fun updateRetryAttempt(resultId: String): Boolean {
        return try {
            val pendingResults = getPendingResults().toMutableList()
            val index = pendingResults.indexOfFirst { it.id == resultId }
            
            if (index >= 0) {
                val result = pendingResults[index]
                pendingResults[index] = result.copy(
                    retryCount = result.retryCount + 1,
                    lastAttemptTime = System.currentTimeMillis()
                )
                savePendingResults(pendingResults)
                logger.debugLog("Updated retry count for $resultId to ${result.retryCount + 1}")
                true
            } else {
                logger.warningLog("Result not found for retry update: $resultId")
                false
            }
        } catch (e: Exception) {
            logger.errorLog("Failed to update retry attempt: ${e.message}")
            false
        }
    }
    
    /**
     * Remove a result after successful backend update
     */
    fun markAsSuccess(resultId: String): Boolean {
        return try {
            val pendingResults = getPendingResults().toMutableList()
            val removed = pendingResults.removeIf { it.id == resultId }
            
            if (removed) {
                savePendingResults(pendingResults)
                logger.successLog("Marked verification result as successfully sent: $resultId")
            } else {
                logger.warningLog("Result not found for success marking: $resultId")
            }
            
            removed
        } catch (e: Exception) {
            logger.errorLog("Failed to mark result as success: ${e.message}")
            false
        }
    }
    
    /**
     * Remove results that have exceeded maximum retry attempts or age
     */
    fun cleanupStaleResults(maxAgeHours: Int = 168): Int {
        return try {
            val currentTime = System.currentTimeMillis()
            val maxAge = maxAgeHours * 60 * 60 * 1000L
            
            val pendingResults = getPendingResults().toMutableList()
            val initialCount = pendingResults.size
            
            pendingResults.removeAll { result ->
                val isStale = (currentTime - result.firstAttemptTime) > maxAge
                
                if (isStale) {
                    logger.warningLog("Removing stale result: ${result.id} (age: ${(currentTime - result.firstAttemptTime) / (1000 * 60 * 60)}h, retries: ${result.retryCount})")
                }
                
                isStale
            }
            
            val removedCount = initialCount - pendingResults.size
            if (removedCount > 0) {
                savePendingResults(pendingResults)
                logger.infoLog("Cleaned up $removedCount stale verification results (older than ${maxAgeHours}h)")
            }
            
            removedCount
        } catch (e: Exception) {
            logger.errorLog("Failed to cleanup stale results: ${e.message}")
            0
        }
    }
    
    /**
     * Get count of pending results
     */
    fun getPendingCount(): Int {
        return getPendingResults().size
    }
    
    /**
     * Clear all pending results (for testing/reset)
     */
    fun clearAll(): Boolean {
        return try {
            prefs.edit().remove(KEY_PENDING_RESULTS).commit()
            logger.infoLog("Cleared all pending verification results")
            true
        } catch (e: Exception) {
            logger.errorLog("Failed to clear pending results: ${e.message}")
            false
        }
    }
    
    private fun savePendingResults(results: List<PendingVerificationResult>) {
        val jsonArray = JSONArray()
        results.forEach { result ->
            jsonArray.put(result.toJson())
        }
        prefs.edit().putString(KEY_PENDING_RESULTS, jsonArray.toString()).commit()
    }
    
    private fun generateResultId(accountId: String, endTime: String): String {
        val timestamp = System.currentTimeMillis()
        return "verify_${accountId}_${timestamp}_${endTime.hashCode().toString(36)}"
    }
}