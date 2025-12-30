//
//  BGTaskManager.swift
//  Pods
//
//  Created by Software on 02/05/2025.
//

import BackgroundTasks
import CoreLocation
import Flutter
import Foundation

@objc public class BGTaskManager: NSObject, CLLocationManagerDelegate {
    // Task Identifiers
    private static let refreshTaskIdentifier = "com.dav.refresh"
    private static let processingTaskIdentifier = "com.dav.processing"
    private static let updateRetryTaskIdentifier = "com.dav.updateRetry"

    // Properties
    private var locationManager: CLLocationManager?
    private var isVerificationActive = false
    private var foregroundTimer: Timer?
    private var isInForeground = true
    private var methodChannel: FlutterMethodChannel?
    private var eventHandler: ((String, [String: Any]) -> Void)?
    private var failedLocationUpdates = 0
    private let maxFailedUpdates = 3
    private let apiClient = ApiClient()  // API client for backend communication

    // --- Add this Set to track registered identifiers ---
    private var registeredTaskIdentifiers = Set<String>()

    // Retry configuration
    private static let updateRetryInterval: TimeInterval = 15 * 60  // 15 minutes
    // Removed maxRetryAttempts - iOS now has infinite retries like Android
    private static let maxBackoffDelay: TimeInterval = 4 * 60 * 60  // 4 hours cap (matching Android)
    private let updateRetryQueue = DispatchQueue(label: "com.dav.updateRetryQueue", qos: .utility)

    @objc public static let shared: BGTaskManager = {
        print("BGTaskManager shared instance initialized")
        return BGTaskManager()
    }()

    private override init() {
        super.init()

        infoLog("The BGTaskManager has been initialized")

        // Register for app lifecycle notifications
        NotificationCenter.default.addObserver(
            self, selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification, object: nil)

        NotificationCenter.default.addObserver(
            self, selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification, object: nil)

        // Power mode monitoring
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(powerModeChanged),
            name: NSNotification.Name.NSProcessInfoPowerStateDidChange,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc public func setMethodChannel(_ channel: FlutterMethodChannel) {
        print("BGTaskManager: Method channel being set - \(channel)")
        self.methodChannel = channel

        // Verify channel is set correctly with a test message
        DispatchQueue.main.async {
            self.methodChannel?.invokeMethod(
                "logMessage",
                arguments: [
                    "message": "Method channel successfully connected to BGTaskManager",
                    "level": "success",
                    "source": "native-ios",
                    "timestamp": Date().timeIntervalSince1970,
                ])
        }
        self.debugLog("Method channel set in BGTaskManager")
    }

    @objc public func setEventHandler(_ handler: @escaping (String, [String: Any]) -> Void) {
        self.eventHandler = handler
        self.debugLog("Event handler set in BGTaskManager")
    }

    // Add this after the methodChannel property declaration
    func logToFlutter(_ message: String, level: String = "debug") {
        DispatchQueue.main.async {
            self.methodChannel?.invokeMethod(
                "logMessage",
                arguments: [
                    "message": message,
                    "level": level,
                    "source": "native-ios",
                    "timestamp": Date().timeIntervalSince1970,
                ])
        }
    }

    // Helper for debug prints that also sends to Flutter
    func debugLog(_ message: String) {
        print("DEBUG: \(message)")
        logToFlutter(message)
    }

    // Helper for error prints that also sends to Flutter
    func errorLog(_ message: String) {
        print("ERROR: \(message)")
        logToFlutter(message, level: "error")
    }

    // Helper for info prints that also sends to Flutter
    func infoLog(_ message: String) {
        print("INFO: \(message)")
        logToFlutter(message, level: "info")
    }

    public func successLog(_ message: String) {
        print("SUCCESS: \(message)")
        logToFlutter(message, level: "success")
    }

    public func warningLog(_ message: String) {
        print("WARNING: \(message)")
        logToFlutter(message, level: "warning")
    }

    @objc func appDidEnterBackground() {
        isInForeground = false
        debugLog("App moved to background")

        // Stop foreground timer
        foregroundTimer?.invalidate()
        foregroundTimer = nil

        //Schedule background tasks
        scheduleBackgroundTasks()

        // Switch location manager to background mode (less frequent updates)
        configureLocationManagerForBackground()
    }

    @objc func appWillEnterForeground() {
        isInForeground = true
        debugLog("App moved to foreground")

        // Cancel background tasks as we're now in foreground
        cancelBackgroundTasks()

        // Start frequent foreground updates
        startForegroundUpdates()

        // Switch location manager to foreground mode (more frequent updates
        configureLocationManagerForForeground()
    }

    @objc func powerModeChanged() {
        adjustForPowerMode()
    }

    private func adjustForPowerMode() {
        let isLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled

        if isLowPowerMode {
            debugLog("Low power mode detected - adjusting location settings")
            locationManager?.desiredAccuracy = kCLLocationAccuracyHundredMeters

            if let timer = foregroundTimer {
                timer.invalidate()
                let currentInterval = timer.timeInterval
                startForegroundUpdates(interval: currentInterval * 2)
            }
        } else {
            if isInForeground {
                configureLocationManagerForForeground()
                startForegroundUpdates()
            } else {
                configureLocationManagerForBackground()
            }
        }
    }

    @objc public func registerBackgroundTasks() {
        // Only proceed if running on iOS 13.0 or higher
        guard #available(iOS 13.0, *) else {
            print("DEBUG: Background tasks require iOS 13.0 or higher")
            return
        }

        // Perform registration on the main thread
        let executeOnMain = {
            // Check if already attempting registration
            if self.isAttemptingRegistration {
                print("DEBUG: Task registration already in progress, skipping")
                return
            }

            self.isAttemptingRegistration = true

            do {
                // Create dispatch queues
                let refreshQueue = DispatchQueue(label: "com.dav.refreshQueue", qos: .utility)
                let processingQueue = DispatchQueue(label: "com.dav.processingQueue", qos: .utility)
                let retryQueue = DispatchQueue(label: "com.dav.retryQueue", qos: .utility)

                // Check if already registered to prevent duplicate registrations
                if !self.registeredTaskIdentifiers.contains(BGTaskManager.refreshTaskIdentifier) {
                    try self.safeRegisterTask(
                        identifier: BGTaskManager.refreshTaskIdentifier,
                        queue: refreshQueue
                    ) { task in
                        self.handleAppRefresh(task: task as! BGAppRefreshTask)
                    }
                    self.registeredTaskIdentifiers.insert(BGTaskManager.refreshTaskIdentifier)
                    print("DEBUG: Registered refresh task identifier")
                }

                if !self.registeredTaskIdentifiers.contains(BGTaskManager.processingTaskIdentifier)
                {
                    try self.safeRegisterTask(
                        identifier: BGTaskManager.processingTaskIdentifier,
                        queue: processingQueue
                    ) { task in
                        self.handleProcessingTask(task: task as! BGProcessingTask)
                    }
                    self.registeredTaskIdentifiers.insert(BGTaskManager.processingTaskIdentifier)
                    print("DEBUG: Registered processing task identifier")
                }

                if !self.registeredTaskIdentifiers.contains(BGTaskManager.updateRetryTaskIdentifier)
                {
                    try self.safeRegisterTask(
                        identifier: BGTaskManager.updateRetryTaskIdentifier,
                        queue: retryQueue
                    ) { task in
                        self.handleUpdateRetryTask(task as! BGProcessingTask)
                    }
                    self.registeredTaskIdentifiers.insert(BGTaskManager.updateRetryTaskIdentifier)
                    print("DEBUG: Registered update retry task identifier")
                }
            } catch {
                print("DEBUG: Failed to register background tasks: \(error)")
            }

            self.isAttemptingRegistration = false
        }

        // Ensure we're on the main thread for UI-related operations
        if Thread.isMainThread {
            executeOnMain()
        } else {
            DispatchQueue.main.sync(execute: executeOnMain)
        }
    }

    // Add these properties to the class
    private var isAttemptingRegistration = false

    // Add this helper method to safely register tasks
    @available(iOS 13.0, *)
    private func safeRegisterTask(
        identifier: String, queue: DispatchQueue, handler: @escaping (BGTask) -> Void
    ) throws {
        // Capture potential exceptions from BGTaskScheduler registration
        try autoreleasepool {
            // If already registered by another instance, this will fail gracefully
            BGTaskScheduler.shared.register(
                forTaskWithIdentifier: identifier, using: queue, launchHandler: handler)
        }
    }

    @objc public func startVerification() {
        infoLog("The Verfication has been started from the BGTaskManager")

        isVerificationActive = true

        // Save verification start time
        let startTime = Date().timeIntervalSince1970
        UserDefaults.standard.set(startTime, forKey: "VERIFICATION_START_TIME")
        UserDefaults.standard.set(true, forKey: "VERIFICATION_IS_ACTIVE")

        infoLog("Verification start time: \(startTime)")

        // Send start notification first before any async operations
        sendStartVerificationNotification()

        setupLocationManager()

        if isInForeground {
            infoLog("App in foreground - starting foreground updates")
            startForegroundUpdates()
        } else {
            infoLog("App in background - scheduling background tasks")
            scheduleBackgroundTasks()
        }

        // Check and retry any pending updates
        scheduleRetryForPendingUpdates()
    }

    // Send notification for verification started with permission check
    private func sendStartVerificationNotification() {
        infoLog("Preparing to send start notification")
        guard
            let notificationConfigString = UserDefaults.standard.string(
                forKey: "NOTIFICATION_CONFIG"),
            let config = parseJsonToDictionary(notificationConfigString)
        else {
            errorLog(
                "No NOTIFICATION_CONFIG found in UserDefaults or failed to parse for start notification"
            )
            let content = UNMutableNotificationContent()
            content.title = "Verification Started"
            content.body = "Address verification is now in progress."
            content.sound = .default

            checkNotificationPermissionAndSend(content, identifier: "verification_started")
            return
        }

        let content = UNMutableNotificationContent()
        let title = config["startedTitle"] as? String ?? "Verification Started"
        let body = config["startedBody"] as? String ?? "Address verification is in progress."
        content.title = title
        content.body = body
        content.sound = .default

        if let channelKey = config["channelKey"] as? String {
            content.threadIdentifier = channelKey  // For grouping notifications
        }

        // Use enhanced method with permission check
        checkNotificationPermissionAndSend(content, identifier: "verification_started")
    }

    // ✅ NEW: Enhanced notification method with permission checks
    private func checkNotificationPermissionAndSend(
        _ content: UNMutableNotificationContent, identifier: String = UUID().uuidString
    ) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional:
                let request = UNNotificationRequest(
                    identifier: identifier, content: content, trigger: nil)
                UNUserNotificationCenter.current().add(request) { error in
                    if let error = error {
                        self.errorLog("Failed to show notification: \(error)")
                    } else {
                        self.debugLog(
                            "Notification successfully shown with identifier: \(identifier)")
                    }
                }
            case .denied:
                self.warningLog("Notification permission denied - cannot show notification")
            case .notDetermined:
                // Request permission and try again
                UNUserNotificationCenter.current().requestAuthorization(options: [
                    .alert, .sound, .badge,
                ]) { granted, error in
                    if granted {
                        self.checkNotificationPermissionAndSend(content, identifier: identifier)
                    } else {
                        self.warningLog("Notification permission not granted")
                    }
                }
            @unknown default:
                self.warningLog("Unknown notification authorization status")
            }
        }
    }

    @objc public func continueVerification() -> Bool {
        // Check if we have an active verification process
        guard UserDefaults.standard.bool(forKey: "VERIFICATION_IS_ACTIVE"),
            let accountData = UserDefaults.standard.string(forKey: "ACCOUNT_KEY"),
            let settingsData = UserDefaults.standard.string(forKey: "VERIFICATION_SETTINGS_KEY")
        else {
            debugLog("No active verification to continue")
            return false
        }

        // Parse the account and settings data
        guard let accountDict = parseJsonToDictionary(accountData),
            let settingsDict = parseJsonToDictionary(settingsData)
        else {
            errorLog("Failed to parse stored account or settings data")
            return false
        }

        // Check if verification window has been exceeded
        let verificationWindow = settingsDict["verificationWindow"] as? Int ?? 10_800_000  // Default: 3 hours in ms
        let startTime = UserDefaults.standard.double(forKey: "VERIFICATION_START_TIME")
        let now = Date().timeIntervalSince1970
        let elapsedMs = Int((now - startTime) * 1000)

        if elapsedMs > verificationWindow {
            errorLog(
                "Verification window exceeded when attempting to continue: \(elapsedMs)ms > \(verificationWindow)ms"
            )
            stopVerification()
            return false
        }

        infoLog("Continuing verification process - elapsed time: \(elapsedMs)ms")
        isVerificationActive = true

        setupLocationManager()

        if isInForeground {
            startForegroundUpdates()
            // Ensure location updates are running
            locationManager?.startUpdatingLocation()
            debugLog("Continued verification in foreground mode")
        } else {
            scheduleBackgroundTasks()
            // Ensure background monitoring is running
            locationManager?.startMonitoringSignificantLocationChanges()
            debugLog("Continued verification in background mode")
        }

        // ✅ Check and retry any pending updates, with automatic stale cleanup
        scheduleRetryForPendingUpdates()

        return true
    }

    @objc public func stopVerification() {
        infoLog("Stopping verification process (manual stop)")

        // check if verification is actually active
        guard UserDefaults.standard.bool(forKey: "VERIFICATION_IS_ACTIVE") else {
            warningLog("Verification is not active - nothing to stop")
            return
        }

        // try to send FAILED status to backend
        let accountData = UserDefaults.standard.string(forKey: "ACCOUNT_KEY") ?? ""

        if !accountData.isEmpty {
            do {
                if let jsonData = accountData.data(using: .utf8),
                    let accountJson = try JSONSerialization.jsonObject(with: jsonData)
                        as? [String: Any],
                    let accountId = safelyExtractId(from: accountJson)
                {
                    let coveredDuration = UserDefaults.standard.integer(forKey: "COVERED_DURATION")
                    let verificationStartTime = UserDefaults.standard.double(
                        forKey: "VERIFICATION_START_TIME")
                    var elapsedMs = 0
                    if verificationStartTime > 0 {
                        elapsedMs = Int(
                            (Date().timeIntervalSince1970 - verificationStartTime) * 1000)
                    }

                    let now = Date()
                    let failedDate = formatIsoDate(now)

                    infoLog("Sending FAILED verification to backend due to manual stop")

                    // create update request
                    let udpateRequest = createVerificationUpdateRequest(
                        accountId: accountId, status: "FAILED", duration: coveredDuration,
                        startTime: accountJson["lastModifiedDate"] as? String
                            ?? formatIsoDate(Date().addingTimeInterval(-3600)), endTime: failedDate)

                    sendBackendUpdate(updateRequest: udpateRequest) { success in
                        if success {
                            self.infoLog("Successfully sent FAILED status to backend")
                            self.sendNativeNotification(status: "FAILED", accountId: accountId)
                        } else {
                            self.errorLog("Failed to send FAILED status to backend - will retry")
                            self.savePendingUpdate(updateRequest: udpateRequest, retryCount: 0)
                        }

                        self.performVerificationCleanup()
                    }

                    let idField: Any = (accountJson["id"] as? NSNumber) ?? accountId
                    let arguments: [String: Any] = [
                        "status": "FAILED",
                        "duration": coveredDuration,
                        "failedDate": failedDate,
                        "accountId": idField,
                        "reason": "manual_stop",
                    ]

                    DispatchQueue.main.async {
                        self.methodChannel?.invokeMethod(
                            "verificationCompleted", arguments: arguments)
                    }
                } else {
                    errorLog("Could not extract accountid from account data")
                    performVerificationCleanup()
                }
            } catch {
                errorLog("failed to parse account data for manual stop: \(error)")
                performVerificationCleanup()
            }
        } else {
            warningLog("No account data found - cleaning up without backend update")
            performVerificationCleanup()
        }
    }

    private func performVerificationCleanup() {
        infoLog("Performing verification cleanup..")

        isVerificationActive = false

        // stop location tracking
        locationManager?.stopUpdatingLocation()
        locationManager?.stopMonitoringSignificantLocationChanges()
        locationManager?.delegate = nil
        locationManager = nil

        //stop timers
        foregroundTimer?.invalidate()
        foregroundTimer = nil

        //Cancel background tasks
        cancelBackgroundTasks()

        //clear all verification data
        UserDefaults.standard.set(false, forKey: "IS_IN_GEOFENCE")
        UserDefaults.standard.set(false, forKey: "VERIFICATION_IS_ACTIVE")
        UserDefaults.standard.removeObject(forKey: "ENTRY_TIME")
        UserDefaults.standard.removeObject(forKey: "VERIFICATION_START_TIME")
        UserDefaults.standard.removeObject(forKey: "COVERED_DURATION")
        UserDefaults.standard.removeObject(forKey: "ACCOUNT_KEY")
        UserDefaults.standard.removeObject(forKey: "ACCOUNT_DATA")
        UserDefaults.standard.removeObject(forKey: "VERIFICATION_SETTINGS_KEY")

        //clear stored identifiers
        apiClient.clearStoredIdentifiers()
        successLog("Verification stopped and all data cleared")
    }

    // MARK: - Foreground Updates

    private func startForegroundUpdates(interval: TimeInterval = 10.0) {
        infoLog("Start Foreground Upates has been started with \(interval)s interval.")

        guard isVerificationActive else {
            warningLog("Cannot start foreground updates - verification not active")
            return
        }

        foregroundTimer?.invalidate()
        foregroundTimer = nil

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            self.foregroundTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) {
                [weak self] _ in
                guard let self = self else { return }
                self.performForegroundUpdate()
            }

            // add to run loop for reliable firing
            RunLoop.main.add(self.foregroundTimer!, forMode: .common)

            self.successLog("Foreground timer started (fires every \(interval)s)")

            // trigger first update immediately
            self.performForegroundUpdate()
        }
    }

    private func performForegroundUpdate() {
        debugLog("Foreground timer fired - checking Location")
        guard isVerificationActive else {
            warningLog("Verification not active - skipping update")
            return
        }

        guard let location = locationManager?.location else {
            warningLog("No cached location available - requesting fresh location")
            locationManager?.requestLocation()
            return
        }

        processLocationUpdate(location)
    }

    // MARK: - Location Manager Configuration
    private func setupLocationManager() {
        infoLog("Setting up location manager")

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            self.locationManager = CLLocationManager()
            self.locationManager?.delegate = self

            if self.isInForeground {
                self.infoLog("Configuring location manager for foreground use")
                self.configureLocationManagerForForeground()
            } else {
                self.infoLog("configuring location manager for background use")
                self.configureLocationManagerForBackground()
            }

            // start updates immediately
            self.debugLog("Starting Location Updates")
            self.locationManager?.startUpdatingLocation()

            // also request one immediate update
            self.locationManager?.requestLocation()
        }
    }

    private func configureLocationManagerForForeground() {
        locationManager?.desiredAccuracy = kCLLocationAccuracyBest
        locationManager?.distanceFilter = kCLDistanceFilterNone  // Get all updates
        locationManager?.allowsBackgroundLocationUpdates = true
        locationManager?.pausesLocationUpdatesAutomatically = false
        locationManager?.activityType = .other

        // Ensure location updates are running
        if isVerificationActive {
            locationManager?.stopMonitoringSignificantLocationChanges()  // Stop background mode
            locationManager?.startUpdatingLocation()  // Start foreground mode
            debugLog("Switched to foreground location updates")
        }
    }

    private func configureLocationManagerForBackground() {
        locationManager?.desiredAccuracy = kCLLocationAccuracyHundredMeters  // Less accuracy to save battery
        locationManager?.distanceFilter = 10  // Only update when moved 10 meters
        locationManager?.allowsBackgroundLocationUpdates = true
        locationManager?.pausesLocationUpdatesAutomatically = false
        locationManager?.showsBackgroundLocationIndicator = true
        locationManager?.activityType = .other

        // ✅ FIX: Ensure we're using significant location changes in background
        if isVerificationActive {
            locationManager?.stopUpdatingLocation()  // Stop foreground updates
            locationManager?.startMonitoringSignificantLocationChanges()  // Start background mode
            debugLog("Switched to background location updates (significant changes)")
        }
    }

    // MARK: - Background Tasks

    private func scheduleBackgroundTasks() {
        scheduleAppRefresh()
        scheduleProcessingTask()
        scheduleUpdateRetryTask()
    }

    private func scheduleAppRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: BGTaskManager.refreshTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)  // 15 minutes

        do {
            try BGTaskScheduler.shared.submit(request)
            debugLog("Scheduled app refresh task")
        } catch {
            print("DEBUG: Could not schedule app refresh: \(error)")
        }
    }

    private func scheduleProcessingTask() {
        let request = BGProcessingTaskRequest(identifier: BGTaskManager.processingTaskIdentifier)
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false
        request.earliestBeginDate = Date(timeIntervalSinceNow: 5 * 60)  // 5 minutes

        do {
            try BGTaskScheduler.shared.submit(request)
            debugLog("Scheduled processing task")
        } catch {
            print("DEBUG: Could not schedule processing task: \(error)")
        }
    }

    private func scheduleUpdateRetryTask() {
        let request = BGProcessingTaskRequest(identifier: BGTaskManager.updateRetryTaskIdentifier)
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false
        request.earliestBeginDate = Date(timeIntervalSinceNow: BGTaskManager.updateRetryInterval)

        do {
            try BGTaskScheduler.shared.submit(request)
            debugLog("Scheduled update retry task")
        } catch {
            print("DEBUG: Could not schedule update retry task: \(error)")
        }
    }

    private func cancelBackgroundTasks() {
        BGTaskScheduler.shared.cancel(
            taskRequestWithIdentifier: BGTaskManager.refreshTaskIdentifier)
        BGTaskScheduler.shared.cancel(
            taskRequestWithIdentifier: BGTaskManager.processingTaskIdentifier)
        BGTaskScheduler.shared.cancel(
            taskRequestWithIdentifier: BGTaskManager.updateRetryTaskIdentifier)
    }

    private func handleAppRefresh(task: BGAppRefreshTask) {
        scheduleAppRefresh()  // Schedule the next refresh

        // Create a task assertion to protect the task from being terminated
        let processingTaskID = UIBackgroundTaskIdentifier.invalid
        let processingTask = UIApplication.shared.beginBackgroundTask {
            UIApplication.shared.endBackgroundTask(processingTaskID)
        }

        // Set up a task expiration handler
        task.expirationHandler = {
            // Clean up any unfinished task business
            UIApplication.shared.endBackgroundTask(processingTask)
            task.setTaskCompleted(success: false)
        }

        // Perform the verification check
        if isVerificationActive {
            updateLocation { success in
                UIApplication.shared.endBackgroundTask(processingTask)
                task.setTaskCompleted(success: success)
            }
        } else {
            UIApplication.shared.endBackgroundTask(processingTask)
            task.setTaskCompleted(success: true)
        }
    }

    private func handleProcessingTask(task: BGProcessingTask) {
        scheduleProcessingTask()  // Schedule the next processing task

        // Set up a task expiration handler
        task.expirationHandler = {
            // Clean up any unfinished task business
            task.setTaskCompleted(success: false)
        }

        // Perform the verification data sync
        if isVerificationActive {
            syncVerificationData { success in
                task.setTaskCompleted(success: success)
            }
        } else {
            task.setTaskCompleted(success: true)
        }
    }

    private func handleUpdateRetryTask(_ task: BGProcessingTask) {
        // Schedule next retry task to ensure continuity
        scheduleUpdateRetryTask()

        task.expirationHandler = {
            self.debugLog("Background update retry task is about to expire")
            task.setTaskCompleted(success: false)
        }

        retryPendingUpdates { success in
            self.debugLog("Background update retry task completed with success: \(success)")
            task.setTaskCompleted(success: success)
        }
    }

    // MARK: - Location Processing

    private func updateLocation(completion: @escaping (Bool) -> Void) {
        guard let locationManager = locationManager else {
            completion(false)
            return
        }

        locationManager.requestLocation()

        // Wait for location update or timeout after 5 seconds
        let timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: false) { _ in
            completion(false)
        }

        // This will be called when location is updated via delegate method
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let location = locationManager.location {
                timer.invalidate()
                self.processLocationUpdate(location)
                completion(true)
            }
        }
    }

    private func processLocationUpdate(_ location: CLLocation) {
        debugLog(
            "Processing location update: \(location.coordinate.latitude), \(location.coordinate.longitude)"
        )

        // Get stored account and settings data
        guard let accountData = UserDefaults.standard.string(forKey: "ACCOUNT_KEY"),
            let settingsData = UserDefaults.standard.string(forKey: "VERIFICATION_SETTINGS_KEY")
        else {
            errorLog("Could not retrieve account or settings data")
            return
        }

        // Parse the account data
        guard let accountDict = parseJsonToDictionary(accountData),
            let settingsDict = parseJsonToDictionary(settingsData)
        else {
            errorLog("Failed to parse account or settings data")
            return
        }

        // Get account ID using our helper method
        guard let accountId = safelyExtractId(from: accountDict) else {
            errorLog("Account data missing required ID field")
            return
        }

        // Calculate verification parameters
        let userLat = accountDict["latitude"] as? Double ?? 0.0
        let userLng = accountDict["longitude"] as? Double ?? 0.0
        let bufferRadius = settingsDict["bufferRadius"] as? Double ?? 100.0
        let verificationThreshold = settingsDict["verificationThreshold"] as? Int ?? 3_600_000
        let verificationWindow = settingsDict["verificationWindow"] as? Int ?? 10_800_000

        // Calculate distance to check if user is in geofence
        let userLocation = CLLocation(latitude: userLat, longitude: userLng)
        let distance = location.distance(from: userLocation)
        let isInGeofence = distance <= bufferRadius

        // Update covered duration
        var coveredDuration = UserDefaults.standard.integer(forKey: "COVERED_DURATION")
        let isCurrentlyInGeofence = UserDefaults.standard.bool(forKey: "IS_IN_GEOFENCE")
        let now = Date()

        if isInGeofence {
            if !isCurrentlyInGeofence {
                // Just entered geofence, save entry time
                UserDefaults.standard.set(now.timeIntervalSince1970, forKey: "ENTRY_TIME")
                UserDefaults.standard.set(true, forKey: "IS_IN_GEOFENCE")
                debugLog("User entered geofence at \(now)")
            } else {
                // Still in geofence, calculate time spent
                let entryTimeInterval = UserDefaults.standard.double(forKey: "ENTRY_TIME")
                if entryTimeInterval > 0 {
                    let entryTime = Date(timeIntervalSince1970: entryTimeInterval)
                    let newCoveredTime = Int(now.timeIntervalSince(entryTime) * 1000)  // convert to milliseconds
                    coveredDuration += newCoveredTime

                    // Reset entry time to now to avoid double counting
                    UserDefaults.standard.set(now.timeIntervalSince1970, forKey: "ENTRY_TIME")
                    UserDefaults.standard.set(coveredDuration, forKey: "COVERED_DURATION")
                    debugLog(
                        "User still in geofence, covered time: \(coveredDuration)ms, elapsed: \(newCoveredTime)ms"
                    )
                }
            }
        } else if isCurrentlyInGeofence {
            // Just left geofence, calculate time spent and update total
            let entryTimeInterval = UserDefaults.standard.double(forKey: "ENTRY_TIME")
            if entryTimeInterval > 0 {
                let entryTime = Date(timeIntervalSince1970: entryTimeInterval)
                let newCoveredTime = Int(now.timeIntervalSince(entryTime) * 1000)  // convert to milliseconds
                coveredDuration += newCoveredTime
                UserDefaults.standard.set(coveredDuration, forKey: "COVERED_DURATION")
                UserDefaults.standard.set(false, forKey: "IS_IN_GEOFENCE")
                UserDefaults.standard.removeObject(forKey: "ENTRY_TIME")
                debugLog(
                    "User left geofence, covered time: \(coveredDuration)ms, last interval: \(newCoveredTime)ms"
                )
            }
        }

        infoLog(
            "Duration: \(coveredDuration)ms, In geofence: \(isInGeofence), Distance: \(Int(distance))m"
        )

        // Send update to Flutter
        sendLocationUpdateToFlutter(
            duration: coveredDuration,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            isInGeofence: isInGeofence
        )

        let verificationStartTime = UserDefaults.standard.double(forKey: "VERIFICATION_START_TIME")
        var elapsedMs = 0
        if verificationStartTime > 0 {
            elapsedMs = Int((now.timeIntervalSince1970 - verificationStartTime) * 1000)
        }

        if coveredDuration >= verificationThreshold {
            successLog(
                "Verification threshold reached: \(coveredDuration)ms >= \(verificationThreshold)ms (elapsed: \(elapsedMs)ms)"
            )
            passVerification(accountData)
            return  // ✅ Return immediately after success

        } else if elapsedMs > verificationWindow {
            // Only fail if threshold NOT met AND window exceeded
            warningLog(
                "Verification window exceeded: \(elapsedMs)ms > \(verificationWindow)ms (coverage: \(coveredDuration)ms)"
            )
            failVerification(accountData)
            return
        }
    }

    private func syncVerificationData(completion: @escaping (Bool) -> Void) {
        // Get the account data
        guard let accountData = UserDefaults.standard.string(forKey: "ACCOUNT_KEY") else {
            completion(false)
            return
        }

        // Send to server via method channel
        sendVerificationUpdateToFlutter(accountData: accountData)
        completion(true)
    }

    // MARK: - Flutter Communication

    private func sendLocationUpdateToFlutter(
        duration: Int, latitude: Double, longitude: Double, isInGeofence: Bool
    ) {
        let verificationStartTime = UserDefaults.standard.double(forKey: "VERIFICATION_START_TIME")
        var elapsedMs = 0

        if verificationStartTime > 0 {
            elapsedMs = Int((Date().timeIntervalSince1970 - verificationStartTime) * 1000)  // convert to milliseconds
        }

        let arguments: [String: Any] = [
            "duration": duration,
            "latitude": latitude,
            "longitude": longitude,
            "inBuffer": isInGeofence,
            "elapsedTime": elapsedMs,
        ]

        DispatchQueue.main.async {
            self.methodChannel?.invokeMethod("updateDurationCovered", arguments: arguments)
        }
    }

    private func sendVerificationUpdateToFlutter(accountData: String) {
        // Calculate elapsed time since verification started
        let verificationStartTime = UserDefaults.standard.double(forKey: "VERIFICATION_START_TIME")
        var elapsedMs = 0

        if verificationStartTime > 0 {
            elapsedMs = Int((Date().timeIntervalSince1970 - verificationStartTime) * 1000)  // convert to milliseconds
        }
        DispatchQueue.main.async {
            self.methodChannel?.invokeMethod(
                "syncVerificationData",
                arguments: ["accountData": accountData, "elapsedTime": elapsedMs])
        }
    }

    private func passVerification(_ accountData: String) {
        guard let accountDict = parseJsonToDictionary(accountData) else {
            errorLog("Failed to parse account data for verification success")
            return
        }
        guard let accountId = safelyExtractId(from: accountDict) else {
            errorLog("Account data missing required ID field or ID is invalid")
            return
        }
        let coveredDuration = UserDefaults.standard.integer(forKey: "COVERED_DURATION")
        let verificationStartTime = UserDefaults.standard.double(forKey: "VERIFICATION_START_TIME")
        var elapsedMs = 0
        if verificationStartTime > 0 {
            elapsedMs = Int((Date().timeIntervalSince1970 - verificationStartTime) * 1000)
        }
        infoLog(
            "🎉 VERIFICATION PASSED for account \(accountId) with duration \(coveredDuration)ms, elapsed time: \(elapsedMs)ms"
        )
        let now = Date()
        let idField: Any = (accountDict["id"] as? NSNumber) ?? accountId
        let arguments: [String: Any] = [
            "status": "VERIFIED",
            "duration": coveredDuration,
            "verifiedDate": formatIsoDate(now),
            "accountId": idField,
        ]
        let updateRequest = createVerificationUpdateRequest(
            accountId: accountId,
            status: "VERIFIED",
            duration: coveredDuration,
            startTime: accountDict["lastModifiedDate"] as? String
                ?? formatIsoDate(Date().addingTimeInterval(-3600)),
            endTime: formatIsoDate(now),
            elapsedTime: elapsedMs
        )

        // Send backend update first, then notify Flutter after backend confirms
        sendBackendUpdate(updateRequest: updateRequest) { success in
            if success {
                self.clearPendingUpdate(for: accountId)

                // ✅ Send native notification AFTER backend success
                self.sendNativeNotification(status: "VERIFIED", accountId: accountId)

                // ✅ Send verification completed event to Flutter AFTER backend success
                DispatchQueue.main.async {
                    self.methodChannel?.invokeMethod("verificationCompleted", arguments: arguments)
                    self.logToFlutter(
                        "VERIFICATION PASSED for account \(accountId)", level: "success")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self.performVerificationCleanup()
                    }
                }
            } else {
                self.savePendingUpdate(updateRequest: updateRequest, retryCount: 0)
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    self.performVerificationCleanup()
                }
            }
        }
    }

    private func failVerification(_ accountData: String) {
        guard let accountDict = parseJsonToDictionary(accountData) else {
            errorLog("Failed to parse account data for verification failure")
            return
        }
        guard let accountId = safelyExtractId(from: accountDict) else {
            errorLog("Account data missing required ID field or ID is invalid")
            return
        }
        let coveredDuration = UserDefaults.standard.integer(forKey: "COVERED_DURATION")
        let verificationStartTime = UserDefaults.standard.double(forKey: "VERIFICATION_START_TIME")
        var elapsedMs = 0
        if verificationStartTime > 0 {
            elapsedMs = Int((Date().timeIntervalSince1970 - verificationStartTime) * 1000)
        }
        infoLog(
            "VERIFICATION FAILED for account \(accountId) with duration \(coveredDuration)ms, elapsed time: \(elapsedMs)ms"
        )
        let now = Date()
        let idField: Any = (accountDict["id"] as? NSNumber) ?? accountId
        let arguments: [String: Any] = [
            "status": "FAILED",
            "duration": coveredDuration,
            "failedDate": formatIsoDate(now),
            "accountId": idField,
        ]
        let updateRequest = createVerificationUpdateRequest(
            accountId: accountId,
            status: "FAILED",
            duration: coveredDuration,
            startTime: accountDict["lastModifiedDate"] as? String
                ?? formatIsoDate(Date().addingTimeInterval(-3600)),
            endTime: formatIsoDate(now),
            elapsedTime: elapsedMs
        )

        // Send backend update first, then notify Flutter after backend confirms
        sendBackendUpdate(updateRequest: updateRequest) { success in
            if success {
                self.clearPendingUpdate(for: accountId)

                // ✅ Send native notification AFTER backend success
                self.sendNativeNotification(status: "FAILED", accountId: accountId)

                // ✅ Send verification completed event to Flutter AFTER backend success
                DispatchQueue.main.async {
                    self.methodChannel?.invokeMethod("verificationCompleted", arguments: arguments)
                    self.logToFlutter(
                        "VERIFICATION FAILED for account \(accountId)", level: "error")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self.performVerificationCleanup()
                    }
                }
            } else {
                self.savePendingUpdate(updateRequest: updateRequest, retryCount: 0)
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    self.performVerificationCleanup()
                }
            }
        }
    }

    // MARK: - Helper Methods

    private func parseJsonToDictionary(_ jsonString: String) -> [String: Any]? {
        guard let data = jsonString.data(using: .utf8) else { return nil }

        do {
            return try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any]
        } catch {
            print("Error parsing JSON: \(error)")
            return nil
        }
    }

    private func safelyExtractId(from dictionary: [String: Any], field: String = "id") -> String? {
        if let idAsString = dictionary[field] as? String {
            return idAsString
        } else if let idAsNumber = dictionary[field] as? NSNumber {
            return idAsNumber.stringValue
        } else {
            errorLog("\(field) field missing or not a valid type (string/number)")
            return nil
        }
    }

    private func parseIsoDate(_ dateString: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: dateString)
    }

    private func formatIsoDate(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    // MARK: - Pending Update Retry System

    private struct PendingUpdate: Codable {
        let updateRequest: [String: Any]
        var retryCount: Int
        let lastAttempt: Date
        let accountId: String

        enum CodingKeys: String, CodingKey {
            case updateRequest, retryCount, lastAttempt, accountId
        }

        init(updateRequest: [String: Any], retryCount: Int, lastAttempt: Date, accountId: String) {
            self.updateRequest = updateRequest
            self.retryCount = retryCount
            self.lastAttempt = lastAttempt
            self.accountId = accountId
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.retryCount = try container.decode(Int.self, forKey: .retryCount)
            self.lastAttempt = try container.decode(Date.self, forKey: .lastAttempt)
            self.accountId = try container.decode(String.self, forKey: .accountId)

            // Handle dictionary separately since it's not directly Codable
            if let requestData = try container.decodeIfPresent(Data.self, forKey: .updateRequest),
                let dict = try JSONSerialization.jsonObject(with: requestData, options: [])
                    as? [String: Any]
            {
                self.updateRequest = dict
            } else {
                self.updateRequest = [:]
            }
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(retryCount, forKey: .retryCount)
            try container.encode(lastAttempt, forKey: .lastAttempt)
            try container.encode(accountId, forKey: .accountId)

            // Convert dictionary to Data for encoding
            if let requestData = try? JSONSerialization.data(
                withJSONObject: updateRequest, options: [])
            {
                try container.encode(requestData, forKey: .updateRequest)
            }
        }
    }

    private func createVerificationUpdateRequest(
        accountId: String, status: String, duration: Int, startTime: String, endTime: String,
        elapsedTime: Int = 0
    ) -> [String: Any] {
        // Ensure we're using accountId as a string by this point
        return [
            "accountId": accountId,
            "status": status,
            "verificationDuration": duration,
            "startTime": startTime,
            "endTime": endTime,
            "elapsedTime": elapsedTime,
        ]
    }

    private func savePendingUpdate(updateRequest: [String: Any], retryCount: Int) {
        let accountId = updateRequest["accountId"] as? String ?? UUID().uuidString

        let pendingUpdate = PendingUpdate(
            updateRequest: updateRequest,
            retryCount: retryCount,
            lastAttempt: Date(),
            accountId: accountId
        )

        updateRetryQueue.async {
            var pendingUpdates = self.fetchPendingUpdates()

            // Remove any existing update for this account
            pendingUpdates.removeAll { $0.accountId == pendingUpdate.accountId }

            // Add the new/updated pending update
            pendingUpdates.append(pendingUpdate)

            if let encoded = try? JSONEncoder().encode(pendingUpdates) {
                UserDefaults.standard.set(encoded, forKey: "pendingVerificationUpdates")
                print(
                    "DEBUG: Saved pending update for account: \(pendingUpdate.accountId), retry: \(retryCount)"
                )
            }
        }
    }

    private func fetchPendingUpdates() -> [PendingUpdate] {
        guard let data = UserDefaults.standard.data(forKey: "pendingVerificationUpdates"),
            let pendingUpdates = try? JSONDecoder().decode([PendingUpdate].self, from: data)
        else {
            return []
        }
        return pendingUpdates
    }

    private func clearPendingUpdate(for accountId: String) {
        updateRetryQueue.async {
            var pendingUpdates = self.fetchPendingUpdates()
            pendingUpdates.removeAll { $0.accountId == accountId }

            if let encoded = try? JSONEncoder().encode(pendingUpdates) {
                UserDefaults.standard.set(encoded, forKey: "pendingVerificationUpdates")
                print("DEBUG: Cleared pending update for account: \(accountId)")
            }
        }
    }

    // ✅ NEW: Smart error type detection (matching Android)
    private func isErrorRetryable(statusCode: Int) -> Bool {
        switch statusCode {
        case 500...599:  // Server errors - retry
            return true
        case 429:  // Rate limit - retry
            return true
        case 408:  // Request timeout - retry
            return true
        case 400...499:  // Client errors (except 408, 429) - don't retry
            return false
        default:  // Unknown errors - retry to be safe
            return true
        }
    }

    // ✅ NEW: Cleanup stale results (matching Android's 7-day cleanup)
    private func cleanupStaleResults(maxAgeHours: Int = 168) -> Int {
        let maxAge = TimeInterval(maxAgeHours * 60 * 60)  // Convert hours to seconds
        let cutoffDate = Date().addingTimeInterval(-maxAge)

        var pendingUpdates = fetchPendingUpdates()
        let initialCount = pendingUpdates.count

        // Remove updates older than maxAge
        pendingUpdates.removeAll { update in
            let isStale = update.lastAttempt < cutoffDate
            if isStale {
                let ageHours = Int(Date().timeIntervalSince(update.lastAttempt) / 3600)
                self.warningLog(
                    "Removing stale result for account \(update.accountId) (age: \(ageHours)h, retries: \(update.retryCount))"
                )
            }
            return isStale
        }

        // Save cleaned list
        if let encoded = try? JSONEncoder().encode(pendingUpdates) {
            UserDefaults.standard.set(encoded, forKey: "pendingVerificationUpdates")
        }

        let removedCount = initialCount - pendingUpdates.count
        if removedCount > 0 {
            self.infoLog(
                "Cleaned up \(removedCount) stale verification results (older than \(maxAgeHours)h)"
            )
        }

        return removedCount
    }

    func scheduleRetryForPendingUpdates() {
        updateRetryQueue.async {
            // ✅ NEW: Cleanup stale results first (matching Android)
            let removedCount = self.cleanupStaleResults(maxAgeHours: 168)  // 7 days
            if removedCount > 0 {
                self.infoLog("Cleaned up \(removedCount) stale results before retrying")
            }

            let pendingUpdates = self.fetchPendingUpdates()

            if !pendingUpdates.isEmpty {
                self.infoLog("Found \(pendingUpdates.count) pending updates to retry")
                self.scheduleUpdateRetryTask()

                // Try immediate retry if possible
                self.retryPendingUpdates { _ in
                    self.debugLog("Immediate retry attempt completed")
                }
            }
        }
    }

    private func retryPendingUpdates(completion: @escaping (Bool) -> Void) {
        updateRetryQueue.async {
            let pendingUpdates = self.fetchPendingUpdates()
            var successCount = 0
            var failCount = 0
            var pendingCount = 0
            for var pendingUpdate in pendingUpdates {
                // ✅ NO RETRY LIMIT - Infinite retries like Android
                // Removed: if pendingUpdate.retryCount >= maxRetryAttempts { ... }

                // ✅ Exponential backoff with 4-hour cap (matching Android)
                // Formula: min(60 * 2^retryCount, 4 hours)
                let baseDelay: TimeInterval = 60  // 1 minute
                let exponentialDelay =
                    baseDelay * pow(2.0, Double(min(pendingUpdate.retryCount, 8)))
                let backoffDelay = min(exponentialDelay, BGTaskManager.maxBackoffDelay)
                let earliestRetryTime = pendingUpdate.lastAttempt.addingTimeInterval(backoffDelay)
                if Date() < earliestRetryTime {
                    print(
                        "DEBUG: Too soon to retry account \(pendingUpdate.accountId), will retry later"
                    )
                    pendingCount += 1
                    continue
                }
                print(
                    "DEBUG: Retrying update for account \(pendingUpdate.accountId), attempt #\(pendingUpdate.retryCount + 1)"
                )
                let semaphore = DispatchSemaphore(value: 0)
                self.sendBackendUpdate(updateRequest: pendingUpdate.updateRequest) { success in
                    if success {
                        self.clearPendingUpdate(for: pendingUpdate.accountId)
                        successCount += 1
                    } else {
                        pendingUpdate.retryCount += 1
                        self.savePendingUpdate(
                            updateRequest: pendingUpdate.updateRequest,
                            retryCount: pendingUpdate.retryCount)
                        pendingCount += 1
                    }
                    semaphore.signal()
                }
                semaphore.wait()
            }
            print(
                "DEBUG: Retry batch status - Success: \(successCount), Failed: \(failCount), Pending: \(pendingCount)"
            )
            completion(pendingCount == 0 && failCount == 0)
        }
    }

    // MARK: - Native Backend Update and Notification Logic

    /// Check backend status before sending verification result
    /// Returns the current status from backend: "PENDING", "VERIFIED", "FAILED", etc.
    /// Returns nil if check fails (network error, etc.)
    private func checkBackendStatus(accountId: String, completion: @escaping (String?) -> Void) {
        guard let referenceId = apiClient.getReferenceId(), !referenceId.isEmpty else {
            errorLog("No reference ID found for backend status check")
            completion(nil)
            return
        }

        infoLog("Checking backend status for account \(accountId) with reference \(referenceId)")

        apiClient.fetchAccountInfo(referenceId: referenceId) { result in
            switch result {
            case .success(let account):
                let status = account.status ?? "NOT_STARTED"
                self.infoLog("Backend status for account \(accountId): \(status)")
                completion(status)

            case .failure(let error):
                self.errorLog("Failed to check backend status: \(error.localizedDescription)")
                // On network error, return nil to allow optimistic send (matching Android behavior)
                completion(nil)
            }
        }
    }

    /// Silent cleanup without notifications - used when backend status conflicts with local state
    /// This happens when: device switches, admin actions, or other external status changes
    private func silentCleanup() {
        infoLog("🧹 Silently cleaning up verification state (backend status conflict detected)")

        // Clear all verification state
        UserDefaults.standard.removeObject(forKey: "COVERED_DURATION")
        UserDefaults.standard.removeObject(forKey: "VERIFICATION_START_TIME")
        UserDefaults.standard.removeObject(forKey: "VERIFICATION_ACTIVE")
        UserDefaults.standard.removeObject(forKey: "CURRENT_ACCOUNT_DATA")
        UserDefaults.standard.removeObject(forKey: "LAST_KNOWN_LOCATION")

        // Stop verification service
        stopVerification()

        // Note: NO notifications sent in silent cleanup - that's the point!
        infoLog("✅ Silent cleanup completed")
    }

    private func sendBackendUpdate(
        updateRequest: [String: Any], completion: @escaping (Bool) -> Void
    ) {
        // Extract accountId from updateRequest
        guard let accountId = updateRequest["accountId"] as? String else {
            errorLog("No accountId found in update request")
            completion(false)
            return
        }

        // ✅ STEP 1: Check backend status before sending the update
        checkBackendStatus(accountId: accountId) { backendStatus in
            // If we can't check status (network error), proceed optimistically
            if let status = backendStatus {
                if status != "PENDING" {
                    self.infoLog(
                        "⚠️ Backend status is '\(status)' (not PENDING). Silently cleaning up - update not sent."
                    )
                    self.silentCleanup()
                    // Return true to indicate "handled" (don't retry)
                    completion(true)
                    return
                }
                self.infoLog("✅ Backend status confirmed as PENDING. Proceeding with update.")
            } else {
                self.infoLog(
                    "⚠️ Could not verify backend status (network error). Proceeding optimistically.")
            }

            // STEP 2: Backend status is PENDING (or couldn't check), proceed with update
            guard let urlString = UserDefaults.standard.string(forKey: "BACKEND_UPDATE_URL"),
                let url = URL(string: urlString)
            else {
                self.errorLog("No BACKEND_UPDATE_URL found in UserDefaults")
                completion(false)
                return
            }
            guard let apiKey = UserDefaults.standard.string(forKey: "API_KEY") else {
                self.errorLog("No API_KEY found in UserDefaults")
                completion(false)
                return
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue(apiKey, forHTTPHeaderField: "API-KEY")
            do {
                request.httpBody = try JSONSerialization.data(
                    withJSONObject: updateRequest, options: [])
            } catch {
                self.errorLog("Failed to serialize backend update request: \(error)")
                completion(false)
                return
            }
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    self.errorLog("Backend update failed: \(error)")
                    completion(false)
                    return
                }
                guard let httpResponse = response as? HTTPURLResponse else {
                    self.errorLog("No HTTP response from backend update")
                    completion(false)
                    return
                }
                if (200...299).contains(httpResponse.statusCode) {
                    self.successLog(
                        "Backend update succeeded for accountId: \(updateRequest["accountId"] ?? "?")"
                    )
                    completion(true)
                } else {
                    // ✅ Smart error type detection (matching Android)
                    let statusCode = httpResponse.statusCode
                    let isRetryable = self.isErrorRetryable(statusCode: statusCode)

                    if isRetryable {
                        self.errorLog("Backend update failed with retryable status: \(statusCode)")
                        completion(false)  // Will retry
                    } else {
                        self.errorLog(
                            "Backend update failed with non-retryable status: \(statusCode) - removing from queue"
                        )
                        // Non-retryable error - remove from storage by returning success
                        completion(true)  // Don't retry
                    }
                }
            }
            task.resume()
        }
    }

    // ✅ FIXED: Updated to use Flutter's field names (passedTitle/passedBody, failedTitle/failedBody)
    private func sendNativeNotification(status: String, accountId: String) {
        // Load notification config from UserDefaults
        guard
            let notificationConfigString = UserDefaults.standard.string(
                forKey: "NOTIFICATION_CONFIG"),
            let config = parseJsonToDictionary(notificationConfigString)
        else {
            errorLog("No NOTIFICATION_CONFIG found in UserDefaults or failed to parse")
            return
        }

        let content = UNMutableNotificationContent()
        var title: String = "DAV Verification"
        var body: String = ""

        if status == "VERIFIED" {
            title = config["passedTitle"] as? String ?? "Verification Successful!"
            body = config["passedBody"] as? String ?? "Your address has been verified properly!"
        } else {
            title = config["failedTitle"] as? String ?? "Verification Failed!"
            body = config["failedBody"] as? String ?? "Your address verification has failed!"
        }

        content.title = title
        content.body = body
        content.sound = .default

        if let channelKey = config["channelKey"] as? String {
            content.threadIdentifier = channelKey  // For grouping notifications
        }

        // Use enhanced method with permission check
        let identifier = "verification_\(status.lowercased())_\(accountId)"
        checkNotificationPermissionAndSend(content, identifier: identifier)
    }

    // MARK: - CLLocationManagerDelegate Methods

    public func locationManager(
        _ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]
    ) {
        debugLog("Received \(locations.count) location update(s) from delegate")

        failedLocationUpdates = 0

        guard let location = locations.last, isVerificationActive else {
            errorLog("no location in update array")
            return
        }

        guard isVerificationActive else {
            warningLog("Reeived location but verification not active - ignoring")
            return
        }

        let accuracy = location.horizontalAccuracy
        let age = Date().timeIntervalSince(location.timestamp)

        debugLog(
            "Location: (\(location.coordinate.latitude), \(location.coordinate.longitude)) "
                + "accuracy: ±\(Int(accuracy))m, age: \(Int(age))s"
        )

        if accuracy < 0 {
            warningLog("Invalid location accuracy: \(accuracy) - skipping")
            return
        }

        if accuracy > 100 {
            warningLog("Low accuracy location: ±\(Int(accuracy))m - requesting better location")
            // still process it though
            locationManager?.requestLocation()
        }
        processLocationUpdate(location)
    }

    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location manager failed with error: \(error.localizedDescription)")

        failedLocationUpdates += 1

        if let clError = error as? CLError {
            switch clError.code {
            case .denied:
                errorLog("Location permission denied")
                // Stop verification if permission is denied
                if isVerificationActive {
                    stopVerification()
                }
                return

            case .locationUnknown:
                warningLog("Location temporarily unknown - will retry")

            default:
                warningLog("Location error code: \(clError.code.rawValue)")
            }
        }

        if failedLocationUpdates >= maxFailedUpdates {
            let delayInterval = min(
                pow(2.0, Double(failedLocationUpdates - maxFailedUpdates)), 60.0)
            warningLog(
                "Too many location failures (\(failedLocationUpdates)) - retrying in \(Int(delayInterval))s"
            )

            DispatchQueue.main.asyncAfter(deadline: .now() + delayInterval) { [weak self] in
                guard let self = self, self.isVerificationActive else { return }
                self.debugLog("Retrying location request after failures")
                self.locationManager?.requestLocation()
            }
        } else {
            // Retry immediately for first few failures
            debugLog(
                "Location failed, retrying immediately (attempt \(failedLocationUpdates)/\(maxFailedUpdates))"
            )
            locationManager?.requestLocation()
        }
    }

    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways:
            print("Location authorization: Always")
        case .authorizedWhenInUse:
            print("Location authorization: When in Use (may limit background functionality)")
        case .denied, .restricted:
            print("Location authorization: Denied or Restricted")
        case .notDetermined:
            print("Location authorization: Not Determined")
        @unknown default:
            print("Location authorization: Unknown status")
        }
    }

    // Add a method to get current verification status
    @objc public func getVerificationStatus() -> [String: Any] {
        let isActive = isVerificationActive
        let inGeofence = UserDefaults.standard.bool(forKey: "IS_IN_GEOFENCE")
        let coveredDuration = UserDefaults.standard.integer(forKey: "COVERED_DURATION")

        // Calculate elapsed time since verification started
        let verificationStartTime = UserDefaults.standard.double(forKey: "VERIFICATION_START_TIME")
        var elapsedMs = 0

        if verificationStartTime > 0 {
            elapsedMs = Int((Date().timeIntervalSince1970 - verificationStartTime) * 1000)  // convert to milliseconds
        }

        return [
            "isActive": isActive,
            "inGeofence": inGeofence,
            "coveredDuration": coveredDuration,
            "elapsedTime": elapsedMs,
            "timestamp": Date().timeIntervalSince1970,
        ]
    }
}
