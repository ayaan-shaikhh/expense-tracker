// lib/theme/app_theme.dart
//
// MONTH 1 CONCEPT: ThemeData, colorScheme, textTheme, Dark mode
// We define ONE ThemeData for light and ONE for dark.
// The rest of the app never hard-codes colors — it reads from Theme.of(context).

import 'package:flutter/material.dart';

/// Status colors that ColorScheme has no slot for.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color success;
  final Color warning;

  const AppColors({required this.success, required this.warning});

  static const light = AppColors(success: Color(0xFF1B7F4B), warning: Color(0xFFA85B00));
  static const dark = AppColors(success: Color(0xFF5FD399), warning: Color(0xFFFFB454));

  @override
  AppColors copyWith({Color? success, Color? warning}) =>
      AppColors(success: success ?? this.success, warning: warning ?? this.warning);

  @override
  AppColors lerp(AppColors? other, double t) => other == null
      ? this
      : AppColors(
          success: Color.lerp(success, other.success, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
        );
}

extension AppColorsContext on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}

class AppTheme {
  static const String fontFamily = 'Manrope';

  // ── Palette ──────────────────────────────────────────────────────────────
  static const Color _primaryLight = Color(0xFF6C63FF);   // indigo-violet
  static const Color _secondaryLight = Color(0xFF03DAC6); // teal accent
  static const Color _errorLight = Color(0xFFE53935);
  static const Color _surfaceLight = Color(0xFFF6F7FB);
  static const Color _bgLight = Color(0xFFFFFFFF);

  static const Color _primaryDark = Color(0xFF9D97FF);
  static const Color _secondaryDark = Color(0xFF03DAC6);
  static const Color _errorDark = Color(0xFFCF6679);
  static const Color _surfaceDark = Color(0xFF1E1E2E);
  static const Color _bgDark = Color(0xFF141420);

  // ── Light Theme ──────────────────────────────────────────────────────────
  static ThemeData get light {
    final colorScheme = ColorScheme.light(
      primary: _primaryLight,
      secondary: _secondaryLight,
      error: _errorLight,
      surface: _surfaceLight,
      onPrimary: Colors.white,
      onSecondary: Colors.black,
      onSurface: const Color(0xFF1C1B1F),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      extensions: const [AppColors.light],
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _bgLight,

      // textTheme — always use Theme.of(context).textTheme in widgets
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1),
        displayMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.5),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: _bgLight,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily, fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1C1B1F),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF1C1B1F)),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        color: _surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primaryLight, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  // ── Dark Theme ───────────────────────────────────────────────────────────
  static ThemeData get dark {
    final colorScheme = ColorScheme.dark(
      primary: _primaryDark,
      secondary: _secondaryDark,
      error: _errorDark,
      surface: _surfaceDark,
      onPrimary: Colors.black,
      onSecondary: Colors.black,
      onSurface: const Color(0xFFE6E1E5),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      extensions: const [AppColors.dark],
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _bgDark,

      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1, color: Color(0xFFE6E1E5)),
        displayMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Color(0xFFE6E1E5)),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFFE6E1E5)),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFFE6E1E5)),
        bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Color(0xFFCAC4D0)),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFFCAC4D0)),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.5, color: Color(0xFF938F99)),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: _bgDark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily, fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFFE6E1E5),
        ),
        iconTheme: const IconThemeData(color: Color(0xFFE6E1E5)),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        color: _surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _surfaceDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primaryDark, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}