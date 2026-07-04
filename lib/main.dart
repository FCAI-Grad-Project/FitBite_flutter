import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/notification_service.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/screens/login.dart';
import 'features/auth/services/auth.dart';
import 'features/nutration/screens/nutrationHome.dart';
import 'features/setup/cubits/profile_cubit.dart';
import 'features/setup/service/profile_service.dart';
import 'features/profile/cubits/profile_cubit.dart';
import 'features/profile/cubits/allergy_cubit.dart';
import 'features/profile/services/profile_service.dart';

// Only loaded when the user actually reaches these screens
import 'features/onboarding/screens/intro_screens.dart' deferred as intro;
import 'features/setup/screens/setup_personal_screen.dart' deferred as setup;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.initialize();
  runApp(const FitBiteApp());
}

class FitBiteApp extends StatelessWidget {
  const FitBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ProfileCubit>(
          create: (context) => ProfileCubit(
            allergyService: AllergyService(),
            profileService: ProfileService(),
            avatarService: AvatarService(),
          ),
        ),
        BlocProvider<ProfileCubit2>(
          create: (context) => ProfileCubit2(
            profileService: ProfileService2(),
            goalService: GoalService2(),
            avatarService: AvatarService2(),
          ),
        ),
        BlocProvider<AllergyCubit>(
          create: (context) => AllergyCubit(
            allergyService: AllergyService2(),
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
        },
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: mediaQuery.textScaler.clamp(
                minScaleFactor: 0.85,
                maxScaleFactor: 1.15,
              ),
            ),
            child: child!,
          );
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
      await intro.loadLibrary();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => intro.SplashScreen()),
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
        final refreshed = await AuthService().tryTokenRefresh();
        if (!mounted) return;

        if (!refreshed) {
          await prefs.remove('access_token');
          _goToLogin();
          return;
        }

        final newToken = prefs.getString('access_token') ?? '';
        final profileExistsAfterRefresh =
            await ProfileService().checkProfileExists(newToken);
        if (!mounted) return;

        if (profileExistsAfterRefresh == true) {
          _goToHome();
        } else if (profileExistsAfterRefresh == false) {
          await _goToProfileSetup();
        } else {
          await prefs.remove('access_token');
          _goToLogin();
        }
      } else if (profileExists) {
        _goToHome();
      } else {
        await _goToProfileSetup();
      }
    } catch (_) {
      if (!mounted) return;
      _goToLogin();
    }
  }

  void _goToHome() {
    NotificationService.applyFromServer(); // fire-and-forget: schedule reminders
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  Future<void> _goToProfileSetup() async {
    await setup.loadLibrary();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => setup.SetupPersonalScreen()),
    );
  }

  void _goToLogin() {
    NotificationService.cancelAllReminders(); // clear reminders when logged out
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
