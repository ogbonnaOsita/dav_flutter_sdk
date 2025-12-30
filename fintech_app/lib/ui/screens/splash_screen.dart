// import 'package:fintech_app/providers/auth_provider.dart';
// import 'package:fintech_app/providers/supabase_user_provider.dart';
// import 'package:fintech_app/ui/screens/dashboard_screen.dart';
// import 'package:fintech_app/ui/screens/login_screen.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'dart:async';

// class SplashScreen extends ConsumerStatefulWidget {
//   const SplashScreen({super.key});

//   @override
//   ConsumerState<ConsumerStatefulWidget> createState() {
//     return _SplashScreenConsumerState();
//   }
// }

// class _SplashScreenConsumerState extends ConsumerState<SplashScreen> {
//   @override
//   void initState() {
//     super.initState();
//     _navigateToNextScreen();
//   }

//   Future<void> _navigateToNextScreen() async {
//     // Simulate some initialization process
//     await Future.delayed(const Duration(seconds: 2));

//     // Check authentication state
//     final authState = ref.read(currentUserProvider.future);

//     // Navigate based on authentication status
//     if (authState.isLoggedIn) {
//       Navigator.of(context).pushReplacement(
//         MaterialPageRoute(builder: (_) => DashboardScreen()),
//       );
//     } else {
//       Navigator.of(context).pushReplacement(
//         MaterialPageRoute(builder: (_) => LoginScreen()),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             // Your app logo or branding
//             FlutterLogo(size: 100),

//             const SizedBox(height: 20),

//             // Optional: App name or loading text
//             Text(
//               'Your App Name',
//               style: Theme.of(context).textTheme.headlineMedium,
//             ),

//             const SizedBox(height: 20),

//             // Loading indicator
//             CircularProgressIndicator(
//               valueColor: AlwaysStoppedAnimation<Color>(
//                 Theme.of(context).colorScheme.primary,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// // Alternative Animated Splash Screen
// class AnimatedSplashScreen extends ConsumerStatefulWidget {
//   const AnimatedSplashScreen({Key? key}) : super(key: key);

//   @override
//   _AnimatedSplashScreenState createState() => _AnimatedSplashScreenState();
// }

// class _AnimatedSplashScreenState extends ConsumerState<AnimatedSplashScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animationController;
//   late Animation<double> _animation;

//   @override
//   void initState() {
//     super.initState();

//     // Animation controller setup
//     _animationController = AnimationController(
//       duration: const Duration(seconds: 2),
//       vsync: this,
//     );

//     // Create a curved animation
//     _animation = CurvedAnimation(
//       parent: _animationController,
//       curve: Curves.easeInOut,
//     );

//     // Start animation and navigation
//     _animationController.forward();
//     _navigateToNextScreen();
//   }

//   Future<void> _navigateToNextScreen() async {
//     // Wait for animation and potential initialization
//     await Future.delayed(const Duration(seconds: 3));

//     // Check authentication state
//     final authState = ref.read(authProvider);

//     // Navigate based on authentication status
//     if (authState.isLoggedIn) {
//       Navigator.of(context).pushReplacement(
//         MaterialPageRoute(builder: (_) => DashboardScreen()),
//       );
//     } else {
//       Navigator.of(context).pushReplacement(
//         MaterialPageRoute(builder: (_) => LoginScreen()),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Center(
//         child: FadeTransition(
//           opacity: _animation,
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               // Scaling logo
//               ScaleTransition(
//                 scale: _animation,
//                 child: FlutterLogo(size: 150),
//               ),

//               const SizedBox(height: 20),

//               // Fade in text
//               FadeTransition(
//                 opacity: _animation,
//                 child: Text(
//                   'Your App Name',
//                   style: Theme.of(context).textTheme.headlineLarge?.copyWith(
//                         color: Theme.of(context).colorScheme.primary,
//                       ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   @override
//   void dispose() {
//     _animationController.dispose();
//     super.dispose();
//   }
// }
