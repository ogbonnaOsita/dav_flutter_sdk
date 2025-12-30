import 'dart:async';
import 'package:dav_flutter_sdk/constant/configurations/plugin_theme_builder.dart';
import 'package:dav_flutter_sdk/core/initialization.dart';
import 'package:dav_flutter_sdk/ui/screens/get_started_screen.dart';
import 'package:dav_flutter_sdk/ui/utils/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/config.dart';

class ScreenHandler {
  static Future<Map<String, dynamic>?> startScreen(
    BuildContext context,
  ) async {
    // Check if the plugin is initialized
    if (!await _checkInitializationAndPermissions()) {
      return null;
    }

    return _showStartScreen(
      context,
      InitializationManager.configuration.mapScreenConfig,
      InitializationManager.configuration.themeBuilder,
    );
  }

  static Future<bool> _checkInitializationAndPermissions() async {
    if (!await InitializationManager.isInitialized()) {
      throw Exception('Plugin not initialized. Call initialize() first.');
    }
    return true;
  }

  static Future<Map<String, dynamic>?> _showStartScreen(
    BuildContext context,
    MapScreenConfig mapConfig,
    PluginThemeBuilder themeBuilder,
  ) async {
    final completer = Completer<Map<String, dynamic>?>();

    // Navigate to the MapScreen
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ThemeProvider(
          config: InitializationManager.configuration,
          child: GetStartedScreen(),
        ),
      ),
    );

    // Return the result from the MapScreen
    return completer.future;
  }
}
