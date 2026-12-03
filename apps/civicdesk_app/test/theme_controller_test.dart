import 'package:civicdesk_app/ui/core/theme/civic_theme.dart';
import 'package:civicdesk_app/ui/core/theme/theme_controller.dart';
import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group(
    'CivicThemeController (RAM-only System / Solar Auto / Light / Dark)',
    () {
      test('defaults to OS ThemeMode.system and switches cleanly in RAM', () {
        final controller = CivicThemeController(observeLifecycle: false);
        addTearDown(controller.dispose);

        expect(controller.preference, ThemePreference.system);
        expect(controller.themeMode, ThemeMode.system);
        expect(controller.buttonLabel, 'Theme: System');
        expect(controller.statusDescription, contains('not saved'));

        controller.setPreference(ThemePreference.dark);
        expect(controller.themeMode, ThemeMode.dark);
        expect(controller.buttonLabel, 'Theme: Dark');

        controller.setPreference(ThemePreference.light);
        expect(controller.themeMode, ThemeMode.light);
        expect(controller.buttonLabel, 'Theme: Light');

        controller.resetInMemory();
        expect(controller.preference, ThemePreference.system);
        expect(controller.themeMode, ThemeMode.system);
      });

      test('Solar Auto evaluates offline NOAA sunrise/sunset and updates on resume across sunset', () {
        var fakeNow = DateTime.utc(2026, 12, 15, 20, 0); // 12:00 PM PST (day)
        final controller = CivicThemeController(
          clock: () => fakeNow,
          overrideCoordinates: JurisdictionRegistry.oregon.solarCentroid,
          observeLifecycle: false,
        );
        addTearDown(controller.dispose);

        controller.setPreference(ThemePreference.solarAuto);
        expect(controller.themeMode, ThemeMode.light);
        expect(controller.buttonLabel, 'Theme: Solar');
        expect(controller.statusDescription, contains('Solar Auto (Light'));
        expect(controller.statusDescription, contains('Sunset'));
        expect(controller.statusDescription, contains('not saved'));

        // Advance clock past winter sunset (~00:31 UTC = 4:31 PM PST) and resume app
        fakeNow = DateTime.utc(2026, 12, 16, 3, 0); // 7:00 PM PST (night)
        controller.didChangeAppLifecycleState(AppLifecycleState.resumed);

        expect(controller.themeMode, ThemeMode.dark);
        expect(controller.statusDescription, contains('Solar Auto (Dark'));
        expect(controller.statusDescription, contains('Sunrise'));
      });

      test('CivicTheme builds light, dark, and high-contrast extensions from CivicDesignTokens', () {
        final light = CivicTheme.light().extension<CivicPaletteExtension>()!;
        final dark = CivicTheme.dark().extension<CivicPaletteExtension>()!;
        final hcLight = CivicTheme.highContrastLight()
            .extension<CivicPaletteExtension>()!;
        final hcDark = CivicTheme.highContrastDark()
            .extension<CivicPaletteExtension>()!;

        expect(light.bgPage.toARGB32(), CivicDesignTokens.argbInt('#F7F8FA'));
        expect(dark.bgPage.toARGB32(), CivicDesignTokens.argbInt('#0B1220'));
        expect(hcLight.isHighContrast, isTrue);
        expect(hcDark.isHighContrast, isTrue);
      });
    },
  );
}
