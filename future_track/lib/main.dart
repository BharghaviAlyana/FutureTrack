import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Services
import 'services/planner_service.dart';

// Screens
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/career_path_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // Initialize PlannerService
  try {
    await PlannerService.instance.initialize();
    print('✅ PlannerService initialized successfully');
  } catch (e) {
    print('❌ PlannerService initialization failed: $e');
  }
  
  runApp(const FutureTrackApp());
}

class FutureTrackApp extends StatelessWidget {
  const FutureTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Future Track',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFF0F172A), // matches dashboard background
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E293B),
          elevation: 0,
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Colors.white),
        ),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/home': (context) => const DashboardScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/careerPaths': (context) => CareerPathScreen(
            resumeLink: FirebaseAuth.instance.currentUser?.email ?? '',
          ),  
      },
    );
  }
}
