import 'package:fintech_app/utils/dav_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../models/user.dart' as app_user;
import 'supabase_client.dart';

class SupabaseAuthService {
  final _supabase = AppSupabaseClient.supabase;

  Stream<User?> get authStateChanges =>
      _supabase.auth.onAuthStateChange.map((event) => event.session?.user);

  Future<app_user.User?> registerUser(app_user.User user) async {
    AuthResponse? authResponse;

    try {
      // Step 1: Sign up user with Supabase Auth
      authResponse = await _supabase.auth.signUp(
        email: user.email,
        password: user.password,
        data: {
          'email_confirmation': false,
        },
      );

      if (authResponse.user == null) {
        return null;
      }

      final userId = authResponse.user!.id;

      // Step 2: Insert user data in a single database operation
      await _supabase.from('users').insert({
        'id': userId,
        'user_ref_id': user.userRefId,
        'first_name': user.firstName,
        'last_name': user.lastName,
        'middle_name': user.middleName,
        'username': user.username,
        'email': user.email,
        'phone_number': user.phoneNumber,
        'gender': user.gender,
        'date_of_birth': user.dateOfBirth.toIso8601String(),
        'state': user.state,
        'lga': user.lga,
        'city': user.city,
        'house_number': user.houseNumber,
        'street_name': user.streetName,
        'area_name': user.areaName,
        'account_number': user.accountNumber,
      });

      await _supabase.auth.signOut();

      // Return user with the Supabase userId
      return user.copyWith(userId: userId);
    } on PostgrestException catch (e) {
      // Database-specific errors
      await _cleanupFailedRegistration(authResponse?.user?.id);
      throw Exception('Database error: ${e.message}');
    } on AuthException catch (e) {
      // Auth-specific errors
      throw Exception(e.message);
    } catch (e) {
      // Other unexpected errors
      await _cleanupFailedRegistration(authResponse?.user?.id);
      throw Exception('Registration failed: $e');
    }
  }

  Future<void> _cleanupFailedRegistration(String? userId) async {
    if (userId != null) {
      try {
        await _supabase.auth.admin.deleteUser(userId);
      } catch (_) {}
    }
  }

  Future<app_user.User?> loginUser(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        return null;
      }

      final userData = await _supabase
          .from('users')
          .select()
          .eq('id', response.user!.id)
          .single();

      return app_user.User.fromJson(userData);
    } on AuthException catch (e) {
      throw Exception('Authentication failed: ${e.message}');
    } on PostgrestException catch (e) {
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  Future<void> signOut() async {
    DavConfig().reset();
    await _supabase.auth.signOut();
    print(
        "Signed out set davconfig initialiazation to: ${DavConfig().isInitialized}");
  }

  Future<void> deleteAccount() async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      try {
        // Perform database deletion first
        await _supabase.from('users').delete().eq('id', user.id);
        // Then delete the auth user
        await _supabase.auth.admin.deleteUser(user.id);
      } on PostgrestException catch (e) {
        throw Exception('Database error during account deletion: ${e.message}');
      } catch (e) {
        throw Exception('Failed to delete account: $e');
      }
    }
  }

  Future<app_user.User?> getCurrentUser() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      final userData =
          await _supabase.from('users').select().eq('id', user.id).single();

      return app_user.User.fromJson(userData);
    } on PostgrestException catch (e) {
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to get user: $e');
    }
  }

  /// Checks if an email address is already registered
  Future<bool> isEmailTaken(String email) async {
    try {
      final response = await _supabase
          .from('users')
          .select('email')
          .eq('email', email)
          .maybeSingle();

      // Iterate through auth users and find matching email
      // final authResponse =
      //     await Supabase.instance.client.auth.admin.listUsers();

      // bool emailFoundInAuth = authResponse.any((user) => user.email == email);

      bool emailExists = response != null;

      if (emailExists) {
        Fluttertoast.showToast(
          msg: "Email already taken",
          toastLength: Toast.LENGTH_LONG,
        );
      }

      return emailExists;
    } on PostgrestException catch (e) {
      throw Exception('Database error checking email: ${e.message}');
    } catch (e) {
      throw Exception('Failed to check email: $e');
    }
  }

  /// Checks if a username is already taken
  Future<bool> isUsernameTaken(String username) async {
    try {
      final response = await _supabase
          .from('users')
          .select('username')
          .eq('username', username)
          .maybeSingle();

      // If we get any response, the username is taken

      if (response != null) {
        Fluttertoast.showToast(
          msg: "Username already taken",
          toastLength: Toast.LENGTH_LONG,
        );
      }
      return response != null;
    } on PostgrestException catch (e) {
      throw Exception('Database error checking username: ${e.message}');
    } catch (e) {
      throw Exception('Failed to check username: $e');
    }
  }
}
