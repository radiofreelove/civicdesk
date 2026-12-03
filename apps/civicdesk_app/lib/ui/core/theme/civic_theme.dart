import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

Color _c(String hex) => Color(CivicDesignTokens.argbInt(hex));

/// Typed [ThemeExtension] exposing every verified WCAG 2.2 AAA token from
/// [CivicDesignTokens] directly inside Flutter widget trees.
class CivicPaletteExtension extends ThemeExtension<CivicPaletteExtension> {
  const CivicPaletteExtension({
    required this.bgPage,
    required this.bgSurface,
    required this.bgSubtle,
    required this.bgTileHover,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.accentPrimary,
    required this.accentHover,
    required this.accentSoft,
    required this.accentOnPrimary,
    required this.borderSubtle,
    required this.borderDefault,
    required this.borderStrong,
    required this.focusRing,
    required this.ruleBg,
    required this.ruleInk,
    required this.ruleBorder,
    required this.judgeBg,
    required this.judgeInk,
    required this.judgeBorder,
    required this.courtBg,
    required this.courtInk,
    required this.courtBorder,
    required this.localBg,
    required this.localInk,
    required this.localBorder,
    required this.isHighContrast,
  });

  factory CivicPaletteExtension.fromCore(
    CivicColorPalette p, {
    bool isHighContrast = false,
  }) => CivicPaletteExtension(
    bgPage: _c(p.bgPage),
    bgSurface: _c(p.bgSurface),
    bgSubtle: _c(p.bgSubtle),
    bgTileHover: _c(p.bgTileHover),
    inkPrimary: _c(p.inkPrimary),
    inkSecondary: _c(p.inkSecondary),
    accentPrimary: _c(p.accentPrimary),
    accentHover: _c(p.accentHover),
    accentSoft: _c(p.accentSoft),
    accentOnPrimary: _c(p.accentOnPrimary),
    borderSubtle: _c(p.borderSubtle),
    borderDefault: _c(p.borderDefault),
    borderStrong: _c(p.borderStrong),
    focusRing: _c(p.focusRing),
    ruleBg: _c(p.ruleBg),
    ruleInk: _c(p.ruleInk),
    ruleBorder: _c(p.ruleBorder),
    judgeBg: _c(p.judgeBg),
    judgeInk: _c(p.judgeInk),
    judgeBorder: _c(p.judgeBorder),
    courtBg: _c(p.courtBg),
    courtInk: _c(p.courtInk),
    courtBorder: _c(p.courtBorder),
    localBg: _c(p.localBg),
    localInk: _c(p.localInk),
    localBorder: _c(p.localBorder),
    isHighContrast: isHighContrast,
  );

  final Color bgPage;
  final Color bgSurface;
  final Color bgSubtle;
  final Color bgTileHover;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color accentPrimary;
  final Color accentHover;
  final Color accentSoft;
  final Color accentOnPrimary;
  final Color borderSubtle;
  final Color borderDefault;
  final Color borderStrong;
  final Color focusRing;
  final Color ruleBg;
  final Color ruleInk;
  final Color ruleBorder;
  final Color judgeBg;
  final Color judgeInk;
  final Color judgeBorder;
  final Color courtBg;
  final Color courtInk;
  final Color courtBorder;
  final Color localBg;
  final Color localInk;
  final Color localBorder;
  final bool isHighContrast;

  /// Effective border color honoring OS High Contrast precedence.
  Color get interactiveBorder => isHighContrast ? borderStrong : borderDefault;

  /// Effective active/selected border color honoring OS High Contrast precedence.
  Color get selectedBorder => isHighContrast ? borderStrong : accentPrimary;

  /// Effective border thickness (`2.0` in High Contrast, `1.5` default).
  double get interactiveBorderWidth => isHighContrast ? 2.0 : 1.5;

  static CivicPaletteExtension of(BuildContext context) {
    final ext = Theme.of(context).extension<CivicPaletteExtension>();
    assert(ext != null, 'CivicPaletteExtension missing from ThemeData');
    return ext!;
  }

  ({Color bg, Color ink, Color border}) decisionColors(
    DecisionMode mode,
  ) => switch (mode) {
    DecisionMode.ruleBound => (bg: ruleBg, ink: ruleInk, border: ruleBorder),
    DecisionMode.judgmentBound => (
      bg: judgeBg,
      ink: judgeInk,
      border: judgeBorder,
    ),
    DecisionMode.inCourt => (bg: courtBg, ink: courtInk, border: courtBorder),
    DecisionMode.localVaries => (
      bg: localBg,
      ink: localInk,
      border: localBorder,
    ),
  };

  @override
  CivicPaletteExtension copyWith({
    Color? bgPage,
    Color? bgSurface,
    Color? bgSubtle,
    Color? bgTileHover,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? accentPrimary,
    Color? accentHover,
    Color? accentSoft,
    Color? accentOnPrimary,
    Color? borderSubtle,
    Color? borderDefault,
    Color? borderStrong,
    Color? focusRing,
    Color? ruleBg,
    Color? ruleInk,
    Color? ruleBorder,
    Color? judgeBg,
    Color? judgeInk,
    Color? judgeBorder,
    Color? courtBg,
    Color? courtInk,
    Color? courtBorder,
    Color? localBg,
    Color? localInk,
    Color? localBorder,
    bool? isHighContrast,
  }) => CivicPaletteExtension(
    bgPage: bgPage ?? this.bgPage,
    bgSurface: bgSurface ?? this.bgSurface,
    bgSubtle: bgSubtle ?? this.bgSubtle,
    bgTileHover: bgTileHover ?? this.bgTileHover,
    inkPrimary: inkPrimary ?? this.inkPrimary,
    inkSecondary: inkSecondary ?? this.inkSecondary,
    accentPrimary: accentPrimary ?? this.accentPrimary,
    accentHover: accentHover ?? this.accentHover,
    accentSoft: accentSoft ?? this.accentSoft,
    accentOnPrimary: accentOnPrimary ?? this.accentOnPrimary,
    borderSubtle: borderSubtle ?? this.borderSubtle,
    borderDefault: borderDefault ?? this.borderDefault,
    borderStrong: borderStrong ?? this.borderStrong,
    focusRing: focusRing ?? this.focusRing,
    ruleBg: ruleBg ?? this.ruleBg,
    ruleInk: ruleInk ?? this.ruleInk,
    ruleBorder: ruleBorder ?? this.ruleBorder,
    judgeBg: judgeBg ?? this.judgeBg,
    judgeInk: judgeInk ?? this.judgeInk,
    judgeBorder: judgeBorder ?? this.judgeBorder,
    courtBg: courtBg ?? this.courtBg,
    courtInk: courtInk ?? this.courtInk,
    courtBorder: courtBorder ?? this.courtBorder,
    localBg: localBg ?? this.localBg,
    localInk: localInk ?? this.localInk,
    localBorder: localBorder ?? this.localBorder,
    isHighContrast: isHighContrast ?? this.isHighContrast,
  );

  @override
  CivicPaletteExtension lerp(
    covariant ThemeExtension<CivicPaletteExtension>? other,
    double t,
  ) {
    if (other is! CivicPaletteExtension) return this;
    return CivicPaletteExtension(
      bgPage: Color.lerp(bgPage, other.bgPage, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgSubtle: Color.lerp(bgSubtle, other.bgSubtle, t)!,
      bgTileHover: Color.lerp(bgTileHover, other.bgTileHover, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      accentPrimary: Color.lerp(accentPrimary, other.accentPrimary, t)!,
      accentHover: Color.lerp(accentHover, other.accentHover, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentOnPrimary: Color.lerp(accentOnPrimary, other.accentOnPrimary, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderDefault: Color.lerp(borderDefault, other.borderDefault, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      ruleBg: Color.lerp(ruleBg, other.ruleBg, t)!,
      ruleInk: Color.lerp(ruleInk, other.ruleInk, t)!,
      ruleBorder: Color.lerp(ruleBorder, other.ruleBorder, t)!,
      judgeBg: Color.lerp(judgeBg, other.judgeBg, t)!,
      judgeInk: Color.lerp(judgeInk, other.judgeInk, t)!,
      judgeBorder: Color.lerp(judgeBorder, other.judgeBorder, t)!,
      courtBg: Color.lerp(courtBg, other.courtBg, t)!,
      courtInk: Color.lerp(courtInk, other.courtInk, t)!,
      courtBorder: Color.lerp(courtBorder, other.courtBorder, t)!,
      localBg: Color.lerp(localBg, other.localBg, t)!,
      localInk: Color.lerp(localInk, other.localInk, t)!,
      localBorder: Color.lerp(localBorder, other.localBorder, t)!,
      isHighContrast: t < 0.5 ? isHighContrast : other.isHighContrast,
    );
  }
}

/// Builds WCAG 2.2 AA + AAA `ThemeData` instances from [CivicDesignTokens],
/// including OS High Contrast variants (Layer 1 Precedence), explicit keyboard
/// focus rings (`palette.focusRing`), and padded >=48x48dp tap targets across
/// both mobile and desktop platforms.
abstract final class CivicTheme {
  static ThemeData light() => _build(
    palette: CivicPaletteExtension.fromCore(CivicDesignTokens.light),
    brightness: Brightness.light,
  );

  static ThemeData dark() => _build(
    palette: CivicPaletteExtension.fromCore(CivicDesignTokens.dark),
    brightness: Brightness.dark,
  );

  static ThemeData highContrastLight() {
    final base = CivicPaletteExtension.fromCore(
      CivicDesignTokens.light,
      isHighContrast: true,
    );
    return _build(
      palette: base.copyWith(
        bgPage: const Color(0xFFFFFFFF),
        bgSurface: const Color(0xFFFFFFFF),
        bgSubtle: const Color(0xFFF3F4F6),
        inkPrimary: const Color(0xFF000000),
        inkSecondary: const Color(0xFF000000),
        borderSubtle: const Color(0xFF000000),
        borderDefault: const Color(0xFF000000),
        borderStrong: const Color(0xFF000000),
        ruleBorder: const Color(0xFF000000),
        judgeBorder: const Color(0xFF000000),
        courtBorder: const Color(0xFF000000),
        localBorder: const Color(0xFF000000),
      ),
      brightness: Brightness.light,
    );
  }

  static ThemeData highContrastDark() {
    final base = CivicPaletteExtension.fromCore(
      CivicDesignTokens.dark,
      isHighContrast: true,
    );
    return _build(
      palette: base.copyWith(
        bgPage: const Color(0xFF000000),
        bgSurface: const Color(0xFF0B1220),
        bgSubtle: const Color(0xFF121C30),
        inkPrimary: const Color(0xFFFFFFFF),
        inkSecondary: const Color(0xFFFFFFFF),
        borderSubtle: const Color(0xFFFFFFFF),
        borderDefault: const Color(0xFFFFFFFF),
        borderStrong: const Color(0xFFFFFFFF),
        ruleBorder: const Color(0xFFFFFFFF),
        judgeBorder: const Color(0xFFFFFFFF),
        courtBorder: const Color(0xFFFFFFFF),
        localBorder: const Color(0xFFFFFFFF),
      ),
      brightness: Brightness.dark,
    );
  }

  static ThemeData _build({
    required CivicPaletteExtension palette,
    required Brightness brightness,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.accentPrimary,
      onPrimary: palette.accentOnPrimary,
      primaryContainer: palette.accentSoft,
      onPrimaryContainer: palette.ruleInk,
      secondary: palette.accentPrimary,
      onSecondary: palette.accentOnPrimary,
      secondaryContainer: palette.accentSoft,
      onSecondaryContainer: palette.ruleInk,
      error: palette.courtInk,
      onError: palette.courtBg,
      errorContainer: palette.courtBg,
      onErrorContainer: palette.courtInk,
      surface: palette.bgSurface,
      onSurface: palette.inkPrimary,
      onSurfaceVariant: palette.inkSecondary,
      surfaceContainerHighest: palette.bgSubtle,
      outline: palette.interactiveBorder,
      outlineVariant: palette.borderSubtle,
    );

    final baseText =
        (brightness == Brightness.dark
                ? Typography.material2021().white
                : Typography.material2021().black)
            .apply(
              bodyColor: palette.inkPrimary,
              displayColor: palette.inkPrimary,
            );

    final navIndicatorBg = palette.isHighContrast
        ? palette.accentPrimary
        : palette.accentSoft;
    final navIndicatorShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
      side: BorderSide(color: palette.selectedBorder, width: 2.0),
    );
    final mdRadius = BorderRadius.circular(CivicDesignTokens.radiusMd);
    final lgRadius = BorderRadius.circular(CivicDesignTokens.radiusLg);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.bgPage,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      focusColor: palette.focusRing.withValues(alpha: 0.22),
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bgSurface,
        foregroundColor: palette.inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: palette.borderSubtle)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.bgSurface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: palette.borderStrong,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(CivicDesignTokens.radiusLg),
          ),
          side: BorderSide(color: palette.interactiveBorder, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: lgRadius,
          side: BorderSide(
            color: palette.interactiveBorder,
            width: palette.interactiveBorderWidth,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.bgSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: mdRadius,
          side: BorderSide(
            color: palette.interactiveBorder,
            width: palette.interactiveBorderWidth,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.bgSurface,
        labelStyle: TextStyle(
          color: palette.inkPrimary,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: TextStyle(color: palette.inkSecondary),
        errorStyle: TextStyle(
          color: palette.courtInk,
          fontWeight: FontWeight.w700,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: mdRadius,
          borderSide: BorderSide(
            color: palette.interactiveBorder,
            width: palette.interactiveBorderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: mdRadius,
          borderSide: BorderSide(color: palette.focusRing, width: 2.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: mdRadius,
          borderSide: BorderSide(color: palette.courtBorder, width: 2.0),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: mdRadius,
          borderSide: BorderSide(color: palette.focusRing, width: 2.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: palette.accentPrimary,
              foregroundColor: palette.accentOnPrimary,
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(borderRadius: mdRadius),
            ).copyWith(
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.focused)) {
                  return BorderSide(color: palette.focusRing, width: 2.5);
                }
                if (palette.isHighContrast) {
                  return BorderSide(color: palette.borderStrong, width: 2.0);
                }
                return BorderSide.none;
              }),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: palette.inkPrimary,
              backgroundColor: palette.bgSurface,
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(borderRadius: mdRadius),
            ).copyWith(
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.focused)) {
                  return BorderSide(color: palette.focusRing, width: 2.5);
                }
                return BorderSide(
                  color: palette.interactiveBorder,
                  width: palette.interactiveBorderWidth,
                );
              }),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: palette.accentPrimary,
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(borderRadius: mdRadius),
            ).copyWith(
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.focused)) {
                  return BorderSide(color: palette.focusRing, width: 2.5);
                }
                return BorderSide.none;
              }),
            ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: mdRadius),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.isHighContrast
                  ? palette.accentPrimary
                  : palette.accentSoft;
            }
            return palette.bgSurface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.isHighContrast
                  ? palette.accentOnPrimary
                  : palette.ruleInk;
            }
            return palette.inkPrimary;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return BorderSide(color: palette.focusRing, width: 2.5);
            }
            if (states.contains(WidgetState.selected)) {
              return BorderSide(color: palette.selectedBorder, width: 2.0);
            }
            return BorderSide(
              color: palette.interactiveBorder,
              width: palette.interactiveBorderWidth,
            );
          }),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.bgSurface,
        indicatorColor: navIndicatorBg,
        indicatorShape: navIndicatorShape,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected
                ? (palette.isHighContrast
                      ? palette.inkPrimary
                      : palette.ruleInk)
                : palette.inkPrimary,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: palette.bgSurface,
        indicatorColor: navIndicatorBg,
        indicatorShape: navIndicatorShape,
        selectedLabelTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: palette.isHighContrast ? palette.inkPrimary : palette.ruleInk,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: palette.inkPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      textTheme: baseText.copyWith(
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.55,
          height: 1.14,
          color: palette.inkPrimary,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          height: 1.22,
          color: palette.inkPrimary,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
          height: 1.28,
          color: palette.inkPrimary,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
          height: 1.35,
          color: palette.inkPrimary,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          fontSize: 17,
          height: 1.55,
          color: palette.inkPrimary,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          fontSize: 16,
          height: 1.52,
          color: palette.inkPrimary,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          fontSize: 15,
          height: 1.48,
          color: palette.inkSecondary,
        ),
      ),
    );
  }
}
