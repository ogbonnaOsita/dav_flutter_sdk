import 'package:dav_flutter_sdk/data/enums/permissions.dart';
import 'package:dav_flutter_sdk/data/responses/permissions_response.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LocationPermissionHandler {
  static final DavFlutterSdkPlatform _davSdk = DavFlutterSdkPlatform.instance;

  static Future<bool> checkAndRequestLocationPermission({
    required BuildContext context,
  }) async {
    try {
      // 1) Request/check foreground (when-in-use) location permission.
      LocationPermissionResult locationResult =
          await _davSdk.requestLocationPermissionNative();

      debugPrint('Location permission: ${locationResult}');

      // If already granted -> continue
      if (!locationResult.granted) {
        // If user previously denied but can be asked again, re-request once.
        final bool canAskAgain = locationResult.canAskAgain;
        if (locationResult.status == LocationPermissionStatus.denied &&
            canAskAgain) {
          locationResult = await _davSdk.requestLocationPermissionNative();
        }

        // Still not granted at this point
        if (!locationResult.granted) {
          // If the platform indicates we cannot ask again, prompt user to open settings.
          final bool cannotAskAgain = !locationResult.canAskAgain;
          if (cannotAskAgain && context.mounted) {
            await _showLocationPermissionDialog(
              context,
              'Location Access Required',
              'Location permission is required for this feature. Please enable it in your device settings.',
              // Note: keep isBackgroundLocation false here (foreground request).
              isBackgroundLocation: false,
            );
          }
          return false;
        }
      }

      LocationPermissionResult backgroundResult =
          await _davSdk.requestBackgroundLocationPermissionNative();

      debugPrint('Background location permission: ${backgroundResult}');

      if (!backgroundResult.granted) {
        final bool bgCanAskAgain = backgroundResult.canAskAgain;
        // If the user cannot be asked again, show settings dialog (so they can enable Always).
        if (bgCanAskAgain && context.mounted) {
          await _showLocationPermissionDialog(
            context,
            'Background Location Required',
            'Background location access is required for continuous tracking. Please enable "Always" location access in your device settings.',
            isBackgroundLocation: true,
          );
        }
        return false;
      }

      // All required permissions granted
      return true;
    } on PlatformException catch (e, st) {
      debugPrint('PlatformException while requesting permissions: $e\n$st');
      return false;
    } catch (e, st) {
      debugPrint('Unexpected error while requesting permissions: $e\n$st');
      return false;
    }
  }

  static Future<void> _showLocationPermissionDialog(
    BuildContext context,
    String title,
    String message, {
    bool isBackgroundLocation = false,
  }) async {
    if (!context.mounted) return;

    // Keep the dialog modal so user explicitly chooses an action
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext innerContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                if (Navigator.of(innerContext).canPop()) {
                  Navigator.of(innerContext).pop();
                }
              },
            ),
            TextButton(
              child: const Text('Open Settings'),
              onPressed: () async {
                if (Navigator.of(innerContext).canPop()) {
                  Navigator.of(innerContext).pop();
                }

                // Open app settings — adapt `AppSettingsType` if you have different values for background.
                try {
                  // If your platform interface supports separate types for background,
                  // you could choose a different AppSettingsType when isBackgroundLocation == true.
                  await _davSdk.openAppSettingsNative(
                      type: AppSettingsType.location);
                } on PlatformException catch (e) {
                  debugPrint('Failed to open app settings: $e');
                } catch (e) {
                  debugPrint('Unexpected error opening app settings: $e');
                }
              },
            ),
          ],
        );
      },
    );
  }
}
