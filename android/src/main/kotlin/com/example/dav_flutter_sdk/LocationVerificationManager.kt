package com.example.dav_flutter_sdk

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.os.Looper
import androidx.core.app.ActivityCompat
import com.google.android.gms.location.*
import com.google.android.gms.tasks.CancellationTokenSource
import kotlinx.coroutines.*
import org.json.JSONObject
import kotlin.math.abs

/**
 * LocationVerificationManager - Native Android location management
 * OPTIMIZED for 100m buffer radius with BALANCED_POWER_ACCURACY
 */
class LocationVerificationManager(
    private val context: Context,
    private val stateManager: VerificationStateManager,
    private val logger: LocationVerificationLogger
) {
    private var fusedLocationClient: FusedLocationProviderClient? = null
    private var locationCallback: LocationCallback? = null
    private var isTracking = false
    private var onLocationUpdate: ((Location) -> Unit)? = null
    
    // Track last received location for periodic updates
    @Volatile
    private var lastReceivedLocation: Location? = null
    
    // Track consecutive location unavailable count
    private var locationUnavailableCount = 0
    
    fun startLocationTracking(callback: (Location) -> Unit) {
        if (!hasLocationPermissions()) {
            logger.errorLog("Location permissions not granted")
            return
        }

        val intervalMs = 15_000L // 15 seconds
        val maxDelayMs = 30_000L // 30 seconds - batch updates for efficiency

        logger.infoLog("Starting location tracking optimized for 100m buffer radius")

        // Stop any existing tracking first to prevent leaks
        if (isTracking) {
            logger.warningLog("Already tracking - stopping existing tracking first")
            stopLocationTracking()
        }

        // Set callback AFTER stopping existing tracking (which clears callbacks)
        onLocationUpdate = callback
        
        fusedLocationClient = LocationServices.getFusedLocationProviderClient(context)
        
        // OPTIMIZED for 100m buffer:
        // - BALANCED_POWER_ACCURACY: 50-100m accuracy is perfect for 100m buffer
        // - No GPS drain, uses WiFi/Cell positioning
        // - More stable for stationary scenarios
        val locationRequest = LocationRequest.Builder(
            Priority.PRIORITY_BALANCED_POWER_ACCURACY, 
            intervalMs
        )
            .setWaitForAccurateLocation(false)
            .setMinUpdateIntervalMillis(10_000L) // Can deliver faster if available
            .setMaxUpdateDelayMillis(maxDelayMs) // Batch for efficiency
            .setMinUpdateDistanceMeters(0f) // Critical: get updates even when stationary
            .build()
        
        logger.infoLog("""
            Location Config for 100m Buffer:
            └─ Priority: BALANCED_POWER_ACCURACY
            └─ Target Accuracy: 50-100m
            └─ Interval: 15s, MinInterval: 10s, MaxDelay: 30s
            └─ Battery Impact: Low-Medium (~2-4% per hour)
            └─ Uses: WiFi + Cell (no GPS drain)
        """.trimIndent())
        
        locationCallback = object : LocationCallback() {
            override fun onLocationResult(locationResult: LocationResult) {
                // Reset unavailable counter on successful location
                locationUnavailableCount = 0

                val count = locationResult.locations.size
                logger.infoLog("🔴 [LocationManager.onLocationResult] Received $count location update${if (count > 1) "s" else ""}")

                // Process ALL locations in the batch, not just the last one
                // This ensures we don't miss any geofence transitions
                locationResult.locations.forEach { location ->
                    // ✅ CRITICAL: Check location age to detect stale/cached locations
                    val locationAge = System.currentTimeMillis() - location.time

                    if (locationAge > 15_000) {
                        logger.warningLog("⚠️ Rejecting STALE location (age: ${locationAge}ms / ${locationAge/1000}s)")
                        return@forEach  // Skip this location
                    }

                    // ✅ Check if this is a duplicate location (same coordinates & timestamp)
                    val isDuplicate = lastReceivedLocation?.let {
                        abs(it.latitude - location.latitude) < 0.0000001 &&
                        abs(it.longitude - location.longitude) < 0.0000001 &&
                        abs(it.time - location.time) < 100  // Same timestamp = cached
                    } ?: false

                    if (isDuplicate) {
                        logger.warningLog("⚠️ Rejecting DUPLICATE location (same coordinates & timestamp)")
                        return@forEach
                    }

                    // ✅ This is a FRESH location - proceed with processing
                    val quality = when {
                        location.accuracy <= 50 -> "Excellent"
                        location.accuracy <= 100 -> "Good"
                        location.accuracy <= 200 -> "Fair"
                        else -> "Poor"
                    }

                    logger.debugLog("""
                        📍 FRESH Location: lat=${location.latitude}, lng=${location.longitude}
                           Accuracy: ±${location.accuracy}m ($quality for 100m buffer)
                           Provider: ${location.provider ?: "unknown"}
                           Age: ${locationAge}ms ✓
                           Timestamp: ${location.time}
                    """.trimIndent())

                    // Store most recent location
                    lastReceivedLocation = location

                    // Invoke callback for each location
                    logger.infoLog("🔴 [LocationManager] Invoking onLocationUpdate callback for location, callback is ${if (onLocationUpdate != null) "NOT NULL" else "NULL"}")
                    try {
                        if (onLocationUpdate != null) {
                            onLocationUpdate?.invoke(location)
                            logger.infoLog("🔴 [LocationManager] Callback invoked successfully")
                        } else {
                            logger.errorLog("🔴 [LocationManager] onLocationUpdate callback is NULL!")
                        }
                    } catch (e: Exception) {
                        logger.errorLog("🔴 [LocationManager] Callback FAILED with exception: ${e.message}")
                        e.printStackTrace()
                    }
                }
            }
            
            override fun onLocationAvailability(availability: LocationAvailability) {
                if (!availability.isLocationAvailable) {
                    locationUnavailableCount++
                    logger.warningLog("⚠️ Location is not available (count: $locationUnavailableCount)")
                    
                    // If location unavailable for too long, try to restart tracking
                    if (locationUnavailableCount >= 3) {
                        logger.errorLog("❌ Location unavailable for 3 consecutive checks - attempting to restart")
                        restartLocationTracking()
                    }
                } else {
                    locationUnavailableCount = 0
                    logger.debugLog("✅ Location is available")
                }
            }
        }
        
        try {
            fusedLocationClient?.requestLocationUpdates(
                locationRequest, 
                locationCallback!!, 
                Looper.getMainLooper()
            )
            isTracking = true
            logger.successLog("✅ Location tracking started successfully")
            
            // Get immediate first location update
            getImmediateLocation()
            
        } catch (securityException: SecurityException) {
            logger.errorLog("❌ Location permission denied: ${securityException.message}")
        }
    }
    
    /**
     * Restart location tracking if it becomes unreliable
     */
    private fun restartLocationTracking() {
        logger.infoLog("🔄 Restarting location tracking...")
        val callback = onLocationUpdate
        stopLocationTracking()
        
        // Small delay before restarting
        android.os.Handler(Looper.getMainLooper()).postDelayed({
            if (callback != null) {
                locationUnavailableCount = 0 // Reset counter
                startLocationTracking(callback)
            }
        }, 2000)
    }
    
    /**
     * Get immediate location update when starting tracking
     * ✅ USES getCurrentLocation() to force FRESH location (not cached)
     */
    private fun getImmediateLocation() {
        try {
            logger.infoLog("📍 Requesting FRESH location (using getCurrentLocation, not cache)...")

            // ✅ Use getCurrentLocation() to force a NEW location fix
            // Unlike getLastLocation() which returns stale cache
            val cancellationToken = CancellationTokenSource()

            fusedLocationClient?.getCurrentLocation(
                Priority.PRIORITY_BALANCED_POWER_ACCURACY,
                cancellationToken.token
            )?.addOnSuccessListener { location ->
                if (location != null) {
                    val locationAge = System.currentTimeMillis() - location.time

                    logger.successLog("""
                        📍 Got FRESH location (not from cache):
                           Coordinates: (${location.latitude}, ${location.longitude})
                           Accuracy: ±${location.accuracy}m
                           Provider: ${location.provider ?: "unknown"}
                           Age: ${locationAge}ms
                           Timestamp: ${location.time}
                    """.trimIndent())

                    lastReceivedLocation = location
                    onLocationUpdate?.invoke(location)
                } else {
                    logger.warningLog("getCurrentLocation returned null - waiting for requestLocationUpdates")
                }
            }?.addOnFailureListener { e ->
                logger.warningLog("Failed to get current location: ${e.message}")
                // Fallback: try lastLocation as last resort
                requestFallbackLocation()
            }

            // Set timeout for getCurrentLocation (max 10 seconds)
            android.os.Handler(Looper.getMainLooper()).postDelayed({
                if (!cancellationToken.token.isCancellationRequested) {
                    logger.warningLog("getCurrentLocation timed out after 10s")
                    cancellationToken.cancel()
                    requestFallbackLocation()
                }
            }, 10_000)

        } catch (e: SecurityException) {
            logger.errorLog("Permission denied for immediate location: ${e.message}")
        } catch (e: Exception) {
            logger.errorLog("Error getting immediate location: ${e.message}")
        }
    }

    /**
     * Fallback to last known location if getCurrentLocation fails
     * Only used as emergency fallback - filters out stale locations
     */
    private fun requestFallbackLocation() {
        try {
            fusedLocationClient?.lastLocation?.addOnSuccessListener { location ->
                if (location != null) {
                    val locationAge = System.currentTimeMillis() - location.time

                    // ✅ Filter out stale cached locations
                    if (locationAge > 30_000) {
                        logger.warningLog("Fallback location too stale (${locationAge}ms old) - ignoring")
                        return@addOnSuccessListener
                    }

                    logger.infoLog("""
                        📍 Using fallback location:
                           Coordinates: (${location.latitude}, ${location.longitude})
                           Accuracy: ±${location.accuracy}m
                           Age: ${locationAge}ms (acceptable)
                    """.trimIndent())

                    lastReceivedLocation = location
                    onLocationUpdate?.invoke(location)
                } else {
                    logger.warningLog("Fallback location is null - will wait for location updates")
                }
            }
        } catch (e: Exception) {
            logger.errorLog("Error getting fallback location: ${e.message}")
        }
    }
    
    fun stopLocationTracking() {
        logger.infoLog("Stopping location tracking")
        
        try {
            locationCallback?.let { callback ->
                fusedLocationClient?.removeLocationUpdates(callback)
                logger.successLog("Location updates removed")
            }
        } catch (e: SecurityException) {
            logger.errorLog("Security exception removing location updates: ${e.message}")
        } catch (e: Exception) {
            logger.errorLog("Error removing location updates: ${e.message}")
        } finally {
            // Always clear references to prevent leaks
            locationCallback = null
            onLocationUpdate = null
            lastReceivedLocation = null
            isTracking = false
            locationUnavailableCount = 0
            logger.successLog("Location tracking cleaned up")
        }
    }
    
    /**
     * Get last received location synchronously.
     * Returns the last location received via location updates, or null if none received yet.
     * This is synchronous and reliable unlike the async fusedLocationClient.lastLocation.
     */
    fun getLastReceivedLocation(): Location? {
        return lastReceivedLocation
    }
    
    /**
     * Clear the stored last location (e.g., when stopping tracking)
     */
    fun clearLastLocation() {
        lastReceivedLocation = null
    }
    
    private fun hasLocationPermissions(): Boolean {
        return ActivityCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED &&
        ActivityCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
    }
    
    fun isLocationTrackingActive(): Boolean = isTracking
}