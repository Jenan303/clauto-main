import 'package:flutter/material.dart';

class AppTheme {
  // Colors
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFFEFF6FF);
  static const Color background = Color(0xFFF1F5F9);
  static const Color bg = Color(0xFFF1F5F9);
  static const Color white = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMedium = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2E8F0);
  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color error = Color(0xFFDC2626);
  static const Color danger = Color(0xFFDC2626);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFF59E0B);
  static const Color inputFill = Color(0xFFF1F5F9);
  static const surface = Color(0xFF161B25);
  static const surfaceAlt = Color(0xFF1C2333);
  static const textPrimary = Color(0xFFEAECF4);
  static const textSecondary = Color(0xFF8892AA);
  static const textMuted = Color(0xFF4E5A72);
  static const roleStudent = Color(0xFF3B82F6);
  static const roleInstructor = Color(0xFF8B5CF6);
  static const roleAdmin = Color(0xFFEC4899);
  static const dangerLight = Color(0xFFFFC7C7);

  static ThemeData get theme => ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: primary),
        useMaterial3: true,
        fontFamily: 'SF Pro Display', // falls back to system font
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarTheme(
          backgroundColor: white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            color: textDark,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          iconTheme: IconThemeData(color: textDark),
        ),
      );
}
