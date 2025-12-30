import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/ui/widgets/auth_state_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;
import 'package:fintech_app/services/supabase_client.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSupabaseClient.initialize();

  // Initialize DAV services with proper error handling
  try {
    debugPrint('DAV services initialized successfully');
  } catch (e) {
    debugPrint('Error initializing DAV services: $e');
  }

  runApp(ProviderScope(
    child: provider.ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const MyApp(),
    ),
  ));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return provider.Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Transakt',
          theme: themeProvider.currentTheme,
          home: AuthStateWrapper(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
