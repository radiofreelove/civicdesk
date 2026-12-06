import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/civic_theme.dart';
import '../../core/widgets/authority_pill.dart';
import '../../core/widgets/civic_icon.dart';
import '../../core/widgets/external_link_launcher.dart';
import '../../core/widgets/state_switcher_bar.dart';

/// Filterable Rung 5 (proof reuse) and Rung 6 (automatic data match) Legal
/// Bridges screen powered directly by [findUnlockedBridgesByProofs].
class BridgesScreen extends StatefulWidget {
  const BridgesScreen({
    required this.bundle,
    required this.launcher,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.onSelectJurisdiction,
    this.highlightedBridgeId,
    this.asOfOverride,
    super.key,
  });

  final CivicRegistryBundle bundle;
  final CivicExternalLauncher launcher;
  final JurisdictionConfig jurisdiction;
  final ValueChanged<JurisdictionConfig>? onSelectJurisdiction;
  final String? highlightedBridgeId;
  final String? asOfOverride;

  @override
  State<BridgesScreen> createState() => _BridgesScreenState();
}

class _BridgesScreenState extends State<BridgesScreen> {
  ProofToken? _selectedProof;
  final Map<String, GlobalKey> _cardKeys = {};
  final Set<String> _bilingualBridgeIds = {};

  @override
  void initState() {
    super.initState();
    _scrollToHighlightedIfNeeded();
  }

  @override
  void didUpdateWidget(covariant BridgesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.jurisdiction.code != widget.jurisdiction.code) {
      _selectedProof = null;
      _bilingualBridgeIds.clear();
    }
    if (oldWidget.highlightedBridgeId != widget.highlightedBridgeId) {
      _scrollToHighlightedIfNeeded();
    }
  }

  void _scrollToHighlightedIfNeeded() {
    final targetId = widget.highlightedBridgeId;
    if (targetId == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final key = _cardKeys[targetId];
      final ctx = key?.currentContext;
      if (ctx != null) {
        final disableAnimations =
            MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        Scrollable.ensureVisible(
          ctx,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          alignment: 0.15,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final activeStates = widget.bundle.activeJurisdictions;
    final jurCode = widget.jurisdiction.code;
    final asOf =
        widget.asOfOverride ??
        resolveAsOfDate(jurisdiction: widget.jurisdiction);
    final availableProofs = widget.bundle.availableProofTokensForJurisdiction(
      jurCode,
    );
    final allBridges = widget.bundle.bridgesForJurisdiction(jurCode);
    final displayed = _selectedProof == null
        ? allBridges
        : findUnlockedBridgesByProofs(
            [_selectedProof!],
            allBridges,
            asOf,
            jurisdictionCode: jurCode,
          );

    final statusLine = _selectedProof == null
        ? 'Showing all ${allBridges.length} legal bridges.'
        : '${_selectedProof!.labelForJurisdiction(jurCode)} unlocks ${displayed.length} of ${allBridges.length} legal bridges.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            'Reuse one benefit letter',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'A bridge lets one document prove the same fact in another program, '
          'so you do not prove it twice. Pick a letter or order to see what it '
          'unlocks.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: palette.inkSecondary),
        ),
        if (activeStates.length > 1 && widget.onSelectJurisdiction != null) ...[
          const SizedBox(height: 14),
          StateSwitcherBar(
            activeStates: activeStates,
            selectedCode: jurCode,
            onSelectJurisdiction: widget.onSelectJurisdiction,
          ),
        ],
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.bgSubtle,
            borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
            border: Border.all(
              color: palette.interactiveBorder,
              width: palette.interactiveBorderWidth,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                _proofFilterButton(
                  palette: palette,
                  key: const Key('bridge-filter-all'),
                  label: 'All (${allBridges.length})',
                  selected: _selectedProof == null,
                  onTap: () => setState(() => _selectedProof = null),
                ),
                for (final token in availableProofs)
                  _proofFilterButton(
                    palette: palette,
                    key: Key('bridge-filter-${token.wireValue}'),
                    label: token.labelForJurisdiction(jurCode),
                    selected: _selectedProof == token,
                    onTap: () => setState(() => _selectedProof = token),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            statusLine,
            key: const Key('bridge-status-text'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: palette.inkPrimary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final bridge in displayed) ...[
          KeyedSubtree(
            key: _cardKeys.putIfAbsent(bridge.bridgeId, GlobalKey.new),
            child: _bridgeCard(
              context: context,
              palette: palette,
              bridge: bridge,
              highlighted: bridge.bridgeId == widget.highlightedBridgeId,
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _proofFilterButton({
    required CivicPaletteExtension palette,
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final fg = selected ? palette.ruleInk : palette.inkPrimary;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: TextButton(
          key: key,
          onPressed: onTap,
          style:
              TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                backgroundColor: selected
                    ? palette.bgSurface
                    : Colors.transparent,
                foregroundColor: fg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    CivicDesignTokens.radiusSm,
                  ),
                ),
              ).copyWith(
                side: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.focused)) {
                    return BorderSide(color: palette.focusRing, width: 2.5);
                  }
                  if (selected) {
                    return BorderSide(
                      color: palette.selectedBorder,
                      width: 2.0,
                    );
                  }
                  return const BorderSide(
                    color: Colors.transparent,
                    width: 1.5,
                  );
                }),
              ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                CivicIcon('check', size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bridgeCard({
    required BuildContext context,
    required CivicPaletteExtension palette,
    required LegalBridge bridge,
    required bool highlighted,
  }) {
    return Card(
      key: Key('bridge-card-${bridge.bridgeId}'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
        side: BorderSide(
          color: highlighted
              ? palette.selectedBorder
              : palette.interactiveBorder,
          width: highlighted ? 2.5 : palette.interactiveBorderWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (highlighted) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CivicIcon('spark', size: 15, color: palette.accentPrimary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Highlighted from your steps',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.ruleInk,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Semantics(
                    header: true,
                    headingLevel: 2,
                    child: Text(
                      '${bridge.fromLabel} → ${bridge.toLabel}',
                      semanticsLabel:
                          '${bridge.fromLabel} unlocks ${bridge.toLabel}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AuthorityPill(mode: bridge.decisionMode, compact: true),
                    const SizedBox(height: 2),
                    Text(
                      bridge.decisionMode.shortMeaning,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${bridge.rung == 6 ? 'Automatic agency match' : 'Counts as proof'} · ${bridge.cite}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              bridge.frictionBypassed,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (bridge.alsoRequires.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Also requires: ${bridge.alsoRequires}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (bridge.oververificationWarning != null) ...[
              const SizedBox(height: 6),
              Text(
                'Protection: ${bridge.oververificationWarning}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (bridge.statusNote != null) ...[
              const SizedBox(height: 6),
              Text(
                'Program status: ${bridge.statusNote}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final isBilingual = _bilingualBridgeIds.contains(bridge.bridgeId);
                final headingText = isBilingual
                    ? 'Hoja de presentaci\u00F3n legal biling\u00FCe / Bilingual legal cover slip:'
                    : 'Cover slip (printed law-citation sheet to attach to your form or notice):';
                final blanksText = isBilingual
                    ? 'Nombre / Name: __________________   Fecha / Date: ____________   N.\u00BA de caso o ID / Case or ID #: ______________'
                    : 'Name: ________________________   Date: ______________   Case / ID #: __________________';
                final spanishSummary =
                    'Espa\u00F1ol (resumen): Presento este aviso o solicitud por escrito conforme a ${bridge.cite}. Solicito confirmaci\u00F3n por escrito de recibo y de los pr\u00F3ximos pasos.';
                final slipBody = isBilingual
                    ? '$spanishSummary\n\nEnglish: ${bridge.coverSlipText}'
                    : bridge.coverSlipText;

                return ExpansionTile(
                  key: Key('bridge-cover-slip-${bridge.bridgeId}'),
                  tilePadding: EdgeInsets.zero,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: const Text(
                    'Legal cover slip',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (bridge.discretion case final disc?) ...[
                      Text(
                        'Decision maker (${disc.authorityHolder}): ${disc.bounds}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      headingText,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      blanksText,
                      semanticsLabel:
                          'Blank lines for your name, date, and case or ID number',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      slipBody,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: Key('copy-bridge-slip-${bridge.bridgeId}'),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: slipBody),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Copied cover slip text.'),
                              ),
                            );
                          },
                          icon: CivicIcon(
                            'copy',
                            size: 17,
                            color: palette.inkPrimary,
                          ),
                          label: const Text('Copy cover slip'),
                        ),
                        Semantics(
                          toggled: isBilingual,
                          child: OutlinedButton.icon(
                            key: Key(
                              'toggle-bilingual-bridge-slip-${bridge.bridgeId}',
                            ),
                            onPressed: () => setState(() {
                              if (!_bilingualBridgeIds.remove(bridge.bridgeId)) {
                                _bilingualBridgeIds.add(bridge.bridgeId);
                              }
                            }),
                            icon: CivicIcon(
                              'globe',
                              size: 17,
                              color: isBilingual
                                  ? palette.ruleInk
                                  : palette.inkPrimary,
                            ),
                            label: const Text('Espa\u00F1ol / Bilingual'),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      widget.launcher.openUrl(context, bridge.officialUrl),
                  icon: CivicIcon(
                    'external',
                    size: 17,
                    color: palette.accentPrimary,
                  ),
                  label: Text(bridge.officialLabel),
                ),
                TextButton.icon(
                  onPressed: () =>
                      widget.launcher.openUrl(context, bridge.sourceUrl),
                  icon: CivicIcon(
                    'book',
                    size: 17,
                    color: palette.accentPrimary,
                  ),
                  label: Text(
                    'Read legal citation',
                    semanticsLabel:
                        'Read legal citation for ${bridge.toLabel}, ${bridge.cite}',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
