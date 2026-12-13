import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF1A365D);
  static const ink = Color(0xFF0F172A);
  static const text = Color(0xFF1E293B);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);
  static const bg = Color(0xFFF8FAFC);
  static const white = Color(0xFFFFFFFF);

  static const green = Color(0xFF059669);
  static const greenBg = Color(0xFFD1FAE5);
  static const red = Color(0xFFDC2626);
  static const redBg = Color(0xFFFEE2E2);
  static const amber = Color(0xFFB45309);
  static const amberBg = Color(0xFFFEF3C7);
  static const blue = Color(0xFF1D4ED8);
  static const blueBg = Color(0xFFDBEAFE);
  static const greyBg = Color(0xFFF1F5F9);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.navy,
    primary: AppColors.navy,
    surface: AppColors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.navy,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
  );
}
