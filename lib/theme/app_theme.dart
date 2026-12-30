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
  static const Color accent = Color(0xFF7CFF8E);
  static const Color ink = Color(0xFF06140A);

  static ThemeData get light => _build(
        brightness: Brightness.light,
        background: const Color(0xFFF3FAF4),
        glow: const Color(0xFFC6F4D0),
        card: const Color(0xFFFFFFFF),
        text: ink,
        secondaryText: const Color(0xFF55665A),
        link: const Color(0xFF17713A), // bright mint is unreadable on white
        outline: const Color(0xFFD3E6D7),
        error: const Color(0xFFC62828),
        status: AppColors.light,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        background: const Color(0xFF07100B),
        glow: const Color(0xFF1F5434),
        card: const Color(0xFF122018),
        text: const Color(0xFFF1F7F2),
        secondaryText: const Color(0xFF9DB0A2),
        link: accent,
        outline: const Color(0xFF284032),
        error: const Color(0xFFFF6B6B),
        status: AppColors.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color glow,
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
      onPrimary: isDark ? ink : Colors.white,
      primaryContainer: accent,
      onPrimaryContainer: ink,
      secondary: link,
      onSecondary: isDark ? ink : Colors.white,
      secondaryContainer: accent,
      onSecondaryContainer: ink,
      error: error,
      onError: isDark ? ink : Colors.white,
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
      // Scaffolds are see-through; every page paints the gradient behind them.
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: background,
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        for (final platform in TargetPlatform.values) platform: _GradientTransitions(background, glow),
      }),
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
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: style(20, FontWeight.w700, text).copyWith(fontFamily: fontFamily),
        iconTheme: IconThemeData(color: text),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: outline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: ink),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: ink,
      ),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: card, indicatorColor: accent),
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

/// Paints a soft glow from the top corner behind each page.
class _GradientTransitions extends PageTransitionsBuilder {
  final Color background;
  final Color glow;
  const _GradientTransitions(this.background, this.glow);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return const ZoomPageTransitionsBuilder().buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          gradient: RadialGradient(
            center: Alignment.topRight,
            radius: 1.2,
            colors: [glow, background],
          ),
        ),
        child: child,
      ),
    );
  }
}
