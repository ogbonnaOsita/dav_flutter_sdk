import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_client.dart';

final authStateProvider = StreamProvider<User?>((ref) {
  return AppSupabaseClient.supabase.auth.onAuthStateChange
      .map((event) => event.session?.user);
}); 