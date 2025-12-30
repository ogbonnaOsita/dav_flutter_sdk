import 'package:dav_flutter_sdk/constant/configurations/plugin_theme_builder.dart';
import 'package:dav_flutter_sdk/core/dependency_injection.dart';
import 'package:dav_flutter_sdk/core/initialization.dart';
import 'package:dav_flutter_sdk/core/screen_handler.dart';
import 'package:dav_flutter_sdk/config.dart';
import 'package:dav_flutter_sdk/data/enums/environment.dart';
import 'package:dav_flutter_sdk/data/enums/verification_status.dart';
import 'package:dav_flutter_sdk/data/responses/account_response.dart';
// import 'package:dav_flutter_sdk/ui/screens/get_started_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

export 'package:dav_flutter_sdk/config.dart';
export 'package:dav_flutter_sdk/data/enums/environment.dart';
export 'package:dav_flutter_sdk/data/enums/gender.dart';
export 'package:dav_flutter_sdk/data/enums/address_type.dart';
export 'package:dav_flutter_sdk/data/enums/verification_status.dart';
export 'package:dav_flutter_sdk/data/responses/account_response.dart';
export 'package:dav_flutter_sdk/constant/configurations/id_fields_config.dart';

class DavFlutterSdk {
  static const MethodChannel _channel = MethodChannel('dav_flutter_sdk');
  static final DavFlutterSdk _instance = DavFlutterSdk._internal();
  factory DavFlutterSdk() => _instance;
  DavFlutterSdk._internal();

  // Initialize the SDK
  /// Initializes the DAV SDK.
  ///
  /// - Provide [clientKey] for backend authentication.
  /// - Theme can be provided via [primaryLight]/[primaryDark] or a [themeBuilder].
  /// - [environment] defaults to test if not provided.
  /// - Requires native Google Maps API key to be configured on Android/iOS; this will be validated.
  /// - Document collection is enabled automatically if any field in [idFieldsConfig] is set to true.
  static Future<void> initialize({
    required String clientKey,
    // required String googleMapApiKey,
    Environment? environment,
    required UserConfig userInformation,
    required DavNotification notification,
    MapScreenConfig? mapScreenConfig,

    /// Primary color for light theme - simplifies theme customization
    Color? primaryLight,

    /// Primary color for dark theme - simplifies theme customization
    Color? primaryDark,
    // For backward compatibility
    PluginThemeBuilder? themeBuilder,
    IdFieldsConfig? idFieldsConfig,
  }) async {
    final apiKey = await googleMapsApiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception(
        'Google Maps API key is missing. Ensure it is configured on the native side (Android/iOS).',
      );
    }

    // Create theme builder from colors if provided
    PluginThemeBuilder effectiveThemeBuilder = themeBuilder ??
        (primaryLight != null || primaryDark != null
            ? PluginThemeBuilder(
                primaryLight: primaryLight, primaryDark: primaryDark)
            : PluginThemeBuilder());

    return InitializationManager.initialize(
        clientKey: clientKey,
        googleMapApiKey: apiKey,
        environment: environment ?? Environment.test,
        userInformation: userInformation,
        notification: notification,
        mapScreenConfig: mapScreenConfig,
        themeBuilder: effectiveThemeBuilder,
        idFieldsConfig: idFieldsConfig);
  }

  // Start the map screen (instance). Prefer using the static start(context).
  @Deprecated('Use DavFlutterSdk.start(context) instead')
  Future<Map<String, dynamic>?> startScreen(BuildContext context) =>
      ScreenHandler.startScreen(context);

  /// Starts the verification UI without creating an instance.
  /// Ensure [initialize] has been called successfully beforehand.
  static Future<Map<String, dynamic>?> start(BuildContext context) =>
      ScreenHandler.startScreen(context);

  /// Returns the current theme configuration used by the plugin.
  static PluginThemeBuilder getThemeConfiguration() =>
      InitializationManager.getThemeConfiguration();

  /// Returns whether the SDK has been initialized.
  static Future<bool> isInitialized() => InitializationManager.isInitialized();
  // Background handling is native; Dart exposes an event stream via InitializationManager.
  @Deprecated(
      'No longer required. DavFlutterSdk.initialize registers dependencies internally.')
  static void registerDependencies({Environment? environment}) =>
      DependencyInjection.registerDependencies(environment: environment);

  /// Fetches the current verification status for the given [userRefId].
  static Future<VerificationStatus> getUserAccountStatus(String userRefId) =>
      InitializationManager.getUserAccountStatus(userRefId);

  /// Fetches detailed account information for the given [userRefId].
  static Future<AccountResponse> getUserAccount(String userRefId) =>
      InitializationManager.getUserAccount(userRefId);

  /// Stream of verification updates (e.g., progress) emitted from native.
  static Stream<Map<String, dynamic>> get verificationUpdates =>
      InitializationManager.verificationUpdates;

  /// Stream of account status updates emitted automatically when verification status changes.
  ///
  /// **Use this instead of polling getUserAccount()** to get real-time updates.
  ///
  /// The stream emits AccountResponse whenever:
  /// - Verification completes (VERIFIED/FAILED)
  /// - Verification stopped due to account switch
  /// - Verification failed on backend (new device login)
  /// - Verification stopped remotely (completed elsewhere)
  ///
  /// Example usage:
  /// ```dart
  /// StreamSubscription<AccountResponse>? _statusSubscription;
  ///
  /// void initState() {
  ///   super.initState();
  ///   _statusSubscription = DavFlutterSdk.accountStatusUpdates.listen((account) {
  ///     setState(() {
  ///       // Update UI with new status
  ///       currentStatus = account.status;
  ///     });
  ///   });
  /// }
  ///
  /// void dispose() {
  ///   _statusSubscription?.cancel();
  ///   super.dispose();
  /// }
  /// ```
  static Stream<AccountResponse> get accountStatusUpdates =>
      InitializationManager.accountStatusStream;

  /// Retrieves the native-configured Google Maps API key.
  static Future<String?> get googleMapsApiKey async {
    try {
      final String? apiKey = await _channel.invokeMethod('getGoogleMapsApiKey');
      return apiKey;
    } catch (e) {
      throw Exception('Error getting Google Maps API Key: $e');
    }
  }
}
