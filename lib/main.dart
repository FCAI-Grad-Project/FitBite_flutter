import 'package:app/features/profile/services/profile_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/screens/login.dart';
import 'features/auth/services/auth.dart';
import 'features/onbording/screens/onbording1.dart';

import 'features/recipes/screens/recipes_screen.dart';
import 'features/nutration/screens/nutrationHome.dart';
import 'features/setup/screens/setup1.dart';
import 'features/setup/cubits/profile_cubit.dart';
import 'features/setup/service/profile_service.dart';
import 'features/profile/cubits/profile_cubit.dart';
import 'features/profile/cubits/allergy_cubit.dart';
import 'features/recipes/cubits/recipe_cubit.dart';
import 'features/profile/services/profile_service.dart';
import 'features/recipes/service/recipe_service.dart';



void main() {
  runApp(const FitBiteApp());
}

class FitBiteApp extends StatelessWidget {
  const FitBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // 1️⃣ ProfileCubit
        BlocProvider<ProfileCubit>(
          create: (context) => ProfileCubit(
            allergyService: AllergyService(),
            profileService: ProfileService(),
            avatarService: AvatarService(),
          ),
        ),

        // 2️⃣ ProfileCubit2
        BlocProvider<ProfileCubit2>(
          create: (context) => ProfileCubit2(
            goalService: GoalService2(),
            profileService: ProfileService2(),
            avatarService: AvatarService2(),
          ),
        ),

        // 3️⃣ AllergyCubit
        BlocProvider<AllergyCubit>(
          create: (context) => AllergyCubit(
            allergyService: AllergyService2(),
          ),
        ),

        // 4️⃣ MealsCubit
        BlocProvider<MealsCubit>(
          create: (context) => MealsCubit(
            service: MealsApiService(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'FitBite',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _StartupScreen(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/recipes': (context) => const RecipesScreen(),
          '/nutrition': (context) => const HomeScreen(),
        },
      ),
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

    final onboardingSeen = prefs.getBool('onboarding_seen') ?? false;
    if (!onboardingSeen) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SplashScreen()),
      );
      return;
    }

    final accessToken = prefs.getString('access_token');
    if (accessToken == null || accessToken.isEmpty) {
      if (!mounted) return;
      _goToLogin();
      return;
    }

    try {
      final profileExists = await ProfileService().checkProfileExists(accessToken);
      if (!mounted) return;

      if (profileExists == null) {
        // Token expired — try refreshing before logging out
        final refreshed = await AuthService().tryTokenRefresh();
        if (!mounted) return;

        if (!refreshed) {
          await prefs.remove('access_token');
          _goToLogin();
          return;
        }

        // Refresh succeeded — check profile with the new token
        final newToken = prefs.getString('access_token') ?? '';
        final profileExistsAfterRefresh =
            await ProfileService().checkProfileExists(newToken);
        if (!mounted) return;

        if (profileExistsAfterRefresh == true) {
          _goToHome();
        } else if (profileExistsAfterRefresh == false) {
          _goToProfileSetup();
        } else {
          await prefs.remove('access_token');
          _goToLogin();
        }
      } else if (profileExists) {
        _goToHome();
      } else {
        _goToProfileSetup();
      }
    } catch (_) {
      // Network error — go to home optimistically since we have a valid token
      if (!mounted) return;
      _goToHome();
    }
  }

  void _goToHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _goToProfileSetup() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const  ProfileSetup1ScreenRefactored()),
    );
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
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
