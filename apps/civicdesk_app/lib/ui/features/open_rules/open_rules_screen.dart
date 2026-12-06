import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/civic_theme.dart';
import '../../core/widgets/civic_icon.dart';
import '../../core/widgets/external_link_launcher.dart';

/// Open Rules inspector displaying compiled Searchlight metadata, Authoritative
/// Fact Catalog (zero PII), and Cross-Program Concept Reconciliation Maps.
class OpenRulesScreen extends StatelessWidget {
  const OpenRulesScreen({
    required this.bundle,
    required this.launcher,
    super.key,
  });

  final CivicRegistryBundle bundle;
  final CivicExternalLauncher launcher;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    const steward = JurisdictionRegistry.steward;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            'Open rules & facts',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${bundle.workflows.length} active workflows · ${bundle.bridges.length} '
          'legal bridges · ${bundle.conformanceCasesPassed} executable conformance '
          'tests passed · Bundle ${bundle.registryDigest}.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: palette.inkSecondary),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => launcher.openUrl(
                context,
                '${steward.siteOrigin}/v1/index.json',
              ),
              icon: CivicIcon(
                'external',
                size: 17,
                color: palette.accentPrimary,
              ),
              label: const Text('JSON API'),
            ),
            OutlinedButton.icon(
              onPressed: () => launcher.openUrl(context, steward.repoUrl),
              icon: CivicIcon('book', size: 17, color: palette.accentPrimary),
              label: const Text('Source repository'),
            ),
            OutlinedButton.icon(
              key: const Key('open-attestations-btn'),
              onPressed: () => launcher.openUrl(
                context,
                '${steward.siteOrigin}/v1/attestations/index.json',
              ),
              icon: CivicIcon(
                'shield',
                size: 17,
                color: palette.accentPrimary,
              ),
              label: const Text('Attestation spec'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          headingLevel: 2,
          child: Text(
            'Authoritative fact catalog (zero PII)',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 10),
        for (final fact in bundle.facts) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    headingLevel: 3,
                    child: Text(
                      fact.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Owner: ${fact.authoritativeSource.agency} · '
                    'Volatility: ${fact.volatility.displayLabel}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${fact.plainDescription} (${_formatVerificationMechanism(fact.verificationMechanism)})',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Correction path: ${fact.correctionProcess.summary}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 12),
        Semantics(
          header: true,
          headingLevel: 2,
          child: Text(
            'Cross-program concept maps',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 10),
        for (final concept in bundle.concepts) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    headingLevel: 3,
                    child: Text(
                      concept.label,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    concept.summary,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  for (final prog in concept.programs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ClipRRect(
                        borderRadius: palette.isHighContrast
                            ? BorderRadius.circular(CivicDesignTokens.radiusSm)
                            : const BorderRadius.horizontal(
                                right: Radius.circular(
                                  CivicDesignTokens.radiusSm,
                                ),
                              ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.bgSubtle,
                            border: palette.isHighContrast
                                ? Border.all(
                                    color: palette.borderStrong,
                                    width: 2.0,
                                  )
                                : Border(
                                    left: BorderSide(
                                      color: palette.accentPrimary,
                                      width: CivicDesignTokens.tileTopRuleWidth,
                                    ),
                                  ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  headingLevel: 4,
                                  child: Text(
                                    '${prog.programName} (${prog.cite})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  prog.definition,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (bundle.driftEntries.isNotEmpty) ...[
          const SizedBox(height: 12),
          Semantics(
            header: true,
            headingLevel: 2,
            child: Text(
              'Verified agency & counter drift log',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 10),
          for (final entry in bundle.driftEntries) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      headingLevel: 3,
                      child: Text(
                        '${entry.actorType.label}: ${entry.actorLabel}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${entry.observedDate} · ${entry.resolutionStatus.label} · Test ${entry.conformanceTestCase}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Observed: ${entry.observedPractice}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Law (${entry.cite}): ${entry.legalRequirement}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Resolution: ${entry.resolutionSummary}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  static String _formatVerificationMechanism(String raw) => switch (raw) {
    'electronic_data_match' => 'Electronic agency match',
    'official_award_letter' => 'Official award letter',
    'certified_copy' => 'Certified copy',
    'court_order' => 'Court order',
    'self_attestation' => 'Self-attestation',
    'signed_credential' => 'Signed credential',
    'written_notice' => 'Written notice',
    _ => raw
        .split('_')
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              part == raw.split('_').firstWhere((p) => p.isNotEmpty, orElse: () => '')
              ? '${part[0].toUpperCase()}${part.substring(1)}'
              : part,
        )
        .join(' '),
  };
}
