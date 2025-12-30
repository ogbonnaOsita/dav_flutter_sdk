package com.pdl.addressverificationsdk

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

class BootReceiver: BroadcastReceiver() {

    companion object {
        private const val TAG = "BootReceiver"
    }

    override fun onReceive(context: Context, intent: Intent){
        val action = intent.action ?: return

        Log.d(TAG, "Receive action: $action")

        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON" -> {
                handleBootEvent(context)
            }
        }
    }

    private fun handleBootEvent(context: Context) {
        val stateManager = StateManager(context)

        if(!stateManager.isActive) {
            Log.d(TAG, "No active verification to resume")
            return
        }

        // Check if verification window has expired
        val elapsed = System.currentTimeMillis() - stateManager.startTime
        val window = stateManager.verificationWindow

        if(elapsed >= window) {
            Log.d(TAG, "Verification window expired during boot ($elapsed >= $window)")
            // Don't restart - let the service handle the failure when it starts
        }

        Log.d(TAG, "Resuming verification after boot")

        try {
            val serviceIntent = Intent(context, VerificationService::class.java).apply {
                action = Constants.ACTION_RESUME
            }

            if(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }

            Log.d(TAG, "Verification service restart requested")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to restart verification service: ${e.message}")
        }
    }
}