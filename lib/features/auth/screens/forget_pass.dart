import 'dart:async';
import 'package:flutter/material.dart';
import '../validator/auth.dart';
import '../services/auth.dart';
import 'reset_password.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  bool _isLoading = false;
  bool _emailSent = false;

  bool _canResend = false;
  int _secondsRemaining = 45;
  Timer? _timer;

  final AuthService _authService = AuthService();

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  // ── Send Forgot Password Request ──────────────────────────────
  void _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Same case-sensitive, no-normalization lookup as login/signup — a
      // mismatched case here would silently fail to find the account
      // while still showing the generic "if that email exists, sent"
      // success message, since that response is deliberately non-committal.
      await _authService.forgotPassword(_emailController.text.trim().toLowerCase());

      if (!mounted) return;

      setState(() => _emailSent = true);
      _startTimer();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = 45;
      _canResend = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining == 0) {
        timer.cancel();
        setState(() => _canResend = true);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  String get _timerLabel {
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _onResend() async {
    if (!_canResend) return;
    _startTimer();
    try {
      await _authService.forgotPassword(_emailController.text.trim().toLowerCase());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reset code resent!'),
          backgroundColor: Color(0xFF72AA12),
        ),
      );
    } catch (_) {}
  }

  // ── Continue to "set new password" with the entered code ───────
  void _onContinue() {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the reset code.')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResetPasswordScreen(
          email: _emailController.text.trim().toLowerCase(),
          token: code,
        ),
      ),
    );
  }

  // ── Back to Login ─────────────────────────────────────────────
  void _onBackToLogin() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 52),

              // FitBite logo — same as login screen
              Center(
                child: RichText(
                  text: const TextSpan(
                    children: [
                      TextSpan(
                        text: 'Fit',
                        style: TextStyle(
                          fontSize: 80,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A2E0A),
                          letterSpacing: -0.5,
                        ),
                      ),
                      TextSpan(
                        text: 'Bite',
                        style: TextStyle(
                          fontSize: 80,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF72AA12),
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),

              const Center(
                child: Text(
                  'TRACK SMARTER. LIVE BETTER.',
                  style: TextStyle(
                    fontSize: 14,
                    letterSpacing: 1.2,
                    color: Colors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Title
              const Center(
                child: Text(
                  'Forgot Password',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A2E0A),
                  ),
                ),
              ),

              const SizedBox(height: 6),

              // Subtitle
              Center(
                child: Text(
                  _emailSent
                      ? 'Enter the reset code we sent to your email.'
                      : 'Enter your email and we\'ll send you a reset code.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF78A686),
                  ),
                ),
              ),

              const SizedBox(height: 36),

              // ── Code Entry State ─────────────────────────────────
              if (_emailSent) ...[
                _ResetCodeSection(
                  email: _emailController.text.trim(),
                  codeController: _codeController,
                  canResend: _canResend,
                  timerLabel: _timerLabel,
                  onContinue: _onContinue,
                  onResend: _onResend,
                ),
                const SizedBox(height: 24),
              ],

              // ── Form State ───────────────────────────────────────
              if (!_emailSent) ...[
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Email',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),

                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        validator: AuthValidators.validateEmail,
                        onFieldSubmitted: (_) => _onSubmit(),
                        decoration: _inputDecoration(hint: 'you@example.com'),
                      ),

                      const SizedBox(height: 28),

                      // Submit Button
                      Container(
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF72AA12).withAlpha(102),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(30),
                            onTap: _isLoading ? null : _onSubmit,
                            child: Center(
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : const Text(
                                      'Send Reset Code',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Back to Login
              Center(
                child: GestureDetector(
                  onTap: _onBackToLogin,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.arrow_back_ios,
                        size: 14,
                        color: Color(0xFF426900),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Back to Sign In',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF426900),
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: Color(0xFF426900),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({required String hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF72AA12), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }
}

// ── Reset Code Section — same envelope/checkmark + code-field layout
// as the email-verification screen, so the two flows feel like one system.
class _ResetCodeSection extends StatelessWidget {
  final String email;
  final TextEditingController codeController;
  final bool canResend;
  final String timerLabel;
  final VoidCallback onContinue;
  final VoidCallback onResend;

  const _ResetCodeSection({
    required this.email,
    required this.codeController,
    required this.canResend,
    required this.timerLabel,
    required this.onContinue,
    required this.onResend,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Envelope + checkmark icon
        Center(
          child: SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: const Color(0xFF72AA12).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.mail_outline_rounded,
                    size: 68,
                    color: Color(0xFF72AA12),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFF426900),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        Center(
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: const TextStyle(
                  fontSize: 14, color: Colors.black54, height: 1.5),
              children: [
                const TextSpan(text: "We've sent a reset code to\n"),
                TextSpan(
                  text: email,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF426900),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),

        // Code input
        TextField(
          controller: codeController,
          keyboardType: TextInputType.text,
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            hintText: 'Enter Reset Code',
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF72AA12)),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Continue button
        Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF72AA12).withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: onContinue,
              child: const Center(
                child: Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Resend countdown
        Center(
          child: GestureDetector(
            onTap: canResend ? onResend : null,
            child: Text(
              canResend ? 'Resend Code' : 'Resend Code ($timerLabel)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: canResend
                    ? const Color(0xFF426900)
                    : const Color(0xFF426900).withValues(alpha: 0.45),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
