import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/push_notification_service.dart';

import 'screens/login_page.dart';
import 'screens/home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with safety to prevent white screen if config is missing
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization failed: $e. Push notifications will be disabled.');
  }

  await Supabase.initialize(
    url: 'https://ovpvbuzbazhciqacjptt.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im92cHZidXpiYXpoY2lxYWNqcHR0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzgzOTc2MDgsImV4cCI6MjA5Mzk3MzYwOH0.jhf_a7r2FhwvJLnIgwACOxLMziHXWazj2iSxgXLZyXs',
  );

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final prefs = await SharedPreferences.getInstance();
  bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

  if (isLoggedIn) {
    // Initialize notification service and ask for permissions
    PushNotificationService.initialize().catchError((e) {
      debugPrint('Notification service failed: $e');
    });
  }

  runApp(
    MyApp(
      isLoggedIn: isLoggedIn,
    ),
  );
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
      themeMode: ThemeMode.system, // Automatically follows system settings
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: Brightness.light,
          surface: const Color(0xFFF5F7FF), // Your default background
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FF),
        cardColor: Colors.white,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: Brightness.dark,
          surface: const Color(0xFF0F172A),
        ),
        scaffoldBackgroundColor: const Color(0xFF0F172A), // Modern dark navy
        cardColor: const Color(0xFF1E293B),
      ),
      home: isLoggedIn
          ? HomePage()
          : const LoginPage(),
    );
  }
}
