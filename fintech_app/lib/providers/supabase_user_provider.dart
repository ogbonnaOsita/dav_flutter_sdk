import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart' as app_user;
import '../services/supabase_auth_service.dart';

final supabaseUserProvider = Provider<SupabaseAuthService>((ref) {
  return SupabaseAuthService();
});

final authUserProvider = StreamProvider<User?>((ref) {
  final authService = ref.read(supabaseUserProvider);
  return authService.authStateChanges;
});

final currentUserProvider = FutureProvider<app_user.User?>((ref) async {
  final authUser = ref.watch(authUserProvider).value;

  if (authUser == null) {
    return null;
  }

  final authService = ref.read(supabaseUserProvider);
  return await authService.getCurrentUser();
});
