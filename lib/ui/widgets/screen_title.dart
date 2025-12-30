import 'package:dav_flutter_sdk/constant/configurations/theme_extension.dart';
import 'package:flutter/material.dart';

class ScreenTitle extends StatelessWidget {
  final String text;
  const ScreenTitle({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: context.pluginTheme.headingText,
        fontFamily: "Clash Display",
      ),
    );
  }
}
