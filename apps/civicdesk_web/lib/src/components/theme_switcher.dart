import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'icon_svg.dart';

/// Zero-storage, RAM-only header theme selector offering:
/// - `System` (default: OS `prefers-color-scheme` with zero FOUC & no-JS support)
/// - `Solar Auto` (offline NOAA sunrise/sunset from local IANA zone / jurisdiction centroid)
/// - `Light`
/// - `Dark`
///
/// Uses native `<details>` + `<summary>` + 44x44px `<button>` rows with paired
/// 24x24 icons and visible labels so it passes WCAG 2.2 AA+AAA, `html-validate`,
/// strict CSP (`style-src 'self'; script-src 'self'`), and 320px/200% zoom reflow.
class ThemeSwitcher extends StatelessComponent {
  const ThemeSwitcher({
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    super.key,
  });

  final JurisdictionConfig jurisdiction;

  @override
  Component build(BuildContext context) {
    final centroid = jurisdiction.solarCentroid;
    return details(
      classes: 'cd-theme-menu cd-no-print',
      attributes: {
        'data-cd-theme-menu': 'true',
        'data-cd-solar-lat': centroid.latitude.toStringAsFixed(4),
        'data-cd-solar-lon': centroid.longitude.toStringAsFixed(4),
      },
      [
        const summary(classes: 'cd-theme-trigger', [
          IconSvg('sunset', small: true),
          span(
            attributes: {'data-cd-theme-label': 'true'},
            [Component.text('Theme: System')],
          ),
        ]),
        div(
          classes: 'cd-theme-panel',
          attributes: {'role': 'group', 'aria-label': 'Display theme'},
          [
            _optionButton(
              value: ThemePreference.system.wireValue,
              iconName: 'monitor',
              label: 'System default',
              pressed: true,
            ),
            _optionButton(
              value: ThemePreference.solarAuto.wireValue,
              iconName: 'sunset',
              label: 'Solar Auto',
              pressed: false,
            ),
            _optionButton(
              value: ThemePreference.light.wireValue,
              iconName: 'sun',
              label: 'Light mode',
              pressed: false,
            ),
            _optionButton(
              value: ThemePreference.dark.wireValue,
              iconName: 'moon',
              label: 'Dark mode',
              pressed: false,
            ),
            const p(
              classes: 'cd-theme-status',
              attributes: {
                'data-cd-theme-status': 'true',
                'aria-live': 'polite',
              },
              [Component.text('Following device setting (not saved).')],
            ),
          ],
        ),
      ],
    );
  }

  Component _optionButton({
    required String value,
    required String iconName,
    required String label,
    required bool pressed,
  }) {
    return button(
      type: ButtonType.button,
      classes: 'cd-theme-option',
      attributes: {
        'data-cd-theme-choice': value,
        'aria-pressed': pressed ? 'true' : 'false',
      },
      [
        IconSvg(iconName, small: true),
        span([Component.text(label)]),
      ],
    );
  }
}
