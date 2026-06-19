import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF1D9E75);
  static const primaryLight = Color(0xFF5DCAA5);
  static const primaryBg = Color(0xFFE1F5EE);
  static const primaryDark = Color(0xFF085041);

  static const warnBg = Color(0xFFFAEEDA);
  static const warnBorder = Color(0xFFFAC775);
  static const warnText = Color(0xFF633806);

  static const bgPrimary = Color(0xFFFFFFFF);
  static const bgSecondary = Color(0xFFF5F5F7);
  static const textPrimary = Color(0xFF1C1C1E);
  static const textSecondary = Color(0xFF6C6C70);
  static const borderPrimary = Color(0xFFD1D1D6);
  static const borderSecondary = Color(0xFFE5E5EA);
  static const borderTertiary = Color(0xFFF0F0F5);

  static const bgPrimaryDark = Color(0xFF1C1C1E);
  static const bgSecondaryDark = Color(0xFF2C2C2E);
  static const textPrimaryDark = Color(0xFFFFFFFF);
  static const textSecondaryDark = Color(0xFF8E8E93);
  static const borderPrimaryDark = Color(0xFF3A3A3C);
  static const borderSecondaryDark = Color(0xFF2C2C2E);
  static const borderTertiaryDark = Color(0xFF242426);
}

class AppTextStyles {
  static TextStyle badge(BuildContext context) => const TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: AppColors.primaryDark,
        letterSpacing: 0.04,
      );

  static TextStyle screenTitle(BuildContext context) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurface,
        height: 1.3,
      );

  static TextStyle screenSubtitle(BuildContext context) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        height: 1.5,
      );

  static TextStyle questionBold(BuildContext context) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurface,
        height: 1.4,
      );

  static TextStyle optionLabel(BuildContext context) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurface,
        height: 1.2,
      );

  static TextStyle optionSubtitle(BuildContext context) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 11,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        height: 1.3,
      );

  static TextStyle fieldLabel(BuildContext context) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        letterSpacing: 0.06,
      );

  static TextStyle tagText(BuildContext context, bool selected) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 12,
        fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
        color: selected
            ? AppColors.primaryDark
            : Theme.of(context).colorScheme.onSurfaceVariant,
      );

  static TextStyle navButton(BuildContext context) => const TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 14,
        fontWeight: FontWeight.w500,
      );

  static TextStyle doneTitle(BuildContext context) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurface,
      );

  static TextStyle doneSubtitle(BuildContext context) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        height: 1.6,
      );
}

ThemeData buildLightTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        surface: AppColors.bgPrimary,
        onSurface: AppColors.textPrimary,
        onSurfaceVariant: AppColors.textSecondary,
        outline: AppColors.borderSecondary,
        surfaceContainerHighest: AppColors.bgSecondary,
      ),
      scaffoldBackgroundColor: AppColors.bgSecondary,
    );

ThemeData buildDarkTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        surface: AppColors.bgPrimaryDark,
        onSurface: AppColors.textPrimaryDark,
        onSurfaceVariant: AppColors.textSecondaryDark,
        outline: AppColors.borderSecondaryDark,
        surfaceContainerHighest: AppColors.bgSecondaryDark,
      ),
      scaffoldBackgroundColor: AppColors.bgSecondaryDark,
    );
