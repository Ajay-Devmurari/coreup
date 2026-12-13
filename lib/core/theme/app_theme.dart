import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

// Purana dark palette. Workout, session, onboarding jaisi purani screens ab bhi isi se chalti hain.
class AppColors {
  static const Color background = Color(0xFF0A0B0D);
  static const Color surface = Color(0xFF15171B);
  static const Color surfaceHigh = Color(0xFF1E2127);
  static const Color border = Color(0x14FFFFFF);
  static const Color accent = Color(0xFFF2F5F8);
  static const Color accentDeep = Color(0xFFAEB9C6);
  static const Color onAccent = Color(0xFF0A0B0D);
  static const Color textMuted = Color(0xFF8E97A3);
  static const Color textDim = Color(0xFF5A626D);
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color background;
  final Color surface;
  final Color surfaceHigh;
  final Color accent;
  final Color accentDeep;
  final Color onAccent;
  final Color textPrimary;
  final Color textMuted;
  final Color textDim;
  final Color glass;
  final Color track;
  final Color orb;

  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.accent,
    required this.accentDeep,
    required this.onAccent,
    required this.textPrimary,
    required this.textMuted,
    required this.textDim,
    required this.glass,
    required this.track,
    required this.orb,
  });

  // Dark: thoda softer, kam contrast wale surfaces
  static const AppPalette dark = AppPalette(
    background: Color(0xFF0B0C0F),
    surface: Color(0xFF16181D),
    surfaceHigh: Color(0xFF1E2128),
    accent: Color(0xFFE4E8EE),
    accentDeep: Color(0xFF9AA4B2),
    onAccent: Color(0xFF0B0C0F),
    textPrimary: Color(0xFFF1F3F6),
    textMuted: Color(0xFF8A929E),
    textDim: Color(0xFF545B66),
    glass: Color(0x0FFFFFFF),
    track: Color(0x14FFFFFF),
    orb: Color(0xFFE4E8EE),
  );

  // Light: soft mist background, pure white cards, aur visible studio depth orb
  static const AppPalette light = AppPalette(
    background: Color(0xFFECEDF1),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFE3E5EB),
    accent: Color(0xFF14171C),
    accentDeep: Color(0xFF444B56),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF14171C),
    textMuted: Color(0xFF6B7380),
    textDim: Color(0xFFA3AAB5),
    glass: Color(0xD8FFFFFF),
    track: Color(0x11000000),
    orb: Color(0xFF7B8799),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceHigh,
    Color? accent,
    Color? accentDeep,
    Color? onAccent,
    Color? textPrimary,
    Color? textMuted,
    Color? textDim,
    Color? glass,
    Color? track,
    Color? orb,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      accent: accent ?? this.accent,
      accentDeep: accentDeep ?? this.accentDeep,
      onAccent: onAccent ?? this.onAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      textDim: textDim ?? this.textDim,
      glass: glass ?? this.glass,
      track: track ?? this.track,
      orb: orb ?? this.orb,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceHigh: l(surfaceHigh, other.surfaceHigh),
      accent: l(accent, other.accent),
      accentDeep: l(accentDeep, other.accentDeep),
      onAccent: l(onAccent, other.onAccent),
      textPrimary: l(textPrimary, other.textPrimary),
      textMuted: l(textMuted, other.textMuted),
      textDim: l(textDim, other.textDim),
      glass: l(glass, other.glass),
      track: l(track, other.track),
      orb: l(orb, other.orb),
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData _build(AppPalette p, Brightness b) {
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: p.background,
      colorScheme: ColorScheme(
        brightness: b,
        primary: p.accent,
        onPrimary: p.onAccent,
        secondary: p.accentDeep,
        onSecondary: p.onAccent,
        error: const Color(0xFFE5484D),
        onError: Colors.white,
        surface: p.surface,
        onSurface: p.textPrimary,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionHandleColor: p.accent,
      ),
      extensions: <ThemeExtension<dynamic>>[p],
    );
  }

  static ThemeData get dark => _build(AppPalette.dark, Brightness.dark);
  static ThemeData get light => _build(AppPalette.light, Brightness.light);
}

extension PaletteX on BuildContext {
  AppPalette get pal =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
}

// Reveal ke liye: purane screen ki snapshot aur tap ki jagah
class ThemeReveal {
  final ui.Image image;
  final Offset origin;

  const ThemeReveal(this.image, this.origin);
}

class AppThemeController {
  AppThemeController._();

  static final ValueNotifier<ThemeMode> mode =
  ValueNotifier<ThemeMode>(ThemeMode.dark);

  static final ValueNotifier<ThemeReveal?> reveal =
  ValueNotifier<ThemeReveal?>(null);

  static final GlobalKey boundaryKey = GlobalKey();

  // Pehle purane screen ki photo lo, phir mode badlo.
  // Overlay wo photo ko tap ki jagah se simatata hai, aur naya theme khulta hai.
  static Future<void> switchTo(
      BuildContext context,
      ThemeMode next,
      Offset origin,
      ) async {
    if (mode.value == next || reveal.value != null) return;

    final box = boundaryKey.currentContext?.findRenderObject();
    if (box is RenderRepaintBoundary) {
      final dpr = MediaQuery.of(context).devicePixelRatio;
      final img = await box.toImage(pixelRatio: dpr);
      reveal.value = ThemeReveal(img, origin);
    }

    mode.value = next;
  }
}