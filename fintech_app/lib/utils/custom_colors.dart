import 'package:flutter/material.dart';

class CustomColors extends ThemeExtension<CustomColors> {
  // Main colors
  final Color primaryColor;
  final Color primaryDarkColor;
  // Text colors
  final Color primaryText;
  final Color secondaryText;
  final Color disabledText;

  // Background colors
  final Color lightBackground;
  final Color darkBackground;

  // Input field colors
  final Color inputBackground;
  final Color inputBorder;
  final Color inputFocusBorder;

  // Additional custom colors
  final Color accentColor;
  final Color warningColor;
  final Color successColor;
  final Color errorColor;

  CustomColors({
    required this.primaryColor,
    required this.primaryDarkColor,
    required this.primaryText,
    required this.secondaryText,
    required this.disabledText,
    required this.lightBackground,
    required this.darkBackground,
    required this.inputBackground,
    required this.inputBorder,
    required this.inputFocusBorder,
    required this.accentColor,
    required this.warningColor,
    required this.successColor,
    required this.errorColor,
  });

  // Light theme custom colors
  static final light = CustomColors(
    primaryColor: const Color(0xFF4A148C),
    primaryDarkColor: const Color(0xFF34076A),
    primaryText: const Color(0xFF333333),
    secondaryText: const Color(0xFF666666),
    disabledText: const Color(0xFFAAAAAA),
    lightBackground: const Color(0xFFF5F5F5),
    darkBackground: const Color(0xFFE0E0E0),
    inputBackground: const Color(0xFFFFFFFF),
    inputBorder: const Color(0xFFCCCCCC),
    inputFocusBorder: const Color(0xFF4A148C),
    accentColor: const Color(0xFF4A148C),
    warningColor: const Color(0xFFFFC107),
    successColor: const Color(0xFF4CAF50),
    errorColor: const Color(0xFFF44336),
  );

  // Dark theme custom colors
  static final dark = CustomColors(
    primaryColor: const Color(0xFF4A148C),
    primaryDarkColor: Color.fromARGB(255, 57, 57, 57),
    primaryText: const Color(0xFFE0E0E0),
    secondaryText: const Color(0xFFB0B0B0),
    disabledText: const Color(0xFF666666),
    lightBackground: const Color(0xFF2C2C2C),
    darkBackground: const Color(0xFF121212),
    inputBackground: const Color(0xFF333333),
    inputBorder: const Color(0xFF555555),
    inputFocusBorder: const Color(0xFF7E57C2),
    accentColor: const Color(0xFF7E57C2),
    warningColor: const Color(0xFFFFC107),
    successColor: const Color(0xFF81C784),
    errorColor: const Color(0xFFE57373),
  );

  // Implement copyWith for ThemeExtension
  @override
  ThemeExtension<CustomColors> copyWith({
    Color? primaryColor,
    Color? primaryDarkColor,
    Color? primaryText,
    Color? secondaryText,
    Color? disabledText,
    Color? lightBackground,
    Color? darkBackground,
    Color? inputBackground,
    Color? inputBorder,
    Color? inputFocusBorder,
    Color? accentColor,
    Color? warningColor,
    Color? successColor,
    Color? errorColor,
  }) {
    return CustomColors(
      primaryColor: primaryColor ?? this.primaryColor,
      primaryDarkColor: primaryDarkColor ?? this.primaryDarkColor,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      disabledText: disabledText ?? this.disabledText,
      lightBackground: lightBackground ?? this.lightBackground,
      darkBackground: darkBackground ?? this.darkBackground,
      inputBackground: inputBackground ?? this.inputBackground,
      inputBorder: inputBorder ?? this.inputBorder,
      inputFocusBorder: inputFocusBorder ?? this.inputFocusBorder,
      accentColor: accentColor ?? this.accentColor,
      warningColor: warningColor ?? this.warningColor,
      successColor: successColor ?? this.successColor,
      errorColor: errorColor ?? this.errorColor,
    );
  }

  // Implement lerp for ThemeExtension
  @override
  ThemeExtension<CustomColors> lerp(
    ThemeExtension<CustomColors>? other,
    double t,
  ) {
    if (other is! CustomColors) {
      return this;
    }
    return CustomColors(
      primaryColor: Color.lerp(primaryColor, other.primaryColor, t)!,
      primaryDarkColor:
          Color.lerp(primaryDarkColor, other.primaryDarkColor, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
      lightBackground: Color.lerp(lightBackground, other.lightBackground, t)!,
      darkBackground: Color.lerp(darkBackground, other.darkBackground, t)!,
      inputBackground: Color.lerp(inputBackground, other.inputBackground, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      inputFocusBorder:
          Color.lerp(inputFocusBorder, other.inputFocusBorder, t)!,
      accentColor: Color.lerp(accentColor, other.accentColor, t)!,
      warningColor: Color.lerp(warningColor, other.warningColor, t)!,
      successColor: Color.lerp(successColor, other.successColor, t)!,
      errorColor: Color.lerp(errorColor, other.errorColor, t)!,
    );
  }
}
