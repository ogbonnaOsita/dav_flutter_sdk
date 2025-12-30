import 'package:fintech_app/utils/custom_colors.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  // Define a base seed color
  static const Color _baseSeedColor = Color(0xFF4A148C);

  ThemeProvider() {
    _loadThemePreference();
  }

  Future<void> _loadThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDarkMode);
    notifyListeners();
  }

  ThemeData get currentTheme => _isDarkMode ? darkTheme : lightTheme;

  static final lightTheme = ThemeData(
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _baseSeedColor,
      brightness: Brightness.light,
    ),
    extensions: <ThemeExtension<dynamic>>[
      CustomColors.light,
    ],
    scaffoldBackgroundColor: Colors.white,
    // Additional light theme customizations can be added here
  );

  static final darkTheme = ThemeData(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _baseSeedColor,
      brightness: Brightness.dark,
    ),
    extensions: <ThemeExtension<dynamic>>[
      CustomColors.dark,
    ],
    scaffoldBackgroundColor: const Color(0xFF121212),
    // Additional dark theme customizations can be added here
  );

  // Optional: Method to change the seed color dynamically
  ThemeData getThemeWithSeedColor(Color seedColor) {
    return _isDarkMode
        ? ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seedColor,
              brightness: Brightness.dark,
            ),
            extensions: <ThemeExtension<dynamic>>[
              CustomColors.dark,
            ],
            scaffoldBackgroundColor: const Color(0xFF121212),
          )
        : ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seedColor,
              brightness: Brightness.light,
            ),
            extensions: <ThemeExtension<dynamic>>[
              CustomColors.light,
            ],
            scaffoldBackgroundColor: Colors.white,
          );
  }
}

extension CustomColorExtension on BuildContext {
  CustomColors get customColors {
    return Theme.of(this).extension<CustomColors>() ?? CustomColors.light;
  }
}
