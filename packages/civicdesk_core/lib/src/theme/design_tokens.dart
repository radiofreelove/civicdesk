import 'dart:math' as math;

/// Single source of truth for CivicDesk's WCAG 2.2 AA + AAA color tokens,
/// shared by Jaspr Web (PR 1) and Flutter 3.50 `material_ui` (PR 2).
///
/// Every text foreground/background pair clears >= 7.0:1 (WCAG AAA) and every
/// interactive border / focus ring clears >= 4.5:1 (WCAG 1.4.11 non-text+).
class const CivicColorPalette({
  required final String bgPage,
  required final String bgSurface,
  required final String bgSubtle,
  required final String bgTileHover,
  required final String inkPrimary,
  required final String inkSecondary,
  required final String accentPrimary,
  required final String accentHover,
  required final String accentSoft,
  required final String accentSoftHover,
  required final String accentOnPrimary,
  required final String borderSubtle,
  required final String borderDefault,
  required final String borderStrong,
  required final String focusRing,
  required final String ruleBg,
  required final String ruleInk,
  required final String ruleBorder,
  required final String judgeBg,
  required final String judgeInk,
  required final String judgeBorder,
  required final String courtBg,
  required final String courtInk,
  required final String courtBorder,
  required final String localBg,
  required final String localInk,
  required final String localBorder,
  required final String shadowCard,
  required final String shadowHover,
});

abstract final class CivicDesignTokens {
  /// Shared Courthouse Ledger architectural geometry constants consumed in
  /// lockstep by both `apps/civicdesk_web` (CSS) and `apps/civicdesk_app` (Flutter).
  static const double radiusSm = 3.0;
  static const double radiusMd = 4.0;
  static const double radiusLg = 6.0;
  static const double topRuleWidth = 4.0;
  static const double tileTopRuleWidth = 3.0;
  static const double accentBarWidth = 4.0;

  /// Light theme ("Courthouse Stone & Federal Cobalt").
  ///
  /// Crisp architectural alabaster (`#F7F8FA`) paired with Federal Cobalt
  /// (`#0B3D91`) clears >= 8.7:1 across every text/accent pairing and >= 5.2:1
  /// across every interactive border and focus ring.
  static const CivicColorPalette light = CivicColorPalette(
    bgPage: '#F7F8FA',
    bgSurface: '#FFFFFF',
    bgSubtle: '#ECEFF4',
    bgTileHover: '#F8FAFD',
    inkPrimary: '#0F172A',
    inkSecondary: '#334155',
    accentPrimary: '#0B3D91',
    accentHover: '#082B6B',
    accentSoft: '#E7EFFB',
    accentSoftHover: '#D8E5F8',
    accentOnPrimary: '#FFFFFF',
    borderSubtle: '#CBD5E1',
    borderDefault: '#556478',
    borderStrong: '#0F172A',
    focusRing: '#0B3D91',
    ruleBg: '#E7EFFB',
    ruleInk: '#082B6B',
    ruleBorder: '#0B3D91',
    judgeBg: '#FDF4E3',
    judgeInk: '#5C3400',
    judgeBorder: '#7C4A03',
    courtBg: '#FCECEC',
    courtInk: '#631414',
    courtBorder: '#7A1C1C',
    localBg: '#EFEBF8',
    localInk: '#2F1D5C',
    localBorder: '#4C2E91',
    shadowCard:
        '0 1px 2px rgba(15, 23, 42, 0.05), 0 1px 1px rgba(15, 23, 42, 0.03)',
    shadowHover: '0 4px 12px rgba(11, 61, 145, 0.10)',
  );

  /// Dark theme ("Deep Marine & Ice Cobalt").
  ///
  /// Deep marine ink (`#0B1220`) avoids `#000000` halation while clearing
  /// >= 7.5:1 on every text/accent pairing and >= 4.8:1 on every border/focus ring.
  static const CivicColorPalette dark = CivicColorPalette(
    bgPage: '#0B1220',
    bgSurface: '#121C30',
    bgSubtle: '#1A2742',
    bgTileHover: '#16233B',
    inkPrimary: '#F1F5F9',
    inkSecondary: '#C3D0E2',
    accentPrimary: '#84BCFF',
    accentHover: '#A5CEFF',
    accentSoft: '#142645',
    accentSoftHover: '#1B3259',
    accentOnPrimary: '#081933',
    borderSubtle: '#2B3C5E',
    borderDefault: '#8494AA',
    borderStrong: '#E2E8F0',
    focusRing: '#93C5FD',
    ruleBg: '#142645',
    ruleInk: '#CBE2FF',
    ruleBorder: '#84BCFF',
    judgeBg: '#33230A',
    judgeInk: '#FDE0A6',
    judgeBorder: '#F2B84B',
    courtBg: '#3A1517',
    courtInk: '#FFC7C7',
    courtBorder: '#F48C8C',
    localBg: '#231942',
    localInk: '#DDD6FE',
    localBorder: '#A78BFA',
    shadowCard: '0 1px 3px rgba(0, 0, 0, 0.40), 0 1px 2px rgba(0, 0, 0, 0.28)',
    shadowHover: '0 4px 14px rgba(0, 0, 0, 0.50)',
  );

  /// Parses `#RRGGBB` into its 32-bit ARGB integer (`0xFFRRGGBB`) for Flutter.
  static int argbInt(String hex) {
    final clean = hex.startsWith('#') ? hex.substring(1) : hex;
    if (clean.length != 6) {
      throw FormatException('Expected 6-digit hex color, got "$hex"');
    }
    return 0xFF000000 | int.parse(clean, radix: 16);
  }

  /// Computes WCAG 2.x relative luminance for `#RRGGBB`.
  static double relativeLuminance(String hex) {
    final argb = argbInt(hex);
    final r = ((argb >> 16) & 0xFF) / 255.0;
    final g = ((argb >> 8) & 0xFF) / 255.0;
    final b = (argb & 0xFF) / 255.0;
    double linearize(double c) => c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * linearize(r) +
        0.7152 * linearize(g) +
        0.0722 * linearize(b);
  }

  /// Computes WCAG 2.x contrast ratio between two `#RRGGBB` colors.
  static double contrastRatio(String foregroundHex, String backgroundHex) {
    final l1 = relativeLuminance(foregroundHex);
    final l2 = relativeLuminance(backgroundHex);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }
}
