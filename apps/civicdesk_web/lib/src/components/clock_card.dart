import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'icon_svg.dart';

/// Visual 3-node statutory deadline strip (`Start` -> `Deadline` -> `After`)
/// plus local RFC 5545 `.ics` calculator controls (zero network, zero storage).
class ClockStack extends StatelessComponent {
  const ClockStack({
    required this.clocks,
    required this.workflowId,
    required this.passId,
    this.jurisdictionCode = 'us-or',
    this.safetySensitive = false,
    super.key,
  });

  final List<RuleClock> clocks;
  final String workflowId;
  final String passId;
  final String jurisdictionCode;
  final bool safetySensitive;

  @override
  Component build(BuildContext context) {
    final computable = clocks
        .where((c) => c.trigger != ClockTrigger.renewalCycle)
        .toList();
    final recurring = clocks
        .where((c) => c.trigger == ClockTrigger.renewalCycle)
        .toList();

    if (computable.isEmpty && recurring.isEmpty) {
      return const Component.empty();
    }

    final canUnify =
        computable.length > 1 &&
        computable.every(
          (c) =>
              c.days > 0 &&
              c.trigger == computable.first.trigger &&
              c.alternateDays == null &&
              (c.mailExtraDays ?? 0) == 0,
        );

    return div(classes: 'cd-clock-stack', [
      if (canUnify)
        _buildUnifiedClocks(computable)
      else
        for (var idx = 0; idx < computable.length; idx++)
          _buildComputableClock(computable[idx], idx, computable.length > 1),
      for (final sched in recurring)
        div(classes: 'cd-schedule-box', [
          p([
            const strong([Component.text('Schedule:')]),
            Component.text(' ${sched.consequence}'),
          ]),
        ]),
    ]);
  }

  Component _buildUnifiedClocks(List<RuleClock> clocks) {
    final inputId = 'cd-date-$passId-shared';
    final baseLabel = clocks.first.trigger.baseDateLabel;

    return div(classes: 'cd-clock-box cd-clock-box-unified', [
      div(classes: 'cd-clock-field cd-no-print', [
        label(htmlFor: inputId, classes: 'cd-date-label', [
          Component.text(baseLabel),
        ]),
        div(classes: 'cd-tools-row', [
          input(
            id: inputId,
            type: InputType.date,
            classes: 'cd-date-input',
            attributes: {
              'data-cd-date-input': 'true',
              'data-cd-jurisdiction': jurisdictionCode,
            },
          ),
          button(
            type: ButtonType.button,
            classes: 'cd-btn cd-btn-secondary cd-btn-compact',
            attributes: {'data-cd-use-today': inputId},
            const [Component.text('Today')],
          ),
        ]),
      ]),
      const p(classes: 'cd-clock-hint cd-no-print', [
        Component.text('2-day-early calendar reminder.'),
      ]),
      for (final clk in clocks)
        div(classes: 'cd-clock-subtrack', [
          _buildTrack(clk, inputId, unifiedSubtrack: true),
          div(classes: 'cd-clock-subactions cd-no-print', [
            button(
              type: ButtonType.button,
              classes: 'cd-btn cd-btn-secondary cd-btn-compact',
              attributes: {
                'data-cd-ics-btn': 'true',
                'data-date-input': inputId,
                'data-ics-slug': workflowId,
                if (safetySensitive) 'data-ics-safety': 'true',
                'data-ics-title': clk.icsTitle,
                'data-ics-days': '${clk.days}',
                'data-ics-unit': clk.unit.wireValue,
                'data-ics-note': clk.consequence,
              },
              [
                const IconSvg('calendar', small: true),
                span([Component.text('Save ${clk.days}-day .ics')]),
              ],
            ),
          ]),
          p(
            classes: 'cd-deadline-preview',
            attributes: {
              'data-cd-deadline-preview': inputId,
              'data-ics-days': '${clk.days}',
              'data-ics-unit': clk.unit.wireValue,
              'data-past-note': ?clk.pastDeadlineNote,
              if (clk.pastLeadStep case final ls?) 'data-past-lead-step': '$ls',
              'aria-live': 'polite',
            },
            const [],
          ),
        ]),
    ]);
  }

  Component _buildTrack(
    RuleClock clk,
    String inputId, {
    bool unifiedSubtrack = false,
  }) => ol(classes: 'cd-clock-track', [
    li(classes: 'cd-clock-node', [
      const strong([Component.text('Start')]),
      Component.text(clk.startLabel),
    ]),
    li(classes: 'cd-clock-node', [
      const strong([Component.text('Deadline')]),
      span(
        attributes: {
          'data-cd-deadline-cell': inputId,
          'data-default-label': clk.deadlineLabel,
          if (unifiedSubtrack) 'data-ics-days': '${clk.days}',
        },
        [Component.text(clk.deadlineLabel)],
      ),
    ]),
    li(classes: 'cd-clock-node', [
      const strong([Component.text('After')]),
      Component.text(clk.afterLabel),
    ]),
  ]);

  Component _daysPill({
    required String inputId,
    required int days,
    required String text,
    required bool checked,
    required bool isAlternate,
  }) {
    final pillId = '$inputId-days-$days';
    return label(classes: 'cd-inline-check cd-pill', [
      input(
        id: pillId,
        type: InputType.radio,
        name: '$inputId-days',
        value: '$days',
        attributes: {
          'data-cd-days-radio': inputId,
          'data-days-label': text,
          if (isAlternate) 'data-alt': 'true',
          if (checked) 'checked': '',
        },
      ),
      span([Component.text(text)]),
    ]);
  }

  Component _buildComputableClock(RuleClock clk, int idx, bool multiClock) {
    final inputId = 'cd-date-$passId-$idx';
    if (clk.days <= 0) {
      return div(classes: 'cd-clock-box', [_buildTrack(clk, inputId)]);
    }
    final baseLabel = clk.trigger.baseDateLabel;
    final dateLabel = multiClock ? '$baseLabel (${clk.days}d)' : baseLabel;

    return div(classes: 'cd-clock-box', [
      if (multiClock)
        p(classes: 'cd-section-label', [Component.text(clk.deadlineLabel)]),
      _buildTrack(clk, inputId),
      div(classes: 'cd-clock-field cd-no-print', [
        if (clk.alternateDays case final alt?)
          // Two native radio pills (>=44px) instead of a 2-option <select>:
          // both choices stay visible and need one tap, not two.
          div(
            classes: 'cd-pill-group',
            attributes: {'role': 'radiogroup', 'aria-label': 'Notice period'},
            [
              _daysPill(
                inputId: inputId,
                days: clk.days,
                text: clk.baseOptionLabel ?? '${clk.days}-day',
                checked: true,
                isAlternate: false,
              ),
              _daysPill(
                inputId: inputId,
                days: alt.days,
                text: alt.label,
                checked: false,
                isAlternate: true,
              ),
            ],
          ),
        label(htmlFor: inputId, classes: 'cd-date-label', [
          Component.text(dateLabel),
        ]),
        div(classes: 'cd-tools-row', [
          input(
            id: inputId,
            type: InputType.date,
            classes: 'cd-date-input',
            attributes: {
              'data-cd-date-input': 'true',
              'data-cd-jurisdiction': jurisdictionCode,
              'data-ics-days': '${clk.days}',
              'data-ics-unit': clk.unit.wireValue,
            },
          ),
          if (clk.mailExtraDays case final mailExtra? when mailExtra > 0)
            label(classes: 'cd-inline-check', [
              input(
                type: InputType.checkbox,
                attributes: {
                  'data-cd-mail-extra-for': inputId,
                  'data-mail-days': '$mailExtra',
                },
              ),
              span([Component.text('Mailed (+${mailExtra}d)')]),
            ]),
          button(
            type: ButtonType.button,
            classes: 'cd-btn cd-btn-secondary cd-btn-compact',
            attributes: {'data-cd-use-today': inputId},
            const [Component.text('Today')],
          ),
          button(
            type: ButtonType.button,
            classes: 'cd-btn cd-btn-secondary cd-btn-compact',
            attributes: {
              'data-cd-ics-btn': 'true',
              'data-date-input': inputId,
              'data-ics-slug': workflowId,
              if (safetySensitive) 'data-ics-safety': 'true',
              'data-ics-title': clk.icsTitle,
              'data-ics-days': '${clk.days}',
              'data-ics-unit': clk.unit.wireValue,
              'data-ics-note': clk.consequence,
            },
            const [
              IconSvg('calendar', small: true),
              span([Component.text('Save .ics')]),
            ],
          ),
        ]),
      ]),
      const p(classes: 'cd-clock-hint cd-no-print', [
        Component.text('2-day-early calendar reminder.'),
      ]),
      p(
        classes: 'cd-deadline-preview',
        attributes: {
          'data-cd-deadline-preview': inputId,
          'data-past-note': ?clk.pastDeadlineNote,
          if (clk.pastLeadStep case final ls?) 'data-past-lead-step': '$ls',
          'aria-live': 'polite',
        },
        const [],
      ),
    ]);
  }
}
