import 'package:flutter/material.dart';

class DAVColors {
  // Light Theme Colors
  final Color primaryLight;
  final Color secondaryLight;
  final Color backgroundLight;
  final Color surfaceLight;
  final Color textLight;
  final Color headingTextLight;
  final Color subheadingTextLight;
  final Color bodyTextLight;
  final Color mutedTextLight;
  final Color disabledTextLight;
  final Color accentLight;

  // Dark Theme Colors
  final Color primaryDark;
  final Color secondaryDark;
  final Color backgroundDark;
  final Color surfaceDark;
  final Color textDark;
  final Color headingTextDark;
  final Color subheadingTextDark;
  final Color bodyTextDark;
  final Color mutedTextDark;
  final Color disabledTextDark;
  final Color accentDark;

  // Default Constructor with original colors
  const DAVColors({
    // Light Theme Defaults
    this.primaryLight = const Color(0xFF283172),
    this.secondaryLight = const Color(0xFFE9C475),
    this.backgroundLight = const Color(0xFFFFFFFF),
    this.surfaceLight = const Color(0xFFFFFFFF),
    this.textLight = const Color(0xFF2C3E50),
    this.headingTextLight = const Color(0xFF283172),
    this.subheadingTextLight = const Color(0xFF424242),
    this.bodyTextLight = const Color(0xFF616161),
    this.mutedTextLight = const Color(0xFF9E9E9E),
    this.disabledTextLight = const Color(0xFFBDBDBD),
    this.accentLight = const Color(0x1F283172),

    // Dark Theme Defaults
    this.primaryDark = const Color(0xFF202128),
    this.secondaryDark = const Color(0xFFE9C475),
    this.backgroundDark = const Color(0xFF171718),
    this.surfaceDark = const Color(0xFFFFFFFF),
    this.textDark = const Color(0x99FFFFFF),
    this.headingTextDark = const Color(0xFF3A4382),
    this.subheadingTextDark = const Color(0xFFE0E0E0),
    this.bodyTextDark = const Color(0xFFBDBDBD),
    this.mutedTextDark = const Color(0xFF757575),
    this.disabledTextDark = const Color(0xFF616161),
    this.accentDark = const Color(0x1F283172),
  });

  // Factory method to create a DAVColors instance with custom overrides
  factory DAVColors.custom({
    // Light Theme Custom Colors
    Color? primaryLight,
    Color? secondaryLight,
    Color? backgroundLight,
    Color? surfaceLight,
    Color? textLight,
    Color? headingTextLight,
    Color? subheadingTextLight,
    Color? bodyTextLight,
    Color? mutedTextLight,
    Color? disabledTextLight,
    Color? accentLight,

    // Dark Theme Custom Colors
    Color? primaryDark,
    Color? secondaryDark,
    Color? backgroundDark,
    Color? surfaceDark,
    Color? textDark,
    Color? headingTextDark,
    Color? subheadingTextDark,
    Color? bodyTextDark,
    Color? mutedTextDark,
    Color? disabledTextDark,
    Color? accentDark,
  }) {
    return DAVColors(
      // Light Theme Overrides
      primaryLight: primaryLight ?? const Color(0xFF283172),
      secondaryLight: secondaryLight ?? const Color(0xFFE9C475),
      backgroundLight: backgroundLight ?? const Color(0xFFFFFFFF),
      surfaceLight: surfaceLight ?? const Color(0xFFFFFFFF),
      textLight: textLight ?? const Color(0xFF2C3E50),
      headingTextLight: headingTextLight ?? const Color(0xFF283172),
      subheadingTextLight: subheadingTextLight ?? const Color(0xFF424242),
      bodyTextLight: bodyTextLight ?? const Color(0xFF616161),
      mutedTextLight: mutedTextLight ?? const Color(0xFF9E9E9E),
      disabledTextLight: disabledTextLight ?? const Color(0xFFBDBDBD),
      accentLight: accentLight ?? const Color(0x1F283172),

      // Dark Theme Overrides
      primaryDark: primaryDark ?? const Color(0xFF202128),
      secondaryDark: secondaryDark ?? const Color(0xFFE9C475),
      backgroundDark: backgroundDark ?? const Color(0xFF171718),
      surfaceDark: surfaceDark ?? const Color(0xFFFFFFFF),
      textDark: textDark ?? const Color(0x99FFFFFF),
      headingTextDark: headingTextDark ?? const Color(0xFF3A4382),
      subheadingTextDark: subheadingTextDark ?? const Color(0xFFE0E0E0),
      bodyTextDark: bodyTextDark ?? const Color(0xFFBDBDBD),
      mutedTextDark: mutedTextDark ?? const Color(0xFF757575),
      disabledTextDark: disabledTextDark ?? const Color(0xFF616161),
      accentDark: accentDark ?? const Color(0x1F283172),
    );
  }
}
