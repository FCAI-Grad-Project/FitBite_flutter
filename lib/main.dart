import 'package:flutter/material.dart';
import 'features/auth/screens/login.dart';
import 'features/onboarding/screens/onboarding_flow.dart';
import 'features/onboarding/screens/onboarding_screens.dart';
import 'features/profile/screens/user_profile_screen.dart';
import 'features/recipes/screens/recipes_screen.dart';

void main() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: OnboardingFlow(),
    ),
  );
}
