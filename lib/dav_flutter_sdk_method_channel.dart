import 'dart:developer' as developer;

import 'package:dav_flutter_sdk/config.dart';
import 'package:dav_flutter_sdk/data/enums/permissions.dart';
import 'package:dav_flutter_sdk/data/models/image_result.dart';
import 'package:dav_flutter_sdk/data/models/location_coordinates.dart';
import 'package:dav_flutter_sdk/data/models/media.dart';
import 'package:dav_flutter_sdk/data/responses/permissions_response.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dav_flutter_sdk_platform_interface.dart';
import 'package:dav_flutter_sdk/core/initialization.dart';

// Handler function types
typedef DurationUpdateHandler = void Function(
    int duration, double latitude, double longitude, bool inBuffer);
typedef AccountSyncHandler = void Function(String accountData);
typedef UpdateRequestHandler = void Function(
    Map<String, dynamic> updateRequest);
typedef LogMessageHandler = void Function(
    String message, String level, String source);

/// Enhanced implementation supporting both iOS and Android native
class MethodChannelDavFlutterSdk extends DavFlutterSdkPlatform {
  /// Method channel for communication with native code
  final MethodChannel _channel = const MethodChannel('dav_flutter_sdk');

  /// Flag to track initialization status
  bool _isHandlerRegistered = false;

  // Handler variables
  DurationUpdateHandler? _durationUpdateHandler;
  AccountSyncHandler? _accountSyncHandler;
  UpdateRequestHandler? _updateRequestHandler;
  LogMessageHandler? _logMessageHandler;

  // Constructor to automatically register method call handler
  MethodChannelDavFlutterSdk() {
    registerMethodCallHandler();
  }

  // Setter methods for handlers with ability to clear them
  set durationUpdateHandler(DurationUpdateHandler? handler) {
    _durationUpdateHandler = handler;
  }

  set accountSyncHandler(AccountSyncHandler? handler) {
    _accountSyncHandler = handler;
  }

  set updateRequestHandler(UpdateRequestHandler? handler) {
    _updateRequestHandler = handler;
  }

  set logMessageHandler(LogMessageHandler? handler) {
    _logMessageHandler = handler;
  }

  /// Clear all registered handlers
  void clearAllHandlers() {
    _durationUpdateHandler = null;
    _accountSyncHandler = null;
    _updateRequestHandler = null;
    _logMessageHandler = null;
  }

  // =============================================================================
  // CORE SDK METHODS
  // =============================================================================

  @override
  Future<bool> isNativeVerificationActive() async {
    try {
      final bool result =
          await _channel.invokeMethod<bool>('isNativeVerificationActive') ??
              false;
      return result;
    } on PlatformException catch (e) {
      handleLogMessage('Error querying native verification state: ${e.message}',
          'error', 'flutter_sdk');
      return false;
    } catch (e) {
      handleLogMessage(
          'Unexpected error querying native verification state: $e',
          'error',
          'flutter_sdk');
      return false;
    }
  }

  @override
  Future<void> initialize(ClientConfig config) async {
    try {
      final Map<String, dynamic> configJson = config.toJson();
      configJson['userInformation'] = config.userInformation.toJson();
      configJson['notification'] = config.notification.toJson();
      configJson['backendUpdateUrl'] =
          "https://test.polarisdigitech.net/dav/api/v1/customer/verify";
      configJson['clientKey'] = config.clientKey;
      await _channel.invokeMethod('initialize', configJson);
      handleLogMessage(
          'SDK initialized successfully', 'success', 'flutter_sdk');
    } on PlatformException catch (e) {
      handleLogMessage(
          'Failed to initialize: ${e.message}', 'error', 'flutter_sdk');
      throw Exception('Failed to initialize: ${e.message}');
    } catch (e) {
      handleLogMessage(
          'Unexpected error during initialization: $e', 'error', 'flutter_sdk');
      throw Exception('Unexpected error during initialization: $e');
    }
  }

  @override
  Future<void> setVerificationSettings(VerificationConfig settings) async {
    try {
      await _channel.invokeMethod('setVerificationSettings', settings.toJson());
      handleLogMessage('Verification settings updated successfully', 'success',
          'flutter_sdk');
    } on PlatformException catch (e) {
      handleLogMessage('Failed to set verification settings: ${e.message}',
          'error', 'flutter_sdk');
      throw Exception('Failed to set verification settings: ${e.message}');
    } catch (e) {
      handleLogMessage('Unexpected error setting verification settings: $e',
          'error', 'flutter_sdk');
      throw Exception('Unexpected error setting verification settings: $e');
    }
  }

  @override
  Future<bool> isInitialized() async {
    try {
      final bool result =
          await _channel.invokeMethod<bool>('isInitialized') ?? false;
      return result;
    } on PlatformException catch (e) {
      handleLogMessage('Failed to check initialization status: ${e.message}',
          'error', 'flutter_sdk');
      return false;
    } catch (e) {
      handleLogMessage('Unexpected error checking initialization: $e', 'error',
          'flutter_sdk');
      return false;
    }
  }

  @override
  Future<void> scheduleBackendUpdateRetry() async {
    try {
      await _channel.invokeMethod('scheduleBackendUpdateRetry');
      handleLogMessage('Requested native backend update retry scheduling.',
          'info', 'flutter_sdk');
    } on MissingPluginException catch (e) {
      handleLogMessage(
          'Failed to schedule native backend update retry: ${e.message}',
          'error',
          'flutter_sdk');
      throw Exception('Missing plugin exception: ${e.message}');
    } catch (e) {
      handleLogMessage('Unexpected error scheduling backend update retry: $e',
          'error', 'flutter_sdk');
      throw Exception('Unexpected error scheduling backend update retry: $e');
    }
  }

  // =============================================================================
  // CAMERA / IMAGE PICKER METHODS
  // =============================================================================

  // Phase 5: Battery optimization request helper
  Future<bool> requestBatteryOptimizationExemption() async {
    try {
      final result = await _channel
          .invokeMethod<bool>('requestBatteryOptimizationExemption');
      return result ?? false;
    } on MissingPluginException catch (_) {
      return false;
    } on PlatformException catch (e) {
      handleLogMessage(
          'requestBatteryOptimizationExemption failed: ${e.message}',
          'error',
          'flutter_sdk');
      return false;
    } catch (e) {
      handleLogMessage(
          'Unexpected error requesting battery optimization exemption: $e',
          'error',
          'flutter_sdk');
      return false;
    }
  }

  @override
  Future<ImageResult> openCameraNative(CameraOptions options) async {
    try {
      // Validate options before sending to native
      if (!options.isValid) {
        final issues = options.validate();
        throw ArgumentError('Invalid camera options: ${issues.join(', ')}');
      }

      handleLogMessage(
          'Opening camera with options: $options', 'debug', 'flutter_sdk');

      final result =
          await _channel.invokeMethod<Object>('openCamera', options.toMap());
      if (result is Map) {
        final imageResult = ImageResult.fromMap(result);
        handleLogMessage(
          'Camera capture successful: ${imageResult.fileName ?? 'Unknown'} (${imageResult.width}x${imageResult.height})',
          'success',
          'flutter_sdk',
        );
        return imageResult;
      }
      throw Exception('Invalid result from openCamera');
    } on PlatformException catch (e) {
      handleLogMessage(
          'openCamera failed: ${e.message}', 'error', 'flutter_sdk');
      rethrow;
    } catch (e) {
      handleLogMessage(
          'Unexpected error openCamera: $e', 'error', 'flutter_sdk');
      rethrow;
    }
  }

  @override
  Future<List<ImageResult>> openImagePickerNative(PickerOptions options) async {
    try {
      // Validate options before sending to native
      if (!options.isValid) {
        final issues = options.validate();
        throw ArgumentError('Invalid picker options: ${issues.join(', ')}');
      }

      handleLogMessage('Opening image picker with options: $options', 'debug',
          'flutter_sdk');

      final result = await _channel.invokeMethod<Object>(
          'openImagePicker', options.toMap());
      if (result is List) {
        final imageResults =
            result.map((e) => ImageResult.fromMap(e as Map)).toList();

        handleLogMessage(
          'Image picker successful: ${imageResults.length} images selected',
          'success',
          'flutter_sdk',
        );

        return imageResults;
      }
      throw Exception('Invalid result from openImagePicker');
    } on PlatformException catch (e) {
      handleLogMessage(
          'openImagePicker failed: ${e.message}', 'error', 'flutter_sdk');
      rethrow;
    } catch (e) {
      handleLogMessage(
          'Unexpected error openImagePicker: $e', 'error', 'flutter_sdk');
      rethrow;
    }
  }

  @override
  Future<bool> requestCameraPermissionNative() async {
    try {
      final bool result =
          await _channel.invokeMethod<bool>('requestCameraPermission') ?? false;
      return result;
    } on PlatformException catch (e) {
      handleLogMessage('requestCameraPermission failed: ${e.message}',
          'warning', 'flutter_sdk');
      return false;
    }
  }

  @override
  Future<bool> requestPhotoLibraryPermissionNative() async {
    try {
      final bool result =
          await _channel.invokeMethod<bool>('requestPhotoLibraryPermission') ??
              false;
      return result;
    } on PlatformException catch (e) {
      handleLogMessage('requestPhotoLibraryPermission failed: ${e.message}',
          'warning', 'flutter_sdk');
      return false;
    }
  }

  @override
  Future<bool> checkCameraPermissionNative() async {
    try {
      final bool result =
          await _channel.invokeMethod<bool>('checkCameraPermission') ?? false;
      return result;
    } on PlatformException catch (e) {
      handleLogMessage('checkCameraPermission failed: ${e.message}', 'warning',
          'flutter_sdk');
      return false;
    }
  }

  @override
  Future<bool> checkPhotoLibraryPermissionNative() async {
    try {
      final bool result =
          await _channel.invokeMethod<bool>('checkPhotoLibraryPermission') ??
              false;
      return result;
    } on PlatformException catch (e) {
      handleLogMessage('checkPhotoLibraryPermission failed: ${e.message}',
          'warning', 'flutter_sdk');
      return false;
    }
  }

  // =============================================================================
  // LOCATION METHODS
  // =============================================================================

  @override
  Future<LocationCoordinates> getCurrentLocationNative() async {
    try {
      final res = await _channel.invokeMethod<Object>('getCurrentLocation');
      if (res is Map) {
        return LocationCoordinates.fromMap(res);
      }
      throw Exception('Invalid response from getCurrentLocation');
    } on PlatformException catch (e) {
      handleLogMessage(
          'getCurrentLocation failed: ${e.message}', 'error', 'flutter_sdk');
      rethrow;
    } catch (e) {
      handleLogMessage(
          'Unexpected error getCurrentLocation: $e', 'error', 'flutter_sdk');
      rethrow;
    }
  }

  @override
  Future<bool> isLocationServicesEnabledNative() async {
    try {
      final bool result =
          await _channel.invokeMethod<bool>('isLocationServicesEnabled') ??
              false;
      return result;
    } on PlatformException catch (e) {
      handleLogMessage('isLocationServicesEnabled failed: ${e.message}',
          'warning', 'flutter_sdk');
      return false;
    }
  }

  // =============================================================================
  // PERMISSION METHODS
  // =============================================================================

  @override
  Future<LocationPermissionResult> requestLocationPermissionNative() async {
    try {
      final res =
          await _channel.invokeMethod<Object>('requestLocationPermission');

      debugPrint('Location permission: ${res}');

      if (res is Map) {
        // Ensure we handle 'canAskAgain' for permanently denied
        return LocationPermissionResult.fromMap({
          'granted': res['granted'] ?? false,
          'status': res['status'] ?? 'denied',
          'canAskAgain': res['canAskAgain'] ?? true,
          'error': res['error'],
        });
      }

      return LocationPermissionResult(
        granted: false,
        status: LocationPermissionStatus.denied,
        canAskAgain: true,
        error: 'Invalid response format',
      );
    } on PlatformException catch (e) {
      handleLogMessage('Error requesting location permission: ${e.message}',
          'warning', 'flutter_sdk');

      return LocationPermissionResult(
        granted: false,
        status: LocationPermissionStatus.denied,
        canAskAgain: true,
        error: e.message,
      );
    }
  }

  @override
  Future<LocationPermissionResult>
      requestBackgroundLocationPermissionNative() async {
    try {
      final res = await _channel
          .invokeMethod<Object>('requestBackgroundLocationPermission');

      if (res is Map) {
        return LocationPermissionResult.fromMap({
          'granted': res['granted'] ?? false,
          'status': res['status'] ?? 'denied',
          'canAskAgain': res['canAskAgain'] ?? true, // Default true if missing
          'error': res['error'],
        });
      }

      return LocationPermissionResult(
        granted: false,
        status: LocationPermissionStatus.denied,
        canAskAgain: true,
        error: 'Invalid response format',
      );
    } on PlatformException catch (e) {
      handleLogMessage(
          'requestBackgroundLocationPermission failed: ${e.message}',
          'warning',
          'flutter_sdk');
      return LocationPermissionResult(
        granted: false,
        status: LocationPermissionStatus.denied,
        canAskAgain: true,
        error: e.message,
      );
    }
  }

  @override
  Future<NotificationPermissionResult>
      requestNotificationPermissionNative() async {
    try {
      final res =
          await _channel.invokeMethod<Object>('requestNotificationPermission');

      if (res is Map) {
        return NotificationPermissionResult.fromMap({
          'granted': res['granted'] ?? false,
          'status': res['status'] ?? 'denied',
          'alert': res['alert'] ?? false,
          'badge': res['badge'] ?? false,
          'sound': res['sound'] ?? false,
          'canAskAgain': res['canAskAgain'] ?? true, // default true
          'message': res['message'],
        });
      }

      return NotificationPermissionResult(
        granted: false,
        status: NotificationPermissionStatus.denied,
        alert: false,
        badge: false,
        sound: false,
        canAskAgain: true,
        message: 'Invalid response format',
      );
    } on PlatformException catch (e) {
      handleLogMessage(
        'requestNotificationPermission failed: ${e.message}',
        'warning',
        'flutter_sdk',
      );
      return NotificationPermissionResult(
        granted: false,
        status: NotificationPermissionStatus.denied,
        alert: false,
        badge: false,
        sound: false,
        canAskAgain: true,
        message: e.message,
      );
    }
  }

  @override
  Future<PermissionStatus> checkPermissionsNative() async {
    try {
      final res = await _channel.invokeMethod<Object>('checkPermissions');

      if (res is Map) {
        return PermissionStatus.fromMap(res);
      }

      // Log unexpected response format
      handleLogMessage(
          'checkPermissions returned unexpected format: ${res.runtimeType}',
          'warning',
          'flutter_sdk');
      return PermissionStatus(
        location: LocationPermissionInfo(
          hasBasicLocation: false,
          hasBackgroundLocation: false,
          locationServicesEnabled: false,
          canRequestBasicLocation: false,
          canRequestBackgroundLocation: false,
          status: 'error',
        ),
        notifications: NotificationPermissionInfo(
          enabled: false,
          canRequest: false,
          status: 'error',
          alert: false,
          badge: false,
          sound: false,
        ),
        missingPermissions: ['location', 'notifications'],
        allPermissionsGranted: false,
        error: 'Invalid response format',
      );
    } on PlatformException catch (e) {
      handleLogMessage(
          'checkPermissions failed: ${e.message}', 'error', 'flutter_sdk');

      // Return a PermissionStatus with error instead of default values
      return PermissionStatus(
        location: LocationPermissionInfo(
          hasBasicLocation: false,
          hasBackgroundLocation: false,
          locationServicesEnabled: false,
          canRequestBasicLocation: false,
          canRequestBackgroundLocation: false,
          status: 'error',
        ),
        notifications: NotificationPermissionInfo(
          enabled: false,
          canRequest: false,
          status: 'error',
          alert: false,
          badge: false,
          sound: false,
        ),
        missingPermissions: ['location', 'notifications'],
        allPermissionsGranted: false,
        error: e.message,
      );
    }
  }

  @override
  Future<bool> openAppSettingsNative(
      {AppSettingsType type = AppSettingsType.app}) async {
    try {
      final bool res = await _channel.invokeMethod<bool>(
            'openAppSettings',
            {
              'type': type.toString().split('.').last
            }, // send "app", "location", or "notifications"
          ) ??
          false;
      return res;
    } on PlatformException catch (e) {
      handleLogMessage(
          'openAppSettings failed: ${e.message}', 'warning', 'flutter_sdk');
      return false;
    }
  }

  // =============================================================================
  // METHOD CALL HANDLER REGISTRATION
  // =============================================================================

  @override
  void registerMethodCallHandler() {
    if (!_isHandlerRegistered) {
      _channel.setMethodCallHandler(_handleMethodCall);
      _isHandlerRegistered = true;
      handleLogMessage(
          'DAV Flutter SDK Method Channel initialized and handler registered',
          'info',
          'flutter_sdk');
    }
  }

  void unregisterMethodCallHandler() {
    if (_isHandlerRegistered) {
      _channel.setMethodCallHandler(null);
      _isHandlerRegistered = false;
      handleLogMessage('DAV Flutter SDK Method Channel handler unregistered',
          'info', 'flutter_sdk');
    }
  }

  // =============================================================================
  // INTERNAL METHOD CALL HANDLERS
  // =============================================================================

  /// Handles method calls from the native platform
  Future<dynamic> _handleMethodCall(MethodCall call) async {
    try {
      switch (call.method) {
        case 'updateDurationCovered':
          _handleUpdateDurationCovered(call.arguments);
          break;

        case 'syncVerificationData':
          _handleSyncVerificationData(call.arguments);
          break;

        case 'verificationCompleted':
          _handleVerificationCompleted(call.arguments);
          break;

        case 'logMessage':
          _handleLogMessageCall(call.arguments);
          break;

        case 'verificationResumed':
          _handleVerificationResumed(call.arguments);
          break;

        case 'verification_stopped':
          _handleVerificationStopped(call.arguments);
          break;

        case 'verification_failed_on_backend':
          _handleVerificationFailedOnBackend(call.arguments);
          break;

        case 'verification_stopped_remotely':
          _handleVerificationStoppedRemotely(call.arguments);
          break;

        default:
          handleLogMessage(
              'Unknown method call: ${call.method}', 'warning', 'flutter_sdk');
      }
      return true;
    } catch (e) {
      handleLogMessage('Error handling method call ${call.method}: $e', 'error',
          'flutter_sdk');
      return false;
    }
  }

  /// Handles update duration covered calls
  void _handleUpdateDurationCovered(dynamic arguments) {
    try {
      if (arguments is! Map) {
        throw FormatException(
            'Invalid arguments format for updateDurationCovered');
      }

      final Map<dynamic, dynamic> args = arguments;
      final int duration = args['duration'] as int? ?? 0;
      final double latitude = (args['latitude'] as num?)?.toDouble() ?? 0.0;
      final double longitude = (args['longitude'] as num?)?.toDouble() ?? 0.0;
      final bool inBuffer = args['inBuffer'] as bool? ?? false;
      final int elapsedTime = args['elapsedTime'] as int? ?? 0;

      // Forward to platform interface handler
      handleUpdateDurationCovered(duration, latitude, longitude, inBuffer);

      // Emit for UI updates through InitializationManager stream
      InitializationManager.emitVerificationEvent({
        'type': 'progress',
        'duration': duration,
        'latitude': latitude,
        'longitude': longitude,
        'inBuffer': inBuffer,
        'elapsedTime': elapsedTime,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      handleLogMessage(
          'Error in _handleUpdateDurationCovered: $e', 'error', 'flutter_sdk');
    }
  }

  /// Handles sync verification data calls
  void _handleSyncVerificationData(dynamic arguments) {
    try {
      if (arguments is! Map) {
        throw FormatException(
            'Invalid arguments format for syncVerificationData');
      }

      final Map<dynamic, dynamic> args = arguments;
      if (args.containsKey('accountData')) {
        final String accountData = args['accountData'] as String? ?? '';
        handleSyncVerificationData(accountData);
      } else if (args.containsKey('updateRequest')) {
        final Map<String, dynamic> updateRequest =
            Map<String, dynamic>.from(args['updateRequest'] as Map);
        handleVerificationUpdateRequest(updateRequest);
      }
    } catch (e) {
      handleLogMessage(
          'Error in _handleSyncVerificationData: $e', 'error', 'flutter_sdk');
    }
  }

  /// Handles verification completed calls
  void _handleVerificationCompleted(dynamic arguments) {
    try {
      if (arguments is! Map) {
        throw FormatException(
            'Invalid arguments format for verificationCompleted');
      }

      final Map<dynamic, dynamic> args = arguments;
      final String status = args['status'] as String? ?? 'FAILED';
      final int duration = args['duration'] as int? ?? 0;
      final String date = status == 'VERIFIED'
          ? args['verifiedDate'] as String? ?? ''
          : args['failedDate'] as String? ?? '';
      final dynamic accountId = args['accountId'] ?? 0;

      handleLogMessage(
          "Verification completed - Status: $status, AccountId: $accountId",
          'info',
          'flutter_sdk');

      // Map status to enum if needed in the future.

      // Emit completion
      InitializationManager.emitVerificationEvent({
        'type': 'verification_completed',
        'status': status,
        'duration': duration,
        'date': date,
        'accountId': accountId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      handleLogMessage(
          'Error in _handleVerificationCompleted: $e', 'error', 'flutter_sdk');
    }
  }

  /// Handles verification resumed calls (from native restart)
  void _handleVerificationResumed(dynamic arguments) {
    try {
      if (arguments is! Map) {
        throw FormatException(
            'Invalid arguments format for verificationResumed');
      }

      final Map<dynamic, dynamic> args = arguments;
      handleLogMessage(
          'Verification resumed from native platform - Status: ${args['isActive']}',
          'info',
          'flutter_sdk');

      // Emit resume event
      InitializationManager.emitVerificationEvent({
        'type': 'verification_resumed',
        'isActive': args['isActive'] ?? false,
        'inGeofence': args['inGeofence'] ?? false,
        'coveredDuration': args['coveredDuration'] ?? 0,
        'timestamp': args['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      handleLogMessage(
          'Error in _handleVerificationResumed: $e', 'error', 'flutter_sdk');
    }
  }

  /// Handles verification stopped event (account switch detected)
  void _handleVerificationStopped(dynamic arguments) {
    try {
      if (arguments is! Map) {
        throw FormatException(
            'Invalid arguments format for verification_stopped');
      }

      final Map<dynamic, dynamic> args = arguments;
      final String event = args['event'] as String? ?? 'verification_stopped';
      final String reason =
          args['reason'] as String? ?? 'Account switch detected';

      handleLogMessage(
          'Verification stopped: $reason', 'warning', 'flutter_sdk');

      // Emit event for UI notification
      InitializationManager.emitVerificationEvent({
        'type': 'verification_stopped',
        'event': event,
        'reason': reason,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      handleLogMessage(
          'Error in _handleVerificationStopped: $e', 'error', 'flutter_sdk');
    }
  }

  /// Handles verification failed on backend event (new device login with pending verification)
  void _handleVerificationFailedOnBackend(dynamic arguments) {
    try {
      if (arguments is! Map) {
        throw FormatException(
            'Invalid arguments format for verification_failed_on_backend');
      }

      final Map<dynamic, dynamic> args = arguments;
      final String event =
          args['event'] as String? ?? 'verification_failed_on_backend';
      final String reason = args['reason'] as String? ??
          'New device login detected with pending verification';

      handleLogMessage(
          'Verification failed on backend: $reason', 'warning', 'flutter_sdk');

      // Emit event for UI notification
      InitializationManager.emitVerificationEvent({
        'type': 'verification_failed_on_backend',
        'event': event,
        'reason': reason,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      handleLogMessage('Error in _handleVerificationFailedOnBackend: $e',
          'error', 'flutter_sdk');
    }
  }

  /// Handles verification stopped remotely event (backend verification completed elsewhere)
  void _handleVerificationStoppedRemotely(dynamic arguments) {
    try {
      if (arguments is! Map) {
        throw FormatException(
            'Invalid arguments format for verification_stopped_remotely');
      }

      final Map<dynamic, dynamic> args = arguments;
      final String event =
          args['event'] as String? ?? 'verification_stopped_remotely';
      final String reason = args['reason'] as String? ??
          'Verification completed on another device';

      handleLogMessage(
          'Verification stopped remotely: $reason', 'info', 'flutter_sdk');

      // Emit event for UI notification
      InitializationManager.emitVerificationEvent({
        'type': 'verification_stopped_remotely',
        'event': event,
        'reason': reason,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      handleLogMessage('Error in _handleVerificationStoppedRemotely: $e',
          'error', 'flutter_sdk');
    }
  }

  /// Handles log message calls from native platforms
  void _handleLogMessageCall(dynamic arguments) {
    try {
      if (arguments is! Map) {
        throw FormatException('Invalid arguments format for logMessage');
      }

      final Map<dynamic, dynamic> args = arguments;
      final String message = args['message'] as String? ?? '';
      final String level = args['level'] as String? ?? 'debug';
      final String source = args['source'] as String? ?? 'native';

      handleLogMessage(message, level, source);
    } catch (e) {
      handleLogMessage(
          'Error in _handleLogMessageCall: $e', 'error', 'flutter_sdk');
    }
  }

  // =============================================================================
  // PLATFORM INTERFACE HANDLER IMPLEMENTATIONS
  // =============================================================================

  @override
  void handleUpdateDurationCovered(
      int duration, double latitude, double longitude, bool inBuffer) {
    if (_durationUpdateHandler != null) {
      _durationUpdateHandler!(duration, latitude, longitude, inBuffer);
    } else {
      // Default implementation
      handleLogMessage(
          'Verification update - Duration: ${duration}ms, Location: [$latitude, $longitude], In buffer: $inBuffer',
          'debug',
          'flutter_sdk');
    }
  }

  @override
  void handleSyncVerificationData(String accountData) {
    if (_accountSyncHandler != null) {
      _accountSyncHandler!(accountData);
    } else {
      // Default implementation
      handleLogMessage(
          'Account data sync requested: ${accountData.length} characters',
          'debug',
          'flutter_sdk');
    }
  }

  @override
  void handleVerificationUpdateRequest(Map<String, dynamic> updateRequest) {
    if (_updateRequestHandler != null) {
      _updateRequestHandler!(updateRequest);
    } else {
      // Default implementation
      handleLogMessage('Verification update request received: $updateRequest',
          'debug', 'flutter_sdk');
    }
  }

  // =============================================================================
  // UTILITY METHODS
  // =============================================================================

  void handleLogMessage(String message, String level, String source) {
    // Forward to registered handler if available
    if (_logMessageHandler != null) {
      _logMessageHandler!(message, level, source);
    }

    // Always print to console with appropriate formatting (in debug mode)
    assert(() {
      final String prefix = '[$source][$level]';

      // Format log based on level with colors
      switch (level.toLowerCase()) {
        case 'error':
          developer.log('\x1B[31m$prefix $message\x1B[0m'); // Red
          break;
        case 'success':
          developer.log('\x1B[32m$prefix $message\x1B[0m'); // Green
          break;
        case 'info':
          developer.log('\x1B[36m$prefix $message\x1B[0m'); // Blue
          break;
        case 'warning':
          developer.log('\x1B[33m$prefix $message\x1B[0m'); // Yellow
          break;
        case 'debug':
        default:
          developer.log('\x1B[90m$prefix $message\x1B[0m'); // Gray
          break;
      }
      return true;
    }());
  }

  /// Returns default permission response structure
  // _getDefaultPermissionStatus no longer used.
}
