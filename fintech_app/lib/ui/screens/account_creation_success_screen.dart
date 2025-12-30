import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/ui/screens/login_screen.dart';
import 'package:fintech_app/ui/widgets/custom_button.dart';
import 'package:fintech_app/utils/constants.dart';
import 'package:flutter/material.dart';

class AccountCreationSuccessScreen extends StatelessWidget {
  const AccountCreationSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              const SizedBox(height: 60),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(width: 8),
                    Text(
                      Constants.kAppName,
                      style: TextStyle(
                        fontSize: 28,
                        color: context.customColors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              Image.asset(
                'assets/images/welcome.png',
                height: 200,
              ),

              // Welcome text
              Text(
                'Welcome',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: context.customColors.primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You\'ve successfully created your account',
                style: TextStyle(
                  fontSize: 16,
                  color: context.customColors.secondaryText,
                ),
              ),
              const SizedBox(height: 40),

              // Continue button
              CustomButton(
                text: 'Continue',
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (ctx) => LoginScreen()),
                      (Route<dynamic> route) => false);
                },
                type: ButtonType.elevated,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
