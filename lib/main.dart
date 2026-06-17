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


// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
//
// import 'core/constants/api_constants.dart';
// import 'core/theme/app_thema.dart';
// import 'features/auth/screens/login.dart';
// import 'features/auth/services/auth.dart';
// import 'features/onbording/screens/onbording.dart';
//
// import 'features/recipes/screens/recipes_screen.dart';
// import 'features/nutration/screens/nutrationHome.dart';
// import 'features/setup/screens/profile_screens.dart';
// import 'features/setup/cubits/profile_cubit.dart';
// import 'features/setup/service/profile_service.dart';
//
// void main() {
//   runApp(const FitBiteApp());
// }
//
// class FitBiteApp extends StatelessWidget {
//   const FitBiteApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return MultiBlocProvider(
//       providers: [
//         BlocProvider<ProfileCubit>(
//           create: (context) => ProfileCubit(
//             allergyService: AllergyService(),
//             profileService: ProfileService(),
//             avatarService: AvatarService(),
//           ),
//         ),
//       ],
//       child: MaterialApp(
//         title: 'FitBite',
//         debugShowCheckedModeBanner: false,
//         theme: AppTheme.lightTheme,
//         home: const _StartupScreen(),
//         routes: {
//           '/login': (context) => const LoginScreen(),
//           '/recipes': (context) => const RecipesScreen(),
//           '/nutrition': (context) => const HomeScreen(),
//         },
//       ),
//     );
//   }
// }
//
// class _StartupScreen extends StatefulWidget {
//   const _StartupScreen();
//
//   @override
//   State<_StartupScreen> createState() => _StartupScreenState();
// }
//
// class _StartupScreenState extends State<_StartupScreen> {
//   @override
//   void initState() {
//     super.initState();
//     _checkSession();
//   }
//
//   Future<void> _checkSession() async {
//     final prefs = await SharedPreferences.getInstance();
//
//     // ✅ لو اليوزر لسه معملش onboarding → روح Splash
//     final onboardingSeen = prefs.getBool('onboarding_seen') ?? false;
//     if (!onboardingSeen) {
//       if (!mounted) return;
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const SplashScreen()),
//       );
//       return;
//     }
//
//     // باقي اللوجيك بتاعك بدون أي تغيير ⬇️
//     final accessToken = prefs.getString('access_token');
//
//     if (accessToken == null || accessToken.isEmpty) {
//       _goToLogin();
//       return;
//     }
//
//     final isValid = await _verifyToken(accessToken);
//
//     if (!mounted) return;
//
//     if (isValid) {
//       final profileCompleted = prefs.getBool('profile_completed') ?? false;
//       if (profileCompleted) {
//         _goToHome();
//       } else {
//         _goToProfileSetup();
//       }
//       return;
//     }
//
//     await prefs.remove('access_token');
//
//     final auth = AuthService();
//     final refreshed = await auth.tryTokenRefresh();
//
//     if (!mounted) return;
//
//     if (refreshed) {
//       final profileCompleted = prefs.getBool('profile_completed') ?? false;
//       if (profileCompleted) {
//         _goToHome();
//       } else {
//         _goToProfileSetup();
//       }
//     } else {
//       _goToLogin();
//     }
//   }
//
//   Future<bool> _verifyToken(String token) async {
//     try {
//       final response = await http.get(
//         Uri.parse('${ApiConstants.baseUrl}/api/users/me'),
//         headers: {'Authorization': 'Bearer $token'},
//       ).timeout(const Duration(seconds: 5));
//
//       return response.statusCode == 200;
//     } catch (_) {
//       return false;
//     }
//   }
//
//   void _goToHome() {
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => const HomeScreen()),
//     );
//   }
//
//   void _goToProfileSetup() {
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => const ProfileSetup1Screen()),
//     );
//   }
//
//   void _goToLogin() {
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => const LoginScreen()),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return const Scaffold(
//       body: Center(
//         child: CircularProgressIndicator(color: Color(0xFF2DC5A2)),
//       ),
//     );
//   }
// }