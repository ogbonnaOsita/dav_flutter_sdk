import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/ui/screens/home_screen.dart';
import 'package:fintech_app/ui/screens/account_settings_screen.dart';
import 'package:fintech_app/ui/screens/general_settings_screen.dart';
import 'package:fintech_app/ui/screens/transaction_screen.dart';
import 'package:fintech_app/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as provider;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  // Create placeholder screens for other navigation items
  final List<Widget> _screens = [
    const Homescreen(),
    TransactionsScreen(),
    AccountSettingsScreen(),
    const GeneralSettingsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = provider.Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: isDarkMode ? Colors.grey : Constants.kSecondaryColor,
        unselectedItemColor:
            isDarkMode ? Constants.kSecondaryColor : Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
