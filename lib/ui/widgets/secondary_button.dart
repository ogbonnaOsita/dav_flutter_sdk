import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/constant/configurations/theme_extension.dart';

class SecondaryButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String text;
  const SecondaryButton(
      {super.key, required this.onPressed, required this.text});

  @override
  Widget build(BuildContext context) {
    final outlineColor = context.pluginTheme.outlineBtnColor!;

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: outlineColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: outlineColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
