import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/screens/login.dart';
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
      home: const LoginScreen(),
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
