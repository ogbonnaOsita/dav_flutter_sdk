import 'package:fintech_app/models/user.dart';
import 'package:fintech_app/services/supabase_auth_service.dart';
import 'package:fintech_app/ui/widgets/custom_text_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/ui/screens/account_creation_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:fintech_app/ui/widgets/custom_button.dart';

class CreateCredentialsScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> userInfo;

  const CreateCredentialsScreen({super.key, required this.userInfo});

  @override
  ConsumerState<CreateCredentialsScreen> createState() =>
      _CreateCredentialsScreenState();
}

class _CreateCredentialsScreenState
    extends ConsumerState<CreateCredentialsScreen> {
  final SupabaseAuthService _supabaseAuthService = SupabaseAuthService();
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  Future<void> _createAccount() async {
    setState(() => _isLoading = true);
    if (_formKey.currentState!.validate()) {
      // Add credentials and account number to user info
      final user = widget.userInfo;
      final completeUserInfo = User(
        firstName: user['firstName'],
        lastName: user['lastName'],
        middleName: user['middleName'] ?? '',
        email: user['email'],
        phoneNumber: user['phoneNumber'],
        gender: user['gender'],
        dateOfBirth: user['dateOfBirth'],
        state: user['state'],
        lga: user['lga'],
        city: user['city'],
        houseNumber: user['houseNumber'],
        streetName: user['streetName'],
        areaName: user['areaName'],
        password: _passwordController.text,
        username: _usernameController.text,
      );

      try {
        final userRegistrationSuccess =
            await _supabaseAuthService.registerUser(completeUserInfo);
        if (userRegistrationSuccess != null && mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (ctx) => const AccountCreationSuccessScreen(),
            ),
            (Route<dynamic> route) => false,
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Registration failed: ${e.toString()}'),
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Access theme using ref

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Your Credentials',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: context.customColors.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose a unique username and a strong password for your account.',
                  style: TextStyle(
                    fontSize: 16,
                    color: context.customColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 32),
                CustomTextField(
                  label: 'Username',
                  controller: _usernameController,
                  hintText: 'Please enter a username',
                  customValidator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a username';
                    }
                    if (value.length < 3) {
                      return 'Username must be at least 3 characters';
                    }
                    return null;
                  },
                  asyncValidator: (value) async {
                    if (value == null || value.isEmpty) return null;
                    bool userNameExists =
                        await _supabaseAuthService.isUsernameTaken(value);
                    if (userNameExists) {
                      return 'Username already exists';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Password',
                  controller: _passwordController,
                  hintText: 'Enter a password',
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  customValidator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a password';
                    }
                    if (value.length < 8) {
                      return 'Password must be at least 8 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Confirm Password',
                  controller: _confirmPasswordController,
                  hintText: 'Confirm Password',
                  obscureText: _obscureConfirmPassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                  customValidator: (value) {
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),
                CustomButton(
                  text: 'Create Account',
                  onPressed: _createAccount,
                  type: ButtonType.elevated,
                  isLoading: _isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}
