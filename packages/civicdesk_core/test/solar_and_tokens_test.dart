import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:test/test.dart';

void main() {
  group('SolarScheduleCalculator (Offline NOAA Sunrise/Sunset)', () {
    test(
      'computes realistic winter and summer sunrise/sunset for Oregon centroid',
      () {
        final oregon = JurisdictionRegistry.oregon.solarCentroid;

        // Dec 21, 2026 (winter solstice): Salem OR is PST (UTC-8)
        // Sunrise ~7:45 AM PST (~15:45 UTC), Sunset ~4:33 PM PST (~00:33 UTC next day)
        final winterNoon = SolarScheduleCalculator.evaluate(
          instantUtc: DateTime.utc(2026, 12, 21, 20, 0), // 12:00 PM PST
          coordinates: oregon,
        );
        expect(winterNoon.isNight, isFalse);
        expect(winterNoon.sunriseUtc, isNotNull);
        expect(winterNoon.sunsetUtc, isNotNull);
        expect(winterNoon.sunriseUtc!.hour, inInclusiveRange(15, 16));
        expect(winterNoon.nextTransitionUtc, equals(winterNoon.sunsetUtc));

        final winterEvening = SolarScheduleCalculator.evaluate(
          instantUtc: DateTime.utc(2026, 12, 22, 2, 0), // 6:00 PM PST
          coordinates: oregon,
        );
        expect(winterEvening.isNight, isTrue);
        expect(
          winterEvening.nextTransitionUtc.isAfter(winterEvening.evaluatedAtUtc),
          isTrue,
        );

        // Jun 21, 2026 (summer solstice): Salem OR is PDT (UTC-7)
        // Sunrise ~5:25 AM PDT (~12:25 UTC), Sunset ~9:02 PM PDT (~04:02 UTC next day)
        final summerEvening = SolarScheduleCalculator.evaluate(
          instantUtc: DateTime.utc(
            2026,
            6,
            22,
            2,
            0,
          ), // 7:00 PM PDT (still daylight!)
          coordinates: oregon,
        );
        expect(summerEvening.isNight, isFalse);

        final summerLateNight = SolarScheduleCalculator.evaluate(
          instantUtc: DateTime.utc(2026, 6, 22, 5, 30), // 10:30 PM PDT (night!)
          coordinates: oregon,
        );
        expect(summerLateNight.isNight, isTrue);
      },
    );

    test(
      'resolves IANA timezone centroids and UTC-offset fallback without GPS',
      () {
        final la = SolarScheduleCalculator.resolveCoordinates(
          ianaTimeZone: 'America/Los_Angeles',
        );
        expect(la.latitude, closeTo(44.94, 0.1));

        final ny = SolarScheduleCalculator.resolveCoordinates(
          ianaTimeZone: 'America/New_York',
        );
        expect(ny.longitude, closeTo(-74.0, 0.5));

        final fallback = SolarScheduleCalculator.resolveCoordinates(
          ianaTimeZone: 'Unknown/Zone',
          utcOffset: const Duration(hours: -6),
        );
        expect(fallback.longitude, closeTo(-90.0, 0.1));
      },
    );
  });

  group('CivicDesignTokens WCAG 2.2 AAA Contrast Proof', () {
    void verifyPaletteAaa(String name, CivicColorPalette p) {
      test('$name clears >= 7.0:1 text and >= 4.5:1 non-text contrast', () {
        expect(
          CivicDesignTokens.contrastRatio(p.inkPrimary, p.bgPage),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.inkPrimary, p.bgSurface),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.inkPrimary, p.bgSubtle),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.inkSecondary, p.bgPage),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.inkSecondary, p.bgSurface),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.inkSecondary, p.bgSubtle),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.accentPrimary, p.bgPage),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.accentPrimary, p.bgSurface),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.accentOnPrimary, p.accentPrimary),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.ruleInk, p.ruleBg),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.judgeInk, p.judgeBg),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.courtInk, p.courtBg),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.localInk, p.localBg),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.focusRing, p.bgSurface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.accentPrimary, p.bgSubtle),
          greaterThanOrEqualTo(7.0),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.borderDefault, p.bgSurface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          CivicDesignTokens.contrastRatio(p.borderDefault, p.bgSubtle),
          greaterThanOrEqualTo(4.5),
        );
      });
    }

    verifyPaletteAaa('Light ("Courthouse Stone")', CivicDesignTokens.light);
    verifyPaletteAaa('Dark ("Courthouse Night")', CivicDesignTokens.dark);
  });
}
