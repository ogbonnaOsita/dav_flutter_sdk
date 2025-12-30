import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class GeneralSettingsScreen extends StatefulWidget {
  const GeneralSettingsScreen({super.key});

  @override
  State<StatefulWidget> createState() {
    return _GeneralSettingsScreenState();
  }
}

class _GeneralSettingsScreenState extends State<GeneralSettingsScreen> {
  bool fingerprint = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Scaffold(
          appBar: AppBar(
            // leading: IconButton(
            //   icon: const Icon(Icons.arrow_back_ios),
            //   onPressed: () => Navigator.pop(context),
            // ),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            iconTheme: IconThemeData(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black),
            elevation: 0,
            title: Text(
              'General Settings',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Constants.kSecondaryColor,
              ),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Manage Beneficiaries',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Color(0xFF1A237E),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
                  onTap: () {},
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Change Authorization',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Color(0xFF1A237E),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
                  onTap: () {},
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Transfer Limits',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Color(0xFF1A237E),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
                  onTap: () {},
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Change Pin',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Color(0xFF1A237E),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
                  onTap: () {},
                ),
                const SizedBox(height: 40),
                SwitchListTile(
                  contentPadding: EdgeInsets.all(0),
                  value: fingerprint,
                  onChanged: (value) {
                    setState(() => fingerprint = value);
                  },
                  title: Text(
                    'Fingerprint',
                    style: TextStyle(color: context.customColors.primaryText),
                  ),
                  subtitle: Text(
                    'Enable or disable login with fingerprint...',
                    style: TextStyle(color: context.customColors.secondaryText),
                  ),
                ),
                const SizedBox(height: 40),
                SwitchListTile(
                  contentPadding: EdgeInsets.all(0),
                  value: themeProvider.isDarkMode,
                  onChanged: (value) => themeProvider.toggleTheme(),
                  title: Text(
                    'Dark Mode',
                    style: TextStyle(color: context.customColors.primaryText),
                  ),
                  subtitle: Text(
                    'Switch between light and dark mode...',
                    style: TextStyle(color: context.customColors.secondaryText),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
