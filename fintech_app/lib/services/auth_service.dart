import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

class AuthService {
  static const String _usersKey = 'users';
  static const String _currentUserKey = 'currentUser';

  // Hash password securely
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final hashedBytes = sha256.convert(bytes);
    return hashedBytes.toString();
  }

  // Verify password
  bool _verifyPassword(String inputPassword, String storedHashedPassword) {
    return _hashPassword(inputPassword) == storedHashedPassword;
  }

  Future<bool> checkIfEmailExists(email) async {
    final prefs = await SharedPreferences.getInstance();

    // Get existing users
    final String? usersJson = prefs.getString(_usersKey);
    List<Map<String, dynamic>> users = [];

    if (usersJson != null) {
      users = List<Map<String, dynamic>>.from(jsonDecode(usersJson));

      if (users.any((u) => u['email'] == email)) {
        Fluttertoast.showToast(
          msg: "Email already taken",
          toastLength: Toast.LENGTH_LONG,
        );
        return true;
      }
    }

    return false;
  }

  Future<bool> checkIfUsernameExists(username) async {
    final prefs = await SharedPreferences.getInstance();

    // Get existing users
    final String? usersJson = prefs.getString(_usersKey);
    List<Map<String, dynamic>> users = [];

    if (usersJson != null) {
      users = List<Map<String, dynamic>>.from(jsonDecode(usersJson));

      if (users.any((u) => u['username'] == username)) {
        Fluttertoast.showToast(
          msg: "Username already taken",
          toastLength: Toast.LENGTH_LONG,
        );
        return true;
      }
    }

    return false;
  }

  // Save user to local storage
  Future<bool> register(User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Get existing users
      final String? usersJson = prefs.getString(_usersKey);
      List<Map<String, dynamic>> users = [];

      if (usersJson != null) {
        users = List<Map<String, dynamic>>.from(jsonDecode(usersJson));

        // Check if email or username already exists
        if (users.any((u) =>
            u['email'] == user.email || u['username'] == user.username)) {
          Fluttertoast.showToast(
            msg: "Email or Username already registered",
            toastLength: Toast.LENGTH_LONG,
          );
          return false;
        }
      }

      // Add new user
      users.add(user.toJson());
      await prefs.setString(_usersKey, jsonEncode(users));

      // Set as current user
      await prefs.setString(_currentUserKey, jsonEncode(user.toJson()));

      Fluttertoast.showToast(
        msg: "Registration successful!",
        toastLength: Toast.LENGTH_LONG,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Registration failed: ${e.toString()}",
        toastLength: Toast.LENGTH_LONG,
      );
      return false;
    }
  }

  // Login user
  Future<bool> login(String email, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? usersJson = prefs.getString(_usersKey);

      if (usersJson != null) {
        final users = List<Map<String, dynamic>>.from(jsonDecode(usersJson));
        final userJson = users.firstWhere(
          (u) => u['email'] == email,
          orElse: () => {},
        );

        if (userJson.isNotEmpty) {
          // Verify password
          if (_verifyPassword(password, userJson['hashedPassword'])) {
            await prefs.setString(_currentUserKey, jsonEncode(userJson));
            Fluttertoast.showToast(
              msg: "Login successful!",
              toastLength: Toast.LENGTH_LONG,
            );
            return true;
          } else {
            Fluttertoast.showToast(
              msg: "Incorrect email or password",
              toastLength: Toast.LENGTH_LONG,
            );
            return false;
          }
        }
      }

      Fluttertoast.showToast(
        msg: "User not found",
        toastLength: Toast.LENGTH_LONG,
      );
      return false;
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Login failed: ${e.toString()}",
        toastLength: Toast.LENGTH_LONG,
      );
      return false;
    }
  }

  // Get current user
  Future<User?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userJson = prefs.getString(_currentUserKey);

    if (userJson != null) {
      return User.fromJson(jsonDecode(userJson));
    }
    return null;
  }

  // Logout user
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
    Fluttertoast.showToast(
      msg: "Logged out successfully",
      toastLength: Toast.LENGTH_LONG,
    );
  }

  // Delete account
  Future<bool> deleteAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserJson = prefs.getString(_currentUserKey);

      if (currentUserJson != null) {
        final currentUser = User.fromJson(jsonDecode(currentUserJson));
        final String? usersJson = prefs.getString(_usersKey);

        if (usersJson != null) {
          List<Map<String, dynamic>> users =
              List<Map<String, dynamic>>.from(jsonDecode(usersJson));
          users.removeWhere((u) => u['email'] == currentUser.email);

          await prefs.setString(_usersKey, jsonEncode(users));
          await prefs.remove(_currentUserKey);

          Fluttertoast.showToast(
            msg: "Account deleted successfully",
            toastLength: Toast.LENGTH_LONG,
          );
          return true;
        }
      }
      return false;
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Failed to delete account: ${e.toString()}",
        toastLength: Toast.LENGTH_LONG,
      );
      return false;
    }
  }

  Future<bool> hasCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userJson = prefs.getString(_currentUserKey);

    if (userJson != null) {
      final userData = jsonDecode(userJson);
      return userData['username'] != null && userData['password'] != null;
    }
    return false;
  }
}
