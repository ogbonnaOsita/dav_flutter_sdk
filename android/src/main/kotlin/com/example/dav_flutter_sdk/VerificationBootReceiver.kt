package com.example.dav_flutter_sdk

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * VerificationBootReceiver - Native Android boot handling
 * Replaces Flutter notification receivers for service restoration
 */
class VerificationBootReceiver : BroadcastReceiver() {
    
    companion object {
        private const val TAG = "DAV_BOOT_RECEIVER"
    }
    
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: "unknown"
        Log.d(TAG, "Boot receiver triggered: $action")

        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON" -> {
                handleBootEvent(context, action)
            }
        }
    }
    
    private fun handleBootEvent(context: Context, action: String) {
        Log.d(TAG, "Handling boot event: $action")
        
        val stateManager = VerificationStateManager(context)
        val wasActive = stateManager.isVerificationActive()
        
        if (wasActive) {
            Log.d(TAG, "Active verification found - restarting service")
            // Clear paused and counters on reboot auto-resume
            if (stateManager.isPausedByUser()) {
                stateManager.setPausedByUser(false)
                stateManager.resetDismissals()
                stateManager.setWarningMode(false)
            }
            
            val serviceIntent = Intent(context, LocationVerificationService::class.java)
            serviceIntent.action = LocationVerificationService.ACTION_CONTINUE_VERIFICATION
            
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(serviceIntent)
                } else {
                    context.startService(serviceIntent)
                }
                Log.d(TAG, "Verification service restarted successfully")
            } catch (e: Exception) {
                Log.e(TAG, "Failed to restart verification service: ${e.message}")
            }
        } else {
            Log.d(TAG, "No active verification found")
        }
    }
}
