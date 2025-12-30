//
//  LocationModels.swift
//  Pods
//
//  Created by admin on 6/11/25.
//

import Foundation
import CoreLocation

// MARK: - Location Authorization Status

public enum LocationAuthorizationStatus {
    case notDetermined
    case restricted
    case denied
    case authorizedWhenInUse
    case authorizedAlways
    
    
    var asString: String {
        switch self {
        case .notDetermined: return "not_determined"
        case .restricted: return "restricted"
        case .denied: return "denied"
        case .authorizedWhenInUse: return "authorized_when_in_use"
        case .authorizedAlways: return "authorized_always"
        }
    }
    
    var canRequestBasicLocation: Bool {
        switch self {
        case .notDetermined, .authorizedWhenInUse, .authorizedAlways:
            return true
        case .denied, .restricted:
            return false
        }
    }
    
    var canRequestBackgroundLocation: Bool {
        switch self {
        case .notDetermined, .authorizedWhenInUse, .authorizedAlways:
            return true
        case .denied, .restricted:
            return false
        }
    }
    
    var hasBasicLocation: Bool {
        switch self {
        case .authorizedWhenInUse, .authorizedAlways:
            return true
        default:
            return false
        }
    }
    
    var hasBackgroundLocation: Bool {
        return self == .authorizedAlways
    }
    
    static func from(_ clStatus: CLAuthorizationStatus) ->  LocationAuthorizationStatus {
        switch clStatus {
        case .notDetermined:
            return .notDetermined
        case .restricted:
            return .restricted
        case .denied:
            return .denied
        case .authorizedAlways:
            return .authorizedAlways
        case .authorizedWhenInUse:
            return .authorizedWhenInUse
        @unknown default: return .denied
        }
    }
}

// MARK: - Location Data
public struct LocationData {
    let latitude: Double
    let longitude: Double
    let accuracy: Double
    let altitude: Double
    let heading: Double
    let speed: Double
    let timestamp: Int64
    let isFromMockProvider: Bool
    let altitudeAccuracy: Double?
    
    init(from location: CLLocation) {
        self.latitude = location.coordinate.latitude
        self.longitude = location.coordinate.longitude
        self.accuracy = location.horizontalAccuracy
        self.altitude = location.altitude
        self.heading = location.course
        self.speed = location.speed
        self.timestamp = Int64(location.timestamp.timeIntervalSince1970 * 1000)
        self.isFromMockProvider = false
        
        if #available(iOS 13.4, *) {
            self.altitudeAccuracy = location.verticalAccuracy >= 0 ? location.verticalAccuracy : nil
        } else {
            self.altitudeAccuracy = nil
        }
    }
    
    var asDictionary: [String: Any] {
        var dict: [String: Any] = [
            "latitude": latitude,
            "longitude": longitude,
            "accuracy": accuracy,
            "altitude": altitude,
            "heading": heading,
            "speed": speed,
            "timestamp": timestamp,
            "isFromMockProvider": isFromMockProvider,
        ]
        
        if let altAccuracy = altitudeAccuracy {
            dict["altitudeAccuracy"] = altAccuracy
        }
        
        return dict
    }
}


// MARK: - Location Permission Result
public struct LocationPermissionResult {
    let granted: Bool
    let status: LocationAuthorizationStatus
    let canAskAgain: Bool
    let error: String?
    
    var asDictionary: [String: Any] {
        var dict: [String: Any] = [
            "granted": granted,
            "status": status.asString,
            "canAskAgain": canAskAgain,
        ]
        
        if let error = error {
            dict["error"] = error
        }
        
        return dict
    }
    
    static func success(status: LocationAuthorizationStatus) -> LocationPermissionResult {
        return LocationPermissionResult(
            granted: status.hasBasicLocation,
            status: status,
            canAskAgain: status == .notDetermined || status == .denied,
            error: nil
        )
    }
    
    static func failure(status: LocationAuthorizationStatus, error: String) -> LocationPermissionResult {
        return LocationPermissionResult(
            granted: false,
            status: status,
            canAskAgain: status == .notDetermined || status == .denied,
            error: error
        )
    }
    
    static func timeout() -> LocationPermissionResult {
        return LocationPermissionResult(
            granted: false,
            status: .notDetermined,
            canAskAgain: true,
            error: "Permission request timed out"
        )
    }
}


// MARK: - Location Info (for checkPermissions)
public struct LocationInfo {
    let hasBasicLocation: Bool
    let hasBackgroundLocation: Bool
    let locationServicesEnabled: Bool
    let canRequestBasicLocation: Bool
    let canRequestBackgroundLocation: Bool
    let status: LocationAuthorizationStatus
    
    
    var asDictionary: [String: Any] {
        return [
            "hasBasicLocation": hasBasicLocation,
            "hasBackgroundLocation": hasBackgroundLocation,
            "locationServicesEnabled": locationServicesEnabled,
            "canRequestBasicLocation": canRequestBasicLocation,
            "canRequestBackgroundLocation": canRequestBackgroundLocation,
            "status": status.asString,
        ]
    }
    
    static func current() -> LocationInfo {
        let manager = CLLocationManager()
        let status = LocationAuthorizationStatus.from(manager.authorizationStatus)
        
        return LocationInfo(
            hasBasicLocation: status.hasBasicLocation,
            hasBackgroundLocation: status.hasBackgroundLocation,
            locationServicesEnabled: CLLocationManager.locationServicesEnabled(),
            canRequestBasicLocation: status.canRequestBasicLocation,
            canRequestBackgroundLocation: status.canRequestBackgroundLocation,
            status: status
        )
    }
}


// MARK: - Location Error
public enum LocationError: Error {
    case permissionDenied
    case servicesDisabled
    case timeout
    case locationUnavailable
    case internalError(String)
    
    var message: String {
        switch self {
        case .permissionDenied:
            return "Location permission denied"
        case .servicesDisabled:
            return "Location services disabled"
        case .timeout:
            return "Location request timed out"
        case .locationUnavailable:
            return "Location currently unavailable"
        case .internalError(let msg):
            return msg
        }
    }
}
