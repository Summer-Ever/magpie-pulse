import 'package:flutter/material.dart';

class PulseColors extends ThemeExtension<PulseColors> {
  final Color bg;
  final Color card;
  final Color cardAlt;
  final Color line;
  final Color text;
  final Color sub;
  final Color accent;
  final Color accent2;
  final Color good;
  final Color warn;
  final Color bad;

  const PulseColors({
    required this.bg,
    required this.card,
    required this.cardAlt,
    required this.line,
    required this.text,
    required this.sub,
    required this.accent,
    required this.accent2,
    required this.good,
    required this.warn,
    required this.bad,
  });

  @override
  PulseColors copyWith({
    Color? bg,
    Color? card,
    Color? cardAlt,
    Color? line,
    Color? text,
    Color? sub,
    Color? accent,
    Color? accent2,
    Color? good,
    Color? warn,
    Color? bad,
  }) =>
      PulseColors(
        bg: bg ?? this.bg,
        card: card ?? this.card,
        cardAlt: cardAlt ?? this.cardAlt,
        line: line ?? this.line,
        text: text ?? this.text,
        sub: sub ?? this.sub,
        accent: accent ?? this.accent,
        accent2: accent2 ?? this.accent2,
        good: good ?? this.good,
        warn: warn ?? this.warn,
        bad: bad ?? this.bad,
      );

  @override
  PulseColors lerp(ThemeExtension<PulseColors>? other, double t) {
    if (other is! PulseColors) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return PulseColors(
      bg: c(bg, other.bg),
      card: c(card, other.card),
      cardAlt: c(cardAlt, other.cardAlt),
      line: c(line, other.line),
      text: c(text, other.text),
      sub: c(sub, other.sub),
      accent: c(accent, other.accent),
      accent2: c(accent2, other.accent2),
      good: c(good, other.good),
      warn: c(warn, other.warn),
      bad: c(bad, other.bad),
    );
  }
}

const _dark = PulseColors(
  bg: Color(0xFF0B0E14),
  card: Color(0xFF141922),
  cardAlt: Color(0xFF1B2230),
  line: Color(0xFF232C3C),
  text: Color(0xFFE8EDF5),
  sub: Color(0xFF93A0B4),
  accent: Color(0xFF7BA3FF),
  accent2: Color(0xFF9A7BFF),
  good: Color(0xFF4ED9A4),
  warn: Color(0xFFF0C45A),
  bad: Color(0xFFFF7B7B),
);

const _light = PulseColors(
  bg: Color(0xFFF3F5FA),
  card: Color(0xFFFFFFFF),
  cardAlt: Color(0xFFF7F9FD),
  line: Color(0xFFE2E8F2),
  text: Color(0xFF141A24),
  sub: Color(0xFF5F6E85),
  accent: Color(0xFF3D63E0),
  accent2: Color(0xFF7A4FE0),
  good: Color(0xFF0F9D6E),
  warn: Color(0xFFB7791F),
  bad: Color(0xFFD64545),
);

ThemeData _build(PulseColors c, Brightness brightness) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
      primary: c.accent,
      surface: c.card,
      error: c.bad,
    ),
  );
  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    extensions: [c],
    splashFactory: InkSparkle.splashFactory,
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(color: c.text, fontSize: 18, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: c.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.line, width: 1),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.accent.withValues(alpha: 0.16),
      height: 68,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.sub),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            size: 23,
            color: states.contains(WidgetState.selected) ? c.accent : c.sub,
          )),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.cardAlt,
      hintStyle: TextStyle(color: c.sub.withValues(alpha: 0.7)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: c.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: c.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: c.accent, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.cardAlt,
      contentTextStyle: TextStyle(color: c.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

class AppTheme {
  static ThemeData dark() => _build(_dark, Brightness.dark);
  static ThemeData light() => _build(_light, Brightness.light);
}

extension PulseX on BuildContext {
  PulseColors get pulse => Theme.of(this).extension<PulseColors>()!;
  Color get bg => pulse.bg;
  Color get card => pulse.card;
  Color get cardAlt => pulse.cardAlt;
  Color get line => pulse.line;
  Color get textColor => pulse.text;
  Color get subColor => pulse.sub;
  Color get accent => pulse.accent;
  Color get accent2 => pulse.accent2;
  Color get good => pulse.good;
  Color get warn => pulse.warn;
  Color get bad => pulse.bad;
}

const monoDigits = [FontFeature.tabularFigures()];

TextStyle numStyle(double size, {FontWeight weight = FontWeight.w700, Color? color}) => TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      fontFeatures: monoDigits,
      letterSpacing: -0.3,
      height: 1.1,
    );

TextStyle monoStyle(double size, {Color? color, FontWeight weight = FontWeight.w500}) => TextStyle(
      fontSize: size,
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Roboto Mono', 'Droid Sans Mono'],
      fontWeight: weight,
      color: color,
      height: 1.2,
    );