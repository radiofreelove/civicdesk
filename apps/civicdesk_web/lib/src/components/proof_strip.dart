import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'icon_svg.dart';

/// Displays required proof chips and grouped `or` acceptable-proof choices.
class ProofStrip extends StatelessComponent {
  const ProofStrip({
    required this.proofRequired,
    required this.proofChoiceGroups,
    super.key,
  });

  final List<ProofChip> proofRequired;
  final List<List<ProofChip>> proofChoiceGroups;

  @override
  Component build(BuildContext context) {
    if (proofRequired.isEmpty && proofChoiceGroups.isEmpty) {
      return const Component.empty();
    }

    return div(classes: 'cd-pass-section', [
      const p(classes: 'cd-section-label', [Component.text('Required proof')]),
      div(classes: 'cd-proof-row', [
        for (var i = 0; i < proofRequired.length; i++) ...[
          if (i > 0) const span(classes: 'cd-or-sep', [RawText('&middot;')]),
          _chip(proofRequired[i]),
        ],
        for (var g = 0; g < proofChoiceGroups.length; g++) ...[
          if (proofRequired.isNotEmpty || g > 0)
            const span(classes: 'cd-or-sep', [Component.text('Plus 1 of:')]),
          div(
            classes: 'cd-proof-choice-group',
            attributes: {
              'role': 'group',
              'aria-label': 'Choose one acceptable proof',
            },
            [
              for (var i = 0; i < proofChoiceGroups[g].length; i++) ...[
                if (i > 0)
                  const span(classes: 'cd-or-sep', [Component.text('or')]),
                _chip(proofChoiceGroups[g][i]),
              ],
            ],
          ),
        ],
      ]),
    ]);
  }

  Component _chip(ProofChip chip) => span(classes: 'cd-proof-chip', [
    IconSvg(chip.icon.wireValue, small: true),
    span([Component.text(chip.label)]),
  ]);
}
