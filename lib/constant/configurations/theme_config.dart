import 'package:dav_flutter_sdk/core/utils/plugin_colors.dart';
import 'package:flutter/material.dart';

class PluginThemeConfig {
  final Color? primary;
  final Color? secondary;
  final Color? background;
  final Color? headingText;
  final Color? subheadingText;
  final Color? onBackground;
  final Color? bodyText;
  final Color? disabledText;
  final Color? appBarBackground;
  final Color? appBarForeground;
  final Color? mapZoomTypeBackground;
  final Color? mapZoomTypeForeground;
  final Color? mapZoomTypeOutline;
  final Color? mapCurrentLocationBackground;
  final Color? mapCurrentLocationForeground;
  final Color? solidBtnBackground;
  final Color? solidBtnForeground;
  final Color? outlineBtnColor;
  final Brightness? brightness;

  const PluginThemeConfig({
    this.primary = PluginColors.primaryLight,
    this.secondary = PluginColors.secondaryLight,
    this.background = PluginColors.backgroundLight,
    this.headingText = PluginColors.headingTextLight,
    this.subheadingText = PluginColors.subheadingTextLight,
    this.onBackground = PluginColors.onBackgroundLight,
    this.bodyText = PluginColors.bodyTextLight,
    this.appBarBackground = PluginColors.appBarBackgroundLight,
    this.appBarForeground = PluginColors.appBarForegroundLight,
    this.mapZoomTypeBackground = PluginColors.mapZoomTypeBackgroundLight,
    this.mapZoomTypeForeground = PluginColors.mapZoomTypeForegroundLight,
    this.mapZoomTypeOutline = PluginColors.mapZoomTypeOutlineLight,
    this.mapCurrentLocationBackground =
        PluginColors.mapCurrentLocationBackgroundLight,
    this.mapCurrentLocationForeground =
        PluginColors.mapCurrentLocationForegroundLight,
    this.solidBtnBackground = PluginColors.solidBtnBackgroundLight,
    this.solidBtnForeground = PluginColors.solidBtnForegroundLight,
    this.outlineBtnColor = PluginColors.outlineBtnColorLight,
    this.disabledText = PluginColors.disabledTextLight,
    this.brightness = Brightness.light,
  });

  factory PluginThemeConfig.light() {
    return const PluginThemeConfig(
      primary: PluginColors.primaryLight,
      secondary: PluginColors.secondaryLight,
      background: PluginColors.backgroundLight,
      headingText: PluginColors.headingTextLight,
      subheadingText: PluginColors.subheadingTextLight,
      bodyText: PluginColors.bodyTextLight,
      disabledText: PluginColors.disabledTextLight,
      onBackground: PluginColors.onBackgroundLight,
      appBarBackground: PluginColors.appBarBackgroundLight,
      appBarForeground: PluginColors.appBarForegroundLight,
      mapZoomTypeBackground: PluginColors.mapZoomTypeBackgroundLight,
      mapZoomTypeForeground: PluginColors.mapZoomTypeForegroundLight,
      mapZoomTypeOutline: PluginColors.mapZoomTypeOutlineLight,
      mapCurrentLocationBackground:
          PluginColors.mapCurrentLocationBackgroundLight,
      mapCurrentLocationForeground:
          PluginColors.mapCurrentLocationForegroundLight,
      solidBtnBackground: PluginColors.solidBtnBackgroundLight,
      solidBtnForeground: PluginColors.solidBtnForegroundLight,
      outlineBtnColor: PluginColors.outlineBtnColorLight,
      brightness: Brightness.light,
    );
  }

  factory PluginThemeConfig.dark() {
    return const PluginThemeConfig(
      primary: PluginColors.primaryDark,
      secondary: PluginColors.secondaryDark,
      background: PluginColors.backgroundDark,
      headingText: PluginColors.headingTextDark,
      subheadingText: PluginColors.subheadingTextDark,
      bodyText: PluginColors.bodyTextDark,
      disabledText: PluginColors.disabledTextDark,
      appBarBackground: PluginColors.appBarBackgroundDark,
      appBarForeground: PluginColors.appBarForegroundDark,
      mapZoomTypeBackground: PluginColors.mapZoomTypeBackgroundDark,
      mapZoomTypeForeground: PluginColors.mapZoomTypeForegroundDark,
      mapZoomTypeOutline: PluginColors.mapZoomTypeOutlineDark,
      mapCurrentLocationBackground:
          PluginColors.mapCurrentLocationBackgroundDark,
      mapCurrentLocationForeground:
          PluginColors.mapCurrentLocationForegroundDark,
      solidBtnBackground: PluginColors.solidBtnBackgroundDark,
      solidBtnForeground: PluginColors.solidBtnForegroundDark,
      outlineBtnColor: PluginColors.outlineBtnColorDark,
      onBackground: PluginColors.onBackgroundDark,
      brightness: Brightness.dark,
    );
  }

  PluginThemeConfig copyWith({
    Color? primary,
    Color? secondary,
    Color? background,
    Color? headingText,
    Color? subheadingText,
    Color? bodyText,
    Color? disabledText,
    Color? onBackground,
    Color? appBarBackground,
    Color? appBarForeground,
    Color? mapZoomTypeBackground,
    Color? mapZoomTypeForeground,
    Color? mapZoomTypeOutline,
    Color? mapCurrentLocationBackground,
    Color? mapCurrentLocationForeground,
    Color? solidBtnBackground,
    Color? solidBtnForeground,
    Color? outlineBtnColor,
    Brightness? brightness,
  }) {
    return PluginThemeConfig(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      background: background ?? this.background,
      headingText: headingText ?? this.headingText,
      subheadingText: subheadingText ?? this.subheadingText,
      bodyText: bodyText ?? this.bodyText,
      disabledText: disabledText ?? this.disabledText,
      appBarBackground: appBarBackground ?? this.appBarBackground,
      appBarForeground: appBarForeground ?? this.appBarForeground,
      mapZoomTypeBackground:
          mapZoomTypeBackground ?? this.mapZoomTypeBackground,
      mapZoomTypeForeground:
          mapZoomTypeForeground ?? this.mapZoomTypeForeground,
      mapZoomTypeOutline: mapZoomTypeOutline ?? this.mapZoomTypeOutline,
      mapCurrentLocationBackground:
          mapCurrentLocationBackground ?? this.mapCurrentLocationBackground,
      mapCurrentLocationForeground:
          mapCurrentLocationForeground ?? this.mapCurrentLocationForeground,
      solidBtnBackground: solidBtnBackground ?? this.solidBtnBackground,
      solidBtnForeground: solidBtnForeground ?? this.solidBtnForeground,
      outlineBtnColor: outlineBtnColor ?? this.outlineBtnColor,
      onBackground: onBackground ?? this.onBackground,
      brightness: brightness ?? this.brightness,
    );
  }

  Map<String, dynamic> toJson() => {
        'primary': primary?.value,
        'secondary': secondary?.value,
        'background': background?.value,
        'headingText': headingText?.value,
        'subheadingText': subheadingText?.value,
        'bodyText': bodyText?.value,
        'disabledText': disabledText?.value,
        'appBarBackground': appBarBackground?.value,
        'appBarForeground': appBarForeground?.value,
        'mapZoomTypeBackground': mapZoomTypeBackground?.value,
        'mapZoomTypeForeground': mapZoomTypeForeground?.value,
        'mapZoomTypeOutline': mapZoomTypeOutline?.value,
        'mapCurrentLocationBackground': mapCurrentLocationBackground?.value,
        'mapCurrentLocationForeground': mapCurrentLocationForeground?.value,
        'solidBtnBackground': solidBtnBackground?.value,
        'solidBtnForeground': solidBtnForeground?.value,
        'outlineBtnColor': outlineBtnColor?.value,
        'onBackground': onBackground?.value,
        'brightness': brightness?.name,
      };

  factory PluginThemeConfig.fromJson(Map<String, dynamic> json) {
    return PluginThemeConfig(
      primary: json['primary'] != null ? Color(json['primary']) : null,
      secondary: json['secondary'] != null ? Color(json['secondary']) : null,
      background: json['background'] != null ? Color(json['background']) : null,
      headingText:
          json['headingText'] != null ? Color(json['headingText']) : null,
      subheadingText:
          json['subheadingText'] != null ? Color(json['subheadingText']) : null,
      bodyText: json['bodyText'] != null ? Color(json['bodyText']) : null,
      disabledText:
          json['disabledText'] != null ? Color(json['disabledText']) : null,
      appBarBackground: json['appBarBackground'] != null
          ? Color(json['appBarBackground'])
          : null,
      appBarForeground: json['appBarForeground'] != null
          ? Color(json['appBarForeground'])
          : null,
      mapZoomTypeBackground: json['mapZoomTypeBackground'] != null
          ? Color(json['mapZoomTypeBackground'])
          : null,
      mapZoomTypeForeground: json['mapZoomTypeForeground'] != null
          ? Color(json['mapZoomTypeForeground'])
          : null,
      mapZoomTypeOutline: json['mapZoomTypeOutline'] != null
          ? Color(json['mapZoomTypeOutline'])
          : null,
      mapCurrentLocationBackground: json['mapCurrentLocationBackground'] != null
          ? Color(json['mapCurrentLocationBackground'])
          : null,
      mapCurrentLocationForeground: json['mapCurrentLocationForeground'] != null
          ? Color(json['mapCurrentLocationForeground'])
          : null,
      solidBtnBackground: json['solidBtnBackground'] != null
          ? Color(json['solidBtnBackground'])
          : null,
      solidBtnForeground: json['solidBtnForeground'] != null
          ? Color(json['solidBtnForeground'])
          : null,
      outlineBtnColor: json['outlineBtnColor'] != null
          ? Color(json['outlineBtnColor'])
          : null,
      onBackground:
          json['onBackground'] != null ? Color(json['onBackground']) : null,
      brightness: json['brightness'] != null
          ? Brightness.values.firstWhere(
              (e) => e.name == json['brightness'],
              orElse: () => Brightness.light,
            )
          : null,
    );
  }

  factory PluginThemeConfig.fromContext(BuildContext context) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    return brightness == Brightness.light
        ? PluginThemeConfig.light()
        : PluginThemeConfig.dark();
  }
}
