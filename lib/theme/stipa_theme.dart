import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Design tokens copied 1:1 from the Figma file (collection "Stipa Tokens",
/// modes Dark and Light, and "Stipa Dimensions").
@immutable
class StipaColors extends ThemeExtension<StipaColors> {
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color line;
  final Color text;
  final Color text2;
  final Color accent;
  final Color onAccent;
  final Color accentText;
  final Color secondary;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  final Color catGroceries;
  final Color catFood;
  final Color catCafe;
  final Color catTransport;
  final Color catFun;
  final Color catOther;

  const StipaColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.text,
    required this.text2,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.secondary,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.catGroceries,
    required this.catFood,
    required this.catCafe,
    required this.catTransport,
    required this.catFun,
    required this.catOther,
  });

  /// Figma mode "Dark".
  static const dark = StipaColors(
    bg: Color(0xFF0E0F11),
    surface: Color(0xFF1A1C1F),
    surface2: Color(0xFF24272B),
    line: Color(0xFF2E3236),
    text: Color(0xFFF5F5F5),
    text2: Color(0xFF9BA0A6),
    accent: Color(0xFFC6F432),
    onAccent: Color(0xFF0E0F11),
    accentText: Color(0xFFC6F432),
    secondary: Color(0xFF8B7CFF),
    success: Color(0xFF3DDC97),
    warning: Color(0xFFFF6B4A),
    error: Color(0xFFFF4D5E),
    info: Color(0xFF4FC3F7),
    catGroceries: Color(0xFF3DDC97),
    catFood: Color(0xFF8B7CFF),
    catCafe: Color(0xFFFFB547),
    catTransport: Color(0xFF4FC3F7),
    catFun: Color(0xFFFF7AB6),
    catOther: Color(0xFF7C838B),
  );

  /// Figma mode "Light".
  static const light = StipaColors(
    bg: Color(0xFFF4F5F1),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFECEEE8),
    line: Color(0xFFDADDD5),
    text: Color(0xFF0E0F11),
    text2: Color(0xFF5E646B),
    accent: Color(0xFFC6F432),
    onAccent: Color(0xFF0E0F11),
    accentText: Color(0xFF4F6600),
    secondary: Color(0xFF6A5AE0),
    success: Color(0xFF1E9E68),
    warning: Color(0xFFE5532F),
    error: Color(0xFFD92D3F),
    info: Color(0xFF1B8BC2),
    catGroceries: Color(0xFF1E9E68),
    catFood: Color(0xFF6A5AE0),
    catCafe: Color(0xFFD98A12),
    catTransport: Color(0xFF1B8BC2),
    catFun: Color(0xFFD9488C),
    catOther: Color(0xFF6B7178),
  );

  @override
  StipaColors copyWith() => this;

  @override
  StipaColors lerp(StipaColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return StipaColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surface2: l(surface2, other.surface2),
      line: l(line, other.line),
      text: l(text, other.text),
      text2: l(text2, other.text2),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentText: l(accentText, other.accentText),
      secondary: l(secondary, other.secondary),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      error: l(error, other.error),
      info: l(info, other.info),
      catGroceries: l(catGroceries, other.catGroceries),
      catFood: l(catFood, other.catFood),
      catCafe: l(catCafe, other.catCafe),
      catTransport: l(catTransport, other.catTransport),
      catFun: l(catFun, other.catFun),
      catOther: l(catOther, other.catOther),
    );
  }
}

/// "Stipa Dimensions": spacing (4/8 pt grid) and radius.
class Sp {
  static const double s4 = 4, s8 = 8, s12 = 12, s16 = 16, s20 = 20;
  static const double s24 = 24, s32 = 32, s40 = 40, s48 = 48;
}

class Rd {
  static const double xs = 8, sm = 12, md = 16, lg = 20, xl = 28, full = 999;
}

/// Text styles from Figma ("Stipa/…"), Manrope variable font.
class St {
  static TextStyle _t(double size, FontWeight w, double lineHeight) =>
      TextStyle(
        fontFamily: 'Manrope',
        // Manrope has no ₸ glyph: phones fall back to the system font;
        // the screenshot test loads DejaVu Sans under this name.
        fontFamilyFallback: const ['TengeFallback'],
        fontSize: size,
        fontWeight: w,
        height: lineHeight / size,
        fontVariations: [ui.FontVariation('wght', w.value.toDouble())],
      );

  static final display = _t(64, FontWeight.w700, 72);
  static final title = _t(28, FontWeight.w700, 36);
  static final key = _t(28, FontWeight.w500, 36);
  static final heading = _t(20, FontWeight.w600, 28);
  static final body = _t(16, FontWeight.w500, 24);
  static final bodyStrong = _t(16, FontWeight.w600, 24);
  static final caption = _t(13, FontWeight.w500, 18);
  static final label = _t(13, FontWeight.w600, 18);
}

extension StipaContext on BuildContext {
  StipaColors get c => Theme.of(this).extension<StipaColors>()!;
}

ThemeData buildStipaTheme(StipaColors p, Brightness b) {
  final scheme =
      (b == Brightness.dark
              ? const ColorScheme.dark()
              : const ColorScheme.light())
          .copyWith(
            primary: p.accent,
            onPrimary: p.onAccent,
            secondary: p.secondary,
            surface: p.bg,
            onSurface: p.text,
            error: p.error,
          );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    fontFamily: 'Manrope',
    splashFactory: InkRipple.splashFactory,
    extensions: [p],
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.accentText),
  );
}
