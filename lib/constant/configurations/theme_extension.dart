// lib/core/extensions/plugin_theme_extension.dart
import 'package:dav_flutter_sdk/constant/configurations/theme_config.dart';
import 'package:dav_flutter_sdk/ui/utils/theme_provider.dart';
import 'package:flutter/material.dart';

extension PluginThemeExtension on BuildContext {
  /// Get the current plugin theme configuration
  PluginThemeConfig get pluginTheme {
    return dependOnInheritedWidgetOfExactType<PluginConfigInherited>()!
        .themeConfig;
  }

  Brightness getBrightnessForColor(Color color) {
    return ThemeData.estimateBrightnessForColor(color);
  }

  /// Get the appropriate text color based on primary color brightness
  Color getTextColor() {
    final brightness =
        ThemeData.estimateBrightnessForColor(pluginTheme.primary!);
    return brightness == Brightness.light ? Colors.black : Colors.white;
  }
}
