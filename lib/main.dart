import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/api_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/screens/login.dart';
import 'features/auth/services/auth.dart';
import 'features/onboarding/screens/onboarding_flow.dart';
import 'features/profile/screens/user_profile_screen.dart';
import 'features/recipes/screens/recipes_screen.dart';
import 'features/nutration/screens/nutrationHome.dart';

void main() {
  runApp(const FitBiteApp());
}

class FitBiteApp extends StatelessWidget {
  const FitBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FitBite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const _StartupScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/profile': (context) => const UserProfilePage(),
        '/recipes': (context) => const RecipesScreen(),
        '/nutrition': (context) => const HomeScreen(),
        '/onboarding': (context) => const OnboardingFlow(),
      },
    );
  }
}

class _StartupScreen extends StatefulWidget {
  const _StartupScreen();

  @override
  State<_StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<_StartupScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final accessToken = prefs.getString('access_token');

    if (accessToken != null && accessToken.isNotEmpty) {
      final valid = await _verifyToken(accessToken);
      if (valid) {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
        return;
      }
      await prefs.remove('access_token');
    }

    final auth = AuthService();
    final refreshed = await auth.tryTokenRefresh();

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => refreshed ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }

  Future<bool> _verifyToken(String token) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/api/users/me'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(color: Color(0xFF2DC5A2)),
      ),
    );
  }
}
