// lib/utils/dav_config.dart
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool _isInitialized = false;

class DavConfig {
  // Getter to check if DAV is initialized with user
  bool get isInitialized => _isInitialized;

  // Initialize with user data (single step; no manual dependency registration required)
  Future<bool> initializeWithUser({
    required String userRefId,
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    Gender gender = Gender.Male,
  }) async {
    if (_isInitialized) return true;

    try {
      debugPrint('Initializing DAV SDK with user data...');
      await DavFlutterSdk.initialize(
        clientKey: 'FRT123JHIOHKH098HGH34JHIOHKH098HGH34',
        userInformation: UserConfig(
          userRefId: userRefId,
          firstname: firstName,
          lastname: lastName,
          email: email,
          phoneNumber: phoneNumber,
          gender: gender,
          addressType: AddressType.HOME,
        ),
        notification: DavNotification(
          id: 21,
          channelKey: 'Verification App',
          channelName: 'Transakt',
          channelDescription: 'Verification App Notification Channel',
        ),
        mapScreenConfig: MapScreenConfig(
          initialZoom: 16.0,
          enableSatelliteView: true,
          enableHybidView: true,
          titleText: 'Confirm My Location',
          searchHintText: 'Search for your address',
          confirmButtonText: 'Confirm Location',
          showWidgetsBorder: true,
          showAppBar: true,
        ),
        primaryLight: const Color(0xFF4A148C),
        primaryDark: const Color(0xFF7E57C2),
        idFieldsConfig: IdFieldsConfig(
          idCard: false,
          passport: true,
          housePicture: false,
          proofOfAddress: false,
        ),
      );

      // Verify that initialization was successful
      final isSDKInitialized = await DavFlutterSdk.isInitialized();
      if (isSDKInitialized) {
        debugPrint('DAV SDK initialized successfully');
        _isInitialized = true;
        return true;
      } else {
        debugPrint('DAV SDK initialization reported as incomplete');
        _isInitialized = false;
        return false;
      }
    } catch (e) {
      debugPrint('Error initializing DAV SDK: $e');
      _isInitialized = false;
      return false;
    }
  }

  void reset() {
    _isInitialized = false;
  }
}

// Create a provider for the DavConfig
final davConfigProvider = Provider<DavConfig>((ref) => DavConfig());
