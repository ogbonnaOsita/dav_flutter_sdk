import 'dart:async';
import 'package:dav_flutter_sdk/data/responses/account_response.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:dav_flutter_sdk/core/dependency_injection.dart';
import 'package:dav_flutter_sdk/constant/configurations/plugin_theme_builder.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk_platform_interface.dart';
import 'package:dav_flutter_sdk/dav_flutter_sdk_method_channel.dart';
import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/config.dart';

class InitializationManager {
  // Default configuration for the plugin
  static final PluginConfiguration _defaultConfiguration = PluginConfiguration(
    clientConfig: ClientConfig(
      clientKey: '',
      googleMapApiKey: '',
      environment: Environment.test,
      userInformation: UserConfig(
          userRefId: '',
          firstname: '',
          lastname: '',
          email: '',
          phoneNumber: '',
          gender: Gender.Male,
          addressType: AddressType.HOME),
      notification: DavNotification(),
    ),
    mapScreenConfig: MapScreenConfig(),
    themeBuilder: PluginThemeBuilder(),
  );

  // Current configuration of the plugin
  static PluginConfiguration _configuration = _defaultConfiguration;
  // Note: Initialization state is tracked natively; no need for redundant Dart flag.
  static StreamController<Map<String, dynamic>>? _verificationUpdatesController;

  // Stream controller for account status changes (real-time updates)
  static StreamController<AccountResponse>? _accountStatusController;

  // Getter for the current configuration
  static PluginConfiguration get configuration => _configuration;

  // Getter for verification updates stream
  static Stream<Map<String, dynamic>> get verificationUpdates {
    if (_verificationUpdatesController == null ||
        _verificationUpdatesController!.isClosed) {
      _verificationUpdatesController =
          StreamController<Map<String, dynamic>>.broadcast();
    }
    return _verificationUpdatesController!.stream;
  }

  /// Stream that emits account status updates in real-time.
  /// Listen to this stream to receive automatic updates when verification status changes.
  /// This eliminates the need to manually call getUserAccount() after verification events.
  static Stream<AccountResponse> get accountStatusStream {
    if (_accountStatusController == null ||
        _accountStatusController!.isClosed) {
      _accountStatusController = StreamController<AccountResponse>.broadcast();
    }
    return _accountStatusController!.stream;
  }

  // Initialize the plugin with required parameters
  static Future<void> initialize({
    required String clientKey,
    required String googleMapApiKey,
    required UserConfig userInformation,
    required DavNotification notification,
    required Environment environment,
    MapScreenConfig? mapScreenConfig,
    PluginThemeBuilder? themeBuilder,
    IdFieldsConfig? idFieldsConfig,
  }) async {
    try {
      _validateInitializationParams(clientKey);

      await _initializePlugin(
        clientKey,
        googleMapApiKey,
        idFieldsConfig,
        environment,
        userInformation,
        notification,
        mapScreenConfig,
        themeBuilder,
      );

      // Initialization completed successfully.

      // Register method channel handler for receiving native updates
      _registerMethodCallHandler();
    } catch (e, stackTrace) {
      debugPrint('Initialization error: $e\n$stackTrace');
      rethrow;
    }
  }

  // Validate that required parameters are not empty
  static void _validateInitializationParams(String clientKey) {
    if (clientKey.isEmpty) {
      throw ArgumentError('Client key is required');
    }
  }

  // Initialize the plugin with the provided configuration
  static Future<void> _initializePlugin(
    String clientKey,
    String googleMapApiKey,
    IdFieldsConfig? idFieldsConfig,
    Environment environment,
    UserConfig userInformation,
    DavNotification notificationConfig,
    MapScreenConfig? mapScreenConfig,
    PluginThemeBuilder? themeBuilder,
  ) async {
    // Ensure DI is registered (idempotent) before using Database or other singletons
    DependencyInjection.registerDependencies(environment: environment);

    // Update the configuration with the provided values
    _configuration = _configuration.copyWith(
      clientConfig: ClientConfig(
        googleMapApiKey: googleMapApiKey,
        clientKey: clientKey,
        environment: environment,
        userInformation: userInformation,
        notification: notificationConfig,
      ),
      mapScreenConfig: mapScreenConfig ?? _configuration.mapScreenConfig,
      themeBuilder: themeBuilder ?? PluginThemeBuilder(),
      idFieldsConfig: idFieldsConfig ?? IdFieldsConfig(),
    );

    // Save configurations to the database
    await _saveConfigurations();

    // Background verification lifecycle is handled natively; Dart listens via method channel.
  }

  // Save configurations to the database
  static Future<void> _saveConfigurations() async {
    // Initialize the platform interface
    await DavFlutterSdkPlatform.instance
        .initialize(_configuration.clientConfig);
  }

  // Register method channel handler for receiving native updates
  static void _registerMethodCallHandler() {
    // Cast to method channel implementation to access handler methods
    final methodChannelImpl =
        DavFlutterSdkPlatform.instance as MethodChannelDavFlutterSdk;

    // Create handler functions
    void handleDurationUpdate(
        int duration, double latitude, double longitude, bool inBuffer) {
      // Update verification progress through stream
      if (_verificationUpdatesController != null &&
          !_verificationUpdatesController!.isClosed) {
        _verificationUpdatesController!.add({
          'type': 'progress',
          'duration': duration,
          'latitude': latitude,
          'longitude': longitude,
          'inBuffer': inBuffer,
        });
      }
    }

    // Only handle duration updates from native; all backend updates and notifications are native now.
    methodChannelImpl.durationUpdateHandler = handleDurationUpdate;
    // Do not assign accountSyncHandler, updateRequestHandler, or completionHandler

    // Register the handler
    methodChannelImpl.registerMethodCallHandler();
  }

  // Get the current theme configuration
  static PluginThemeBuilder getThemeConfiguration() {
    return _configuration.themeBuilder;
  }

  static MapScreenConfig getMapScreenConfig() {
    return _configuration.mapScreenConfig;
  }

  static AddressType getAddressType() {
    return _configuration.clientConfig.userInformation.addressType;
  }

  static ClientConfig getClientConfig() {
    return _configuration.clientConfig;
  }

  static bool shouldShowIdCollection() {
    final idFieldsConfig = _configuration.idFieldsConfig;
    if (idFieldsConfig == null) return false;
    return idFieldsConfig.hasAnyFieldEnabled;
  }

  static IdFieldsConfig getIdFieldsConfig() {
    return _configuration.idFieldsConfig!;
  }

  // Check if the plugin is initialized
  static Future<bool> isInitialized() {
    return DavFlutterSdkPlatform.instance.isInitialized();
  }

  // Emit verification stream events for UI without background service dependency
  static void emitVerificationEvent(Map<String, dynamic> data) {
    if (_verificationUpdatesController == null ||
        _verificationUpdatesController!.isClosed) {
      _verificationUpdatesController =
          StreamController<Map<String, dynamic>>.broadcast();
    }
    _verificationUpdatesController!.add(data);

    // Auto-fetch and emit account status for status-changing events
    final String eventType = data['type'] as String? ?? '';
    if (_shouldFetchAccountStatus(eventType)) {
      _fetchAndEmitAccountStatus(data);
    }
  }

  /// Determines if an event type should trigger account status fetch
  static bool _shouldFetchAccountStatus(String eventType) {
    return [
      'verification_started',
      'verification_completed',
      'verification_stopped',
      'verification_failed_on_backend',
      'verification_stopped_remotely',
    ].contains(eventType);
  }

  /// Fetches current account status and emits to stream
  static Future<void> _fetchAndEmitAccountStatus(
      Map<String, dynamic> eventData) async {
    try {
      // Extract referenceId from client config
      final String? referenceId =
          _configuration.clientConfig.userInformation.userRefId;

      if (referenceId == null || referenceId.isEmpty) {
        debugPrint(
            '[InitializationManager] Cannot fetch account status - no referenceId available');
        return;
      }

      // For verification_started event, add a small delay to allow backend to update
      final String eventType = eventData['type'] as String? ?? '';
      if (eventType == 'verification_started') {
        debugPrint(
            '[InitializationManager] Waiting for backend to update status...');
        await Future.delayed(const Duration(milliseconds: 500));
      }

      // Fetch latest account info
      final AccountResponse accountResponse = await getUserAccount(referenceId);

      // Emit to account status stream
      if (_accountStatusController != null &&
          !_accountStatusController!.isClosed) {
        _accountStatusController!.add(accountResponse);
        debugPrint(
            '[InitializationManager] Emitted account status update: ${accountResponse.status}');
      }
    } catch (e) {
      debugPrint('[InitializationManager] Error fetching account status: $e');
      // Don't rethrow - this is a background update, shouldn't break the app
    }
  }

  static Future<VerificationStatus> getUserAccountStatus(
      String referenceId) async {
    return await DavFlutterSdkPlatform.getUserAccountStatus(referenceId);
  }

  static Future<AccountResponse> getUserAccount(String referenceId) async {
    return await DavFlutterSdkPlatform.fetchAccountInfo(referenceId);
  }

  // Clean up resources when the plugin is no longer needed
  static void dispose() {
    if (_verificationUpdatesController != null) {
      _verificationUpdatesController!.close();
      _verificationUpdatesController = null;
    }
    if (_accountStatusController != null) {
      _accountStatusController!.close();
      _accountStatusController = null;
    }
  }
}
