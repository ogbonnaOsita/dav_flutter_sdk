//
//  LocationManager.swift
//  Pods
//
//  Created by admin on 6/11/25.
//


import CoreLocation
import Foundation

// MARK: - Location Manager Delegate Protocol
public protocol LocationManagerDelegate: AnyObject {
    func log(_ message: String, level: String)
}

// MARK: - Location Manager
public class LocationManager: NSObject {
    
    // MARK: - Properties
    public weak var delegate: LocationManagerDelegate?
    
    // One-shot location
    private var oneShotLocationManager: CLLocationManager?
    private var oneShotCompletion: ((Result<LocationData, LocationError>) -> Void)?
    private var oneShotTimeoutTimer: Timer?
    
    // Permission requests
    private var permissionLocationManager: CLLocationManager?
    private var basicLocationPermissionCompletion: ((LocationPermissionResult) -> Void)?
    private var backgroundLocationPermissionCompletion: ((LocationPermissionResult) -> Void)?
    private var permissionTimeoutTimer: Timer?
    
    // Configuration
    private let permissionTimeout: TimeInterval = 15.0
    private let backgroundPermissionTimeout: TimeInterval = 20.0
    private let oneShotLocationTimeout: TimeInterval = 10.0
    
    // MARK: - Initialization
    public override init() {
        super.init()
    }
    
    // MARK: - Public Interface
    
    /// Get current authorization status
    public func getAuthorizationStatus() -> LocationAuthorizationStatus {
        let manager = CLLocationManager()
        return LocationAuthorizationStatus.from(manager.authorizationStatus)
    }
    
    /// Check if location services are enabled
    public func isLocationServicesEnabled() -> Bool {
        return CLLocationManager.locationServicesEnabled()
    }
    
    /// Get current location info (for permission checks)
    public func getLocationInfo() -> LocationInfo {
        return LocationInfo.current()
    }
    
    /// Get current location (one-shot request)
    public func getCurrentLocation(
        timeout: TimeInterval? = nil,
        completion: @escaping (Result<LocationData, LocationError>) -> Void
    ) {
        log("Getting current location", level: "info")
        
        // Check if services are enabled
        guard CLLocationManager.locationServicesEnabled() else {
            log("Location services disabled", level: "error")
            completion(.failure(.servicesDisabled))
            return
        }
        
        // Create new location manager
        let manager = CLLocationManager()
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.delegate = self
        
        let authStatus = LocationAuthorizationStatus.from(manager.authorizationStatus)
        
        // Check authorization
        switch authStatus {
        case .denied, .restricted:
            log("Location permission denied/restricted", level: "error")
            completion(.failure(.permissionDenied))
            return
            
        case .notDetermined:
            log("Location permission not determined, requesting...", level: "info")
            // Will request and retry after authorization
            
        case .authorizedWhenInUse, .authorizedAlways:
            log("Location permission granted", level: "debug")
        }
        
        // Store manager and completion
        self.oneShotLocationManager = manager
        self.oneShotCompletion = completion
        
        // Set timeout
        let timeoutDuration = timeout ?? oneShotLocationTimeout
        self.oneShotTimeoutTimer = Timer.scheduledTimer(
            withTimeInterval: timeoutDuration,
            repeats: false
        ) { [weak self] _ in
            self?.handleOneShotTimeout()
        }
        
        // Request authorization if needed
        if authStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        
        // Start location updates
        manager.startUpdatingLocation()
    }
    
    /// Request basic (When-In-Use) location permission
    public func requestBasicLocationPermission(
        completion: @escaping (LocationPermissionResult) -> Void
    ) {
        log("Requesting When-In-Use location permission", level: "info")
        
        let manager = CLLocationManager()
        let status = LocationAuthorizationStatus.from(manager.authorizationStatus)
        
        // Fast path: already granted
        if status.hasBasicLocation {
            log("Location permission already granted: \(status.asString)", level: "success")
            completion(LocationPermissionResult.success(status: status))
            return
        }
        
        // Fast path: denied/restricted
        if status == .denied || status == .restricted {
            log("Location permission denied/restricted", level: "warning")
            completion(LocationPermissionResult.failure(
                status: status,
                error: "Location permission is \(status.asString)"
            ))
            return
        }
        
        // Request permission (.notDetermined)
        if status == .notDetermined {
            self.permissionLocationManager = manager
            manager.delegate = self
            
            self.basicLocationPermissionCompletion = completion
            
            // Set timeout
            self.permissionTimeoutTimer = Timer.scheduledTimer(
                withTimeInterval: permissionTimeout,
                repeats: false
            ) { [weak self] _ in
                self?.handleBasicPermissionTimeout()
            }
            
            log("Requesting When-In-Use authorization", level: "info")
            manager.requestWhenInUseAuthorization()
        } else {
            log("Unexpected status: \(status.asString)", level: "warning")
            completion(LocationPermissionResult.failure(
                status: status,
                error: "Unexpected authorization status"
            ))
        }
    }
    
    /// Request background (Always) location permission
    public func requestBackgroundLocationPermission(
        completion: @escaping (LocationPermissionResult) -> Void
    ) {
        log("Requesting Always location permission", level: "info")
        
        let manager = CLLocationManager()
        let status = LocationAuthorizationStatus.from(manager.authorizationStatus)
        
        // Fast path: already granted
        if status == .authorizedAlways {
            log("Background location permission already granted", level: "success")
            completion(LocationPermissionResult.success(status: status))
            return
        }
        
        // Cannot request Always without When-In-Use first
        if status == .denied || status == .restricted {
            log("Cannot request background - basic permission denied", level: "error")
            completion(LocationPermissionResult.failure(
                status: status,
                error: "Basic location permission denied"
            ))
            return
        }
        
        if status == .notDetermined {
            log("Cannot request background - basic permission not determined", level: "error")
            completion(LocationPermissionResult.failure(
                status: .notDetermined,
                error: "Must request 'When in Use' permission first"
            ))
            return
        }
        
        // Must be .authorizedWhenInUse at this point
        guard status == .authorizedWhenInUse else {
            log("Unexpected status for background request: \(status.asString)", level: "error")
            completion(LocationPermissionResult.failure(
                status: status,
                error: "Unexpected authorization status"
            ))
            return
        }
        
        // Request Always permission
        self.permissionLocationManager = manager
        manager.delegate = self
        
        self.backgroundLocationPermissionCompletion = completion
        
        // Set timeout (longer for background)
        self.permissionTimeoutTimer = Timer.scheduledTimer(
            withTimeInterval: backgroundPermissionTimeout,
            repeats: false
        ) { [weak self] _ in
            self?.handleBackgroundPermissionTimeout()
        }
        
        log("Requesting Always authorization from When-In-Use state", level: "info")
        manager.requestAlwaysAuthorization()
    }
    
    /// Ensure location permissions are granted (helper for verification)
    public func ensureLocationPermissions(completion: @escaping () -> Void) {
        let status = getAuthorizationStatus()
        
        switch status {
        case .authorizedAlways:
            log("Location permission: authorizedAlways", level: "info")
            completion()
            
        case .authorizedWhenInUse:
            log("Location permission: When in Use (limits background)", level: "warning")
            completion()
            
        case .notDetermined:
            log("Location permission not determined, requesting...", level: "info")
            requestBasicLocationPermission { _ in
                completion()
            }
            
        case .denied, .restricted:
            log("Location permission denied - verification may not work", level: "error")
            completion()
        }
    }
    
    // MARK: - Private Methods
    
    private func handleOneShotTimeout() {
        log("One-shot location request timed out", level: "warning")
        
        oneShotLocationManager?.stopUpdatingLocation()
        oneShotLocationManager?.delegate = nil
        oneShotLocationManager = nil
        
        if let completion = oneShotCompletion {
            completion(.failure(.timeout))
            oneShotCompletion = nil
        }
    }
    
    private func handleBasicPermissionTimeout() {
        log("Basic location permission request timed out", level: "warning")
        
        if let completion = basicLocationPermissionCompletion {
            completion(LocationPermissionResult.timeout())
            cleanupPermissionRequest()
        }
    }
    
    private func handleBackgroundPermissionTimeout() {
        log("Background location permission request timed out", level: "warning")
        
        if let completion = backgroundLocationPermissionCompletion {
            completion(LocationPermissionResult.timeout())
            cleanupPermissionRequest()
        }
    }
    
    private func cleanupPermissionRequest() {
        permissionTimeoutTimer?.invalidate()
        permissionTimeoutTimer = nil
        basicLocationPermissionCompletion = nil
        backgroundLocationPermissionCompletion = nil
        permissionLocationManager?.delegate = nil
        permissionLocationManager = nil
    }
    
    private func cleanupOneShotRequest() {
        oneShotTimeoutTimer?.invalidate()
        oneShotTimeoutTimer = nil
        oneShotCompletion = nil
        oneShotLocationManager?.stopUpdatingLocation()
        oneShotLocationManager?.delegate = nil
        oneShotLocationManager = nil
    }
    
    // MARK: - Logging Helper
    
    private func log(_ message: String, level: String = "debug") {
        delegate?.log("[LocationManager] \(message)", level: level)
    }
}

// MARK: - CLLocationManagerDelegate
extension LocationManager: CLLocationManagerDelegate {
    
    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = LocationAuthorizationStatus.from(manager.authorizationStatus)
        log("Authorization changed to: \(status.asString)", level: "info")
        
        // Handle basic location permission completion
        if let completion = basicLocationPermissionCompletion {
            switch status {
            case .authorizedAlways, .authorizedWhenInUse:
                log("Basic location permission granted", level: "success")
                completion(LocationPermissionResult.success(status: status))
                cleanupPermissionRequest()
                
            case .denied, .restricted:
                log("Basic location permission denied/restricted", level: "error")
                completion(LocationPermissionResult.failure(
                    status: status,
                    error: "Location permission denied"
                ))
                cleanupPermissionRequest()
                
            case .notDetermined:
                log("Still waiting for user decision...", level: "debug")
            }
        }
        
        // Handle background location permission completion
        if let completion = backgroundLocationPermissionCompletion {
            switch status {
            case .authorizedAlways:
                log("Background location permission granted", level: "success")
                completion(LocationPermissionResult.success(status: status))
                cleanupPermissionRequest()
                
            case .denied, .restricted:
                log("Background location permission denied/restricted", level: "error")
                completion(LocationPermissionResult.failure(
                    status: status,
                    error: "Background location permission denied"
                ))
                cleanupPermissionRequest()
                
            case .authorizedWhenInUse:
                log("User declined Always but kept When-In-Use", level: "warning")
                completion(LocationPermissionResult.failure(
                    status: .authorizedWhenInUse,
                    error: "User declined Always permission"
                ))
                cleanupPermissionRequest()
                
            case .notDetermined:
                log("Unexpected notDetermined during Always request", level: "error")
                completion(LocationPermissionResult.failure(
                    status: .notDetermined,
                    error: "Unexpected permission state"
                ))
                cleanupPermissionRequest()
            }
        }
        
        // Handle one-shot location request after permission granted
        if manager == oneShotLocationManager {
            if status.hasBasicLocation {
                log("Permission granted, starting location updates", level: "debug")
                // Location updates already started, will get callback soon
            } else if status == .denied || status == .restricted {
                log("Permission denied for one-shot request", level: "error")
                oneShotCompletion?(.failure(.permissionDenied))
                cleanupOneShotRequest()
            }
        }
    }
    
    public func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        log("Received \(locations.count) location update(s)", level: "debug")
        
        // Handle one-shot location request
        if manager == oneShotLocationManager {
            guard let location = locations.last else {
                log("No location in update", level: "error")
                return
            }
            
            // Validate accuracy
            guard location.horizontalAccuracy >= 0 else {
                log("Invalid location accuracy: \(location.horizontalAccuracy)", level: "warning")
                return
            }
            
            let locationData = LocationData(from: location)
            log("Location obtained: \(locationData.latitude), \(locationData.longitude) (±\(locationData.accuracy)m)", level: "success")
            
            oneShotCompletion?(.success(locationData))
            cleanupOneShotRequest()
        }
    }
    
    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        log("Location manager failed: \(error.localizedDescription)", level: "error")
        
        // Handle one-shot location failure
        if manager == oneShotLocationManager {
            oneShotCompletion?(.failure(.internalError(error.localizedDescription)))
            cleanupOneShotRequest()
        }
    }
    
    // iOS < 14 compatibility
    public func locationManager(
        _ manager: CLLocationManager,
        didChangeAuthorization status: CLAuthorizationStatus
    ) {
        log("(legacy) didChangeAuthorization -> forwarding", level: "debug")
        self.locationManagerDidChangeAuthorization(manager)
    }
}
