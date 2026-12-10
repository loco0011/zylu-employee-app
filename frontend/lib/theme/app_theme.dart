import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens (SPEC 6.3): warm coral → lavender glass look.
class AppColors {
  static const coral = Color(0xFFFF9A8B);
  static const peach = Color(0xFFFFC3A0);
  static const lavender = Color(0xFFC9B8F5);
  static const lilac = Color(0xFFE7DDFE);

  static const ink = Color(0xFF121515);
  static const inkSoft = Color(0xFF4A4650);
  static const muted = Color(0xFF7D7885);

  static const indigo = Color(0xFF3730A3);
  static const green = Color(0xFF18A743);
  static const greenDeep = Color(0xFF0E7A30);
  static const yellow = Color(0xFFFFE300);
  static const red = Color(0xFFE5484D);

  static const glassFill = Color(0x8CFFFFFF); // white 55%
  static const glassBorder = Color(0xB3FFFFFF); // white 70%

  /// The requirement's "highlighted in green".
  // Mint at 85% (not translucent green, which turns olive over the coral).
  static const highlightFill = Color(0xD9DDF6E4);
  static const highlightBorder = green;
}

class AppRadii {
  static const pill = 999.0;
  static const card = 26.0;
  static const panel = 32.0;
}

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.indigo,
        primary: AppColors.indigo,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: AppColors.lilac,
    );

    final body = GoogleFonts.interTextTheme(
      base.textTheme,
    ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);
    TextStyle? q(TextStyle? s, FontWeight w) =>
        GoogleFonts.quicksand(textStyle: s, fontWeight: w);

    return base.copyWith(
      textTheme: body.copyWith(
        headlineMedium: q(body.headlineMedium, FontWeight.w700),
        headlineSmall: q(body.headlineSmall, FontWeight.w700),
        titleLarge: q(body.titleLarge, FontWeight.w700),
        titleMedium: q(body.titleMedium, FontWeight.w700),
        titleSmall: q(body.titleSmall, FontWeight.w700),
        labelLarge: q(body.labelLarge, FontWeight.w700),
      ),
      tooltipTheme: const TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
      ),
    );
  }
}
