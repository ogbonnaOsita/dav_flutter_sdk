package com.example.dav_flutter_sdk

import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/**
 * LocationVerificationLogger - Native Android to Flutter logging bridge
 * Mirrors iOS logToFlutter functionality
 */
class LocationVerificationLogger private constructor() {
    
    companion object {
        @Volatile
        private var INSTANCE: LocationVerificationLogger? = null
        
        fun getInstance(): LocationVerificationLogger {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: LocationVerificationLogger().also { INSTANCE = it }
            }
        }
    }
    
    private var methodChannel: MethodChannel? = null
    private val logQueue = mutableListOf<LogEntry>()
    
    data class LogEntry(
        val message: String,
        val level: String,
        val source: String,
        val timestamp: Long
    )
    
    fun setMethodChannel(channel: MethodChannel) {
        methodChannel = channel
        debugLog("Method channel set in LocationVerificationLogger")
        flushQueuedLogs() // Send any queued logs from before channel was available
    }
    
    // Core logging bridge to Flutter (like iOS logToFlutter)
    private fun logToFlutter(message: String, level: String = "debug") {
        val arguments = mapOf(
            "message" to message,
            "level" to level,
            "source" to "native-android",
            "timestamp" to System.currentTimeMillis() / 1000.0
        )
        
        // Try to send immediately, queue if channel not available
        methodChannel?.let { channel ->
            Handler(Looper.getMainLooper()).post {
                channel.invokeMethod("logMessage", arguments)
            }
        } ?: run {
            // Queue the log if method channel not available yet
            if (logQueue.size < 100) { // Prevent memory issues
                logQueue.add(LogEntry(message, level, "native-android", System.currentTimeMillis()))
            }
        }
    }
    
    private fun flushQueuedLogs() {
        logQueue.forEach { entry ->
            logToFlutter(entry.message, entry.level)
        }
        logQueue.clear()
    }
    
    // Helper methods (matching iOS pattern)
    fun debugLog(message: String) {
        Log.d("DAV_NATIVE", "DEBUG: $message")
        logToFlutter(message, "debug")
    }
    
    fun errorLog(message: String) {
        Log.e("DAV_NATIVE", "ERROR: $message")
        logToFlutter(message, "error")
    }
    
    fun infoLog(message: String) {
        Log.i("DAV_NATIVE", "INFO: $message")
        logToFlutter(message, "info")
    }
    
    fun warningLog(message: String) {
        Log.w("DAV_NATIVE", "WARNING: $message")
        logToFlutter(message, "warning")
    }
    
    fun successLog(message: String) {
        Log.i("DAV_NATIVE", "SUCCESS: $message")
        logToFlutter(message, "success")
    }
}
