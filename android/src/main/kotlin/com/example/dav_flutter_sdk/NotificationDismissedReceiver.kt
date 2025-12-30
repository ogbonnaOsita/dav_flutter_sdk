package com.example.dav_flutter_sdk

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * NotificationDismissedReceiver handles swipe-dismiss events from the
 * foreground notification. Phase 2A behavior: on first dismissal,
 * emit analytics (via logger) and instruct the service to repost the
 * notification with a clear warning copy while keeping FGS running.
 */
class NotificationDismissedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val logger = LocationVerificationLogger.getInstance()
        val state = VerificationStateManager(context)

        // Only handle when a verification is active
        if (!state.isVerificationActive()) {
            logger.warningLog("Notification dismissed but no active verification; ignoring")
            return
        }

        val now = System.currentTimeMillis()
        val windowStart = if (state.getDismissalWindowStart() == 0L) now else state.getDismissalWindowStart()
        if (state.getDismissalWindowStart() == 0L) {
            state.setDismissalWindowStart(windowStart)
        }

        // Increment to first dismissal (Phase 2A only uses count==1)
        val newCount = (state.getDismissalCount() + 1).coerceAtMost(2)
        state.setDismissalCount(newCount)

        // Emit analytics event by logging (forwarded to Flutter analytics layer)
        logger.infoLog("notification_dismissed event emitted with count=$newCount")

        val isForeground = state.isAppInForeground()

        if (newCount == 1) {
            // Enter warning mode so service will render warning copy
            state.setWarningMode(true)

            // Ask service to update the ongoing notification with warning copy
            val serviceIntent = Intent(context, LocationVerificationService::class.java).apply {
                action = LocationVerificationService.ACTION_REPOST_WARNING
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } else {
            // If app is in foreground, don't pause on second dismissal to avoid disruption
            if (isForeground) {
                logger.infoLog("Second dismissal while app is foreground → ignore pause; keep warning mode")
                state.setWarningMode(true)
                state.setDismissalCount(1) // roll back to first-warning state
                val serviceIntent = Intent(context, LocationVerificationService::class.java).apply {
                    action = LocationVerificationService.ACTION_REPOST_WARNING
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(serviceIntent)
                } else {
                    context.startService(serviceIntent)
                }
            } else {
                // Phase 2B: Treat as pause by user when not in foreground
                logger.infoLog("Second dismissal: pausing verification by user and stopping FGS")
                state.setPausedByUser(true)
                state.setWarningMode(false)

                // Stop the foreground service gracefully without sending FAILED/STOPPED
                val stopIntent = Intent(context, LocationVerificationService::class.java).apply {
                    action = LocationVerificationService.ACTION_PAUSE_BY_USER
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(stopIntent)
                } else {
                    context.startService(stopIntent)
                }
            }
        }
    }
}
