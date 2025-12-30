import 'package:dav_flutter_sdk/config.dart';
import 'package:dav_flutter_sdk/core/initialization.dart';
import 'package:dav_flutter_sdk/data/enums/permissions.dart';
import 'package:dav_flutter_sdk/data/enums/verification_status.dart';
import 'package:dav_flutter_sdk/data/models/custom_verification_settings.dart';
import 'package:dav_flutter_sdk/data/models/image_result.dart';
import 'package:dav_flutter_sdk/data/models/location_coordinates.dart';
import 'package:dav_flutter_sdk/data/models/media.dart';
import 'package:dav_flutter_sdk/data/models/place_address.dart';
import 'package:dav_flutter_sdk/data/requests/account_request.dart';
import 'package:dav_flutter_sdk/data/requests/address_request.dart';
import 'package:dav_flutter_sdk/data/requests/identity_request.dart';
import 'package:dav_flutter_sdk/data/responses/account_response.dart';
import 'package:dav_flutter_sdk/data/responses/permissions_response.dart';

import 'package:flutter/services.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'dav_flutter_sdk_method_channel.dart';

abstract class DavFlutterSdkPlatform extends PlatformInterface {
  /// Returns true if native verification is currently active (Android/iOS)
  Future<bool> isNativeVerificationActive() {
    throw UnimplementedError(
        'isNativeVerificationActive() has not been implemented.');
  }

  static const MethodChannel _channel = MethodChannel('dav_flutter_sdk');

  /// Constructs a DavFlutterSdkPlatform.
  DavFlutterSdkPlatform() : super(token: _token);

  static final Object _token = Object();

  static DavFlutterSdkPlatform _instance = MethodChannelDavFlutterSdk();

  /// The default instance of [DavFlutterSdkPlatform] to use.
  ///
  /// Defaults to [MethodChannelDavFlutterSdk].
  static DavFlutterSdkPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [DavFlutterSdkPlatform] when
  /// they register themselves.
  static set instance(DavFlutterSdkPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<void> initialize(ClientConfig config) {
    throw UnimplementedError('initialize() has not been implemented.');
  }

  Future<void> setVerificationSettings(VerificationConfig settings) {
    throw UnimplementedError('setUserInfo() has not been implemented.');
  }

  Future<bool> isInitialized() {
    throw UnimplementedError('isInitialized() has not been implemented.');
  }

  Future<void> scheduleBackendUpdateRetry() {
    throw UnimplementedError(
        'scheduleBackendUpdateRetry() has not been implemented.');
  }

  void registerMethodCallHandler() {
    throw UnimplementedError(
        'registerMethodCallHandler() has not been implemented.');
  }

  // --- Camera / picker ---
  Future<ImageResult> openCameraNative(CameraOptions options) =>
      throw UnimplementedError();
  Future<List<ImageResult>> openImagePickerNative(PickerOptions options) =>
      throw UnimplementedError();
  Future<bool> requestCameraPermissionNative() => throw UnimplementedError();
  Future<bool> requestPhotoLibraryPermissionNative() =>
      throw UnimplementedError();
  Future<bool> checkCameraPermissionNative() => throw UnimplementedError();
  Future<bool> checkPhotoLibraryPermissionNative() =>
      throw UnimplementedError();

  // --- Location ---
  Future<LocationCoordinates> getCurrentLocationNative() =>
      throw UnimplementedError();
  Future<bool> isLocationServicesEnabledNative() => throw UnimplementedError();

  // --- Permissions ---
  Future<LocationPermissionResult> requestLocationPermissionNative() =>
      throw UnimplementedError();
  Future<LocationPermissionResult>
      requestBackgroundLocationPermissionNative() => throw UnimplementedError();

  Future<NotificationPermissionResult> requestNotificationPermissionNative() =>
      throw UnimplementedError();
  Future<PermissionStatus> checkPermissionsNative() =>
      throw UnimplementedError();

  Future<bool> openAppSettingsNative({required AppSettingsType type}) =>
      throw UnimplementedError();

  // Method call handlers
  void handleUpdateDurationCovered(
      int duration, double latitude, double longitude, bool inBuffer) {
    // Override in implementation
  }

  void handleSyncVerificationData(String accountData) {
    // Override in implementation
  }

  void handleVerificationUpdateRequest(Map<String, dynamic> updateRequest) {
    // Override in implementation
  }

  static Future<bool> startVerification(
      String accountData, String settingsData) async {
    try {
      final bool result = await _channel.invokeMethod('startVerification', {
        'account': accountData,
        'settings': settingsData,
      });

      if (result) {
        print('Verification started successfully');
      } else {
        print('Verification failed to start');
      }
      return result;
    } on PlatformException catch (e) {
      print('Error starting verification: ${e.message}');
      throw Exception("Failed to start verification: ${e.message}");
    }
  }

  static Future<Map<String, dynamic>> startVerificationWithAccount({
    required AccountRequest account,
    required AddressRequest address,
    IdentityRequest? identity,
    CustomVerificationSettings? customSettings,
  }) async {
    try {
      final Map<String, dynamic> arguments = {
        'account': _accountRequestToMap(account),
        'address': _addressRequestToMap(address),
      };

      if (identity != null) {
        arguments['identity'] = _identityRequestToMap(identity);
      }

      if (customSettings != null) {
        arguments['customSettings'] = customSettings.toJson();
      }

      final result = await _channel.invokeMethod(
        'startVerificationWithAccount',
        arguments,
      );

      // Emit verification_started event to trigger account status update
      InitializationManager.emitVerificationEvent({
        'type': 'verification_started',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      return Map<String, dynamic>.from(result as Map);
    } on PlatformException catch (e) {
      throw Exception(
        'Failed to start verification with account: ${e.code} - ${e.message}',
      );
    }
  }

  static Future<bool> stopVerification() async {
    try {
      final bool result = await _channel.invokeMethod('stopVerification');
      return result;
    } on PlatformException catch (e) {
      print('Error stopping verification: ${e.message}');
      throw Exception("Failed to stop verification: ${e.message}");
    }
  }

  static Future<bool> continueVerification() async {
    try {
      final bool result = await _channel.invokeMethod('continueVerification');
      return result;
    } on PlatformException catch (e) {
      print('Error continuing verification: ${e.message}');
      throw Exception("Failed to continue verification: ${e.message}");
    }
  }

  static Future<bool> checkAndResumeVerification() async {
    return await _channel.invokeMethod('checkAndResumeVerification');
  }

  /// Android only: Request to ignore battery optimizations for the app.
  /// Returns true if optimizations are currently ignored (before or after the prompt).
  /// On iOS or when unavailable, returns false.
  static Future<bool> requestBatteryOptimizationExemption() async {
    try {
      final result =
          await _channel.invokeMethod('requestBatteryOptimizationExemption');
      if (result is bool) return result;
      return false;
    } on MissingPluginException catch (_) {
      // iOS or method not available
      return false;
    } on PlatformException catch (e) {
      print('Battery optimization exemption failed: ${e.message}');
      return false;
    } catch (e) {
      print('Unexpected error requesting battery optimization exemption: $e');
      return false;
    }
  }

  // Add a static method to get verification status
  static Future<Map<String, dynamic>> getVerificationStatus() async {
    try {
      final result = await _channel.invokeMethod('getVerificationStatus');

      // Safely convert the result to Map<String, dynamic>
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      } else {
        print('Unexpected result type: ${result.runtimeType}');
        return {
          'isActive': false,
          'inGeofence': false,
          'coveredDuration': 0,
          'timestamp': DateTime.now().millisecondsSinceEpoch / 1000,
          'error': 'Invalid result type'
        };
      }
    } on PlatformException catch (e) {
      print('Error getting verification status: ${e.message}');
      return {
        'isActive': false,
        'inGeofence': false,
        'coveredDuration': 0,
        'timestamp': DateTime.now().millisecondsSinceEpoch / 1000,
        'error': e.message
      };
    }
  }

  static Future<AccountResponse> fetchAccountInfo(String referenceId) async {
    try {
      final result = await _channel.invokeMethod(
        'fetchAccountInfo',
        {'referenceId': referenceId},
      );
      return AccountResponse.fromJson(Map<String, dynamic>.from(result));
    } on PlatformException catch (e) {
      throw Exception('Failed to fetch account info: ${e.code} - ${e.message}');
    } catch (e) {
      throw Exception('Unexpected error fetching account info: $e');
    }
  }

  /// Get just the account status (lighter than full account fetch)
  /// Returns: VerificationStatus enum
  static Future<VerificationStatus> getUserAccountStatus(
      String referenceId) async {
    try {
      final result = await _channel.invokeMethod(
        'getUserAccountStatus',
        {'referenceId': referenceId},
      );

      // Native returns a String, convert it to enum
      final statusString = result as String;
      return VerificationStatus.getByString(statusString);
    } on PlatformException catch (e) {
      // Return NOT_STARTED on error (native does the same)
      print('Failed to fetch status: ${e.message}, returning NOT_STARTED');
      return VerificationStatus.NOT_STARTED;
    } catch (e) {
      print('Unexpected error fetching status: $e, returning NOT_STARTED');
      return VerificationStatus.NOT_STARTED;
    }
  }

  // ========== PRIORITY 1: GEOCODING METHODS ==========

  static Future<PlaceAddress> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final result = await _channel.invokeMethod(
        'reverseGeocode',
        {
          'latitude': latitude,
          'longitude': longitude,
        },
      );

      return PlaceAddress.fromMap(Map<String, dynamic>.from(result));
    } on PlatformException catch (e) {
      throw Exception('Failed to reverse geocode: ${e.code} - ${e.message}');
    } catch (e) {
      throw Exception('Unexpected error reverse geocoding: $e');
    }
  }

  /// Get address details from Google Place ID
  /// Covers: getPlaceAddressFromPlaceId from your original code
  static Future<PlaceAddress> getPlaceFromPlaceId(String placeId) async {
    try {
      final result = await _channel.invokeMethod(
        'getPlaceFromPlaceId',
        {'placeId': placeId},
      );

      return PlaceAddress.fromMap(Map<String, dynamic>.from(result));
    } on PlatformException catch (e) {
      throw Exception('Failed to get place details: ${e.code} - ${e.message}');
    } catch (e) {
      throw Exception('Unexpected error getting place details: $e');
    }
  }

  /// Get autocomplete predictions from native (keeps API key off Dart)
  static Future<List<Map<String, String>>> placeAutocomplete({
    required String input,
    List<String>? countries,
  }) async {
    try {
      final result = await _channel.invokeMethod(
        'placeAutocomplete',
        {
          'input': input,
          if (countries != null) 'countries': countries,
        },
      );
      final list = (result as List)
          .map((e) => Map<String, String>.from(e as Map))
          .toList();
      return list;
    } on PlatformException catch (e) {
      throw Exception('Failed to autocomplete: ${e.code} - ${e.message}');
    } catch (e) {
      throw Exception('Unexpected error in autocomplete: $e');
    }
  }

  // Helper method to convert AccountRequest to Map
  static Map<String, dynamic> _accountRequestToMap(AccountRequest account) {
    return {
      'referenceId': account.referenceId,
      'firstname': account.firstname,
      'lastname': account.lastname,
      'otherNames': account.otherNames,
      'dateOfBirth': account.dateOfBirth?.toIso8601String(),
      'phoneNumber': account.phoneNumber,
      'email': account.email,
      'gender': account.gender?.name,
      'passportPath': account.passport?.uri,
    };
  }

// Helper method to convert AddressRequest to Map
  static Map<String, dynamic> _addressRequestToMap(AddressRequest address) {
    return {
      'houseNumber': address.houseNumber,
      'streetName': address.streetName,
      'areaName': address.areaName,
      'lga': address.lga,
      'state': address.state,
      'nearestBusStop': address.nearestBusStop,
      'nearestLandmark': address.nearestLandmark,
      'type': address.type?.name,
      'latitude': address.latitude,
      'longitude': address.longitude,
      'proofOfAddress': address.proofOfAddress?.name,
      'housePicturePath': address.housePicture?.uri,
      'utilityBillPicturePath': address.utilityBillPicture?.uri,
    };
  }

// Helper method to convert IdentityRequest to Map
  static Map<String, dynamic> _identityRequestToMap(IdentityRequest identity) {
    return {
      'idNumber': identity.idNumber,
      'idType': identity.idType?.name,
      'idPicturePath': identity.idPicture?.uri,
    };
  }
}
