import 'dart:math' as math;

/// Color palette tokens exported from Stitch and tuned for WCAG 2.2 AA/AAA contrast.
///
/// Both Daylight and Night Mode palettes live here as the single source of truth
/// shared across CSS generation, Jaspr static builds, and unit tests.
final class CivicPalette {
  const CivicPalette._({
    required this.name,
    required this.skyTop,
    required this.skyBottom,
    required this.porcelain,
    required this.textWell,
    required this.parkedSurface,
    required this.ink,
    required this.slate,
    required this.mutedSlate,
    required this.cobaltTop,
    required this.cobaltBottom,
    required this.cobaltLink,
    required this.onCobalt,
    required this.seaGlassBg,
    required this.seaGlassInk,
    required this.amberBg,
    required this.amberInk,
    required this.amberBorder,
    required this.crisisBg,
    required this.crisisInk,
    required this.crisisAccent,
    required this.crisisAccentBottom,
    required this.hairline,
    required this.hairlineStrong,
  });

  final String name;
  final int skyTop;
  final int skyBottom;
  final int porcelain;
  final int textWell;
  final int parkedSurface;
  final int ink;
  final int slate;
  final int mutedSlate;
  final int cobaltTop;
  final int cobaltBottom;
  final int cobaltLink;
  final int onCobalt;
  final int seaGlassBg;
  final int seaGlassInk;
  final int amberBg;
  final int amberInk;
  final int amberBorder;
  final int crisisBg;
  final int crisisInk;
  final int crisisAccent;
  final int crisisAccentBottom;
  final int hairline;
  final int hairlineStrong;

  /// Daylight palette: mineral sky canvas with elevated porcelain sheets.
  static const CivicPalette daylight = CivicPalette._(
    name: 'daylight',
    skyTop: 0xFFE7EFF8,
    skyBottom: 0xFFF2F6FB,
    porcelain: 0xFFFFFFFF,
    textWell: 0xFFEEF3FA,
    parkedSurface: 0xFFF3F7FC,
    ink: 0xFF0F1D35,
    slate: 0xFF41526E,
    mutedSlate: 0xFF4A5C7A,
    cobaltTop: 0xFF2557FF,
    cobaltBottom: 0xFF163FD6,
    cobaltLink: 0xFF163FD6,
    onCobalt: 0xFFFFFFFF,
    seaGlassBg: 0xFFE6F5EF,
    seaGlassInk: 0xFF0C563F,
    amberBg: 0xFFFDF3E1,
    amberInk: 0xFF5C3B09,
    amberBorder: 0xFFE5D0A8,
    crisisBg: 0xFFFDF0F2,
    crisisInk: 0xFF8E192D,
    crisisAccent: 0xFFB4233B,
    crisisAccentBottom: 0xFF96182D,
    hairline: 0xFFDCE5F2,
    hairlineStrong: 0xFF9FB0C9,
  );

  /// Night mode palette: soft cool ink on deep slate to prevent halation.
  static const CivicPalette night = CivicPalette._(
    name: 'night',
    skyTop: 0xFF0B1322,
    skyBottom: 0xFF101B2E,
    porcelain: 0xFF152238,
    textWell: 0xFF0D1627,
    parkedSurface: 0xFF111C30,
    ink: 0xFFEDF3FC,
    slate: 0xFFB0C1DA,
    mutedSlate: 0xFF9AB0CF,
    cobaltTop: 0xFF2D5BFF,
    cobaltBottom: 0xFF1B46E0,
    cobaltLink: 0xFF8AB0FF,
    onCobalt: 0xFFFFFFFF,
    seaGlassBg: 0xFF0E2C24,
    seaGlassInk: 0xFF9CE0C8,
    amberBg: 0xFF2B2112,
    amberInk: 0xFFF7DFB2,
    amberBorder: 0xFF574323,
    crisisBg: 0xFF2D1419,
    crisisInk: 0xFFFCA5B3,
    crisisAccent: 0xFFC42A44,
    crisisAccentBottom: 0xFFA11E35,
    hairline: 0xFF23334F,
    hairlineStrong: 0xFF3D557D,
  );

  /// Returns every foreground-background pair that must pass WCAG 2.2 AA (>= 4.5:1).
  List<({String label, int fg, int bg, double minRatio})> contrastPairs() {
    return [
      (label: '$name ink on porcelain', fg: ink, bg: porcelain, minRatio: 7.0),
      (label: '$name ink on textWell', fg: ink, bg: textWell, minRatio: 7.0),
      (
        label: '$name ink on parkedSurface',
        fg: ink,
        bg: parkedSurface,
        minRatio: 7.0,
      ),
      (label: '$name ink on skyTop', fg: ink, bg: skyTop, minRatio: 7.0),
      (
        label: '$name slate on porcelain',
        fg: slate,
        bg: porcelain,
        minRatio: 4.5,
      ),
      (
        label: '$name slate on textWell',
        fg: slate,
        bg: textWell,
        minRatio: 4.5,
      ),
      (
        label: '$name slate on parkedSurface',
        fg: slate,
        bg: parkedSurface,
        minRatio: 4.5,
      ),
      (
        label: '$name mutedSlate on porcelain',
        fg: mutedSlate,
        bg: porcelain,
        minRatio: 4.5,
      ),
      (
        label: '$name mutedSlate on parkedSurface',
        fg: mutedSlate,
        bg: parkedSurface,
        minRatio: 4.5,
      ),
      (
        label: '$name cobaltLink on porcelain',
        fg: cobaltLink,
        bg: porcelain,
        minRatio: 4.5,
      ),
      (
        label: '$name cobaltLink on parkedSurface',
        fg: cobaltLink,
        bg: parkedSurface,
        minRatio: 4.5,
      ),
      (
        label: '$name onCobalt on cobaltTop',
        fg: onCobalt,
        bg: cobaltTop,
        minRatio: 4.5,
      ),
      (
        label: '$name onCobalt on cobaltBottom',
        fg: onCobalt,
        bg: cobaltBottom,
        minRatio: 4.5,
      ),
      (
        label: '$name seaGlassInk on seaGlassBg',
        fg: seaGlassInk,
        bg: seaGlassBg,
        minRatio: 4.5,
      ),
      (
        label: '$name amberInk on amberBg',
        fg: amberInk,
        bg: amberBg,
        minRatio: 4.5,
      ),
      (
        label: '$name crisisInk on crisisBg',
        fg: crisisInk,
        bg: crisisBg,
        minRatio: 4.5,
      ),
      (
        label: '$name onCobalt on crisisAccent',
        fg: onCobalt,
        bg: crisisAccent,
        minRatio: 4.5,
      ),
    ];
  }
}

/// Computes WCAG 2.x relative luminance for an 0xAARRGGBB color integer.
double relativeLuminance(int argb) {
  double linearize(int channel) {
    final srgb = channel / 255.0;
    if (srgb <= 0.04045) {
      return srgb / 12.92;
    }
    return math.pow((srgb + 0.055) / 1.055, 2.4).toDouble();
  }

  final r = linearize((argb >> 16) & 0xFF);
  final g = linearize((argb >> 8) & 0xFF);
  final b = linearize(argb & 0xFF);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Computes WCAG 2.x contrast ratio between two 0xAARRGGBB colors (1.0 to 21.0).
double contrastRatio(int argbA, int argbB) {
  final lumA = relativeLuminance(argbA);
  final lumB = relativeLuminance(argbB);
  final lighter = math.max(lumA, lumB);
  final darker = math.min(lumA, lumB);
  return (lighter + 0.05) / (darker + 0.05);
}

/// Formats an 0xAARRGGBB color as uppercase CSS hex `#RRGGBB`.
String formatHexRgb(int argb) {
  final rgb = argb & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}
