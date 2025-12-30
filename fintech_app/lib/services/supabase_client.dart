import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/constants.dart';

class AppSupabaseClient {
  static final supabase = Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
  }
}
