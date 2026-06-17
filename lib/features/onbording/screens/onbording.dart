// import 'package:flutter/material.dart';
// import'../widgets/onbording_widgets.dart';
// import '../widgets/indector.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import'package:project2_level/features/auth/screens/login.dart';
//
//
// class SplashScreen extends StatefulWidget {
//   const SplashScreen({super.key});
//
//   @override
//   State<SplashScreen> createState() => _SplashScreenState();
// }
//
// class _SplashScreenState extends State<SplashScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _fadeAnimation;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 800),
//     );
//
//     _fadeAnimation = CurvedAnimation(
//       parent: _controller,
//       curve: Curves.easeIn,
//     );
//
//     _controller.forward();
//
//     Future.delayed(const Duration(seconds: 5), () {
//       if (!mounted) return;
//       Navigator.pushReplacement(
//         context,
//         PageRouteBuilder(
//           pageBuilder: (_, __, ___) => const OnboardingScreen1(),
//           transitionsBuilder: (_, animation, __, child) {
//             return FadeTransition(opacity: animation, child: child);
//           },
//           transitionDuration: const Duration(milliseconds: 500),
//         ),
//       );
//     });
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }
//
//   @override
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: FadeTransition(
//         opacity: _fadeAnimation,
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.start,
//           children: [
//             SizedBox(height: 100), // غيري الرقم ده
//             Center(
//               child: Image.asset(
//                 'lib/assets/Splash Logo.png',
//                 width: 220,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
//
// class OnboardingScreen1 extends StatelessWidget {
//   const OnboardingScreen1({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: SafeArea(
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 32),
//           child: Column(
//             children: [
//               const SizedBox(height: 60),
//
//               // Logo
//               Image.asset(
//                 'lib/assets/FitBite Logo.png',
//                 height: 120,
//               ),
//
//               const SizedBox(height: 32),
//
//               // Title
//               RichText(
//                 textAlign: TextAlign.center,
//                 text: TextSpan(
//                   style: const TextStyle(
//                     fontSize: 26,
//                     fontWeight: FontWeight.bold,
//                     color: Color(0xFF1A1A1A),
//                   ),
//                   children: const [
//                     TextSpan(text: 'Welcome to '),
//                     TextSpan(
//                       text: 'FitBite',
//                       style: TextStyle(
//                         color: Color(0xFF426900),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//
//               const SizedBox(height: 12),
//
//               // Subtitle
//               const Text(
//                 'Your AI-powered nutrition assistant\ndesigned for your lifestyle',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(
//                   fontSize: 14,
//                   color: Color(0xFF888888),
//                   height: 1.6,
//                 ),
//               ),
//
//               const SizedBox(height: 40),
//
//               // Get Started Button
//               CustomGradientButton(
//                 text: 'Get Started  →',
//                 onTap: () {
//                   Navigator.pushReplacement(
//                     context,
//                     PageRouteBuilder(
//                       pageBuilder: (_, __, ___) => const OnboardingScreen2(),
//                       transitionsBuilder: (_, animation, __, child) {
//                         return SlideTransition(
//                           position: Tween<Offset>(
//                             begin: const Offset(1, 0),
//                             end: Offset.zero,
//                           ).animate(CurvedAnimation(
//                             parent: animation,
//                             curve: Curves.easeInOut,
//                           )),
//                           child: child,
//                         );
//                       },
//                       transitionDuration: const Duration(milliseconds: 350),
//                     ),
//                   );
//                 },
//               ),
//
//               const SizedBox(height: 20),
//
//               // Already have account
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   const Text(
//                     'Already have an account? ',
//                     style: TextStyle(
//                       fontSize: 13,
//                       color: Color(0xFF888888),
//                     ),
//                   ),
//                   GestureDetector(
//                     onTap: () {
//                       Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (context) => const LoginScreen(),
//                         ),
//                       );
//                     },
//                     child: const Text(
//                       'Log In',
//                       style: TextStyle(
//                         fontSize: 13,
//                         fontWeight: FontWeight.bold,
//                         color: Color(0xFF426900),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//
//               const SizedBox(height: 24),
//
//               // Dots indicator
//               const DotsIndicator(currentIndex: 0, count: 3),
//
//               const SizedBox(height: 32),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// class OnboardingScreen2 extends StatelessWidget {
//   const OnboardingScreen2({super.key});
//
//   void _goToNext(BuildContext context) {
//     Navigator.pushReplacement(
//       context,
//       PageRouteBuilder(
//         pageBuilder: (_, __, ___) => const OnboardingScreen3(),
//         transitionsBuilder: (_, animation, __, child) {
//           return SlideTransition(
//             position: Tween<Offset>(
//               begin: const Offset(1, 0),
//               end: Offset.zero,
//             ).animate(CurvedAnimation(
//               parent: animation,
//               curve: Curves.easeInOut,
//             )),
//             child: child,
//           );
//         },
//         transitionDuration: const Duration(milliseconds: 350),
//       ),
//     );
//   }
//
//   Future<void> _skipToLogin(BuildContext context) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool('onboarding_seen', true);
//     if (!context.mounted) return;
//     Navigator.pushReplacementNamed(context, '/login');
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: Stack(
//         children: [
//           // الخلفية من فيجما
//           Positioned.fill(
//             child: Image.asset(
//               'lib/assets/Vector.png',
//               fit: BoxFit.cover,
//             ),
//           ),
//           SafeArea(
//             child: Column(
//               children: [
//                 Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
//                   child: Row(
//                     children: [
//                       GestureDetector(
//                         onTap: () => _skipToLogin(context),
//                         child: const Text(
//                           'Skip',
//                           style: TextStyle(
//                             fontSize: 14,
//                             color: Color(0xFF888888),
//                           ),
//                         ),
//                       ),
//                       const Spacer(),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//                 Expanded(
//                   flex: 5,
//                   child: Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 40),
//                     child: Image.asset(
//                       'lib/assets/Koshary plate.png',
//                       fit: BoxFit.contain,
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//                 Expanded(
//                   flex: 4,
//                   child: Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 32),
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         RichText(
//                           textAlign: TextAlign.center,
//                           text: TextSpan(
//                             style: const TextStyle(
//                               fontSize: 26,
//                               fontWeight: FontWeight.bold,
//                               color: Color(0xFF1A1A1A),
//                               height: 1.3,
//                             ),
//                             children: const [
//                               TextSpan(text: 'Track Your Meals\n'),
//                               TextSpan(
//                                 text: 'Effortlessly',
//                                 style: TextStyle(
//                                   color: Color(0xFF426900),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                         const SizedBox(height: 12),
//                         const Text(
//                           'Log your meals manually or snap a\nphoto and let AI do the work',
//                           textAlign: TextAlign.center,
//                           style: TextStyle(
//                             fontSize: 14,
//                             color: Color(0xFF888888),
//                             height: 1.6,
//                           ),
//                         ),
//                         const SizedBox(height: 40),
//                         CustomGradientButton(
//                           text: 'Got It!  →',
//                           onTap: () => _goToNext(context),
//                         ),
//                         const SizedBox(height: 24),
//                         const DotsIndicator(currentIndex: 1, count: 3),
//                         const SizedBox(height: 16),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
// class OnboardingScreen3 extends StatelessWidget {
//   const OnboardingScreen3({super.key});
//
//   Future<void> _finishOnboarding(BuildContext context) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool('onboarding_seen', true);
//     if (!context.mounted) return;
//     Navigator.pushReplacementNamed(context, '/login');
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: Stack(
//         children: [
//           // الخلفية من فيجما
//           Positioned.fill(
//             child: Image.asset(
//               'lib/assets/Vector.png',
//               fit: BoxFit.cover,
//             ),
//           ),
//           SafeArea(
//             child: Column(
//               children: [
//                 Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
//                   child: Row(
//                     children: [
//                       GestureDetector(
//                         onTap: () => _finishOnboarding(context),
//                         child: const Text(
//                           'Skip',
//                           style: TextStyle(
//                             fontSize: 14,
//                             color: Color(0xFF888888),
//                           ),
//                         ),
//                       ),
//                       const Spacer(),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//                 Expanded(
//                   flex: 5,
//                   child: Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 32),
//                     child: Container(
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(16),
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.black.withOpacity(0.08),
//                             blurRadius: 20,
//                             offset: const Offset(0, 8),
//                           ),
//                         ],
//                       ),
//                       child: ClipRRect(
//                         borderRadius: BorderRadius.circular(16),
//                         child: Image.asset(
//                           'lib/assets/Recommendation Card.png',
//                           fit: BoxFit.contain,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//                 Expanded(
//                   flex: 4,
//                   child: Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 32),
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         RichText(
//                           textAlign: TextAlign.center,
//                           text: TextSpan(
//                             style: const TextStyle(
//                               fontSize: 26,
//                               fontWeight: FontWeight.bold,
//                               color: Color(0xFF1A1A1A),
//                               height: 1.3,
//                             ),
//                             children: const [
//                               TextSpan(text: 'Achieve Your Health\n'),
//                               TextSpan(
//                                 text: 'Goals',
//                                 style: TextStyle(
//                                   color: Color(0xFF426900),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                         const SizedBox(height: 12),
//                         const Text(
//                           'Get personalized meal plans and smart\nrecommendations',
//                           textAlign: TextAlign.center,
//                           style: TextStyle(
//                             fontSize: 14,
//                             color: Color(0xFF888888),
//                             height: 1.6,
//                           ),
//                         ),
//                         const SizedBox(height: 40),
//                         CustomGradientButton(
//                           text: 'Start Tracking  →',
//                           onTap: () => _finishOnboarding(context),
//                         ),
//                         const SizedBox(height: 24),
//                         const DotsIndicator(currentIndex: 2, count: 3),
//                         const SizedBox(height: 16),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import '../widgets/indector.dart';
import '../widgets/onbording_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project2_level/features/auth/screens/login.dart';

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
            mainAxisAlignment: MainAxisAlignment.start,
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

// ─────────────────────────────────────────────
// Onboarding Screen 1
// ─────────────────────────────────────────────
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

              // Logo أكبر
              Image.asset(
                'lib/assets/FitBite Logo.png',
                height: 140,
              ),

              const SizedBox(height: 28),

              // Title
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

              // Get Started Button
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

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Already have an account? ',
                    style: TextStyle(fontSize: 13, color: Color(0xFF888888)),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      'Log In',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF426900),
                      ),
                    ),
                  ),
                ],
              ),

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

// ─────────────────────────────────────────────
// Onboarding Screen 2
// ─────────────────────────────────────────────
class OnboardingScreen2 extends StatelessWidget {
  const OnboardingScreen2({super.key});

  void _goToNext(BuildContext context) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const OnboardingScreen3(),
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
  }

  Future<void> _skipToLogin(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    if (!context.mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ✅ الخلفية اتحركت لفوق ولشمال
          Positioned(
            top: size.height * 0.15,
            left: -size.width * 0.25,
            width: size.width * 1.2,
            height: size.height * 0.65,
            child: Image.asset(
              'lib/assets/Vector.png',
              fit: BoxFit.fill,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top bar - Skip بس من غير سهم ✅
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      const Spacer(),
                      GestureDetector(
                        onTap: () => _skipToLogin(context),
                        child: const Text(
                          'Skip',
                          style: TextStyle(fontSize: 14, color: Color(0xFF888888)),
                        ),
                      ),
                    ],
                  ),
                ),

                // صورة الأكل
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Image.asset(
                      'lib/assets/Koshary plate.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                // المحتوى السفلي
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 30,             // ✅ كبّر الخط
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A1A),
                              height: 1.3,
                            ),
                            children: [
                              TextSpan(text: 'Track Your Meals\n'),
                              TextSpan(
                                text: 'Effortlessly',
                                style: TextStyle(color: Color(0xFF426900)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Log your meals manually or snap a\nphoto and let AI do the work',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,              // ✅ كبّر شوية
                            color: Color(0xFF888888),
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 28),
                        CustomGradientButton(
                          text: 'Got It!  →',
                          onTap: () => _goToNext(context),
                        ),
                        const SizedBox(height: 20),
                        const DotsIndicator(currentIndex: 1, count: 3),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Onboarding Screen 3
// ─────────────────────────────────────────────
class OnboardingScreen3 extends StatelessWidget {
  const OnboardingScreen3({super.key});

  Future<void> _finishOnboarding(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    if (!context.mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ✅ نفس تعديل الخلفية
          Positioned(
            top: size.height * 0.15,
            left: -size.width * 0.25,

            width: size.width * 1.2,
            height: size.height * 0.65,
            child: Image.asset(
              'lib/assets/Vector.png',
              fit: BoxFit.fill,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top bar - Skip بس من غير سهم ✅
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      const Spacer(),
                      GestureDetector(
                        onTap: () => _finishOnboarding(context),
                        child: const Text(
                          'Skip',
                          style: TextStyle(fontSize: 14, color: Color(0xFF888888)),
                        ),
                      ),
                    ],
                  ),
                ),

                // Recommendation Card
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'lib/assets/Recommendation Card.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),

                // المحتوى السفلي
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 30,             // ✅ كبّر الخط
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A1A),
                              height: 1.3,
                            ),
                            children: [
                              TextSpan(text: 'Achieve Your Health\n'),
                              TextSpan(
                                text: 'Goals',
                                style: TextStyle(color: Color(0xFF426900)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Get personalized meal plans and smart\nrecommendations',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,              // ✅ كبّر شوية
                            color: Color(0xFF888888),
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 28),
                        CustomGradientButton(
                          text: 'Start Tracking  →',
                          onTap: () => _finishOnboarding(context),
                        ),
                        const SizedBox(height: 20),
                        const DotsIndicator(currentIndex: 2, count: 3),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


// ─────────────────────────────────────────────
// Custom Gradient Button
// ─────────────────────────────────────────────
class CustomGradientButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const CustomGradientButton({
    super.key,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF72AA12).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
