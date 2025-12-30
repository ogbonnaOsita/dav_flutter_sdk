import 'package:dav_flutter_sdk/constant/configurations/theme_extension.dart';
import 'package:flutter/material.dart';
// import 'package:dav_flutter_sdk/core/utils/constants.dart';

class ListItem extends StatelessWidget {
  final String text;
  const ListItem({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -4, horizontal: 0),
      contentPadding: const EdgeInsets.all(0),
      leading: Icon(
        Icons.check_circle,
        color: context.pluginTheme.primary,
        size: 28,
      ),
      title: Text(
        text,
        style: TextStyle(
            fontSize: 17,
            color: context.pluginTheme.bodyText,
            letterSpacing: 0.4),
      ),
    );
  }
}
