import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/civic_theme.dart';
import '../../core/widgets/civic_icon.dart';
import '../../core/widgets/external_link_launcher.dart';
import '../../core/widgets/state_switcher_bar.dart';

/// Helper, Librarian & Caseworker Guide with scannable ISO/IEC 18004 QR Code
/// generated directly from [QrEncoder] in `packages/civicdesk_core`.
///
/// The QR container strictly locks to a `#FFFFFF` quiet zone with `#0F172A`
/// caption in BOTH Light and Dark themes so phone cameras always scan cleanly.
class HelpersScreen extends StatelessWidget {
  const HelpersScreen({
    required this.bundle,
    required this.launcher,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.onSelectJurisdiction,
    super.key,
  });

  final CivicRegistryBundle bundle;
  final CivicExternalLauncher launcher;
  final JurisdictionConfig jurisdiction;
  final ValueChanged<JurisdictionConfig>? onSelectJurisdiction;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final activeStates = bundle.activeJurisdictions;
    const steward = JurisdictionRegistry.steward;
    final qrSvg = QrEncoder.renderSvg(
      steward.siteOrigin,
      'QR code linking to ${steward.siteHost}',
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            'Helper & librarian guide',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Use ${steward.siteName} alongside patrons, tenants, or clients. '
          'Nothing is saved on the device, every Action Pass cites the '
          'exact statute or rule, legal bridges show how one benefit letter '
          'skips repeat checks or court fees, and safety-sensitive pages keep '
          'a sticky Exit this page bar (plus Shift × 3 quick exit).',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: palette.inkSecondary),
        ),
        if (activeStates.length > 1 && onSelectJurisdiction != null) ...[
          const SizedBox(height: 14),
          StateSwitcherBar(
            activeStates: activeStates,
            selectedCode: jurisdiction.code,
            onSelectJurisdiction: onSelectJurisdiction,
          ),
        ],
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        headingLevel: 2,
                        child: Text(
                          'Share ${steward.siteHost}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Have a resident scan this QR code to open the free, '
                        'lightweight web version (under 50 KB per page, works '
                        'without JavaScript or accounts).',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('open-flyer-btn'),
                        onPressed: () => launcher.openUrl(
                          context,
                          '${steward.siteOrigin}/${jurisdiction.slugPrefix}/helpers/flyer/',
                        ),
                        icon: CivicIcon(
                          'printer',
                          size: 17,
                          color: palette.accentPrimary,
                        ),
                        label: const Text('Open printable 1-page flyer'),
                      ),
                    ],
                  ),
                ),
                // Strictly white quiet zone in EVERY theme (Light, Dark, High Contrast)
                Semantics(
                  container: true,
                  excludeSemantics: true,
                  image: true,
                  label: 'QR code linking to ${steward.siteOrigin}',
                  child: Container(
                    key: const Key('qr-quiet-zone-box'),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFFFF),
                      borderRadius: BorderRadius.circular(
                        CivicDesignTokens.radiusMd,
                      ),
                      border: Border.all(
                        color: palette.borderStrong,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.string(
                          qrSvg,
                          width: 140,
                          height: 140,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          steward.siteHost,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  headingLevel: 2,
                  child: Text(
                    jurisdiction.facilitatorHeading,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  jurisdiction.facilitatorSummary,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (
                      var i = 0;
                      i < jurisdiction.facilitatorLinks.length;
                      i++
                    )
                      OutlinedButton.icon(
                        onPressed: () => launcher.openUrl(
                          context,
                          jurisdiction.facilitatorLinks[i].url,
                        ),
                        icon: CivicIcon(
                          i == 0 ? 'scale' : 'external',
                          size: 17,
                          color: palette.accentPrimary,
                        ),
                        label: Text(jurisdiction.facilitatorLinks[i].label),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _FlyerPreviewCard(
          bundle: bundle,
          palette: palette,
          jurisdiction: jurisdiction,
        ),
      ],
    );
  }
}

class _FlyerPreviewCard extends StatelessWidget {
  const _FlyerPreviewCard({
    required this.bundle,
    required this.palette,
    required this.jurisdiction,
  });

  final CivicRegistryBundle bundle;
  final CivicPaletteExtension palette;
  final JurisdictionConfig jurisdiction;

  @override
  Widget build(BuildContext context) {
    const light = CivicDesignTokens.light;
    final paperBg = palette.isHighContrast
        ? palette.bgSurface
        : Color(CivicDesignTokens.argbInt(light.bgSurface));
    final paperSubtle = palette.isHighContrast
        ? palette.bgSubtle
        : Color(CivicDesignTokens.argbInt(light.bgPage));
    final inkPrimary = palette.isHighContrast
        ? palette.inkPrimary
        : Color(CivicDesignTokens.argbInt(light.inkPrimary));
    final inkSecondary = palette.isHighContrast
        ? palette.inkSecondary
        : Color(CivicDesignTokens.argbInt(light.inkSecondary));
    final accentPrimary = palette.isHighContrast
        ? palette.accentPrimary
        : Color(CivicDesignTokens.argbInt(light.accentPrimary));
    final borderSubtle = palette.isHighContrast
        ? palette.borderStrong
        : Color(CivicDesignTokens.argbInt(light.borderSubtle));
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final concrete = bundle.workflows
        .where((w) => w.jurisdiction == jurisdiction.code)
        .toList();
    final medicaidLabel = ProofToken.medicaid.labelForJurisdiction(
      jurisdiction.code,
    );
    final poLabel = ProofToken.protectiveOrder.labelForJurisdiction(
      jurisdiction.code,
    );
    final bridgesSummary =
        'Use an active $medicaidLabel, SNAP, TANF, SSI, WIC, LIHEAP, MSP, or $poLabel record to skip repeat checks or ask to waive court fees.';

    Widget buildItem(
      String iconName,
      String title,
      String summary, {
      bool wide = false,
    }) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: paperSubtle,
          borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
          border: Border.all(color: borderSubtle, width: 1.0),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CivicIcon(iconName, size: 18, color: accentPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      style: TextStyle(fontSize: 14, color: inkSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return DecoratedBox(
      key: const Key('helper-flyer-preview'),
      decoration: BoxDecoration(
        color: paperBg,
        borderRadius: BorderRadius.circular(CivicDesignTokens.radiusLg),
        border: Border.all(color: accentPrimary, width: 2.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              headingLevel: 2,
              child: Text(
                'Included offline topics',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: inkPrimary),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Action passes backed by primary law. Free. Nothing saved.',
              style: TextStyle(fontSize: 14, color: inkSecondary),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoCol = constraints.maxWidth >= 544.0 && textScale < 1.5;
                if (!twoCol) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final wf in concrete) ...[
                        buildItem(
                          wf.icon.wireValue,
                          wf.shortTitle,
                          wf.summaryLine,
                        ),
                        const SizedBox(height: 10),
                      ],
                      buildItem(
                        'spark',
                        'Legal bridges (reuse one benefit letter)',
                        bridgesSummary,
                        wide: true,
                      ),
                    ],
                  );
                }

                final rows = <Widget>[];
                for (var i = 0; i < concrete.length; i += 2) {
                  final left = concrete[i];
                  final right = i + 1 < concrete.length
                      ? concrete[i + 1]
                      : null;
                  rows.add(
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: buildItem(
                              left.icon.wireValue,
                              left.shortTitle,
                              left.summaryLine,
                            ),
                          ),
                          if (right != null) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: buildItem(
                                right.icon.wireValue,
                                right.shortTitle,
                                right.summaryLine,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                  rows.add(const SizedBox(height: 10));
                }
                rows.add(
                  buildItem(
                    'spark',
                    'Legal bridges (reuse one benefit letter)',
                    bridgesSummary,
                    wide: true,
                  ),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: rows,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
