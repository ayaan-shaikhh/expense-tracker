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

  static const light = AppColors(success: Color(0xFF1B7F4B), warning: Color(0xFF7A5F00));
  static const dark = AppColors(success: Color(0xFF5DF288), warning: Color(0xFFF2D04B));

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
  // Orange is reserved for things that can be tapped.
  static const Color _orange = Color(0xFFF28C28);
  static const Color _charcoal = Color(0xFF242424);

  static ThemeData get light => _build(
        brightness: Brightness.light,
        background: const Color(0xFFF7F5F0),
        card: const Color(0xFFFFFFFF),
        text: _charcoal,
        secondaryText: const Color(0xFF636363),
        // Darker orange: #F28C28 is too faint for text on a light background.
        link: const Color(0xFFA65300),
        outline: const Color(0xFFDDD9D1),
        error: const Color(0xFFC62828),
        status: AppColors.light,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        background: _charcoal,
        card: const Color(0xFF303030),
        text: const Color(0xFFF2F0EB),
        secondaryText: const Color(0xFFA6A6A6),
        link: _orange,
        outline: const Color(0xFF454545),
        error: const Color(0xFFFF6B6B),
        status: AppColors.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color card,
    required Color text,
    required Color secondaryText,
    required Color link,
    required Color outline,
    required Color error,
    required AppColors status,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = (isDark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: link,
      onPrimary: isDark ? _charcoal : Colors.white,
      primaryContainer: _orange,
      onPrimaryContainer: _charcoal,
      secondary: link,
      onSecondary: isDark ? _charcoal : Colors.white,
      secondaryContainer: _orange,
      onSecondaryContainer: _charcoal,
      error: error,
      onError: isDark ? _charcoal : Colors.white,
      surface: card,
      onSurface: text,
      onSurfaceVariant: secondaryText,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHigh: card,
      surfaceContainerHighest: card,
      surfaceTint: Colors.transparent,
      outline: outline,
      outlineVariant: outline,
    );

    TextStyle style(double size, FontWeight weight, Color color, [double spacing = 0]) =>
        TextStyle(fontSize: size, fontWeight: weight, color: color, letterSpacing: spacing);

    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      extensions: [status],
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: TextTheme(
        displayLarge: style(32, FontWeight.w800, text, -1),
        displayMedium: style(24, FontWeight.w700, text),
        titleLarge: style(20, FontWeight.w600, text),
        titleMedium: style(16, FontWeight.w600, text),
        bodyLarge: style(16, FontWeight.w400, text),
        bodyMedium: style(14, FontWeight.w400, secondaryText),
        labelSmall: style(11, FontWeight.w500, secondaryText, 0.5),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: style(20, FontWeight.w700, text).copyWith(fontFamily: fontFamily),
        iconTheme: IconThemeData(color: text),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(backgroundColor: _orange, foregroundColor: _charcoal),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: _orange,
        foregroundColor: _charcoal,
      ),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: card, indicatorColor: _orange),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: border(Colors.transparent),
        enabledBorder: border(outline),
        focusedBorder: border(link, 2),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
