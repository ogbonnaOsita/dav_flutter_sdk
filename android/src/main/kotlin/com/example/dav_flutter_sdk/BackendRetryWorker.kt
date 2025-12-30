package com.example.dav_flutter_sdk

import android.content.Context
import androidx.work.Worker
import androidx.work.WorkerParameters
import okhttp3.*
import okhttp3.MediaType.Companion.toMediaType
import org.json.JSONObject
import java.io.IOException
import java.util.concurrent.TimeUnit

/**
 * BackendRetryWorker - WorkManager worker for retrying failed backend verification updates
 */
class BackendRetryWorker(
    context: Context, 
    params: WorkerParameters
) : Worker(context, params) {
    
    private val logger = LocationVerificationLogger.getInstance()
    private val resultStorage = VerificationResultStorage(applicationContext)
    private val secureStorage = SecureStorage.getInstance(applicationContext)
    
    override fun doWork(): Result {
        logger.infoLog("BackendRetryWorker started")
        
        // Get pending results
        val pendingResults = resultStorage.getPendingResults()
        
        if (pendingResults.isEmpty()) {
            logger.infoLog("No pending results to retry")
            return Result.success()
        }
        
        logger.infoLog("Found ${pendingResults.size} pending results to retry")
        
        var successCount = 0
        var failureCount = 0
        
        for (result in pendingResults) {
            // Check retry attempts
            if (result.retryCount >= 5) {
                logger.warningLog("Max retries reached for ${result.id}, removing")
                resultStorage.markAsSuccess(result.id)
                failureCount++
                continue
            }
            
            // Attempt to send
            val sent = performHttpRequest(result)
            
            if (sent) {
                resultStorage.markAsSuccess(result.id)
                successCount++
            } else {
                resultStorage.updateRetryAttempt(result.id)
                failureCount++
            }
            
            // Small delay between requests
            Thread.sleep(1000)
        }
        
        logger.infoLog("Retry completed: $successCount successful, $failureCount failed")
        
        // If there are still failures, schedule another retry
        return if (failureCount > 0) {
            Result.retry()
        } else {
            Result.success()
        }
    }
    
    private fun attemptBackendUpdate(result: VerificationResultStorage.PendingVerificationResult): Result {
        logger.infoLog("BackendRetryWorker: Attempting backend update for ${result.id}")
        logger.debugLog("   → Account ID: ${result.accountId}")
        logger.debugLog("   → Status: ${result.status}")
        logger.debugLog("   → Retry attempt: ${result.retryCount}")
        
        return try {
            val success = performHttpRequest(result)
            
            if (success) {
                // Mark as successfully sent
                resultStorage.markAsSuccess(result.id)
                logger.successLog("BackendRetryWorker: Successfully sent result: ${result.id}")
                Result.success()
            } else {
                // Always retry on failure regardless of retry count
                logger.infoLog("BackendRetryWorker: Will retry again for result: ${result.id} (attempt #${result.retryCount})")
                Result.retry()
            }
            
        } catch (e: Exception) {
            logger.errorLog("BackendRetryWorker: Exception during retry for ${result.id}: ${e.message}")
            // Always retry on exception
            logger.infoLog("BackendRetryWorker: Will retry again due to exception for result: ${result.id}")
            Result.retry()
        }
    }
    
    private fun performHttpRequest(result: VerificationResultStorage.PendingVerificationResult): Boolean {
        val client = OkHttpClient.Builder()
            .connectTimeout(30, TimeUnit.SECONDS)
            .writeTimeout(30, TimeUnit.SECONDS)
            .readTimeout(30, TimeUnit.SECONDS)
            .build()
        
        val payload = JSONObject().apply {
            put("accountId", parseAccountId(result.accountId))
            put("status", result.status)
            put("verificationDuration", result.duration)
            put("startTime", result.startTime)
            put("endTime", result.endTime)
        }
        
        val backendUrl = getBackendUrl()
        val apiKey = getApiKey()
        
        val body = RequestBody.create("application/json; charset=utf-8".toMediaType(), payload.toString())
        val requestBuilder = Request.Builder()
            .url(backendUrl)
            .post(body)
            .addHeader("Content-Type", "application/json")
            .addHeader("Accept", "application/json")
        
        apiKey?.let {
            requestBuilder.addHeader("API-KEY", it)
        }
        
        val request = requestBuilder.build()
        
        return try {
            val response = client.newCall(request).execute()
            response.use { resp ->
                val responseCode = resp.code
                val responseBody = resp.body?.string() ?: "No response body"
                
                if (resp.isSuccessful) {
                    logger.infoLog("BackendRetryWorker: HTTP $responseCode - Success")
                    logger.debugLog("BackendRetryWorker: Response body: $responseBody")
                    true
                } else {
                    logger.errorLog("BackendRetryWorker: HTTP $responseCode - Failed")
                    logger.errorLog("BackendRetryWorker: Response body: $responseBody")
                    
                    // Determine if this is a retryable error
                    val isRetryable = when (responseCode) {
                        in 500..599 -> true  // Server errors - retry
                        429 -> true          // Rate limit - retry
                        408 -> true          // Timeout - retry
                        in 400..499 -> false // Client errors - don't retry (except 429)
                        else -> true         // Unknown - retry
                    }
                    
                    if (!isRetryable) {
                        logger.warningLog("BackendRetryWorker: Non-retryable error $responseCode - removing from storage")
                        // Remove from storage since retrying won't help
                        resultStorage.markAsSuccess(result.id) // Remove it
                        return true // Don't retry non-retryable errors
                    }
                    
                    false
                }
            }
        } catch (e: IOException) {
            logger.errorLog("BackendRetryWorker: Network error: ${e.message}")
            false // Will be retried
        } catch (e: Exception) {
            logger.errorLog("BackendRetryWorker: Unexpected error: ${e.message}")
            false
        }
    }
    
    private fun parseAccountId(accountId: String): Any {
        return try {
            accountId.toLongOrNull() ?: accountId
        } catch (e: Exception) {
            accountId
        }
    }
    
    private fun getBackendUrl(): String {
        // Try SecureStorage first
        val url = secureStorage.getString(SecureStorage.KEY_BASE_URL)
        if (url.isNotEmpty()) return url
        
        // Fallback to SharedPreferences for backward compatibility
        val prefs = applicationContext.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
        return prefs.getString("BACKEND_UPDATE_URL", "https://test.polarisdigitech.net/dav/api/v1/customer/verify")
            ?: "https://test.polarisdigitech.net/dav/api/v1/customer/verify"
    }
    
    private fun getApiKey(): String? {
        // Try SecureStorage first
        val key = secureStorage.getString(SecureStorage.KEY_API_KEY)
        if (key.isNotEmpty()) return key
        
        // Fallback to SharedPreferences for backward compatibility
        val prefs = applicationContext.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
        return prefs.getString("DAV_API_KEY", null)
    }
}