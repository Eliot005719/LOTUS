
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';

import 'services/push_notification_service.dart';
import 'screens/login_page.dart';
import 'screens/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase safely.
  bool firebaseInitialized = false;

  try {
    await Firebase.initializeApp();
    firebaseInitialized = true;
    debugPrint('Firebase initialized successfully.');
  } catch (e) {
    debugPrint(
      'Firebase initialization failed: $e. '
      'Push notifications may be unavailable.',
    );
  }

  // Initialize Supabase.
  await Supabase.initialize(
    url: 'https://ovpvbuzbazhciqacjptt.supabase.co',
    anonKey: 'YOUR_SUPABASE_ANON_KEY',
  );

  // Lock the app to portrait orientation.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Check login status.
  final prefs = await SharedPreferences.getInstance();
  final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

  // Initialize push notifications only when logged in
  // and Firebase initialization succeeded.
  if (isLoggedIn && firebaseInitialized) {
    try {
      await PushNotificationService.initialize();
    } catch (e) {
      debugPrint('Notification service failed: $e');
    }
  }

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({
    super.key,
    required this.isLoggedIn,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,

      // Light theme.
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: Brightness.light,
          surface: const Color(0xFFF5F7FF),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FF),
        cardColor: Colors.white,
      ),

      // Dark theme.
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: Brightness.dark,
          surface: const Color(0xFF0F172A),
        ),
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        cardColor: const Color(0xFF1E293B),
      ),

      // Choose the initial screen.
      home: isLoggedIn ? HomePage() : const LoginPage(),
    );
  }
}
