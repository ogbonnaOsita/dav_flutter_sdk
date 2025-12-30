import 'package:flutter/material.dart';
import 'package:dav_flutter_sdk/constant/configurations/theme_extension.dart';

class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
          child: CircularProgressIndicator(
        backgroundColor: context.pluginTheme.background,
        color: context.pluginTheme.primary,
      )),
    );
  }
}
