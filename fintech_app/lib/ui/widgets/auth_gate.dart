import 'package:fintech_app/ui/screens/dashboard_screen.dart';
import 'package:flutter/material.dart';
import '../screens/start_screen.dart';
import 'package:fintech_app/services/supabase_client.dart';

class AuthGate extends StatelessWidget {
  final _supabase = AppSupabaseClient.supabase;
  AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
        stream: _supabase.auth.onAuthStateChange,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          final session = snapshot.hasData ? snapshot.data!.session : null;

          if (session != null) {
            return DashboardScreen();
          } else {
            return StartScreen();
          }
        });
  }
}
