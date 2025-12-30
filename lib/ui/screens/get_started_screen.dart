import 'dart:io';

import 'package:dav_flutter_sdk/constant/configurations/theme_extension.dart';
import 'package:dav_flutter_sdk/constant/configurations/theme_config.dart';
import 'package:dav_flutter_sdk/core/initialization.dart';
import 'package:dav_flutter_sdk/data/enums/permissions.dart';
import 'package:dav_flutter_sdk/data/responses/permissions_response.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk_platform_interface.dart';
import 'package:dav_flutter_sdk/ui/screens/map_screen.dart';
import 'package:dav_flutter_sdk/ui/utils/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/ui/widgets/error_dialog.dart';
import 'package:dav_flutter_sdk/ui/widgets/list_item.dart';
import 'package:dav_flutter_sdk/ui/widgets/primary_button.dart';
import 'package:dav_flutter_sdk/ui/widgets/screen_title.dart';
import 'package:dav_flutter_sdk/ui/widgets/secondary_button.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({super.key});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen> {
  // kept in case you want to use this instance locally
  PluginThemeConfig pluginTheme = PluginThemeConfig.light();
  final _davSdk = DavFlutterSdkPlatform.instance;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _openLocationSettingsSafe() async {
    try {
      await _davSdk.openAppSettingsNative(type: AppSettingsType.location);
    } on PlatformException catch (e) {
      debugPrint('Failed to open app settings: $e');
    } catch (e) {
      debugPrint('Unexpected error opening app settings: $e');
    }
  }

  Future<void> _handleGetStarted() async {
    try {
      final PermissionStatus allPermissionsStatus =
          await _davSdk.checkPermissionsNative();
      debugPrint('All permissions status: $allPermissionsStatus');

      // 1) Check location services
      if (!allPermissionsStatus.location.locationServicesEnabled) {
        if (!mounted) return;
        await _showCustomDialog(
          title: 'Location Services Disabled',
          message:
              'Your location service is currently disabled. Please turn on your location to continue.',
          primaryText: 'Open Settings',
          secondaryText: 'Close',
          onPrimaryPressed: _openLocationSettingsSafe,
        );
        return;
      }

      // 2) Notification permission
      if (!allPermissionsStatus.notifications.enabled) {
        final NotificationPermissionResult requestNotificationPermission =
            await _davSdk.requestNotificationPermissionNative();
        if (!requestNotificationPermission.granted) {
          if (!mounted) return;
          await _showCustomDialog(
            title: 'Notification Permission Required',
            message:
                'Notification permission is required to proceed with verification. Please allow notifications in your device settings.',
            primaryText: 'Open Settings',
            onPrimaryPressed: () async {
              try {
                await _davSdk.openAppSettingsNative(
                    type: AppSettingsType.notifications);
              } on PlatformException catch (e) {
                debugPrint('Failed to open app settings: $e');
              } catch (e) {
                debugPrint('Unexpected error opening app settings: $e');
              }
            },
          );
          return;
        }
      }

      // 3) Basic location permission
      if (!allPermissionsStatus.location.hasBasicLocation) {
        final LocationPermissionResult locationResult =
            await _davSdk.requestLocationPermissionNative();

        if (!locationResult.granted) {
          if (!mounted) return;
          await _showCustomDialog(
            title: 'Location Permission Required',
            message:
                'Location permission is required to proceed with verification. Please allow location access in your device settings.',
            primaryText: 'Open Settings',
            secondaryText: 'Close',
            onPrimaryPressed: _openLocationSettingsSafe,
          );
          return;
        }
        // If granted, continue to next check (no dialog needed)
      }

      // 4) Background (Always) location permission
      if (!allPermissionsStatus.location.hasBackgroundLocation) {
        // Check if this is the first time asking for background location
        final prefs = await SharedPreferences.getInstance();
        final hasShownBackgroundLocationExplanation =
            prefs.getBool('has_shown_background_location_explanation') ?? false;

        if (!hasShownBackgroundLocationExplanation) {
          // Platform-specific educational messaging
          String message;
          String continueText;

          if (Platform.isIOS) {
            message =
                'This app needs access to your location even when the app is closed or not in use to verify your address continuously.\n\nIn the next screen, please select "Change to Always Allow" to enable background location access.';
            continueText = 'Continue';
          } else {
            // Android
            message =
                'This app needs access to your location even when the app is closed or not in use to verify your address continuously. This ensures accurate verification throughout the process.\n\nYou will be asked to select "Allow all the time" in the next screen.';
            continueText = 'Continue';
          }

          // Show educational dialog first time only
          if (!mounted) return;
          final shouldProceed = await _showCustomDialog(
            title: 'Background Location Required',
            message: message,
            primaryText: continueText,
            secondaryText: 'Cancel',
            onPrimaryPressed: () async {
              // Mark as shown so we don't show it again
              await prefs.setBool(
                  'has_shown_background_location_explanation', true);
            },
          );

          if (!shouldProceed) {
            return; // User cancelled the explanation
          }
        }

        final LocationPermissionResult backgroundLocationResult =
            await _davSdk.requestBackgroundLocationPermissionNative();

        if (!backgroundLocationResult.granted) {
          if (!mounted) return;

          // Platform-specific failure messaging
          String failureMessage;
          if (Platform.isIOS) {
            failureMessage =
                'Background location access is required for continuous tracking. Please select "Always" in Location Services settings.';
          } else {
            failureMessage =
                'Background location access is required for continuous tracking. Please enable "Allow all the time" location access in your device settings.';
          }

          await _showCustomDialog(
            title: 'Background Location Required',
            message: failureMessage,
            primaryText: 'Open Settings',
            secondaryText: 'Cancel',
            onPrimaryPressed: _openLocationSettingsSafe,
          );
          return;
        }
        // If granted, continue to success path
      }

      // All checks passed — navigate to MapScreen
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ThemeProvider(
            config: InitializationManager.configuration,
            child: const MapScreen(),
          ),
        ),
      );
    } catch (e, st) {
      debugPrint('GetStarted _handleGetStarted error: $e\n$st');
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => ErrorDialog(message: e.toString()),
      );
    }
  }

  /// Reusable dialog helper used across the screen.
  /// Callers should ensure state is mounted before calling this helper.
  Future<bool> _showCustomDialog({
    required String title,
    required String message,
    String primaryText = "OK",
    String? secondaryText,
    VoidCallback? onPrimaryPressed,
    VoidCallback? onSecondaryPressed,
    bool barrierDismissible = false,
  }) async {
    // The caller must ensure `mounted` is true before calling this.
    bool result = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (BuildContext innerContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: <Widget>[
            if (secondaryText != null)
              TextButton(
                child: Text(secondaryText),
                onPressed: () {
                  if (Navigator.of(innerContext).canPop()) {
                    Navigator.of(innerContext).pop();
                    result = false;
                  }
                  onSecondaryPressed?.call();
                },
              ),
            TextButton(
              child: Text(primaryText),
              onPressed: () {
                if (Navigator.of(innerContext).canPop()) {
                  Navigator.of(innerContext).pop();
                  result = true;
                }
                onPrimaryPressed?.call();
              },
            ),
          ],
        );
      },
    );

    return result;
  }

  @override
  Widget build(BuildContext context) {
    // note: `context.pluginTheme` is assumed provided by your ThemeProvider extension
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 36,
                      // using context.pluginTheme (extension) as in your original
                      backgroundColor: context.pluginTheme.primary!.withValues(
                        alpha: 0.1,
                      ),
                      child: Icon(
                        Icons.shield,
                        size: 40,
                        color: context.pluginTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 30),
                    const ScreenTitle(text: "Address Verification"),
                    const SizedBox(height: 10),
                    Text(
                      "Please fill in all details and upload necessary files to verify your address correctly",
                      style: TextStyle(
                        fontSize: 16,
                        color: context.pluginTheme.subheadingText,
                      ),
                    ),
                    const SizedBox(height: 30),
                    Column(
                      children: const [
                        ListItem(text: 'Fully automated verification process'),
                        ListItem(text: 'Your data is private and secure'),
                        ListItem(
                            text:
                                'Always allow location permission for seamless verification'),
                      ],
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  PrimaryButton(
                    text: "Get Started",
                    onPressed: _handleGetStarted,
                  ),
                  const SizedBox(height: 8),
                  SecondaryButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    text: "Exit",
                  ),
                  const SizedBox(height: 8),
                  SecondaryButton(
                    onPressed: () {
                      DavFlutterSdkPlatform.stopVerification();
                    },
                    text: "Stop Verification",
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Powered by DAV",
                    style: TextStyle(
                      fontSize: 12,
                      color: context.pluginTheme.subheadingText
                          ?.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
