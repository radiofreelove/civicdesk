import 'dart:math' as math;

/// Color palette tokens exported from the CivicDesk Editorial System and tuned for WCAG 2.2 AA/AAA contrast.
///
/// Both Daylight (light) and Night (dark) palettes live here as the single source of truth
/// shared across CSS generation, static builds, and unit tests.
final class CivicPalette {
  const CivicPalette._({
    required this.name,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.surface,
    required this.surfaceDim,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.surfaceVariant,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
  });

  final String name;
  final int primary;
  final int onPrimary;
  final int primaryContainer;
  final int onPrimaryContainer;
  final int secondary;
  final int onSecondary;
  final int secondaryContainer;
  final int onSecondaryContainer;
  final int tertiary;
  final int onTertiary;
  final int error;
  final int onError;
  final int errorContainer;
  final int onErrorContainer;
  final int surface;
  final int surfaceDim;
  final int surfaceBright;
  final int surfaceContainerLowest;
  final int surfaceContainerLow;
  final int surfaceContainer;
  final int surfaceContainerHigh;
  final int surfaceContainerHighest;
  final int onSurface;
  final int surfaceVariant;
  final int onSurfaceVariant;
  final int outline;
  final int outlineVariant;

  /// Daylight palette: porcelain-white editorial grounds with deep civic navy ink.
  static const CivicPalette daylight = CivicPalette._(
    name: 'daylight',
    primary: 0xFF002550,
    onPrimary: 0xFFFFFFFF,
    primaryContainer: 0xFF143B6E,
    onPrimaryContainer: 0xFF86A6E0,
    secondary: 0xFF585E6D,
    onSecondary: 0xFFFFFFFF,
    secondaryContainer: 0xFFDDE2F4,
    onSecondaryContainer: 0xFF5E6473,
    tertiary: 0xFF3F1C00,
    onTertiary: 0xFFFFFFFF,
    error: 0xFFBA1A1A,
    onError: 0xFFFFFFFF,
    errorContainer: 0xFFFFDAD6,
    onErrorContainer: 0xFF93000A,
    surface: 0xFFF9F9FF,
    surfaceDim: 0xFFD4DAEB,
    surfaceBright: 0xFFF9F9FF,
    surfaceContainerLowest: 0xFFFFFFFF,
    surfaceContainerLow: 0xFFF1F3FF,
    surfaceContainer: 0xFFE8EEFF,
    surfaceContainerHigh: 0xFFE2E8F9,
    surfaceContainerHighest: 0xFFDDE2F3,
    onSurface: 0xFF161C28,
    surfaceVariant: 0xFFE0E2ED,
    onSurfaceVariant: 0xFF43474F,
    outline: 0xFF747780,
    outlineVariant: 0xFFC3C6D1,
  );

  /// Night mode palette: deep slate-navy surfaces with crisp cool ink to avoid halation.
  static const CivicPalette night = CivicPalette._(
    name: 'night',
    primary: 0xFFA9C7FF,
    onPrimary: 0xFF013062,
    primaryContainer: 0xFF143B6E,
    onPrimaryContainer: 0xFF86A6E0,
    secondary: 0xFFC1C6D7,
    onSecondary: 0xFF2A303D,
    secondaryContainer: 0xFF414755,
    onSecondaryContainer: 0xFFAFB5C5,
    tertiary: 0xFFFFB783,
    onTertiary: 0xFF4F2500,
    error: 0xFFFFB4AB,
    onError: 0xFF690005,
    errorContainer: 0xFF93000A,
    onErrorContainer: 0xFFFFDAD6,
    surface: 0xFF0D131F,
    surfaceDim: 0xFF0D131F,
    surfaceBright: 0xFF333946,
    surfaceContainerLowest: 0xFF080E1A,
    surfaceContainerLow: 0xFF161C28,
    surfaceContainer: 0xFF1A202C,
    surfaceContainerHigh: 0xFF242A37,
    surfaceContainerHighest: 0xFF2F3542,
    onSurface: 0xFFDDE2F3,
    surfaceVariant: 0xFF43474F,
    onSurfaceVariant: 0xFFC3C6D1,
    outline: 0xFF8D909A,
    outlineVariant: 0xFF43474F,
  );

  /// Returns every foreground-background and UI-border pair checked against WCAG 2.2 AA/AAA.
  List<({String label, int fg, int bg, double minRatio})> contrastPairs() {
    return [
      (
        label: '$name onSurface on surface',
        fg: onSurface,
        bg: surface,
        minRatio: 7.0,
      ),
      (
        label: '$name onSurface on surfaceContainerLowest',
        fg: onSurface,
        bg: surfaceContainerLowest,
        minRatio: 7.0,
      ),
      (
        label: '$name onSurface on surfaceContainerLow',
        fg: onSurface,
        bg: surfaceContainerLow,
        minRatio: 7.0,
      ),
      (
        label: '$name onSurface on surfaceContainer',
        fg: onSurface,
        bg: surfaceContainer,
        minRatio: 7.0,
      ),
      (
        label: '$name onSurfaceVariant on surface',
        fg: onSurfaceVariant,
        bg: surface,
        minRatio: 4.5,
      ),
      (
        label: '$name onSurfaceVariant on surfaceContainerLowest',
        fg: onSurfaceVariant,
        bg: surfaceContainerLowest,
        minRatio: 4.5,
      ),
      (
        label: '$name onSurfaceVariant on surfaceContainerLow',
        fg: onSurfaceVariant,
        bg: surfaceContainerLow,
        minRatio: 4.5,
      ),
      (
        label: '$name onSurfaceVariant on surfaceContainer',
        fg: onSurfaceVariant,
        bg: surfaceContainer,
        minRatio: 4.5,
      ),
      (
        label: '$name primary on surface',
        fg: primary,
        bg: surface,
        minRatio: 4.5,
      ),
      (
        label: '$name primary on surfaceContainerLowest',
        fg: primary,
        bg: surfaceContainerLowest,
        minRatio: 4.5,
      ),
      (
        label: '$name primary on surfaceContainerLow',
        fg: primary,
        bg: surfaceContainerLow,
        minRatio: 4.5,
      ),
      (
        label: '$name onPrimary on primary',
        fg: onPrimary,
        bg: primary,
        minRatio: 4.5,
      ),
      (
        label: '$name onSecondary on secondary',
        fg: onSecondary,
        bg: secondary,
        minRatio: 4.5,
      ),
      (label: '$name onError on error', fg: onError, bg: error, minRatio: 4.5),
      (
        label: '$name onErrorContainer on errorContainer',
        fg: onErrorContainer,
        bg: errorContainer,
        minRatio: 4.5,
      ),
      (
        label: '$name outline on surfaceContainerLowest (border)',
        fg: outline,
        bg: surfaceContainerLowest,
        minRatio: 3.0,
      ),
      (
        label: '$name outline on surface (border)',
        fg: outline,
        bg: surface,
        minRatio: 3.0,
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
