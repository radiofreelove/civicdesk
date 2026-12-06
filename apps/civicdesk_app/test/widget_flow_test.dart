import 'dart:convert';
import 'dart:io';

import 'package:civicdesk_app/data/packet_file_exporter.dart';
import 'package:civicdesk_app/data/vault_memory_store.dart';
import 'package:civicdesk_app/main.dart';
import 'package:civicdesk_app/ui/core/theme/civic_theme.dart';
import 'package:civicdesk_app/ui/core/theme/theme_controller.dart';
import 'package:civicdesk_app/ui/core/widgets/action_pass_card.dart';
import 'package:civicdesk_app/ui/core/widgets/clock_card.dart';
import 'package:civicdesk_app/ui/core/widgets/external_link_launcher.dart';
import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Captures files handed to the OS save / share sheet without platform channels.
class _FakePacketFileExporter extends PacketFileExporter {
  final List<ExportFile> saved = [];

  @override
  Future<bool> saveFiles(List<ExportFile> files) async {
    saved.addAll(files);
    return true;
  }

  @override
  Future<Uint8List?> pickBundleFile() async => null;
}

CivicRegistryBundle _loadLiveBundle() {
  final file = File('assets/registry_bundle.json');
  final decoded = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  return CivicRegistryBundle.fromJson(decoded);
}

void main() {
  late CivicRegistryBundle bundle;

  setUpAll(() {
    bundle = _loadLiveBundle();
  });

  group('CivicDesk Flutter 3.50 End-to-End Resident Flows', () {
    testWidgets(
      'Renter eviction triage, Action Pass, split ORS 174.120 / USPS calendar advisories, and Legal Proof Drawer',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final launchedUris = <Uri>[];
        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(
              handler: (uri) async {
                launchedUris.add(uri);
                return true;
              },
            ),
            asOfOverride: '2026-12-03',
          ),
        );
        await tester.pumpAndSettle();

        // Neutral front door must NEVER display Quick Exit
        expect(find.byKey(const Key('quick-exit-bar')), findsNothing);
        expect(find.text('Get clear next steps.'), findsOneWidget);

        // Step 1: Open Renters & Housing
        await tester.tap(
          find.byKey(const Key('topic-tile-us-or-renters-core')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('quick-exit-bar')), findsNothing);
        expect(find.text('Question 1 of 2'), findsNothing);
        expect(find.text('Step 1 of 2'), findsNothing);

        // Step 2: Eviction notice -> Unpaid rent notice -> Yes, have letter
        await tester.tap(
          find.byKey(const Key('triage-option-renter_issue-eviction_notice')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Question 2 of 3'), findsOneWidget);
        expect(find.text('Step 2 of 2'), findsNothing);

        await tester.tap(
          find.byKey(const Key('triage-option-notice_type-nonpayment')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Question 3 of 3'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('triage-option-has_benefit_letter-yes')),
        );
        await tester.pumpAndSettle();

        // Action Pass assertions
        expect(
          find.textContaining('save letter for fee waiver if sued'),
          findsOneWidget,
        );
        expect(find.text('Court summons'), findsOneWidget);
        expect(find.byKey(const Key('scenario-change-btn')), findsOneWidget);
        expect(
          find.text('With your benefit letter, you can also:'),
          findsNothing,
        );

        // ORS 174.120 Friday-after-Thanksgiving advisory (2026-11-17 + 10d = Fri Nov 27, 2026)
        final dateInput = find.byKey(const Key('clock-date-input-0'));
        await tester.ensureVisible(dateInput);
        await tester.enterText(dateInput, '2026-11-17');
        await tester.pump();
        expect(
          find.text('Notice date → Fri, Nov 27, 2026'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('clock-preview-0')),
            matching: find.textContaining('Fri, Nov 27, 2026'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('ORS 174.120'), findsOneWidget);

        // USPS Columbus Day advisory when Mailed (+3d) is checked (2026-09-29 + 13d = Mon, Oct 12, 2026)
        await tester.enterText(dateInput, '2026-09-29');
        await tester.pump();
        final mailToggle = find.byKey(const Key('clock-mail-toggle-0'));
        await tester.ensureVisible(mailToggle);
        await tester.tap(mailToggle);
        await tester.pump();
        expect(
          find.text('Notice date → Mon, Oct 12, 2026'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('clock-preview-0')),
            matching: find.textContaining('Mon, Oct 12, 2026'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('USPS'), findsOneWidget);

        // Expand Layer 2 Legal Proof Drawer and verify ORS 90.394(2) citation + folded bridge button
        final legalDrawer = find.byKey(const Key('legal-proof-drawer'));
        await tester.scrollUntilVisible(
          legalDrawer,
          300,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                ),
              )
              .first,
        );
        await tester.tap(legalDrawer);
        await tester.pumpAndSettle();
        expect(find.textContaining('ORS 90.394(2)'), findsWidgets);
        expect(
          find.byKey(const Key('unlock-bridge-or-court-fee-waiver')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Quick Exit is strictly scoped to safety_sensitive workflows, switches RAM segmented options, and exits to weather.gov on Shift x3',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final launchedUris = <Uri>[];
        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(
              handler: (uri) async {
                launchedUris.add(uri);
                return true;
              },
            ),
            asOfOverride: '2026-12-03',
          ),
        );
        await tester.pumpAndSettle();

        // Open Lease & Safety (safety_sensitive: true)
        await tester.tap(
          find.byKey(const Key('topic-tile-us-or-safety-options')),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('quick-exit-bar')), findsOneWidget);
        expect(find.text('Exit this page'), findsOneWidget);
        // Default branch 0 is $0 2-year FAPA restraining order
        expect(
          find.textContaining('File \$0 FAPA petition at circuit court'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('unlock-bridge-or-fapa-housing-support-shield')),
          findsOneWidget,
        );

        // Switch RAM-only branch to "Stay and change locks"
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('safety-segment-safety_goal')),
            matching: find.text('Stay and change locks'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'Ask your landlord in writing for a prompt lock change',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Request given → Promptly (the law sets no fixed day count)',
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('clock-date-input-0')), findsNothing);

        // Triple-Shift immediately wipes back to neutral front door & opens weather.gov
        for (var i = 0; i < 3; i++) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        }
        await tester.pumpAndSettle();

        expect(find.text('Get clear next steps.'), findsOneWidget);
        expect(find.byKey(const Key('quick-exit-bar')), findsNothing);
        expect(launchedUris.any((u) => u.host == 'www.weather.gov'), isTrue);
      },
    );

    testWidgets(
      'Family Court triage resolves 30-day response clock and fee waiver bridge without Quick Exit',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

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

        await tester.tap(
          find.byKey(const Key('topic-tile-us-or-family-core')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('quick-exit-bar')), findsNothing);
        expect(find.text('Lease & Safety'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('triage-option-family_issue-served_papers')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('triage-option-has_benefit_letter-yes')),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('File Response in 30 days'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Submit waiver form with Response'),
          findsOneWidget,
        );
        expect(
          find.text('With your benefit letter, you can also:'),
          findsNothing,
        );
        final legalDrawer = find.byKey(const Key('legal-proof-drawer'));
        await tester.ensureVisible(legalDrawer);
        await tester.pumpAndSettle();
        await tester.tap(legalDrawer);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('unlock-bridge-or-court-fee-waiver')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Bridges proof filtering, ThemeSwitcher Dark/Solar Auto, and light-paper flyer preview + white QR quiet zone in Dark Mode',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final themeController = CivicThemeController(
          clock: () => DateTime.utc(2026, 12, 16, 3, 0), // Evening PST -> Night
          overrideCoordinates: JurisdictionRegistry.oregon.solarCentroid,
          observeLifecycle: false,
        );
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

        // Open Bridges & filter by LIHEAP and Protective order (FAPA)
        await tester.tap(find.byKey(const Key('topic-tile-bridges')));
        await tester.pumpAndSettle();
        expect(find.text('Showing all 10 legal bridges.'), findsOneWidget);

        await tester.tap(find.byKey(const Key('bridge-filter-liheap')));
        await tester.pumpAndSettle();
        expect(
          find.text('LIHEAP (heat) unlocks 1 of 10 legal bridges.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('bridge-card-fed-renter-weatherization')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('bridge-filter-protective_order')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Protective order (FAPA) unlocks 1 of 10 legal bridges.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('bridge-card-or-fapa-housing-support-shield')),
          findsOneWidget,
        );

        // Switch theme to Solar Auto (night -> ThemeMode.dark)
        await tester.tap(find.byKey(const Key('theme-switcher-trigger')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('theme-option-solar')));
        await tester.pumpAndSettle();
        expect(themeController.themeMode, ThemeMode.dark);
        expect(find.text('Theme: Solar'), findsOneWidget);

        // Navigate to Helpers and verify QR quiet zone & flyer preview stay pure #FFFFFF in Dark Mode
        await tester.tap(find.text('Helpers'));
        await tester.pumpAndSettle();

        final qrContainer = tester.widget<Container>(
          find.byKey(const Key('qr-quiet-zone-box')),
        );
        final qrDecoration = qrContainer.decoration! as BoxDecoration;
        expect(qrDecoration.color, const Color(0xFFFFFFFF));

        expect(
          find.text('Oregon court facilitators & Licensed Paralegals'),
          findsOneWidget,
        );

        final flyerFinder = find.byKey(const Key('helper-flyer-preview'));
        await tester.scrollUntilVisible(
          flyerFinder,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                ),
              )
              .first,
        );
        final flyerBox = tester.widget<DecoratedBox>(flyerFinder);
        final flyerDecoration = flyerBox.decoration as BoxDecoration;
        expect(flyerDecoration.color, const Color(0xFFFFFFFF));
      },
    );

    testWidgets(
      'Benefits denial syncs both 10-day and 90-day deadlines from one Notice date input; ID records hides conditional toggle on DMV option',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(handler: (_) async => true),
            asOfOverride: '2026-12-03',
            initialLocation: '/workflow/us-or-benefits-core',
          ),
        );
        await tester.pumpAndSettle();

        // Scope note points SNAP renewals to Oregon ONE
        expect(find.textContaining('SNAP periodic reports'), findsOneWidget);
        expect(find.text('Step 1 of 2'), findsNothing);

        await tester.tap(
          find.byKey(const Key('triage-option-situation-denial')),
        );
        await tester.pumpAndSettle();

        // Single Notice date input drives both 10-day and 90-day previews
        expect(find.byKey(const Key('clock-date-input-0')), findsOneWidget);
        expect(find.byKey(const Key('clock-date-input-1')), findsNothing);
        await tester.enterText(
          find.byKey(const Key('clock-date-input-0')),
          '2026-12-01',
        );
        await tester.pump();
        expect(find.text('Notice date → Fri, Dec 11, 2026'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('clock-preview-0')),
            matching: find.textContaining('+10 days'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('clock-preview-1')),
            matching: find.textContaining('+90 days'),
          ),
          findsOneWidget,
        );
        expect(find.text('Copy 10-day .ics'), findsOneWidget);
        expect(find.text('Copy 90-day .ics'), findsOneWidget);

        // Navigate home, open Name & ID, and verify conditional 2-tier SegmentedButtons
        await tester.tap(find.byKey(const Key('brand-home-btn')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('topic-tile-us-or-id-records-core')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('safety-segment-id_goal')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('safety-segment-has_benefit_letter')),
          findsOneWidget,
        );

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('safety-segment-id_goal')),
            matching: find.text('DMV sex marker only'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('safety-segment-has_benefit_letter')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('safety-hidden-note-has_benefit_letter')),
          findsOneWidget,
        );
        expect(
          find.textContaining('self-select M, F, or X'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '320dp narrow viewport at 200% text scale renders without layout overflow',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(() {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          return tester.binding.setSurfaceSize(null);
        });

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

        // Navigate into safety route at 320dp + 200% text scale
        final safetyTile = find.byKey(
          const Key('topic-tile-us-or-safety-options'),
        );
        await tester.scrollUntilVisible(
          safetyTile,
          150,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.ensureVisible(safetyTile);
        await tester.pumpAndSettle();
        await tester.tap(safetyTile);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('quick-exit-bar')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PacketPrepSection enforces OOTS minimal disclosure, generates %PDF-1.7 offline, and wipes VaultMemoryStore on Quick Exit; OpenRulesScreen shows drift log',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        VaultMemoryStore.instance.wipe();
        addTearDown(() => VaultMemoryStore.instance.wipe());

        final launchedUris = <Uri>[];
        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(
              handler: (uri) async {
                launchedUris.add(uri);
                return true;
              },
            ),
            asOfOverride: '2026-12-03',
          ),
        );
        await tester.pumpAndSettle();

        // Enter Family Court served_papers + benefit letter -> fee waiver packet
        await tester.tap(find.byKey(const Key('topic-tile-us-or-family-core')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('triage-option-family_issue-served_papers')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('triage-option-has_benefit_letter-yes')),
        );
        await tester.pumpAndSettle();

        final drawer = find.byKey(const Key('packet-prep-drawer'));
        await tester.scrollUntilVisible(
          drawer,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(drawer);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Form packet prep (optional)'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('withheld-field-monthly_gross_wages')),
          findsOneWidget,
        );
        final nameField = find.byKey(
          const Key('vault-input-applicant_full_name'),
        );
        await tester.ensureVisible(nameField);
        await tester.enterText(nameField, 'Alex Rivera');
        await tester.pumpAndSettle();
        expect(
          VaultMemoryStore.instance.facts['applicant_full_name'],
          equals('Alex Rivera'),
        );
        // Item 15: official AcroForm PDF shows live per-line preview respecting withholding
        expect(
          find.byKey(const Key('packet-preview-applicant_full_name')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('packet-preview-monthly_gross_wages')),
          findsNothing,
        );

        final pdfBtn = find.byKey(const Key('generate-offline-pdf-btn'));
        await tester.scrollUntilVisible(
          pdfBtn,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(pdfBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Download prep sheet + blank court form'),
          findsOneWidget,
        );
        final fakeExporter = _FakePacketFileExporter();
        final previousExporter = PacketFileExporter.instance;
        PacketFileExporter.instance = fakeExporter;
        addTearDown(() => PacketFileExporter.instance = previousExporter);
        await tester.runAsync(() async {
          await tester.tap(pdfBtn);
          for (var i = 0; i < 50 && fakeExporter.saved.isEmpty; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
        });
        await tester.pumpAndSettle();
        // Prep sheet + untouched, SHA-checked blank OJD form are both saved.
        expect(fakeExporter.saved.length, equals(2));
        expect(
          fakeExporter.saved.first.name,
          equals('or-ojd-fee-waiver-prep-sheet.pdf'),
        );
        expect(
          latin1.decode(fakeExporter.saved.first.bytes),
          isNot(contains('/AcroForm')),
        );
        expect(
          fakeExporter.saved.last.name,
          equals('Gen-FeeWaiver-Applic-Decl.pdf'),
        );
        expect(
          find.byKey(const Key('packet-save-status')),
          findsOneWidget,
        );

        // Switch to Safety route & trigger Quick Exit -> VaultMemoryStore wiped clean
        await tester.tap(find.byKey(const Key('brand-home-btn')));
        await tester.pumpAndSettle();
        final safetyTile = find.byKey(
          const Key('topic-tile-us-or-safety-options'),
        );
        await tester.scrollUntilVisible(
          safetyTile,
          150,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(safetyTile);
        await tester.pumpAndSettle();
        await tester.tap(safetyTile);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quick-exit-button')));
        await tester.pumpAndSettle();

        expect(VaultMemoryStore.instance.facts, isEmpty);
        expect(launchedUris.any((u) => u.host == 'www.weather.gov'), isTrue);

        // Open Rules screen renders Verified agency & counter drift log
        await tester.tap(find.text('Open rules'));
        await tester.pumpAndSettle();
        final driftHeading = find.text('Verified agency & counter drift log');
        await tester.scrollUntilVisible(
          driftHeading,
          300,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(driftHeading, findsOneWidget);
      },
    );

    testWidgets(
      'Deposit past deadline promotes small-claims lead step and Change returns to Step-2 gate',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(
              handler: (_) async => true,
            ),
            asOfOverride: '2026-12-04',
          ),
        );
        await tester.pumpAndSettle();

        // Item 4: chain line visible on HomeScreen
        expect(
          find.text(
            'Reuse one benefit letter to skip repeat checks and ask for fee waivers.',
          ),
          findsOneWidget,
        );

        // Navigate Housing Court -> Security deposit -> Have benefit letter
        await tester.tap(find.byKey(const Key('topic-tile-us-or-renters-core')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('triage-option-renter_issue-deposit')));
        await tester.pumpAndSettle();
        expect(find.text('Question 2 of 2'), findsOneWidget);
        await tester.tap(find.byKey(const Key('triage-option-has_benefit_letter-yes')));
        await tester.pumpAndSettle();

        // Item 2: unified pass purpose line (no "Step 2 of 2 done" prefix) + mixed rule types subline
        expect(
          find.text('Your pass checklist: print or show at the counter.'),
          findsOneWidget,
        );
        expect(find.textContaining('Step 2 of 2 done'), findsNothing);
        expect(find.text('Mixed rule types'), findsOneWidget);
        expect(
          find.text('Steps below: Case-by-case · Set by law.'),
          findsOneWidget,
        );

        // Item 6: entering keys-returned date > 31 days ago flags past deadline & promotes Step 2
        final dateField = find.byKey(const Key('clock-date-input-0'));
        await tester.scrollUntilVisible(
          dateField,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.enterText(dateField, '2026-10-01');
        await tester.pumpAndSettle();

        expect(find.textContaining('Deadline passed:'), findsOneWidget);
        expect(find.text('Start here (deadline passed)'), findsOneWidget);

        // Item 16: tapping Change rewinds to Question 2 gate, not topic index
        final changeBtn = find.byKey(const Key('scenario-change-btn'));
        await tester.scrollUntilVisible(
          changeBtn,
          -250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(changeBtn);
        await tester.pumpAndSettle();
        await tester.tap(changeBtn);
        await tester.pumpAndSettle();

        expect(find.text('Question 2 of 2'), findsOneWidget);
      },
    );

    testWidgets(
      'QC continuity & parity: PacketPrepSection scopes benefit-deeming toggle, deduplicates citations, renders fields once, and lib/ contains zero retired/RAM-jargon copy',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        VaultMemoryStore.instance.wipe();
        addTearDown(() => VaultMemoryStore.instance.wipe());

        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(handler: (_) async => true),
            asOfOverride: '2026-12-04',
            initialLocation: '/workflow/us-or-safety-options',
          ),
        );
        await tester.pumpAndSettle();

        // Select End lease early -> or-tenant-90-453-release
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('safety-segment-safety_goal')),
            matching: find.text('End lease early'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Clears when app closes'),
          findsOneWidget,
        );
        expect(find.textContaining('RAM only'), findsNothing);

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

        // No benefit-deeming checkbox on ORS 90.453 tenant notice; single citation heading
        expect(find.byKey(const Key('packet-deeming-toggle')), findsNothing);
        expect(
          find.text('14-Day Survivor Lease Release Notice (ORS 90.453; ORS 90.456)'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('optional-field-protected_household_members')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('vault-input-protected_household_members')),
          findsOneWidget,
        );

        // Unchecking optional Include toggle removes input while keeping toggle row
        final optToggle = find.byKey(
          const Key('optional-field-protected_household_members'),
        );
        await tester.scrollUntilVisible(
          optToggle,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(optToggle);
        await tester.pumpAndSettle();
        await tester.tap(optToggle);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('vault-input-protected_household_members')),
          findsNothing,
        );
        expect(optToggle, findsOneWidget);

        // Family Court fee waiver (or-ojd-fee-waiver) DOES render benefit-deeming toggle & single citation
        await tester.tap(find.byKey(const Key('brand-home-btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('topic-tile-us-or-family-core')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('triage-option-family_issue-served_papers')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('triage-option-has_benefit_letter-yes')),
        );
        await tester.pumpAndSettle();

        final famPkt = find.byKey(const Key('packet-prep-drawer'));
        await tester.scrollUntilVisible(
          famPkt,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(famPkt);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Form packet prep (optional)'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('packet-deeming-toggle')), findsOneWidget);
        expect(
          find.text(
            'Oregon Court Fee Deferral or Waiver Packet (ORS 21.682; ORS 21.685)',
          ),
          findsOneWidget,
        );

        // Source-level guarantee across apps/civicdesk_app/lib: zero retired authority or RAM-jargon strings
        final libFiles = Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'));
        for (final file in libFiles) {
          final src = file.readAsStringSync();
          expect(src, isNot(contains('Varies by step')), reason: file.path);
          expect(
            src,
            isNot(contains('Look at the label on each step below')),
            reason: file.path,
          );
          expect(src, isNot(contains('RAM only')), reason: file.path);
          expect(src, isNot(contains('browser RAM')), reason: file.path);
        }
      },
    );

    testWidgets(
      'PR 3A: internal sequence-note subpath opens target branch directly and Quick Exit resets session theme',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final themeController = CivicThemeController(observeLifecycle: false)
          ..setPreference(ThemePreference.dark);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(handler: (_) async => true),
            asOfOverride: '2026-12-04',
            initialLocation: '/workflow/us-or-renters-core?path=eviction_notice/nonpayment/no',
          ),
        );
        await tester.pumpAndSettle();

        // Opened directly on Nonpayment Action Pass via subpath query parameter
        expect(
          find.text('Your pass checklist: print or show at the counter.'),
          findsOneWidget,
        );
        // Tap sequence_note "Court summons" -> navigates to /workflow/us-or-renters-core?path=eviction_court (Question 2 of 2)
        final summonsLink = find.text('Court summons');
        await tester.scrollUntilVisible(
          summonsLink,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(summonsLink);
        await tester.pumpAndSettle();
        await tester.tap(summonsLink);
        await tester.pumpAndSettle();
        expect(find.text('Question 2 of 2'), findsOneWidget);

        // Navigate to safety workflow and verify Quick Exit resets themeController to ThemePreference.system
        await tester.tap(find.byKey(const Key('triage-back-btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('triage-back-btn')));
        await tester.pumpAndSettle();
        final safetyTile = find.byKey(
          const Key('topic-tile-us-or-safety-options'),
        );
        await tester.scrollUntilVisible(
          safetyTile,
          150,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(safetyTile);
        await tester.pumpAndSettle();
        await tester.tap(safetyTile);
        await tester.pumpAndSettle();
        expect(themeController.preference, equals(ThemePreference.dark));
        await tester.tap(find.byKey(const Key('quick-exit-button')));
        await tester.pumpAndSettle();
        expect(themeController.preference, equals(ThemePreference.system));
      },
    );

    testWidgets(
      'PR 3B: RAM-only state switcher toggles OR -> WA -> UT topics & bridges with >=48dp targets and resets on Quick Exit',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(handler: (_) async => true),
            asOfOverride: '2026-12-04',
          ),
        );
        await tester.pumpAndSettle();

        final orChip = find.byKey(const Key('state-chip-or'));
        final waChip = find.byKey(const Key('state-chip-wa'));
        final utChip = find.byKey(const Key('state-chip-ut'));
        expect(orChip, findsOneWidget);
        expect(waChip, findsOneWidget);
        expect(utChip, findsOneWidget);
        expect(tester.getSize(waChip).height, greaterThanOrEqualTo(48));

        // Default state is Oregon
        expect(find.textContaining('Oregon laws checked'), findsOneWidget);
        expect(find.byKey(const Key('topic-tile-us-or-renters-core')), findsOneWidget);

        // Switch to Washington -> WA topics & WA GR 34 / Apple Health bridges
        await tester.tap(waChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('Washington laws checked'), findsOneWidget);
        expect(find.byKey(const Key('topic-tile-us-wa-renters-core')), findsOneWidget);

        await tester.tap(find.text('Bridges'));
        await tester.pumpAndSettle();
        expect(find.text('Apple Health / Medicaid'), findsOneWidget);
        expect(find.text('OHP / Medicaid'), findsNothing);
        final waBridgeCard = find.byKey(
          const Key('bridge-card-wa-gr34-fee-waiver'),
        );
        await tester.scrollUntilVisible(
          waBridgeCard,
          180,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(waBridgeCard, findsOneWidget);
        expect(
          find.textContaining('Mandatory Washington GR 34 court fee'),
          findsOneWidget,
        );

        // Return to Topics, switch to Utah -> UT topics & Utah safety workflow Quick Exit resets back to Oregon
        await tester.tap(find.text('Topics'));
        await tester.pumpAndSettle();
        await tester.tap(utChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('Utah laws checked'), findsOneWidget);
        final utSafetyTile = find.byKey(const Key('topic-tile-us-ut-safety-options'));
        await tester.scrollUntilVisible(
          utSafetyTile,
          150,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(utSafetyTile);
        await tester.pumpAndSettle();
        await tester.tap(utSafetyTile);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quick-exit-button')));
        await tester.pumpAndSettle();
        expect(themeController.activeJurisdiction.code, equals('us-or'));
        expect(find.textContaining('Oregon laws checked'), findsOneWidget);
      },
    );

    testWidgets(
      'PR 3C: bilingual cover-slip toggle, AboutScreen rebuild note card, and OpenRulesScreen attestation spec button',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final launchedUrls = <String>[];
        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            launcher: CivicExternalLauncher(
              handler: (uri) async {
                launchedUrls.add(uri.toString());
                return true;
              },
            ),
            asOfOverride: '2026-12-04',
          ),
        );
        await tester.pumpAndSettle();

        // 1. OpenRulesScreen -> Attestation spec (/v1/attestations/index.json)
        await tester.tap(find.text('Open rules'));
        await tester.pumpAndSettle();
        final attBtn = find.byKey(const Key('open-attestations-btn'));
        expect(attBtn, findsOneWidget);
        await tester.tap(attBtn);
        await tester.pumpAndSettle();
        expect(
          launchedUrls.last,
          contains('/v1/attestations/index.json'),
        );

        // 2. AboutScreen -> Why we rebuilt & public changelog (/about/rebuild/)
        await tester.tap(find.text('About'));
        await tester.pumpAndSettle();
        final rebuildBtn = find.byKey(const Key('open-rebuild-note-btn'));
        await tester.scrollUntilVisible(
          rebuildBtn,
          150,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(rebuildBtn);
        await tester.pumpAndSettle();
        expect(launchedUrls.last, contains('/about/rebuild/'));

        // 3. ActionPassCard -> Español / Bilingual cover slip toggle
        await tester.tap(find.text('Topics'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('topic-tile-us-or-family-core')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('triage-option-family_issue-served_papers')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('triage-option-has_benefit_letter-yes')),
        );
        await tester.pumpAndSettle();

        final coverDrawer = find.byKey(const Key('cover-slip-drawer'));
        await tester.ensureVisible(coverDrawer);
        await tester.pumpAndSettle();
        await tester.tap(coverDrawer);
        await tester.pumpAndSettle();
        expect(find.textContaining('To Whom It May Concern'), findsNothing);
        expect(find.textContaining('appeal or hearing rights'), findsNothing);

        final bilingualToggle = find.byKey(
          const Key('toggle-bilingual-slip-btn'),
        );
        await tester.ensureVisible(bilingualToggle);
        await tester.pumpAndSettle();
        await tester.tap(bilingualToggle);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Hoja de presentación legal bilingüe / Bilingual legal cover slip:',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Español (resumen):'),
          findsOneWidget,
        );
        expect(find.textContaining('apelación o audiencia'), findsNothing);
        expect(
          find.textContaining('N.º de caso o ID / Case or ID #:'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Cover slip parity: ActionPassCard and BridgesScreen unify Spanish summary and enforce passport stay safety guard',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(handler: (_) async => true),
            asOfOverride: '2026-12-04',
            initialLocation:
                '/workflow/us-or-renters-core?path=eviction_notice/nonpayment/yes',
          ),
        );
        await tester.pumpAndSettle();

        final coverDrawer = find.byKey(const Key('cover-slip-drawer'));
        await tester.scrollUntilVisible(
          coverDrawer,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(coverDrawer);
        await tester.pumpAndSettle();
        await tester.tap(coverDrawer);
        await tester.pumpAndSettle();

        expect(find.textContaining('To Whom It May Concern'), findsNothing);
        expect(find.textContaining('appeal or hearing rights'), findsNothing);
        expect(
          find.textContaining(
            'Under ORS 90.394(2), 90.395(2)–(3), and Or Laws 2026, ch 23 § 3 (SB 1523, eff. June 5, 2026), nonpayment notices require 10/13 days (+3d mailed), ORS 105.136 attached, no late fees, check acceptance, and dismissal on rent or rent-aid tender.',
          ),
          findsOneWidget,
        );

        final toggleBtn = find.byKey(const Key('toggle-bilingual-slip-btn'));
        await tester.ensureVisible(toggleBtn);
        await tester.pumpAndSettle();
        await tester.tap(toggleBtn);
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'Español (resumen): Presento este aviso o solicitud por escrito conforme a',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('apelación o audiencia'), findsNothing);

        // Passport safety guard on live /workflow/us-or-id-records-core
        await tester.tap(find.byKey(const Key('brand-home-btn')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('topic-tile-us-or-id-records-core')),
        );
        await tester.pumpAndSettle();

        final idCoverDrawer = find.byKey(const Key('cover-slip-drawer'));
        await tester.scrollUntilVisible(
          idCoverDrawer,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(idCoverDrawer);
        await tester.pumpAndSettle();
        await tester.tap(idCoverDrawer);
        await tester.pumpAndSettle();
        final idToggle = find.byKey(const Key('toggle-bilingual-slip-btn'));
        await tester.ensureVisible(idToggle);
        await tester.pumpAndSettle();
        await tester.tap(idToggle);
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'Aviso sobre pasaportes: No envíe por correo un pasaporte vigente con marcador de sexo actualizado o marcador X; los pasaportes existentes siguen siendo válidos hasta su vencimiento.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('conforme a EO 14168'), findsNothing);

        // BridgesScreen unified cover slip
        await tester.tap(find.text('Bridges'));
        await tester.pumpAndSettle();
        final bridgeSlip = find.byKey(
          const Key('bridge-cover-slip-or-court-fee-waiver'),
        );
        await tester.scrollUntilVisible(
          bridgeSlip,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(bridgeSlip);
        await tester.pumpAndSettle();
        await tester.tap(bridgeSlip);
        await tester.pumpAndSettle();
        final bridgeToggle = find.byKey(
          const Key('toggle-bilingual-bridge-slip-or-court-fee-waiver'),
        );
        await tester.ensureVisible(bridgeToggle);
        await tester.pumpAndSettle();
        await tester.tap(bridgeToggle);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Hoja de presentación legal bilingüe / Bilingual legal cover slip:',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Español (resumen): Presento este aviso o solicitud por escrito conforme a',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('N.º de caso o ID / Case or ID #:'),
          findsOneWidget,
        );
        expect(find.textContaining('apelación o audiencia'), findsNothing);

        // Direct fed_passport_orr_stay criterion check
        const orrPassportCrit = RuleCriterion(
          id: 'fed_passport_orr_stay',
          authorityLayer: AuthorityLayer.courtOrder,
          cite: 'EO 14168; Trump v. Orr, No. 25A319',
          sourceUrl:
              'https://travel.state.gov/en/passports/renew-replace/change-correct-passport.html',
          sourceRetrieved: '2026-12-04',
          decisionMode: DecisionMode.inCourt,
          discretion: null,
          verification: CriterionVerification(
            factRef: 'ssa_identity_record',
            legallySufficient: 'Use Form SS-5.',
            proofRequired: [],
            commonOververification: null,
          ),
          when: <String, Object?>{},
          actionStep: ActionStep(
            order: 1,
            label: 'Keep existing passport until expiration',
            feeLabel: 'Rule in court',
            channels: [ChannelId.online],
            coverSlipNote: 'Do not mail an unexpired updated/X passport.',
          ),
        );
        const orrWf = RuleWorkflow(
          workflowId: 'us-or-orr-stay-test',
          homeOrder: 1,
          domain: DomainId.courtsAndRecords,
          jurisdiction: 'us-or',
          jurisdictionLabel: 'Oregon',
          slug: 'or/id-records',
          title: 'ID Roadmap',
          shortTitle: 'Name & ID',
          homeCue: 'Orders',
          summaryLine: 'Summary',
          icon: IconName.idCard,
          safetySensitive: true,
          effectiveFrom: '2026-01-01',
          effectiveTo: null,
          lastVerified: '2026-12-04',
          triageQuestions: [],
          criteria: [orrPassportCrit],
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: CivicTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ActionPassCard(
                  workflow: orrWf,
                  evaluation: evaluateWorkflow(
                    orrWf,
                    const <String, String>{},
                    '2026-12-04',
                    const <String, LegalBridge>{},
                  ),
                  launcher: CivicExternalLauncher(handler: (_) async => true),
                  onOpenBridge: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('cover-slip-drawer')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('toggle-bilingual-slip-btn')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'Español (resumen): Aviso sobre pasaportes: No envíe por correo un pasaporte vigente con marcador de sexo actualizado o marcador X; los pasaportes existentes siguen siendo válidos hasta su vencimiento.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('conforme a EO 14168'), findsNothing);
      },
    );

    testWidgets(
      'PacketPrepSection privacy: disables passphrase autofill, scopes export filenames by safetySensitive, clears passphrase on wipe, and uses Prep sheet heading',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        VaultMemoryStore.instance.wipe();
        addTearDown(() => VaultMemoryStore.instance.wipe());

        final fakeExporter = _FakePacketFileExporter();
        final previousExporter = PacketFileExporter.instance;
        PacketFileExporter.instance = fakeExporter;
        addTearDown(() => PacketFileExporter.instance = previousExporter);

        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(handler: (_) async => true),
            asOfOverride: '2026-12-04',
            initialLocation: '/workflow/us-or-family-core?path=served_papers/yes',
          ),
        );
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

        expect(
          find.text('Prep sheet: copy each line onto the court form'),
          findsOneWidget,
        );
        expect(
          find.text('Packet preview (included fields only)'),
          findsNothing,
        );

        final bundleDrawer = find.byKey(const Key('civicbundle-drawer'));
        await tester.scrollUntilVisible(
          bundleDrawer,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(bundleDrawer);
        await tester.pumpAndSettle();
        await tester.tap(bundleDrawer);
        await tester.pumpAndSettle();

        final passFinder = find.byKey(const Key('civicbundle-passphrase'));
        await tester.ensureVisible(passFinder);
        await tester.pumpAndSettle();
        final passField = tester.widget<TextField>(passFinder);
        expect(passField.autofillHints, isNull);
        expect(passField.enableSuggestions, isFalse);
        expect(passField.autocorrect, isFalse);
        expect(passField.enableIMEPersonalizedLearning, isFalse);

        await tester.enterText(passFinder, 'correct horse battery');
        await tester.pump();
        final exportBtn = find.byKey(const Key('civicbundle-export-btn'));
        await tester.ensureVisible(exportBtn);
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await tester.tap(exportBtn);
          for (var i = 0; i < 600 && fakeExporter.saved.isEmpty; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 25));
          }
        });
        await tester.pumpAndSettle();
        expect(fakeExporter.saved.length, equals(1));
        expect(
          fakeExporter.saved.single.name,
          equals('civicdesk-vault.civicbundle'),
        );

        // Entering a passphrase then tapping Wipe entered facts clears _passCtrl
        await tester.enterText(passFinder, 'wipe-me-passphrase');
        await tester.pump();
        final wipeBtn = find.byKey(const Key('wipe-vault-btn'));
        await tester.ensureVisible(wipeBtn);
        await tester.pumpAndSettle();
        await tester.tap(wipeBtn);
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(passFinder).controller!.text, isEmpty);

        // Safety-sensitive workflow exports to generic backup.civicbundle
        fakeExporter.saved.clear();
        await tester.tap(find.byKey(const Key('brand-home-btn')));
        await tester.pumpAndSettle();
        final safetyTile = find.byKey(
          const Key('topic-tile-us-or-safety-options'),
        );
        await tester.scrollUntilVisible(
          safetyTile,
          150,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(safetyTile);
        await tester.pumpAndSettle();
        await tester.tap(safetyTile);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('safety-segment-safety_goal')),
            matching: find.text('End lease early'),
          ),
        );
        await tester.pumpAndSettle();

        final safetyPkt = find.byKey(const Key('packet-prep-drawer'));
        await tester.scrollUntilVisible(
          safetyPkt,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(safetyPkt);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Form packet prep (optional)'));
        await tester.pumpAndSettle();
        final safetyBundleDrawer = find.byKey(const Key('civicbundle-drawer'));
        await tester.scrollUntilVisible(
          safetyBundleDrawer,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(safetyBundleDrawer);
        await tester.pumpAndSettle();
        await tester.tap(safetyBundleDrawer);
        await tester.pumpAndSettle();
        final safetyPassFinder = find.byKey(const Key('civicbundle-passphrase'));
        await tester.ensureVisible(safetyPassFinder);
        await tester.pumpAndSettle();
        await tester.enterText(safetyPassFinder, 'correct horse battery');
        await tester.pump();
        final safetyExportBtn = find.byKey(
          const Key('civicbundle-export-btn'),
        );
        await tester.ensureVisible(safetyExportBtn);
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await tester.tap(safetyExportBtn);
          for (var i = 0; i < 600 && fakeExporter.saved.isEmpty; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 25));
          }
        });
        await tester.pumpAndSettle();
        expect(fakeExporter.saved.length, equals(1));
        expect(fakeExporter.saved.single.name, equals('backup.civicbundle'));
      },
    );

    testWidgets(
      'State switchers on BridgesScreen and HelpersScreen, state-scoped flyer URLs, UnifiedClockCard past deadlines, ProofDrawer discretion/mismatch links, OpenRulesScreen labels, and ThemeSwitcher copy',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final launchedUrls = <String>[];
        final themeController = CivicThemeController(observeLifecycle: false);
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          CivicDeskApp(
            bundle: bundle,
            themeController: themeController,
            launcher: CivicExternalLauncher(
              handler: (uri) async {
                launchedUrls.add(uri.toString());
                return true;
              },
            ),
            asOfOverride: '2026-12-04',
            initialLocation: '/bridges',
          ),
        );
        await tester.pumpAndSettle();

        // 1. State switcher on BridgesScreen
        expect(find.byKey(const Key('state-chip-or')), findsOneWidget);
        expect(find.byKey(const Key('state-chip-wa')), findsOneWidget);
        expect(find.byKey(const Key('state-chip-ut')), findsOneWidget);
        await tester.tap(find.byKey(const Key('state-chip-wa')));
        await tester.pumpAndSettle();
        final waBridgeCard = find.byKey(
          const Key('bridge-card-wa-gr34-fee-waiver'),
        );
        await tester.scrollUntilVisible(
          waBridgeCard,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(waBridgeCard, findsOneWidget);

        // 2. State switcher, state-scoped flyer URLs, and plain-language copy on HelpersScreen
        await tester.tap(find.text('Helpers'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('state-chip-wa')), findsOneWidget);
        await tester.tap(find.byKey(const Key('open-flyer-btn')));
        await tester.pumpAndSettle();
        expect(launchedUrls.last, endsWith('/wa/helpers/flyer/'));

        await tester.tap(find.byKey(const Key('state-chip-ut')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('open-flyer-btn')));
        await tester.pumpAndSettle();
        expect(launchedUrls.last, endsWith('/ut/helpers/flyer/'));

        final flyerPreview = find.byKey(const Key('helper-flyer-preview'));
        await tester.scrollUntilVisible(
          flyerPreview,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('or ask to waive court fees.'),
          findsOneWidget,
        );

        // 3. OpenRulesScreen maps snake_case verificationMechanism to plain language
        await tester.tap(find.text('Open rules'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Official award letter'), findsWidgets);
        final writtenNoticeFinder = find.textContaining('Written notice');
        await tester.scrollUntilVisible(
          writtenNoticeFinder,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(writtenNoticeFinder, findsWidgets);
        expect(find.textContaining('official_award_letter'), findsNothing);
        expect(find.textContaining('electronic_data_match'), findsNothing);
        expect(find.textContaining('written_notice'), findsNothing);
        expect(find.textContaining('court_order'), findsNothing);
        expect(find.textContaining('signed_credential'), findsNothing);

        // 4. ThemeSwitcher drops internal theme codenames
        await tester.tap(find.byKey(const Key('theme-switcher-trigger')));
        await tester.pumpAndSettle();
        expect(
          find.text('High-contrast light background for bright light.'),
          findsOneWidget,
        );
        expect(
          find.text('Low-glare dark background for dim rooms.'),
          findsOneWidget,
        );
        expect(find.textContaining('Courthouse Stone'), findsNothing);
        expect(find.textContaining('Deep Marine'), findsNothing);
        await tester.tap(find.byKey(const Key('theme-sheet-close-btn')));
        await tester.pumpAndSettle();

        // 5. ProofDrawer Discretion, Key rule, and safety-aware mismatch links
        await tester.tap(find.text('Topics'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('state-chip-or')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('topic-tile-us-or-renters-core')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('triage-option-renter_issue-deposit')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('triage-option-has_benefit_letter-yes')),
        );
        await tester.pumpAndSettle();

        final depositProofDrawer = find.byKey(const Key('legal-proof-drawer'));
        await tester.scrollUntilVisible(
          depositProofDrawer,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(depositProofDrawer);
        await tester.pumpAndSettle();
        await tester.tap(depositProofDrawer);
        await tester.pumpAndSettle();
        expect(find.textContaining('Discretion:'), findsWidgets);
        expect(find.textContaining('Key rule:'), findsWidgets);
        expect(find.textContaining('Guardrail:'), findsNothing);

        launchedUrls.clear();
        final emailBtn = find.byKey(const Key('report-mismatch-email-btn'));
        await tester.scrollUntilVisible(
          emailBtn,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(emailBtn);
        await tester.pumpAndSettle();
        await tester.tap(emailBtn);
        await tester.pumpAndSettle();
        expect(launchedUrls.last, startsWith('mailto:editor@civicdesk.net?'));
        expect(launchedUrls.last, contains('us-or-renters-core'));

        final githubBtn = find.byKey(const Key('report-mismatch-github-btn'));
        await tester.ensureVisible(githubBtn);
        await tester.pumpAndSettle();
        await tester.tap(githubBtn);
        await tester.pumpAndSettle();
        expect(launchedUrls.last, contains('workflow=us-or-renters-core'));

        // Safety-sensitive workflow omits workflow/page/citation from mismatch links
        await tester.tap(find.byKey(const Key('brand-home-btn')));
        await tester.pumpAndSettle();
        final safetyTile = find.byKey(
          const Key('topic-tile-us-or-safety-options'),
        );
        await tester.scrollUntilVisible(
          safetyTile,
          150,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(safetyTile);
        await tester.pumpAndSettle();
        await tester.tap(safetyTile);
        await tester.pumpAndSettle();

        final safetyProofDrawer = find.byKey(const Key('legal-proof-drawer'));
        await tester.scrollUntilVisible(
          safetyProofDrawer,
          250,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(safetyProofDrawer);
        await tester.pumpAndSettle();
        await tester.tap(safetyProofDrawer);
        await tester.pumpAndSettle();

        launchedUrls.clear();
        final safetyEmailBtn = find.byKey(
          const Key('report-mismatch-email-btn'),
        );
        await tester.scrollUntilVisible(
          safetyEmailBtn,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(safetyEmailBtn);
        await tester.pumpAndSettle();
        await tester.tap(safetyEmailBtn);
        await tester.pumpAndSettle();
        expect(launchedUrls.last, startsWith('mailto:editor@civicdesk.net?'));
        expect(launchedUrls.last, isNot(contains('us-or-safety-options')));
        expect(launchedUrls.last, isNot(contains('Page%3A')));

        final safetyGithubBtn = find.byKey(
          const Key('report-mismatch-github-btn'),
        );
        await tester.ensureVisible(safetyGithubBtn);
        await tester.pumpAndSettle();
        await tester.tap(safetyGithubBtn);
        await tester.pumpAndSettle();
        expect(
          launchedUrls.last,
          equals(
            'https://github.com/radiofreelove/civicdesk/issues/new?template=rule-mismatch.yml',
          ),
        );

        // 6. UnifiedClockCard isPast / pastDeadlineNote parity
        int? reportedLeadStep;
        await tester.pumpWidget(
          MaterialApp(
            theme: CivicTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: UnifiedClockCard(
                  clocks: const [
                    RuleClock(
                      days: 10,
                      unit: ClockUnit.calendar,
                      trigger: ClockTrigger.noticeDate,
                      startLabel: 'Notice date',
                      deadlineLabel: '10 days',
                      afterLabel: 'After 10 days',
                      consequence: 'Continue benefits',
                      icsTitle: '10-day deadline',
                      pastDeadlineNote: 'Request late hearing.',
                      pastLeadStep: 2,
                    ),
                    RuleClock(
                      days: 90,
                      unit: ClockUnit.calendar,
                      trigger: ClockTrigger.noticeDate,
                      startLabel: 'Notice date',
                      deadlineLabel: '90 days',
                      afterLabel: 'After 90 days',
                      consequence: 'Hearing cutoff',
                      icsTitle: '90-day deadline',
                    ),
                  ],
                  workflowTitle: 'Benefits',
                  workflowId: 'us-or-benefits-core',
                  dateLabel: 'Notice date',
                  onPastLeadStepChanged: (step) => reportedLeadStep = step,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final now = DateTime.now();
        final pastDate = DateTime(now.year, now.month, now.day).subtract(
          const Duration(days: 30),
        );
        await tester.enterText(
          find.byKey(const Key('clock-date-input-0')),
          formatIsoDate(pastDate),
        );
        await tester.pumpAndSettle();
        expect(reportedLeadStep, equals(2));
        expect(find.textContaining('(passed)'), findsOneWidget);
        expect(
          find.textContaining('Deadline passed:'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Request late hearing.'),
          findsOneWidget,
        );
      },
    );
  });
}
