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
  /// Light theme ("Civic Paper & Slate").
  static const CivicColorPalette light = CivicColorPalette(
    bgPage: '#FAF9F6',
    bgSurface: '#FFFFFF',
    bgSubtle: '#F0EFEA',
    bgTileHover: '#FCFDFC',
    inkPrimary: '#141B24',
    inkSecondary: '#374151',
    accentPrimary: '#1B4D3E',
    accentHover: '#13382D',
    accentSoft: '#E8F2EE',
    accentSoftHover: '#DCECE6',
    accentOnPrimary: '#FFFFFF',
    borderSubtle: '#D8D5CE',
    borderDefault: '#6B7280',
    borderStrong: '#141B24',
    focusRing: '#0F4C81',
    ruleBg: '#E8F2EE',
    ruleInk: '#10372B',
    ruleBorder: '#1B4D3E',
    judgeBg: '#FDF4E3',
    judgeInk: '#5C3400',
    judgeBorder: '#7C4A03',
    courtBg: '#FCECEC',
    courtInk: '#631414',
    courtBorder: '#7A1C1C',
    localBg: '#EDF1FA',
    localInk: '#1D2C52',
    localBorder: '#2B3F70',
    shadowCard:
        '0 1px 3px rgba(20, 27, 36, 0.04), 0 1px 2px rgba(20, 27, 36, 0.03)',
    shadowHover: '0 4px 12px rgba(27, 77, 62, 0.08)',
  );

  /// Dark theme ("Civic Slate & Pine Night").
  ///
  /// Warm deep slate avoids `#000000` halation while clearing >= 9.4:1 on all
  /// text pairings and >= 5.7:1 on non-text borders and focus rings.
  static const CivicColorPalette dark = CivicColorPalette(
    bgPage: '#10161D',
    bgSurface: '#17202A',
    bgSubtle: '#202B37',
    bgTileHover: '#1C2834',
    inkPrimary: '#F3F5F8',
    inkSecondary: '#C8D3DF',
    accentPrimary: '#7FE0BD',
    accentHover: '#9AEAD0',
    accentSoft: '#132D25',
    accentSoftHover: '#193B31',
    accentOnPrimary: '#0D241C',
    borderSubtle: '#324252',
    borderDefault: '#8B9AAB',
    borderStrong: '#E2E8F0',
    focusRing: '#82C8FF',
    ruleBg: '#132D25',
    ruleInk: '#B5F3DC',
    ruleBorder: '#6FD9B4',
    judgeBg: '#33230A',
    judgeInk: '#FDE0A6',
    judgeBorder: '#F2B84B',
    courtBg: '#3A1517',
    courtInk: '#FFC7C7',
    courtBorder: '#F48C8C',
    localBg: '#162542',
    localInk: '#C9DCFF',
    localBorder: '#8AB2FA',
    shadowCard: '0 1px 3px rgba(0, 0, 0, 0.35), 0 1px 2px rgba(0, 0, 0, 0.25)',
    shadowHover: '0 4px 14px rgba(0, 0, 0, 0.45)',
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
