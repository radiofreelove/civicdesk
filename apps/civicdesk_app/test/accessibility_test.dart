import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:civicdesk_app/main.dart';
import 'package:civicdesk_app/ui/core/theme/theme_controller.dart';
import 'package:civicdesk_app/ui/core/widgets/external_link_launcher.dart';
import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CivicRegistryBundle _loadLiveBundle() {
  final file = File('assets/registry_bundle.json');
  final decoded = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  return CivicRegistryBundle.fromJson(decoded);
}

Future<void> _expectAllAccessibilityGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  late CivicRegistryBundle bundle;

  setUpAll(() {
    bundle = _loadLiveBundle();
  });

  group('Flutter Accessibility Guidelines (WCAG Light & Dark)', () {
    for (final mode in [ThemePreference.light, ThemePreference.dark]) {
      for (final route in [
        '/',
        '/bridges',
        '/open',
        '/workflow/us-or-family-core',
        '/workflow/us-or-safety-options',
        '/helpers',
        '/about',
      ]) {
        testWidgets(
          'meets tap-target, labeled-target, and text-contrast guidelines on $route (${mode.wireValue})',
          (tester) async {
            await tester.binding.setSurfaceSize(const Size(900, 900));
            addTearDown(() => tester.binding.setSurfaceSize(null));

            final semantics = tester.ensureSemantics();
            try {
              final themeController = CivicThemeController(
                observeLifecycle: false,
              )..setPreference(mode);
              addTearDown(themeController.dispose);

              await tester.pumpWidget(
                CivicDeskApp(
                  bundle: bundle,
                  themeController: themeController,
                  launcher: CivicExternalLauncher(handler: (_) async => true),
                  asOfOverride: '2026-12-03',
                  initialLocation: route,
                ),
              );
              await tester.pumpAndSettle();

              await _expectAllAccessibilityGuidelines(tester);
            } finally {
              semantics.dispose();
            }
          },
        );
      }

      testWidgets(
        'meets accessibility guidelines on TriageScreen question, Action Pass, ClockCard, and expanded drawers (${mode.wireValue})',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(900, 1200));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final semantics = tester.ensureSemantics();
          try {
            final themeController = CivicThemeController(
              observeLifecycle: false,
            )..setPreference(mode);
            addTearDown(themeController.dispose);

            await tester.pumpWidget(
              CivicDeskApp(
                bundle: bundle,
                themeController: themeController,
                launcher: CivicExternalLauncher(handler: (_) async => true),
                asOfOverride: '2026-12-03',
                initialLocation: '/workflow/us-or-renters-core',
              ),
            );
            await tester.pumpAndSettle();

            // Layer 0 question step
            await _expectAllAccessibilityGuidelines(tester);

            // Advance to Layer 1 Action Pass with computable clock (nonpayment eviction notice)
            await tester.tap(
              find.byKey(
                const Key('triage-option-renter_issue-eviction_notice'),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(
              find.byKey(const Key('triage-option-notice_type-nonpayment')),
            );
            await tester.pumpAndSettle();
            await tester.tap(
              find.byKey(const Key('triage-option-has_benefit_letter-yes')),
            );
            await tester.pumpAndSettle();

            // Verify single semantic checkbox node and >=48dp touch target on mail toggle
            final mailFinder = find.byKey(const Key('clock-mail-toggle-0'));
            await tester.ensureVisible(mailFinder);
            await tester.pumpAndSettle();
            expect(
              tester.getSize(mailFinder).height,
              greaterThanOrEqualTo(48.0),
            );
            final mailSemanticsBefore = tester.getSemantics(mailFinder);
            expect(
              mailSemanticsBefore,
              matchesSemantics(
                label: 'Sent by mail, adds 3 days',
                hasCheckedState: true,
                isChecked: false,
                hasTapAction: true,
                hasFocusAction: true,
                isFocusable: true,
              ),
            );
            await tester.tap(mailFinder);
            await tester.pumpAndSettle();
            expect(
              tester.getSemantics(mailFinder),
              matchesSemantics(
                label: 'Sent by mail, adds 3 days',
                hasCheckedState: true,
                isChecked: true,
                hasTapAction: true,
                hasFocusAction: true,
                isFocusable: true,
              ),
            );

            await _expectAllAccessibilityGuidelines(tester);

            // Expand Layer 2 Legal Proof Drawer and verify guidelines
            final legalDrawer = find.byKey(const Key('legal-proof-drawer'));
            final listScrollable = find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            );
            await tester.scrollUntilVisible(
              legalDrawer,
              250,
              scrollable: listScrollable.last,
            );
            await tester.tap(legalDrawer);
            await tester.pumpAndSettle();
            await _expectAllAccessibilityGuidelines(tester);
          } finally {
            semantics.dispose();
          }
        },
      );
    }
  });

  group('WCAG 2.2 Semantic Contracts, High Contrast & Narrow Reflow', () {
    testWidgets(
      'BrandHomeButton preserves SemanticsAction.tap, Bridges & Safety tabs expose selected state',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final semantics = tester.ensureSemantics();
        try {
          final themeController = CivicThemeController(observeLifecycle: false);
          addTearDown(themeController.dispose);

          await tester.pumpWidget(
            CivicDeskApp(
              bundle: bundle,
              themeController: themeController,
              launcher: CivicExternalLauncher(handler: (_) async => true),
              asOfOverride: '2026-12-03',
              initialLocation: '/bridges',
            ),
          );
          await tester.pumpAndSettle();

          // Critical #1 regression check: brand home button must remain tappable & labeled
          final brandNode = tester.getSemantics(
            find.byKey(const Key('brand-home-btn')),
          );
          expect(
            brandNode,
            matchesSemantics(
              label: 'CivicDesk home',
              isButton: true,
              hasTapAction: true,
              hasFocusAction: true,
              isFocusable: true,
            ),
          );

          // Critical #2 regression check: Bridges filter chip exposes selected state
          final allFilter = find.byKey(const Key('bridge-filter-all'));
          expect(
            tester.getSemantics(allFilter).flagsCollection.isSelected,
            Tristate.isTrue,
          );
          final liheapFilter = find.byKey(const Key('bridge-filter-liheap'));
          expect(
            tester.getSemantics(liheapFilter).flagsCollection.isSelected,
            Tristate.isFalse,
          );
          await tester.tap(liheapFilter);
          await tester.pumpAndSettle();
          expect(
            tester.getSemantics(liheapFilter).flagsCollection.isSelected,
            Tristate.isTrue,
          );
          expect(
            tester.getSemantics(allFilter).flagsCollection.isSelected,
            Tristate.isFalse,
          );

          // Navigate home via brand button, open Safety route, check SegmentedButton toggle & guidelines
          await tester.tap(find.byKey(const Key('brand-home-btn')));
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const Key('topic-tile-us-or-safety-options')),
          );
          await tester.pumpAndSettle();

          final stayLockSegment = find.descendant(
            of: find.byKey(const Key('safety-segment-safety_goal')),
            matching: find.text('Stay and change locks'),
          );
          expect(stayLockSegment, findsOneWidget);
          await tester.tap(stayLockSegment);
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Ask your landlord in writing'),
            findsOneWidget,
          );
          await _expectAllAccessibilityGuidelines(tester);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'ThemeSwitcher bottom sheet & compact nav menu pass guidelines and 320dp @ 200% text scale reflow',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(() {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          return tester.binding.setSurfaceSize(null);
        });

        final semantics = tester.ensureSemantics();
        try {
          final themeController = CivicThemeController(observeLifecycle: false);
          addTearDown(themeController.dispose);

          await tester.pumpWidget(
            CivicDeskApp(
              bundle: bundle,
              themeController: themeController,
              launcher: CivicExternalLauncher(handler: (_) async => true),
              asOfOverride: '2026-12-03',
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Open ThemeSwitcher sheet at 320dp + 200% text scale
          await tester.tap(find.byKey(const Key('theme-switcher-trigger')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('theme-sheet-close-btn')),
            findsOneWidget,
          );
          await _expectAllAccessibilityGuidelines(tester);

          // Dismiss via explicit Close button
          await tester.tap(find.byKey(const Key('theme-sheet-close-btn')));
          await tester.pumpAndSettle();

          // Open compact navigation menu sheet (zero 2D horizontal scrolling)
          await tester.tap(find.byKey(const Key('compact-nav-menu-btn')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Navigation'), findsOneWidget);
          await _expectAllAccessibilityGuidelines(tester);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'OS High Contrast Light & Dark and desktop TargetPlatform.linux meet guidelines',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(highContrast: true);
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
          return tester.binding.setSurfaceSize(null);
        });

        final semantics = tester.ensureSemantics();
        try {
          for (final mode in [ThemePreference.light, ThemePreference.dark]) {
            final themeController = CivicThemeController(
              observeLifecycle: false,
            )..setPreference(mode);
            addTearDown(themeController.dispose);

            await tester.pumpWidget(
              CivicDeskApp(
                bundle: bundle,
                themeController: themeController,
                launcher: CivicExternalLauncher(handler: (_) async => true),
                asOfOverride: '2026-12-03',
                initialLocation: '/bridges',
              ),
            );
            await tester.pumpAndSettle();

            await _expectAllAccessibilityGuidelines(tester);
          }
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'PacketPrepSection expanded drawer and OpenRulesScreen drift log satisfy WCAG target and contrast guidelines',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final semantics = tester.ensureSemantics();
        try {
          final themeController = CivicThemeController(observeLifecycle: false);
          addTearDown(themeController.dispose);

          await tester.pumpWidget(
            CivicDeskApp(
              bundle: bundle,
              themeController: themeController,
              launcher: CivicExternalLauncher(handler: (_) async => true),
              asOfOverride: '2026-12-03',
              initialLocation: '/open',
            ),
          );
          await tester.pumpAndSettle();
          await _expectAllAccessibilityGuidelines(tester);

          await tester.tap(find.byKey(const Key('brand-home-btn')));
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const Key('topic-tile-us-or-safety-options')),
          );
          await tester.pumpAndSettle();

          final endLeaseSegment = find.descendant(
            of: find.byKey(const Key('safety-segment-safety_goal')),
            matching: find.text('End lease early'),
          );
          await tester.tap(endLeaseSegment);
          await tester.pumpAndSettle();

          final pktDrawer = find.byKey(const Key('packet-prep-drawer'));
          await tester.scrollUntilVisible(
            pktDrawer,
            250,
            scrollable: find
                .descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.ensureVisible(pktDrawer);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Form packet prep (optional)'));
          await tester.pumpAndSettle();
          await _expectAllAccessibilityGuidelines(tester);
        } finally {
          semantics.dispose();
        }
      },
    );
  });
}
