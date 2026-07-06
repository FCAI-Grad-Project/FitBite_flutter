import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/notification_service.dart';

import 'core/theme/app_theme.dart';
import 'core/services/dashboard_preload_cache.dart';
import 'features/auth/screens/login.dart';
import 'features/auth/screens/signup.dart';
import 'features/auth/services/auth.dart';
import 'features/nutration/screens/nutrationHome.dart';
import 'features/setup/cubits/profile_cubit.dart';
import 'features/setup/service/profile_service.dart';
import 'features/profile/cubits/profile_cubit.dart';
import 'features/profile/cubits/allergy_cubit.dart';
import 'features/profile/services/profile_service.dart';
import 'features/Log/services/log_service.dart';
import 'features/nutration/services/water_service.dart';
import 'features/nutration/services/user_settings_service.dart';
import 'features/nutration/services/goals_service.dart';
import 'features/nutration/services/body_service.dart';
import 'features/setup/models/profile_models.dart' show UserProfileData;

// Only loaded when the user actually reaches these screens
import 'features/onboarding/screens/intro_screens.dart' deferred as intro;
import 'features/setup/screens/setup_personal_screen.dart' deferred as setup;

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await NotificationService.initialize();

    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };

    runApp(const FitBiteApp());
  }, (error, stack) => FirebaseCrashlytics.instance.recordError(error, stack, fatal: true));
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
        navigatorKey: NotificationService.navigatorKey,
        title: 'FitBite',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _StartupScreen(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => const SignupScreen(),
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
  // Keeps the branded splash on screen for at least this long on every
  // launch, even when the session check resolves near-instantly, so it
  // reads as an intentional splash rather than a flash.
  final Future<void> _minSplashDone =
      Future.delayed(const Duration(milliseconds: 1000));

  @override
  void initState() {
    super.initState();
    NotificationService.requestPermissionAndRegister(); // fire-and-forget: never block startup on the system permission dialog
    _checkSession();
  }

  /// Best-effort warm-up of the dashboard's first-load data while the splash
  /// is showing, so HomeScreen can paint fully populated on its very first
  /// frame instead of re-fetching everything from a blank state. Failures
  /// are swallowed — HomeScreen just falls back to its own normal fetch.
  Future<void> _preloadDashboard() async {
    try {
      final today = DateTime.now();
      final results = await Future.wait([
        LogService().getLogByDate(today),
        WaterService().getWaterForDate(today),
        UserSettingsService().getSettings(),
        ProfileService().getMe(),
        GoalsService().getGoals(),
        BodyService().getBodyForDate(today),
      ]).timeout(const Duration(seconds: 4));

      DashboardPreloadCache.store(
        date: today,
        log: results[0] as Map<String, dynamic>,
        waterMl: results[1] as int,
        settings: results[2] as UserSettings,
        profile: results[3] as UserProfileData,
        goals: results[4] as UserGoals?,
        bodyEntry: results[5] as BodyLogEntry?,
      );
    } catch (_) {
      // Network hiccup or slow backend — HomeScreen fetches normally.
    }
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

    // `checkProfileExists` returns null for a genuine 401/404 (token
    // rejected by the server) but *throws* on a transient network failure
    // (timeout, DNS hiccup, backend briefly unreachable — common on a
    // LAN-IP baseUrl right after the phone reconnects to Wi-Fi). Treat both
    // the same way below and try a refresh before giving up, instead of
    // bouncing straight to the login screen for a blip that has nothing to
    // do with the stored token actually being invalid.
    bool? profileExists;
    try {
      profileExists = await ProfileService().checkProfileExists(accessToken);
    } catch (_) {
      profileExists = null;
    }
    if (!mounted) return;

    if (profileExists == true) {
      _goToHome();
      return;
    }
    if (profileExists == false) {
      await _goToProfileSetup();
      return;
    }

    bool refreshed;
    try {
      refreshed = await AuthService().tryTokenRefresh();
    } catch (_) {
      // Refresh call itself couldn't reach the server — don't punish the
      // user for a network problem. Go to Home optimistically; in-app API
      // calls already refresh/retry on a real 401 via ApiClient.
      _goToHome();
      return;
    }
    if (!mounted) return;

    if (!refreshed) {
      await prefs.remove('access_token');
      _goToLogin();
      return;
    }

    final newToken = prefs.getString('access_token') ?? '';
    bool? profileExistsAfterRefresh;
    try {
      profileExistsAfterRefresh = await ProfileService().checkProfileExists(newToken);
    } catch (_) {
      _goToHome();
      return;
    }
    if (!mounted) return;

    if (profileExistsAfterRefresh == true) {
      _goToHome();
    } else if (profileExistsAfterRefresh == false) {
      await _goToProfileSetup();
    } else {
      await prefs.remove('access_token');
      _goToLogin();
    }
  }

  Future<void> _goToHome() async {
    await Future.wait([_preloadDashboard(), _minSplashDone]);
    if (!mounted) return;
    NotificationService.applyFromServer(); // fire-and-forget: schedule reminders
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  Future<void> _goToProfileSetup() async {
    await Future.wait([setup.loadLibrary(), _minSplashDone]);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => setup.SetupPersonalScreen()),
    );
  }

  Future<void> _goToLogin() async {
    await _minSplashDone;
    if (!mounted) return;
    NotificationService.cancelAllReminders(); // clear reminders when logged out
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/Splash Logo.png', width: 220),
            const SizedBox(height: 40),
            const CircularProgressIndicator(color: Color(0xFF8BC53F)),
          ],
        ),
      ),
    );
  }
}
