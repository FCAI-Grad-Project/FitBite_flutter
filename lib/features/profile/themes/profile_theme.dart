import 'package:flutter/material.dart';

class ProfileColors {
  final Color bg, bgCard, bgSurface, bgTinted;
  final Color textPrimary, textSecondary, textHint;
  final Color border, border2, borderFocus;
  final Color inputBg;
  final Color greenBg, greenText, greenBorder;
  final Color redBg, redText, redBorder;
  final Color amberBg, amberText;
  final Color blueBg, blueText;
  final Color purpleBg, purpleText;
  final Color accent;

  const ProfileColors({
    required this.bg,
    required this.bgCard,
    required this.bgSurface,
    required this.bgTinted,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.border,
    required this.border2,
    required this.borderFocus,
    required this.inputBg,
    required this.greenBg,
    required this.greenText,
    required this.greenBorder,
    required this.redBg,
    required this.redText,
    required this.redBorder,
    required this.amberBg,
    required this.amberText,
    required this.blueBg,
    required this.blueText,
    required this.purpleBg,
    required this.purpleText,
    required this.accent,
  });

  static const light = ProfileColors(
    bg: Color(0xFFF0EFE9),
    bgCard: Color(0xFFFFFFFF),
    bgSurface: Color(0xFFF5F4F0),
    bgTinted: Color(0xFFE8E7E1),
    textPrimary: Color(0xFF141412),
    textSecondary: Color(0xFF6B6A65),
    textHint: Color(0xFFB2B0A8),
    border: Color(0x17000000),
    border2: Color(0x29000000),
    borderFocus: Color(0xFF8BC53F),
    inputBg: Color(0xFFF8F7F3),
    greenBg: Color(0xFFF3FFE4),
    greenText: Color(0xFF5A8A1A),
    greenBorder: Color(0xFF8BC53F),
    redBg: Color(0xFFFDECEA),
    redText: Color(0xFF8F2020),
    redBorder: Color(0xFFE57373),
    amberBg: Color(0xFFFDF3E3),
    amberText: Color(0xFF7A4200),
    blueBg: Color(0xFFE8F1FD),
    blueText: Color(0xFF14508A),
    purpleBg: Color(0xFFF0EEFE),
    purpleText: Color(0xFF42389E),
    accent: Color(0xFF8BC53F),
  );

  static const dark = ProfileColors(
    bg: Color(0xFF0F0F0E),
    bgCard: Color(0xFF161614),
    bgSurface: Color(0xFF1E1E1B),
    bgTinted: Color(0xFF272724),
    textPrimary: Color(0xFFE8E6DE),
    textSecondary: Color(0xFF8A8880),
    textHint: Color(0xFF4A4945),
    border: Color(0x12FFFFFF),
    border2: Color(0x21FFFFFF),
    borderFocus: Color(0xFF8BC53F),
    inputBg: Color(0xFF1A1A17),
    greenBg: Color(0xFF0D2B1F),
    greenText: Color(0xFF5ECFA0),
    greenBorder: Color(0xFF1D7A58),
    redBg: Color(0xFF251212),
    redText: Color(0xFFF08585),
    redBorder: Color(0xFF7A2828),
    amberBg: Color(0xFF241A08),
    amberText: Color(0xFFE8A850),
    blueBg: Color(0xFF0D1E36),
    blueText: Color(0xFF7AB8F0),
    purpleBg: Color(0xFF18143A),
    purpleText: Color(0xFF9A90E0),
    accent: Color(0xFF8BC53F),
  );
}
