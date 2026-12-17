import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

class AppTheme {
  static const _greenDark = Color(0xFF22C55E);
  static const _greenLight = Color(0xFF16A34A);

  static TextTheme _buildTextTheme(TextTheme base, Color textColor) {
    final body = GoogleFonts.geologicaTextTheme(base)
        .apply(bodyColor: textColor, displayColor: textColor);

    TextStyle? heading(TextStyle? style) => GoogleFonts.unbounded(
      textStyle: style,
      color: textColor,
      fontWeight: FontWeight.w800,
    );

    return body.copyWith(
      displayLarge: heading(body.displayLarge),
      displayMedium: heading(body.displayMedium),
      headlineLarge: heading(body.headlineLarge),
      headlineMedium: heading(body.headlineMedium),
      headlineSmall: heading(body.headlineSmall),
      titleLarge: heading(body.titleLarge),
      titleMedium: heading(body.titleMedium),
    );
  }

  static ThemeData dark() {
    const bg = Color(0xFF0A0D0B);
    const surface = Color(0xFF131815);
    const surfaceHigh = Color(0xFF1B231E);
    const border = Color(0xFF26322B);

    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: _greenDark,
        onPrimary: Color(0xFF041A0B),
        surface: surface,
        onSurface: Color(0xFFF2F5F3),
        surfaceContainerLow: surface,
        surfaceContainerHigh: surfaceHigh,
        outlineVariant: border,
        error: Color(0xFFFF5A5F),
        errorContainer: Color(0xFF331416),
        onErrorContainer: Color(0xFFFFB4B7),
      ),
      textTheme: _buildTextTheme(base.textTheme, const Color(0xFFF2F5F3)),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }

  static ThemeData light() {
    const bg = Color(0xFFF4F7F5);
    const surface = Color(0xFFFFFFFF);
    const surfaceHigh = Color(0xFFE9EFEA);
    const border = Color(0xFFD5E0D8);

    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.light(
        primary: _greenLight,
        onPrimary: Colors.white,
        surface: surface,
        onSurface: Color(0xFF0E1410),
        surfaceContainerLow: surface,
        surfaceContainerHigh: surfaceHigh,
        outlineVariant: border,
        error: Color(0xFFDC2626),
        errorContainer: Color(0xFFFEE2E2),
        onErrorContainer: Color(0xFF7F1D1D),
      ),
      textTheme: _buildTextTheme(base.textTheme, const Color(0xFF0E1410)),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
