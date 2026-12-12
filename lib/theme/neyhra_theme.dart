import 'package:flutter/material.dart';

/// Exact 1:1 color & motion tokens ported from neyhra-chat-vercel:
/// index.html (:root), home.css (#app #menu), cdetail.css (--ac:#7c6cf5), chatui.css.
class NeyhraColors {
  final Color bg;
  final Color surface;
  final Color soft;
  final Color ink;
  final Color mut;
  final Color line;
  final Color ring;
  final Color ring2;
  final Color me;
  final Color meInk;
  final Color accent; // #7c6cf5 (cdetail CTA & section bar)
  final Color rec;    // #e5484d
  final Color ok;     // #30a46c
  final bool isDark;

  const NeyhraColors({
    required this.bg,
    required this.surface,
    required this.soft,
    required this.ink,
    required this.mut,
    required this.line,
    required this.ring,
    required this.ring2,
    required this.me,
    required this.meInk,
    required this.accent,
    required this.rec,
    required this.ok,
    required this.isDark,
  });

  static const light = NeyhraColors(
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFF3F3F4),
    soft: Color(0xFFF3F3F3),
    ink: Color(0xFF111111),
    mut: Color(0xFF73737E),
    line: Color(0xFFE8E8EA),
    ring: Color(0x17111111),  // ~9% ink
    ring2: Color(0x38111111), // ~22% ink
    me: Color(0xFF111111),
    meInk: Color(0xFFFFFFFF),
    accent: Color(0xFF7C6CF5),
    rec: Color(0xFFE5484D),
    ok: Color(0xFF30A46C),
    isDark: false,
  );

  static const dark = NeyhraColors(
    bg: Color(0xFF0B0B0C),
    surface: Color(0xFF1A1A1C),
    soft: Color(0xFF161618),
    ink: Color(0xFFF2F2F3),
    mut: Color(0xFF73737E),
    line: Color(0xFF26262A),
    ring: Color(0x17F2F2F3),  // ~9% ink
    ring2: Color(0x38F2F2F3), // ~22% ink
    me: Color(0xFFF2F2F3),
    meInk: Color(0xFF0B0B0C),
    accent: Color(0xFF7C6CF5),
    rec: Color(0xFFE5484D),
    ok: Color(0xFF30A46C),
    isDark: true,
  );

  static NeyhraColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class NeyhraMotion {
  /// home.css: --ease: cubic-bezier(.2, .9, .25, 1)
  static const Curve ease = Cubic(0.2, 0.9, 0.25, 1.0);

  /// navbar-liquid-glass/style.css: --spring: cubic-bezier(.3, 1.5, .5, 1)
  static const Curve spring = Cubic(0.3, 1.5, 0.5, 1.0);
}

ThemeData buildNeyhraTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? NeyhraColors.dark : NeyhraColors.light;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.ink,
      onPrimary: c.bg,
      secondary: c.accent,
      onSecondary: Colors.white,
      error: c.rec,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.ink,
    ),
    dividerColor: c.line,
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    splashFactory: InkRipple.splashFactory,
  );
}
