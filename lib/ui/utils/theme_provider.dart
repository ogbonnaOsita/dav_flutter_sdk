import 'package:dav_flutter_sdk/constant/configurations/plugin_configuration.dart';
import 'package:dav_flutter_sdk/constant/configurations/theme_config.dart';
import 'package:flutter/material.dart';

class ThemeProvider extends StatelessWidget {
  final PluginConfiguration config;
  final Widget child;

  const ThemeProvider({
    required this.config,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        final brightness = Theme.of(context).brightness;

        final pluginTheme = config.themeBuilder;
        final (lightTheme, darkTheme) = pluginTheme.build();

        final themeConfig =
            brightness == Brightness.light ? lightTheme : darkTheme;

        return PluginConfigInherited(
          config: config,
          themeConfig: themeConfig,
          child: child,
        );
      },
    );
  }
}

class PluginConfigInherited extends InheritedWidget {
  final PluginConfiguration config;
  final PluginThemeConfig themeConfig;

  const PluginConfigInherited({
    super.key,
    required this.config,
    required this.themeConfig,
    required super.child,
  });

  @override
  bool updateShouldNotify(PluginConfigInherited oldWidget) {
    // Update if either config object identity changed OR theme values changed
    return config != oldWidget.config || themeConfig != oldWidget.themeConfig;
  }
}
