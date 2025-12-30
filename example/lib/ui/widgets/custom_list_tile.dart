import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class CustomListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? callback;
  final Color color;
  final bool? isDarkMode;
  final bool? isDark;
  final ValueChanged<bool>? onThemeChanged;

  const CustomListTile({
    super.key,
    required this.icon,
    required this.title,
    this.callback,
    required this.color,
    this.isDarkMode,
    this.isDark,
    this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: Container(
        width: 42,
        height: 42,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Color(0xFFD79405),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: color,
          size: 18,
        ),
      ),
      minLeadingWidth: 50,
      horizontalTitleGap: 13,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 17,
          color: Colors.black54,
        ),
      ),
      // trailing: isDarkMode == true
      //     ? CupertinoSwitch(
      //         thumbColor: Colors.blue,
      //         activeColor: Repository.activeColor(context),
      //         trackColor: Repository.activeColor(context),
      //         value: isDark ?? false,
      //         onChanged: onThemeChanged,
      //       )
      //     : Icon(
      //         CupertinoIcons.arrow_right,
      //         color: Repository.textColor(context),
      //       ),
      onTap: callback,
    );
  }
}
