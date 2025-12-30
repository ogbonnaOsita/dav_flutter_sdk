import 'package:dav_flutter_sdk/constant/configurations/theme_config.dart';
import 'package:dav_flutter_sdk/core/utils/plugin_colors.dart';
import 'package:flutter/material.dart';

class PluginThemeBuilder {
  Color? _lightPrimaryColor;
  Color? _darkPrimaryColor;

  // Simplified constructor with optional primary colors
  PluginThemeBuilder({Color? primaryLight, Color? primaryDark}) {
    _lightPrimaryColor = primaryLight;
    _darkPrimaryColor = primaryDark;
  }

  // Build method that derives all theme colors from the primary colors
  (PluginThemeConfig lightTheme, PluginThemeConfig darkTheme) build() {
    // Seed colors with sensible defaults if not provided
    final seedLight = _lightPrimaryColor ?? PluginColors.primaryLight;
    final seedDark = _darkPrimaryColor ?? PluginColors.primaryDark;

    // Build ColorSchemes from seeds
    final lightScheme = ColorScheme.fromSeed(
      seedColor: seedLight,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: seedDark,
      brightness: Brightness.dark,
    );

    // Map ColorScheme to PluginThemeConfig for both modes, forcing exact brand where important
    final lightTheme = _fromScheme(lightScheme, seedLight);
    final darkTheme = _fromScheme(darkScheme, seedDark);

    return (lightTheme, darkTheme);
  }

  // For backward compatibility
  PluginThemeBuilder setPrimaryColor({Color? light, Color? dark}) {
    _lightPrimaryColor = light;
    _darkPrimaryColor = dark;
    return this;
  }

  Map<String, dynamic> toJson() {
    return {
      'lightTheme': {
        'primaryColor': _lightPrimaryColor?.value,
      },
      'darkTheme': {
        'primaryColor': _darkPrimaryColor?.value,
      },
    };
  }

  factory PluginThemeBuilder.fromJson(Map<String, dynamic> json) {
    try {
      final Map<String, dynamic> lightTheme = json['lightTheme'] ?? {};
      final Map<String, dynamic> darkTheme = json['darkTheme'] ?? {};

      return PluginThemeBuilder(
        primaryLight: lightTheme['primaryColor'] != null
            ? Color(lightTheme['primaryColor'])
            : null,
        primaryDark: darkTheme['primaryColor'] != null
            ? Color(darkTheme['primaryColor'])
            : null,
      );
    } catch (e) {
      // Return default if there's any parsing error
      return PluginThemeBuilder();
    }
  }

  // Helper: Convert a ColorScheme into our PluginThemeConfig contract
  // seed is the exact brand color we preserve for key roles
  PluginThemeConfig _fromScheme(ColorScheme scheme, Color seed) {
    // Derive text colors with graceful fallbacks
    final body = scheme.onBackground;
    final heading = seed; // brand-accurate headings
    final subheading = body.withOpacity(0.75);
    final disabled = body.withOpacity(0.5);

    // Compute readable foreground text for brand backgrounds
    final appBarFg =
        ThemeData.estimateBrightnessForColor(seed) == Brightness.light
            ? Colors.black
            : Colors.white;

    return PluginThemeConfig(
      // Preserve exact brand color for primary roles
      primary: seed,
      appBarBackground: seed,
      headingText: heading,
      solidBtnBackground: seed,
      outlineBtnColor: seed,
      mapZoomTypeOutline: seed,
      mapZoomTypeForeground: seed,

      // Derived/neutral roles from scheme
      secondary: scheme.secondary,
      background: scheme.background,
      subheadingText: subheading,
      onBackground: scheme.onBackground,
      bodyText: body,
      disabledText: disabled,
      appBarForeground: appBarFg,
      mapZoomTypeBackground: scheme.surface,
      mapCurrentLocationBackground: scheme.secondaryContainer,
      mapCurrentLocationForeground: scheme.onSecondaryContainer,
      solidBtnForeground: appBarFg,
      brightness: scheme.brightness,
    );
  }
}
