import 'package:flutter/material.dart';

import 'onbording2.dart';
import '../widgets/indector.dart';
import '../widgets/onbording_widgets.dart';
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _controller.forward();

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const OnboardingScreen1(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'lib/assets/Splash Logo.png',
                width: 300,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class OnboardingScreen1 extends StatelessWidget {
  const OnboardingScreen1({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const SizedBox(height: 120),

              Image.asset(
                'lib/assets/FitBite Logo.png',
                height: 140,
              ),

              const SizedBox(height: 28),

              RichText(
                textAlign: TextAlign.center,
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                  children: [
                    TextSpan(text: 'Welcome to '),
                    TextSpan(
                      text: 'FitBite',
                      style: TextStyle(color: Color(0xFF426900)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Your AI-powered nutrition assistant\ndesigned for your lifestyle',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF888888),
                  height: 1.6,
                ),
              ),

              const SizedBox(height: 80),

              CustomGradientButton(
                text: 'Get Started  →',
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (_, __, ___) => const OnboardingScreen2(),
                      transitionsBuilder: (_, animation, __, child) {
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(1, 0),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeInOut,
                          )),
                          child: child,
                        );
                      },
                      transitionDuration: const Duration(milliseconds: 350),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),



              const SizedBox(height: 20),
              const DotsIndicator(currentIndex: 0, count: 3),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
// Row(
// mainAxisAlignment: MainAxisAlignment.center,
// children: [
// const Text(
// 'Already have an account? ',
// style: TextStyle(fontSize: 13, color: Color(0xFF888888)),
// ),
// GestureDetector(
// onTap: () {
// Navigator.pushReplacementNamed(context, '/login');
// },
// child: const Text(
// 'Log In',
// style: TextStyle(
// fontSize: 13,
// fontWeight: FontWeight.bold,
// color: Color(0xFF426900),
// ),
// ),
// ),
// ],
// ),