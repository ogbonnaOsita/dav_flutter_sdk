import AVFoundation
import BackgroundTasks
import CoreLocation
import Flutter
import MobileCoreServices
import ObjectiveC
import Photos
import PhotosUI
import UIKit
import UniformTypeIdentifiers
import UserNotifications

public class DavFlutterSdkPlugin: NSObject, FlutterPlugin, MediaPickerManagerDelegate, LocationManagerDelegate {

    private var isInitialized = false
    private var config: [String: Any]?
    private var settings: [String: Any]?
    private let bgTaskManager = BGTaskManager.shared
    private var methodChannel: FlutterMethodChannel?

    private let apiClient = ApiClient()

    // MARK: - Media Picker Manager
    private lazy var mediaPickerManager: MediaPickerManager = {
        let manager = MediaPickerManager()
        manager.delegate = self
        return manager
    }()
    
    // MARK: Location Manager
    private lazy var locationManager: LocationManager = {
        let manager = LocationManager()
        manager.delegate = self
        return manager
    }()

    // MARK: Register Function
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "dav_flutter_sdk",
            binaryMessenger: registrar.messenger()
        )
        let instance = DavFlutterSdkPlugin()
        instance.methodChannel = channel
        registrar.addMethodCallDelegate(instance, channel: channel)

        // Set method channel in BGTaskManager for log forwarding
        BGTaskManager.shared.setMethodChannel(channel)

        // Set up method handlers for events from Swift to Flutter
        BGTaskManager.shared.setEventHandler { method, arguments in
            DispatchQueue.main.async {
                channel.invokeMethod(method, arguments: arguments)
            }
        }

        // set up notification center delegate
        UNUserNotificationCenter.current().delegate = instance
        instance.bgTaskManager.infoLog("Notification center delegate set")

        // Log initialization
        BGTaskManager.shared.infoLog("DAV Flutter SDK Plugin registered successfully")

        instance.bgTaskManager.registerBackgroundTasks()

        // Check and resume verification on app startup
        instance.checkAndResumeVerification()
    }

    private func checkAndResumeVerification() {
        // Check if we need to resume an active verification process
        if UserDefaults.standard.bool(forKey: "VERIFICATION_IS_ACTIVE") {
            bgTaskManager.infoLog(
                "Found active verification - validating with backend before resuming...")

            guard let referenceId = apiClient.getReferenceId() else {
                bgTaskManager.warningLog(
                    "No referenceId available for backend check - resuming without validation")
                performVerificationResume()
                return
            }

            // Fetch accountId if not stored
            var storedAccountId = apiClient.getAccountId()
            if storedAccountId == nil {
                bgTaskManager.infoLog("AccountId not stored locally - fetching from backend...")

                apiClient.fetchAccountInfo(referenceId: referenceId) { result in
                    if case .success(let accountResponse) = result {
                        let accountId = accountResponse.id
                        self.apiClient.setAccountId(accountId)
                        self.bgTaskManager.successLog("Fetched and stored accountId: \(accountId)")

                        // Now check backend status
                        self.checkBackendAndResume(referenceId: referenceId)
                    } else {
                        self.bgTaskManager.warningLog(
                            "Failed to fetch accountId from backend - resuming without validation")
                        // Resume anyway - network error shouldn't stop ongoing verification
                        self.performVerificationResume()
                    }
                }
            } else {
                // We have accountId - check backend directly
                checkBackendAndResume(referenceId: referenceId)
            }
        }
    }

    private func checkBackendAndResume(referenceId: String) {
        bgTaskManager.infoLog("Checking backend status before resuming...")

        apiClient.syncVerificationState(referenceId: referenceId) { shouldContinue in
            if shouldContinue {
                self.bgTaskManager.successLog("✓ Backend confirms verification should continue")
                self.performVerificationResume()
            } else {
                self.bgTaskManager.warningLog(
                    "⚠️ Backend status is terminal - stopping local verification")

                // Get the actual status for better messaging
                self.apiClient.getUserAccountStatus(referenceId: referenceId) { statusResult in
                    let status = (try? statusResult.get()) ?? "UNKNOWN"

                    self.bgTaskManager.infoLog("Backend status: \(status)")

                    // Stop verification (clear state)
                    UserDefaults.standard.set(false, forKey: "VERIFICATION_IS_ACTIVE")
                    self.apiClient.clearStoredIdentifiers()

                    // Notify Flutter with status-specific message
                    DispatchQueue.main.async {
                        let message: String
                        switch status.uppercased() {
                        case "VERIFIED":
                            message = "Verification completed successfully"
                        case "FAILED":
                            message = "Verification failed"
                        default:
                            message = "Verification is no longer active"
                        }

                        self.methodChannel?.invokeMethod(
                            "verification_stopped_remotely",
                            arguments: [
                                "event": "verification_stopped_remotely",
                                "reason": status.lowercased(),
                                "status": status.uppercased(),
                                "message": message,
                            ])
                    }
                }
            }
        }
    }

    private func performVerificationResume() {
        if bgTaskManager.continueVerification() {
            bgTaskManager.successLog("Successfully resumed verification process")

            // Notify Flutter that verification is active
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.methodChannel?.invokeMethod(
                    "verification_resumed",
                    arguments: self.bgTaskManager.getVerificationStatus()
                )
            }
        } else {
            bgTaskManager.warningLog("Could not resume verification - may have timed out")
        }
    }

    /// Shows a local notification to inform user about verification events
    /// This ensures user sees feedback even if Flutter is not ready yet
    private func showDeviceSwitchNotification(title: String, body: String) {
        bgTaskManager.infoLog("Showing device switch notification: \(title)")

        let center = UNUserNotificationCenter.current()

        // Check authorization
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else {
                self.bgTaskManager.warningLog(
                    "Notification permission not authorized - notification skipped")
                return
            }

            // Create notification content
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            content.categoryIdentifier = "DAV_VERIFICATION"

            // Create request with immediate trigger
            let request = UNNotificationRequest(
                identifier: "device_switch_\(UUID().uuidString)",
                content: content,
                trigger: nil  // nil = show immediately
            )

            // Add notification
            center.add(request) { error in
                if let error = error {
                    self.bgTaskManager.errorLog(
                        "Failed to show notification: \(error.localizedDescription)")
                } else {
                    self.bgTaskManager.successLog("Device switch notification shown successfully")
                }
            }
        }
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        bgTaskManager.debugLog("Received method call: \(call.method)")

        switch call.method {

        // MARK: Existing methods
        case "initialize":
            guard let args = call.arguments as? [String: Any] else {
                let errorMsg = "Invalid arguments for initialize"
                bgTaskManager.errorLog(errorMsg)
                result(FlutterError(code: "INVALID_ARGUMENTS", message: errorMsg, details: nil))
                return
            }

            // Extract referenceId from userInformation
            if let userInfo = args["userInformation"] as? [String: Any],
                let newReferenceId = userInfo["userRefId"] as? String
            {

                bgTaskManager.infoLog("Initialize called with userRefId: \(newReferenceId)")

                // Check for account switch if local verification is active
                if UserDefaults.standard.bool(forKey: "VERIFICATION_IS_ACTIVE") {
                    if let storedReferenceId = apiClient.getReferenceId(),
                        storedReferenceId != newReferenceId
                    {

                        bgTaskManager.warningLog("⚠️ Account switch detected!")
                        bgTaskManager.warningLog("   Stored: \(storedReferenceId)")
                        bgTaskManager.warningLog("   New: \(newReferenceId)")
                        bgTaskManager.warningLog("   Stopping verification for old account...")

                        // Stop the verification
                        bgTaskManager.stopVerification()

                        // Clear identifiers
                        apiClient.clearStoredIdentifiers()

                        // Show native notification to inform user
                        self.showDeviceSwitchNotification(
                            title: "Verification Stopped",
                            body:
                                "Your verification was stopped because you switched to a different account."
                        )

                        // Notify Flutter
                        DispatchQueue.main.async {
                            self.methodChannel?.invokeMethod(
                                "verification_stopped",
                                arguments: [
                                    "event": "verification_stopped",
                                    "reason": "account_switched",
                                    "message":
                                        "Verification stopped because you switched to a different account",
                                    "oldAccount": storedReferenceId,
                                    "newAccount": newReferenceId,
                                ])
                        }

                        bgTaskManager.successLog(
                            "✓ Old verification cleared - ready for new account")
                    } else {
                        bgTaskManager.successLog(
                            "✓ Same account detected (\(newReferenceId)) - continuing with existing verification"
                        )
                        // ✅ FIX: Actually resume the verification process
                        self.bgTaskManager.infoLog("Resuming verification for existing account...")
                        self.performVerificationResume()
                    }
                } else {
                    bgTaskManager.debugLog(
                        "No local verification active - checking backend for pending verification..."
                    )

                    // Check if there's a stored accountId from a previous verification on this device
                    let previousAccountId = apiClient.getAccountId()

                    // NEW: Check if backend has pending verification for this account
                    // This handles the case of a new device login with existing verification
                    apiClient.fetchAccountInfo(referenceId: newReferenceId) { accountResult in
                        if case .success(let accountResponse) = accountResult,
                            let backendStatus = accountResponse.status
                        {
                            let backendId = accountResponse.id

                            self.bgTaskManager.infoLog(
                                "Backend account status: \(backendStatus), id: \(backendId)")
                            self.bgTaskManager.infoLog(
                                "Previous accountId on this device: \(previousAccountId ?? "nil")")

                            // Only fail backend verification if:
                            // 1. Backend has PENDING status
                            // 2. There's NO previous accountId stored (meaning verification wasn't started here)
                            //    OR the backend accountId is DIFFERENT from what we have stored
                            if backendStatus.uppercased() == "PENDING" {
                                // Check if this verification was started on THIS device
                                let isVerificationFromThisDevice = (previousAccountId == backendId)

                                if !isVerificationFromThisDevice {
                                    self.bgTaskManager.warningLog(
                                        "⚠️ Backend has PENDING verification for this account!")
                                    self.bgTaskManager.warningLog(
                                        "   This is a new device login with existing verification")
                                    self.bgTaskManager.warningLog(
                                        "   Previous accountId: \(previousAccountId ?? "nil"), Backend accountId: \(backendId)"
                                    )
                                    self.bgTaskManager.warningLog(
                                        "   Failing the backend verification...")

                                    // Fail the backend verification
                                    self.apiClient.updateVerificationStatus(
                                        accountId: backendId,
                                        status: "FAILED",
                                        duration: 0,
                                        startTime: "",
                                        endTime: ""
                                    ) { success in
                                        if success {
                                            self.bgTaskManager.successLog(
                                                "Successfully failed pending verification on backend"
                                            )
                                        } else {
                                            self.bgTaskManager.errorLog(
                                                "Failed to update backend verification status")
                                        }
                                    }

                                    // Show native notification to inform user
                                    self.showDeviceSwitchNotification(
                                        title: "Verification Cancelled",
                                        body:
                                            "Your previous verification was cancelled because you logged in on a new device. You can start a new verification if needed."
                                    )

                                    // Notify Flutter
                                    DispatchQueue.main.async {
                                        self.methodChannel?.invokeMethod(
                                            "verification_failed_on_backend",
                                            arguments: [
                                                "event": "verification_failed_on_backend",
                                                "reason": "device_switch",
                                                "message":
                                                    "Existing verification was cancelled because you logged in on a new device",
                                                "referenceId": newReferenceId,
                                            ])
                                    }
                                } else {
                                    self.bgTaskManager.infoLog(
                                        "✓ PENDING verification found, but it was started on THIS device - allowing to continue"
                                    )
                                    self.bgTaskManager.infoLog(
                                        "   AccountId matches: \(backendId) = \(previousAccountId ?? "nil")"
                                    )
                                }
                            }

                            // Store accountId for future use
                            self.apiClient.setAccountId(backendId)
                            self.bgTaskManager.infoLog(
                                "Stored accountId from backend: \(backendId)")
                        } else {
                            self.bgTaskManager.warningLog(
                                "Could not fetch account info from backend")
                        }
                    }
                }

                // Store new referenceId
                apiClient.setReferenceId(newReferenceId)
                bgTaskManager.infoLog("Stored new referenceId: \(newReferenceId)")
            } else {
                bgTaskManager.warningLog(
                    "No userRefId provided in initialize - cannot perform conflict checks")
            }

            // Continue with basic initialization
            config = args
            isInitialized = true

            if let backendUpdateUrl = args["backendUpdateUrl"] as? String, !backendUpdateUrl.isEmpty
            {
                UserDefaults.standard.set(backendUpdateUrl, forKey: "BACKEND_UPDATE_URL")
                bgTaskManager.infoLog("Backend update URL stored: \(backendUpdateUrl)")
            } else {
                bgTaskManager.warningLog("No backendUpdateUrl provided in initialization")
            }

            if let clientKey = args["clientKey"] as? String, !clientKey.isEmpty {
                UserDefaults.standard.set(clientKey, forKey: "API_KEY")
                bgTaskManager.infoLog("API key stored successfully")
            } else if let userInfo = args["userInformation"] as? [String: Any],
                let clientKey = userInfo["clientKey"] as? String, !clientKey.isEmpty
            {
                UserDefaults.standard.set(clientKey, forKey: "API_KEY")
                bgTaskManager.infoLog("API key stored from userInformation")
            } else {
                bgTaskManager.warningLog("No API key provided in initialization")
            }

            if let notification = args["notification"] as? [String: Any] {
                if let notificationData = try? JSONSerialization.data(
                    withJSONObject: notification, options: []),
                    let notificationString = String(data: notificationData, encoding: .utf8)
                {
                    UserDefaults.standard.set(notificationString, forKey: "NOTIFICATION_CONFIG")
                    bgTaskManager.infoLog("Notification config stored successfully")
                }
            } else {
                bgTaskManager.warningLog("No notification config provided")
            }

            bgTaskManager.successLog("Plugin initialized successfully")
            result(nil)

        case "continueVerification":
            bgTaskManager.infoLog("Attempting to continue verification")
            let continued = bgTaskManager.continueVerification()
            result(continued)

        case "checkAndResumeVerification":
            bgTaskManager.infoLog("Checking for active verification")
            checkAndResumeVerification()
            result(true)

        case "setVerificationSettings":
            guard isInitialized else {
                let errorMsg = "Plugin is not initialized"
                bgTaskManager.errorLog(errorMsg)
                result(FlutterError(code: "NOT_INITIALIZED", message: errorMsg, details: nil))
                return
            }
            guard let args = call.arguments as? [String: Any] else {
                let errorMsg = "Invalid arguments for verification settings"
                bgTaskManager.errorLog(errorMsg)
                result(FlutterError(code: "INVALID_ARGUMENTS", message: errorMsg, details: nil))
                return
            }
            settings = args
            bgTaskManager.infoLog("Verification settings updated")
            result(nil)

        case "isInitialized":
            bgTaskManager.debugLog("isInitialized check: \(isInitialized)")
            result(isInitialized)

        case "getGoogleMapsApiKey":
            let apiKey = Bundle.main.object(forInfoDictionaryKey: "GoogleMapsApiKey") as? String
            if let apiKey = apiKey {
                bgTaskManager.debugLog("Retrieved Google Maps API key")
                result(apiKey)
            } else {
                let errorMsg = "Google Maps API key not found in Info.plist"
                bgTaskManager.warningLog(errorMsg)
                result(
                    FlutterError(
                        code: "NOT_FOUND",
                        message: errorMsg,
                        details:
                            "Make sure you have added 'GoogleMapsApiKey' to your Info.plist file."
                    )
                )
            }

        case "startVerification":
            guard let args = call.arguments as? [String: Any],
                let accountData = args["account"] as? String,
                let settingsData = args["settings"] as? String
            else {
                let errorMsg = "Invalid arguments for startVerification"
                bgTaskManager.errorLog(errorMsg)
                result(FlutterError(code: "INVALID_ARGS", message: errorMsg, details: nil))
                return
            }

            do {
                guard let jsonData = accountData.data(using: .utf8),
                    let accountDict = try JSONSerialization.jsonObject(with: jsonData)
                        as? [String: Any]
                else {
                    throw NSError(
                        domain: "com.dav",
                        code: 1001,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid account data format"]
                    )
                }

                // Validate required "id"
                if accountDict["id"] is String {
                    // ok
                } else if accountDict["id"] is NSNumber {
                    bgTaskManager.warningLog("Account ID is a number, will be converted to string")
                } else {
                    bgTaskManager.errorLog("Account has ID field with invalid type or missing ID")
                    result(
                        FlutterError(
                            code: "INVALID_ACCOUNT",
                            message: "Account data missing required ID field or has invalid type",
                            details: nil
                        )
                    )
                    return
                }

                bgTaskManager.infoLog("Starting verification process")

                // Persist for background access
                UserDefaults.standard.set(accountData, forKey: "ACCOUNT_KEY")
                UserDefaults.standard.set(settingsData, forKey: "VERIFICATION_SETTINGS_KEY")

                // Reset verification state
                UserDefaults.standard.set(0, forKey: "COVERED_DURATION")
                UserDefaults.standard.set(false, forKey: "IS_IN_GEOFENCE")
                UserDefaults.standard.removeObject(forKey: "ENTRY_TIME")

                // Ensure location permissions
                ensureLocationPermissions {
                    self.bgTaskManager.startVerification()
                    result(true)
                }
            } catch {
                bgTaskManager.errorLog(
                    "Failed to validate account data: \(error.localizedDescription)")
                result(
                    FlutterError(
                        code: "VALIDATION_FAILED",
                        message: error.localizedDescription,
                        details: nil
                    )
                )
            }

        case "stopVerification":
            bgTaskManager.infoLog("Stopping verification process")
            bgTaskManager.stopVerification()
            result(true)

        // MARK: - IMPROVED Location Permission Implementation
        case "requestLocationPermission":
            bgTaskManager.infoLog("Requesting When-In-Use location permission")
            locationManager.requestBasicLocationPermission { permissionResult in
                result(permissionResult.asDictionary)
            }

        case "requestBackgroundLocationPermission":
            bgTaskManager.infoLog("Requesting Always location permission")
            locationManager.requestBackgroundLocationPermission { permissionResult in
                result(permissionResult.asDictionary)
            }

        case "getVerificationStatus":
            let status = bgTaskManager.getVerificationStatus()
            bgTaskManager.debugLog("Returning verification status")
            result(status)

        case "scheduleBackendUpdateRetry":
            guard isInitialized else {
                let errorMsg = "Plugin is not initialized"
                bgTaskManager.errorLog(errorMsg)
                result(FlutterError(code: "NOT_INITIALIZED", message: errorMsg, details: nil))
                return
            }
            bgTaskManager.infoLog("Scheduling backend update retry")
            bgTaskManager.scheduleRetryForPendingUpdates()
            result(true)

        case "isNativeVerificationActive":
            let isActive = UserDefaults.standard.bool(forKey: "VERIFICATION_IS_ACTIVE")
            bgTaskManager.debugLog("Native verification active check: \(isActive)")
            result(isActive)

        // MARK: Camera and Picker
        case "openCamera":
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid CameraOptions", details: nil))
                return
            }
            
            let options = ImagePickerOptions.from(arguments: args)
            
            mediaPickerManager.openCamera(options: options) { cameraResult in
                switch cameraResult {
                case .success(let image):
                    result(image)
                case .failure(let error):
                    result(FlutterError(code: "CAMERA_ERROR", message: error.asString, details: nil))
                }
            }

        case "openImagePicker":
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid PickerOptions", details: nil))
                return
            }
            
            let selectionLimit = (args["selectionLimit"] as? NSNumber)?.intValue ?? 1
            let options = ImagePickerOptions.from(arguments: args)
            
            mediaPickerManager.openImagePicker(
                selectionLimit: selectionLimit,
                options: options
            ) { pickerResult in
                switch pickerResult {
                case .success(let images):
                    result(images)
                case .failure(let error):
                    result(FlutterError(code: "PICKER_ERROR", message: error.asString, details: nil))
                }
            }

        case "requestCameraPermission":
            mediaPickerManager.requestCameraPermission { granted in
                result(granted)
            }

        case "checkCameraPermission":
            result(mediaPickerManager.checkCameraPermission())

        case "requestPhotoLibraryPermission":
            mediaPickerManager.requestPhotoLibraryPermission { granted in
                result(granted)
            }

        case "checkPhotoLibraryPermission":
            result(mediaPickerManager.checkPhotoLibraryPermission())

        // MARK: Location (one-shot and services)
        case "getCurrentLocation":
            locationManager.getCurrentLocation { locationResult in
                switch locationResult {
                case .success(let locationData):
                    result(locationData.asDictionary)
                case .failure(let error):
                    result(FlutterError(
                        code: "LOCATION_ERROR",
                        message: error.message,
                        details: nil
                    ))
                }
            }

        case "isLocationServicesEnabled":
            result(locationManager.isLocationServicesEnabled())
            
        // MARK: Notifications and permissions summary
        case "requestNotificationPermission":
            let center = UNUserNotificationCenter.current()
            center.requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in
                center.getNotificationSettings { settings in
                    let mapped = self.mapNotificationSettings(settings)
                    result(mapped)
                }
            }

        case "startVerificationWithAccount":
            handleStartVerificationWithAccount(call, result: result)

        case "fetchAccountInfo":
            handleFetchAccountInfo(call, result: result)

        case "getUserAccountStatus":
            handleGetUserAccountStatus(call, result: result)

        case "reverseGeocode":
            handleReverseGeocode(call, result: result)

        case "getPlaceFromPlaceId":
            handleGetPlaceFromPlaceId(call, result: result)
        case "placeAutocomplete":
            handlePlaceAutocomplete(call, result: result)

        case "syncVerificationState":
            handleSyncVerificationState(call, result: result)

        case "checkPermissions":
            let locationInfo = locationManager.getLocationInfo()
            
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                let notif = self.mapNotificationSettings(settings)

                // Determine if notification permission can be requested
                let canRequestNotifications: Bool
                let notificationStatus: String

                switch settings.authorizationStatus {
                case .notDetermined:
                    canRequestNotifications = true
                    notificationStatus = "not_determined"
                case .denied:
                    canRequestNotifications = false
                    notificationStatus = "permanently_denied"
                case .authorized, .provisional:
                    canRequestNotifications = true
                    notificationStatus = "authorized"
                case .ephemeral:
                    canRequestNotifications = true
                    notificationStatus = "ephemeral"
                @unknown default:
                    canRequestNotifications = false
                    notificationStatus = "unknown"
                }

                var missing: [String] = []
                if !locationInfo.hasBasicLocation {
                    missing.append("location")
                }
                if !locationInfo.hasBackgroundLocation && locationInfo.hasBasicLocation {
                    missing.append("background_location")
                }
                if !(notif["granted"] as? Bool ?? false) {
                    missing.append("notifications")
                }
                if !locationInfo.locationServicesEnabled {
                    missing.append("location_services")
                }

                let allGranted = missing.isEmpty
                let permissionsStatus: [String: Any] = [
                    "location": locationInfo.asDictionary,
                    "notifications": [
                        "enabled": notif["granted"] ?? false,
                        "canRequest": canRequestNotifications,
                        "status": notificationStatus,
                        "alert": notif["alert"] ?? false,
                        "badge": notif["badge"] ?? false,
                        "sound": notif["sound"] ?? false,
                    ],
                    "missingPermissions": missing,
                    "allPermissionsGranted": allGranted,
                ]
                result(permissionsStatus)
            }

        case "openAppSettings":
            if let url = URL(string: UIApplication.openSettingsURLString),
                UIApplication.shared.canOpenURL(url)
            {
                UIApplication.shared.open(url, options: [:]) { success in
                    result(success)
                }
            } else {
                result(false)
            }

        default:
            let errorMsg = "Method '\(call.method)' not implemented"
            bgTaskManager.warningLog(errorMsg)
            result(FlutterError(code: "UNIMPLEMENTED", message: errorMsg, details: nil))
        }
    }

    // MARK: - Helpers
    private func ensureLocationPermissions(completion: @escaping () -> Void) {
        locationManager.ensureLocationPermissions(completion: completion)
    }


    private func topViewController(
        controller: UIViewController? = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?.rootViewController
    ) -> UIViewController? {
        if let nav = controller as? UINavigationController {
            return topViewController(controller: nav.visibleViewController)
        }
        if let tab = controller as? UITabBarController, let selected = tab.selectedViewController {
            return topViewController(controller: selected)
        }
        if let presented = controller?.presentedViewController {
            return topViewController(controller: presented)
        }
        return controller
    }

    private func mapNotificationSettings(_ settings: UNNotificationSettings) -> [String: Any] {
        let statusMap: String = {
            switch settings.authorizationStatus {
            case .notDetermined: return "not_determined"
            case .denied: return "denied"
            case .authorized: return "authorized"
            case .provisional: return "provisional"
            case .ephemeral: return "ephemeral"
            @unknown default: return "unknown"
            }
        }()
        return [
            "granted": settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
                || settings.authorizationStatus == .ephemeral,
            "status": statusMap,
            "alert": settings.alertSetting == .enabled,
            "badge": settings.badgeSetting == .enabled,
            "sound": settings.soundSetting == .enabled,
            "canAskAgain": settings.authorizationStatus == .notDetermined,
        ]
    }

    private func buildImageResult(
        from info: [UIImagePickerController.InfoKey: Any],
        quality: CGFloat?,
        maxW: CGFloat?,
        maxH: CGFloat?,
        includeBase64: Bool
    ) -> [String: Any]? {
        guard let image = info[.originalImage] as? UIImage else { return nil }

        let targetSize: CGSize = {
            var w = image.size.width
            var h = image.size.height
            if let maxW = maxW, w > maxW {
                let ratio = maxW / w
                w = maxW
                h = h * ratio
            }
            if let maxH = maxH, h > maxH {
                let ratio = maxH / h
                h = maxH
                w = w * ratio
            }
            return CGSize(width: max(1, w), height: max(1, h))
        }()

        let resizedImage: UIImage = {
            if targetSize != image.size {
                UIGraphicsBeginImageContextWithOptions(targetSize, false, 1.0)
                image.draw(in: CGRect(origin: .zero, size: targetSize))
                let newImg = UIGraphicsGetImageFromCurrentImageContext()
                UIGraphicsEndImageContext()
                return newImg ?? image
            }
            return image
        }()

        let q = quality ?? 0.9
        guard let jpegData = resizedImage.jpegData(compressionQuality: max(0.0, min(1.0, q))) else {
            return nil
        }

        let fileName = "IMG_\(Int(Date().timeIntervalSince1970)).jpg"
        let tmpURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(fileName)
        do { try jpegData.write(to: tmpURL) } catch { return nil }

        var res: [String: Any] = [
            "uri": tmpURL.absoluteString,
            "width": Int(resizedImage.size.width),
            "height": Int(resizedImage.size.height),
            "fileSize": jpegData.count,
            "fileName": fileName,
            "type": "image/jpeg",
        ]
        if includeBase64 {
            res["base64"] = jpegData.base64EncodedString()
        }
        return res
    }

    private func handleFetchAccountInfo(_ call: FlutterMethodCall, result: @escaping FlutterResult)
    {
        guard let args = call.arguments as? [String: Any],
            let referenceId = args["referenceId"] as? String
        else {
            result(
                FlutterError(
                    code: "INVALID_ARGS",
                    message: "Missing referenceId",
                    details: nil
                ))
            return
        }

        bgTaskManager.infoLog("Fetching account info for: \(referenceId)")

        apiClient.fetchAccountInfo(referenceId: referenceId) { apiResult in
            switch apiResult {
            case .success(let account):
                DispatchQueue.main.async {
                    result([
                        "id": account.id,
                        "referenceId": account.referenceId ?? "",
                        "email": account.email ?? "",
                        "phoneNumber": account.phoneNumber ?? "",
                        "firstname": account.firstname ?? "",
                        "lastname": account.lastname ?? "",
                        "status": account.status ?? "",
                        "latitude": account.latitude ?? 0.0,
                        "longitude": account.longitude ?? 0.0,
                    ])
                }

            case .failure(let error):
                DispatchQueue.main.async {
                    result(
                        FlutterError(
                            code: "FETCH_FAILED",
                            message: error.localizedDescription,
                            details: nil
                        ))
                }
            }
        }
    }

    private func handleGetUserAccountStatus(
        _ call: FlutterMethodCall, result: @escaping FlutterResult
    ) {
        guard let args = call.arguments as? [String: Any],
            let referenceId = args["referenceId"] as? String
        else {
            result(
                FlutterError(
                    code: "INVALID_ARGS",
                    message: "Missing referenceId",
                    details: nil
                ))
            return
        }

        bgTaskManager.infoLog("Fetching account status for: \(referenceId)")

        apiClient.getUserAccountStatus(referenceId: referenceId) { apiResult in
            switch apiResult {
            case .success(let status):
                DispatchQueue.main.async {
                    result(status)
                }

            case .failure:
                // Return NOT_STARTED on error rather than failing
                DispatchQueue.main.async {
                    result("NOT_STARTED")
                }
            }
        }
    }

    private func handleReverseGeocode(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
            let latitude = args["latitude"] as? Double,
            let longitude = args["longitude"] as? Double
        else {
            result(
                FlutterError(
                    code: "INVALID_ARGS",
                    message: "Missing latitude or longitude",
                    details: nil
                ))
            return
        }

        bgTaskManager.infoLog("Reverse geocoding: \(latitude), \(longitude)")

        apiClient.reverseGeocode(latitude: latitude, longitude: longitude) { apiResult in
            switch apiResult {
            case .success(let address):
                DispatchQueue.main.async {
                    result([
                        "streetNumber": address.streetNumber,
                        "route": address.route,
                        "administrativeAreaLevel2": address.administrativeAreaLevel2,
                        "administrativeAreaLevel1": address.administrativeAreaLevel1,
                        "neighborhood": address.neighborhood,
                        "country": address.country,
                        "latitude": address.latitude,
                        "longitude": address.longitude,
                    ])
                }

            case .failure(let error):
                DispatchQueue.main.async {
                    result(
                        FlutterError(
                            code: "GEOCODE_FAILED",
                            message: error.localizedDescription,
                            details: nil
                        ))
                }
            }
        }
    }

    private func handleGetPlaceFromPlaceId(
        _ call: FlutterMethodCall, result: @escaping FlutterResult
    ) {
        guard let args = call.arguments as? [String: Any],
            let placeId = args["placeId"] as? String
        else {
            result(
                FlutterError(
                    code: "INVALID_ARGS",
                    message: "Missing placeId",
                    details: nil
                ))
            return
        }

        bgTaskManager.infoLog("Getting place from ID: \(placeId)")

        apiClient.getPlaceFromPlaceId(placeId: placeId) { apiResult in
            switch apiResult {
            case .success(let address):
                DispatchQueue.main.async {
                    result([
                        "streetNumber": address.streetNumber,
                        "route": address.route,
                        "administrativeAreaLevel2": address.administrativeAreaLevel2,
                        "administrativeAreaLevel1": address.administrativeAreaLevel1,
                        "neighborhood": address.neighborhood,
                        "country": address.country,
                        "latitude": address.latitude,
                        "longitude": address.longitude,
                    ])
                }

            case .failure(let error):
                DispatchQueue.main.async {
                    result(
                        FlutterError(
                            code: "PLACE_FAILED",
                            message: error.localizedDescription,
                            details: nil
                        ))
                }
            }
        }
    }

    private func handlePlaceAutocomplete(
        _ call: FlutterMethodCall, result: @escaping FlutterResult
    ) {
        guard let args = call.arguments as? [String: Any],
            let input = args["input"] as? String
        else {
            result(FlutterError(code: "INVALID_ARGS", message: "Missing input", details: nil))
            return
        }
        let countries = args["countries"] as? [String]
        apiClient.placeAutocomplete(input: input, countries: countries) { apiResult in
            DispatchQueue.main.async {
                switch apiResult {
                case .success(let list):
                    result(list)
                case .failure(let error):
                    result(
                        FlutterError(
                            code: "AUTOCOMPLETE_ERROR", message: error.localizedDescription,
                            details: nil))
                }
            }
        }
    }

    private func handleSyncVerificationState(
        _ call: FlutterMethodCall, result: @escaping FlutterResult
    ) {
        guard let args = call.arguments as? [String: Any],
            let referenceId = args["referenceId"] as? String
        else {
            result(
                FlutterError(
                    code: "INVALID_ARGS",
                    message: "Missing referenceId",
                    details: nil
                ))
            return
        }

        bgTaskManager.infoLog("Syncing verification state for: \(referenceId)")

        apiClient.syncVerificationState(referenceId: referenceId) { shouldContinue in
            DispatchQueue.main.async {
                result([
                    "shouldContinue": shouldContinue,
                    "message": shouldContinue
                        ? "Verification should continue"
                        : "Verification completed on backend",
                ])
            }
        }
    }

    private func handleStartVerificationWithAccount(
        _ call: FlutterMethodCall,
        result: @escaping FlutterResult
    ) {
        guard let args = call.arguments as? [String: Any] else {
            result(FlutterError(code: "INVALID_ARGS", message: "Missing arguments", details: nil))
            return
        }

        // Extract data
        guard let accountData = args["account"] as? [String: Any],
            let addressData = args["address"] as? [String: Any]
        else {
            result(
                FlutterError(
                    code: "INVALID_ARGS",
                    message: "Missing account or address data",
                    details: nil
                ))
            return
        }

        let identityData = args["identity"] as? [String: Any]
        let customSettings = args["customSettings"] as? [String: Any]

        // Check location permissions first
        let locationManager = CLLocationManager()
        let authStatus = locationManager.authorizationStatus

        guard authStatus == .authorizedAlways || authStatus == .authorizedWhenInUse else {
            bgTaskManager.errorLog("Cannot start verification: Location permission not granted")
            result(
                FlutterError(
                    code: "PERMISSION_DENIED",
                    message: "Location permission is required",
                    details: nil
                ))
            return
        }

        bgTaskManager.infoLog("Starting verification with account creation")

        // Parse request data
        let accountRequest = AccountRequestData(
            referenceId: accountData["referenceId"] as? String,
            firstname: accountData["firstname"] as? String,
            lastname: accountData["lastname"] as? String,
            dateOfBirth: accountData["dateOfBirth"] as? String,
            phoneNumber: accountData["phoneNumber"] as? String,
            email: accountData["email"] as? String,
            gender: accountData["gender"] as? String,
            passportPath: accountData["passportPath"] as? String
        )

        let addressRequest = AddressRequestData(
            houseNumber: addressData["houseNumber"] as? String,
            streetName: addressData["streetName"] as? String,
            areaName: addressData["areaName"] as? String,
            lga: addressData["lga"] as? String,
            state: addressData["state"] as? String,
            nearestBusStop: addressData["nearestBusStop"] as? String,
            type: addressData["type"] as? String,
            latitude: (addressData["latitude"] as? NSNumber)?.doubleValue ?? 0.0,
            longitude: (addressData["longitude"] as? NSNumber)?.doubleValue ?? 0.0,
            housePicturePath: addressData["housePicturePath"] as? String,
            utilityBillPicturePath: addressData["utilityBillPicturePath"] as? String
        )

        let identityRequest: IdentityRequestData? = identityData.map {
            IdentityRequestData(
                idNumber: $0["idNumber"] as? String,
                idType: $0["idType"] as? String,
                idPicturePath: $0["idPicturePath"] as? String
            )
        }

        // Step 1: Create account via API
        bgTaskManager.infoLog("Creating account with backend...")

        apiClient.createAccount(
            accountRequest: accountRequest,
            addressRequest: addressRequest,
            identityRequest: identityRequest
        ) { [weak self] apiResult in
            guard let self = self else { return }

            switch apiResult {
            case .success(let accountResponse):
                self.bgTaskManager.successLog("Account created successfully: \(accountResponse.id)")

                // Step 2: Prepare account data for verification
                let account: [String: Any] = [
                    "id": accountResponse.id,
                    "referenceId": accountResponse.referenceId ?? "",
                    "email": accountResponse.email ?? "",
                    "phoneNumber": accountResponse.phoneNumber ?? "",
                    "firstname": accountResponse.firstname ?? "",
                    "lastname": accountResponse.lastname ?? "",
                    "latitude": accountResponse.latitude ?? addressRequest.latitude,
                    "longitude": accountResponse.longitude ?? addressRequest.longitude,
                ]

                // Convert to JSON string for storage
                guard
                    let accountJsonData = try? JSONSerialization.data(
                        withJSONObject: account,
                        options: []
                    ),
                    let accountJsonString = String(data: accountJsonData, encoding: .utf8)
                else {
                    result(
                        FlutterError(
                            code: "JSON_ERROR",
                            message: "Failed to serialize account data",
                            details: nil
                        ))
                    return
                }

                // Step 3: Prepare settings
                var settingsDict: [String: Any]

                if let custom = customSettings {
                    settingsDict = custom
                } else if let backendSettings = accountResponse.settings {
                    settingsDict = [
                        "verificationWindow": backendSettings.verificationWindow,
                        "verificationThreshold": backendSettings.verificationThreshold,
                        "bufferRadius": backendSettings.bufferRadius,
                    ]
                } else {
                    // Default settings
                    settingsDict = [
                        "verificationWindow": 1440 * 60000,  // 24 hours in ms
                        "verificationThreshold": 360 * 60000,  // 6 hours in ms
                        "bufferRadius": 100.0,
                    ]
                }

                guard
                    let settingsJsonData = try? JSONSerialization.data(
                        withJSONObject: settingsDict,
                        options: []
                    ),
                    let settingsJsonString = String(data: settingsJsonData, encoding: .utf8)
                else {
                    result(
                        FlutterError(
                            code: "JSON_ERROR",
                            message: "Failed to serialize settings data",
                            details: nil
                        ))
                    return
                }

                // Step 4: Store data
                UserDefaults.standard.set(accountJsonString, forKey: "ACCOUNT_KEY")
                UserDefaults.standard.set(settingsJsonString, forKey: "VERIFICATION_SETTINGS_KEY")

                // Reset verification state
                UserDefaults.standard.set(0, forKey: "COVERED_DURATION")
                UserDefaults.standard.set(false, forKey: "IS_IN_GEOFENCE")
                UserDefaults.standard.removeObject(forKey: "ENTRY_TIME")

                self.bgTaskManager.infoLog("Account data stored successfully")

                // Step 5: Start verification
                self.ensureLocationPermissions {
                    self.bgTaskManager.startVerification()

                    self.bgTaskManager.successLog(
                        "Complete verification flow started for account \(accountResponse.id)"
                    )

                    // Return success to Flutter
                    DispatchQueue.main.async {
                        result([
                            "accountId": accountResponse.id,
                            "status": accountResponse.status ?? "PENDING",
                            "success": true,
                        ])
                    }
                }

            case .failure(let error):
                self.bgTaskManager.errorLog(
                    "Account creation failed: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    result(
                        FlutterError(
                            code: "ACCOUNT_CREATION_FAILED",
                            message: error.localizedDescription,
                            details: nil
                        ))
                }
            }
        }
    }
}

// MARK: - Media Picker Manager Delegate Implementation
extension DavFlutterSdkPlugin {
    
    public func log(_ message: String, level: String) {
        bgTaskManager.logToFlutter(message, level: level)
    }
    
    func getTopViewController() -> UIViewController? {
        return topViewController()
    }
}
