import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/civic_theme.dart';
import 'civic_icon.dart';

/// Visual Proof & Oververification Shield strip showing:
/// 1. Legally sufficient proofs (`proofRequired` + `proofAnyOf` OR-groups)
/// 2. Common oververification protections ("What they should NOT demand")
class ProofStrip extends StatelessWidget {
  const ProofStrip({required this.criteria, this.headingLevel = 2, super.key});

  final List<RuleCriterion> criteria;
  final int headingLevel;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final requiredProofs = <String, ProofChip>{};
    final anyOfGroups = <List<ProofChip>>[];
    final oververifications = <({String cite, String text})>[];

    for (final c in criteria) {
      for (final p in c.verification.proofRequired) {
        requiredProofs.putIfAbsent(p.id, () => p);
      }
      final anyOf = c.verification.proofAnyOf;
      if (anyOf != null && anyOf.isNotEmpty) {
        anyOfGroups.add(anyOf);
      }
      final over = c.verification.commonOververification;
      if (over != null && over.trim().isNotEmpty) {
        oververifications.add((cite: c.cite, text: over));
      }
    }

    if (requiredProofs.isEmpty &&
        anyOfGroups.isEmpty &&
        oververifications.isEmpty) {
      return const SizedBox.shrink();
    }

    final nestedHeadingLevel = (headingLevel + 1).clamp(1, 6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (requiredProofs.isNotEmpty) ...[
          Semantics(
            header: true,
            headingLevel: headingLevel,
            child: Text(
              'What the law requires you to bring',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final chip in requiredProofs.values)
                _proofChip(palette, chip),
            ],
          ),
        ],
        for (final group in anyOfGroups) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: palette.isHighContrast
                ? BorderRadius.circular(CivicDesignTokens.radiusSm)
                : const BorderRadius.horizontal(
                    right: Radius.circular(CivicDesignTokens.radiusSm),
                  ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.bgSubtle,
                border: palette.isHighContrast
                    ? Border.all(color: palette.borderStrong, width: 2.0)
                    : Border(
                        left: BorderSide(
                          color: palette.borderDefault,
                          width: CivicDesignTokens.tileTopRuleWidth,
                        ),
                      ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      headingLevel: requiredProofs.isNotEmpty
                          ? nestedHeadingLevel
                          : headingLevel,
                      child: Text(
                        'Bring any 1 of these:',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final chip in group)
                          _proofChip(palette, chip, onSubtle: true),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (oververifications.isNotEmpty) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: palette.isHighContrast
                ? BorderRadius.circular(CivicDesignTokens.radiusSm)
                : const BorderRadius.horizontal(
                    right: Radius.circular(CivicDesignTokens.radiusSm),
                  ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.judgeBg,
                border: palette.isHighContrast
                    ? Border.all(color: palette.borderStrong, width: 2.0)
                    : Border(
                        left: BorderSide(
                          color: palette.judgeBorder,
                          width: CivicDesignTokens.accentBarWidth,
                        ),
                      ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CivicIcon('shield', size: 18, color: palette.judgeInk),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Semantics(
                            header: true,
                            headingLevel: headingLevel,
                            child: Text(
                              'Common extras they should NOT demand',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: palette.judgeInk,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final item in oververifications)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '• ${item.text} (${item.cite})',
                          style: TextStyle(
                            fontSize: 15,
                            color: palette.judgeInk,
                            height: 1.45,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _proofChip(
    CivicPaletteExtension palette,
    ProofChip chip, {
    bool onSubtle = false,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onSubtle ? palette.bgSurface : palette.bgSubtle,
        borderRadius: BorderRadius.circular(CivicDesignTokens.radiusSm),
        border: Border.all(
          color: palette.isHighContrast
              ? palette.borderStrong
              : palette.borderSubtle,
          width: palette.isHighContrast ? 2.0 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CivicIcon(
              chip.icon.wireValue,
              size: 17,
              color: palette.accentPrimary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                chip.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.inkPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
