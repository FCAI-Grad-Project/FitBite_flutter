import 'package:flutter/material.dart';

class AppColors {
  // Brand — green range matching the CustomGradientButton (B8F568 → 72AA12)
  static const primary = Color(0xFF72AA12);      // darker green from the gradient
  static const primaryLight = Color(0xFFEFF7DC); // pale tint of the light green
  static const accent = Color(0xFF9CCC3D);        // mid green between the two

  // Backgrounds
  static const background = Color(0xFFF5F5F5);
  static const cardBg = Colors.white;
  static const surface = Color(0xFFFAFAFA);

  // Text
  static const textPrimary = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF6B7280);
  static const textLight = Color(0xFFB0B7C3);

  // Misc
  static const divider = Color(0xFFEEEEEE);
  static const star = Color(0xFFFFC107);
}

class AppTextStyles {
  static const h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
  );

  static const h2 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static const h3 = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const body = TextStyle(
    fontSize: 13,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static const caption = TextStyle(
    fontSize: 11,
    color: AppColors.textSecondary,
  );

  static const chip = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );
}

class AppTheme {
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    colorSchemeSeed: AppColors.primary,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'SF Pro Display', // fallback to system sans-serif
  );
}
