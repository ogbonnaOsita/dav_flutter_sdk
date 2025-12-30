import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/material.dart';

class DavConfig {
  static Future<void> initializeAndStart(BuildContext context) async {
    await DavFlutterSdk.initialize(
      clientKey: 'YOUR_CLIENT_KEY',
      userInformation: UserConfig(
        userRefId: 'USER_REFERENCE_ID',
        firstname: 'John',
        lastname: 'Doe',
        email: 'abc@mail.com',
        phoneNumber: '08123456789',
        gender: Gender.Male,
        addressType: AddressType.HOME,
      ),
      notification: DavNotification(
        id: 21,
        channelKey: 'Verification App',
        channelName: 'Your App',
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
        supportedCountries: ['NG'],
      ),
      // Simplified theming: provide just two colors
      primaryLight: const Color(0xFF4A148C),
      primaryDark: const Color(0xFF7E57C2),
      idFieldsConfig: IdFieldsConfig(
        idCard: false,
        proofOfAddress: false,
      ),
    );

    // Launch the verification UI
    await DavFlutterSdk.start(context);
  }
}
