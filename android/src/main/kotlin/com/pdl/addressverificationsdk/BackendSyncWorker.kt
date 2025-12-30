package com.pdl.addressverificationsdk


import android.content.Context
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.*

/**
 * WorkManager worker that syncs verification results to the backend.
 *
 * Features:
 * - Automatic retries with exponential backoff (handled by WorkManager)
 * - Survives app restarts
 * - Only runs when network is available
 */
class BackendSyncWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    companion object {
        private const val TAG = "BackendSyncWorker"
        private const val TIMEOUT_MS = 30_000
    }

    private val stateManager = StateManager(context)

    override suspend fun doWork(): Result = withContext(Dispatchers.IO) {
        val accountId = inputData.getString(Constants.WORK_KEY_ACCOUNT_ID) ?: return@withContext Result.failure()
        val status = inputData.getString(Constants.WORK_KEY_STATUS) ?: return@withContext Result.failure()
        val duration = inputData.getLong(Constants.WORK_KEY_DURATION, 0L)
        val startTime = inputData.getLong(Constants.WORK_KEY_START_TIME, 0L)
        val endTime = inputData.getLong(Constants.WORK_KEY_END_TIME, 0L)

        Log.d(TAG, "Syncing verification result: account=$accountId, status=$status, duration=$duration")

        val baseUrl = stateManager.baseUrl
        val apiKey = stateManager.apiKey

        if (baseUrl.isEmpty()) {
            Log.e(TAG, "Base URL not configured")
            return@withContext Result.failure()
        }

        try {
            val success = sendToBackend(
                baseUrl = baseUrl,
                apiKey = apiKey,
                accountId = accountId,
                status = status,
                duration = duration,
                startTime = startTime,
                endTime = endTime
            )

            if (success) {
                Log.d(TAG, "Backend sync successful")
                Result.success()
            } else {
                Log.w(TAG, "Backend sync failed, will retry")
                Result.retry()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Backend sync error: ${e.message}")
            Result.retry()
        }
    }

    private fun sendToBackend(
        baseUrl: String,
        apiKey: String,
        accountId: String,
        status: String,
        duration: Long,
        startTime: Long,
        endTime: Long
    ): Boolean {
        val url = URL(baseUrl.trimEnd('/') + "/verify")
        val connection = url.openConnection() as HttpURLConnection

        try {
            connection.requestMethod = "POST"
            connection.doOutput = true
            connection.connectTimeout = TIMEOUT_MS
            connection.readTimeout = TIMEOUT_MS
            connection.setRequestProperty("Content-Type", "application/json")
            connection.setRequestProperty("Accept", "application/json")

            if (apiKey.isNotEmpty()) {
                connection.setRequestProperty("API-KEY", apiKey)
            }

            val payload = JSONObject().apply {
                put("accountId", accountId)
                put("status", mapStatus(status))
                put("verificationDuration", duration)
                put("startTime", formatIsoDate(startTime))
                put("endTime", formatIsoDate(endTime))
            }

            OutputStreamWriter(connection.outputStream).use { writer ->
                writer.write(payload.toString())
            }

            val responseCode = connection.responseCode
            val responseBody = try {
                connection.inputStream.bufferedReader().readText()
            } catch (e: Exception) {
                connection.errorStream?.bufferedReader()?.readText() ?: ""
            }

            Log.d(TAG, "Backend response: $responseCode - $responseBody")

            return when (responseCode) {
                in 200..299 -> true
                in 400..499 -> {
                    // Client error - don't retry (except 429)
                    if (responseCode == 429) {
                        false // Rate limited - retry
                    } else {
                        Log.e(TAG, "Client error $responseCode - not retrying")
                        true // Return true to stop retrying
                    }
                }
                else -> false // Server error or other - retry
            }
        } finally {
            connection.disconnect()
        }
    }

    private fun mapStatus(status: String): String {
        return when (status) {
            "SUCCESS" -> "PASSED"
            "FAILED" -> "FAILED"
            "CANCELLED" -> "FAILED"
            else -> status
        }
    }

    private fun formatIsoDate(timestamp: Long): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        sdf.timeZone = TimeZone.getTimeZone("UTC")
        return sdf.format(Date(timestamp))
    }
}
