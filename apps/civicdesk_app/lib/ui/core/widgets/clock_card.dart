import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/civic_theme.dart';
import 'civic_icon.dart';

/// Offline statutory & postal deadline calculator card consuming
/// [DeadlineCalculator] (`OregonStatutoryCalendar` ORS 187.010 + ORS 174.120
/// Friday-after-Thanksgiving variance vs. `FederalPostalCalendar`) and
/// [IcsGenerator] (RFC 5545 folded `.ics` reminders).
class ClockCard extends StatefulWidget {
  const ClockCard({
    required this.clock,
    required this.workflowTitle,
    required this.workflowId,
    required this.dateLabel,
    required this.index,
    this.jurisdictionCode = 'us-or',
    this.safetySensitive = false,
    this.onPastLeadStepChanged,
    super.key,
  });

  final RuleClock clock;
  final String workflowTitle;
  final String workflowId;
  final String dateLabel;
  final int index;
  final String jurisdictionCode;
  final bool safetySensitive;
  final ValueChanged<int?>? onPastLeadStepChanged;

  @override
  State<ClockCard> createState() => _ClockCardState();
}

class _ClockCardState extends State<ClockCard> {
  final TextEditingController _dateController = TextEditingController();
  late int _selectedDays;
  bool _mailedExtra = false;
  bool _mailFocused = false;
  String? _statusMessage;
  String? _errorText;
  bool _isWarning = false;
  bool _isPastDeadline = false;
  DeadlineCalculation? _calculation;

  @override
  void initState() {
    super.initState();
    _selectedDays = widget.clock.days;
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  void _recalculate({bool validateIncomplete = false}) {
    final raw = _dateController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _calculation = null;
        _statusMessage = null;
        _errorText = null;
        _isWarning = false;
        _isPastDeadline = false;
      });
      widget.onPastLeadStepChanged?.call(null);
      return;
    }

    final parsed = _parseIsoUtc(raw);
    if (parsed == null) {
      if (!validateIncomplete && raw.length < 10) {
        setState(() {
          _calculation = null;
          _isWarning = false;
          _isPastDeadline = false;
          _errorText = null;
          _statusMessage = null;
        });
        widget.onPastLeadStepChanged?.call(null);
        return;
      }
      setState(() {
        _calculation = null;
        _isWarning = true;
        _isPastDeadline = false;
        _errorText = 'Use YYYY-MM-DD (for example 2026-12-01)';
        _statusMessage = 'Warning: Enter a valid date as YYYY-MM-DD (for example 2026-12-01).';
      });
      widget.onPastLeadStepChanged?.call(null);
      return;
    }

    if (DeadlineCalculator.isOutOfBounds(parsed)) {
      setState(() {
        _calculation = null;
        _isWarning = true;
        _isPastDeadline = false;
        _errorText = 'Must be within the past year or next 5 years';
        _statusMessage = 'Warning: Check the year: enter a start date within the past year or next 5 years.';
      });
      widget.onPastLeadStepChanged?.call(null);
      return;
    }

    final calc = DeadlineCalculator.compute(
      startDateUtc: parsed,
      baseDays: _selectedDays,
      mailExtraDays: _mailedExtra ? (widget.clock.mailExtraDays ?? 0) : 0,
      unit: widget.clock.unit,
      statutoryCalendar: DeadlineCalculator.calendarForJurisdiction(
        widget.jurisdictionCode,
      ),
    );

    final readable = formatHumanWeekdayDate(calc.targetDateUtc);
    final advisory = calc.advisoryNote != null ? ' ${calc.advisoryNote}' : '';
    final now = DateTime.now();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final pastNote = widget.clock.pastDeadlineNote;
    final isPast = pastNote != null && calc.targetDateUtc.isBefore(todayUtc);

    setState(() {
      _calculation = calc;
      _isWarning = isPast;
      _isPastDeadline = isPast;
      _errorText = null;
      _statusMessage = isPast
          ? 'Deadline passed: $readable (+${calc.totalDays} days). $pastNote$advisory'
          : 'Calculated deadline: $readable (+${calc.totalDays} days; calendar reminder alerts 2 days early in your calendar app).$advisory';
    });
    widget.onPastLeadStepChanged?.call(
      isPast ? widget.clock.pastLeadStep : null,
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final parsed = parseIsoDateUtc(_dateController.text.trim());
    final initial = parsed != null
        ? DateTime(parsed.year, parsed.month, parsed.day)
        : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1, 1, 1),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null) return;
    _dateController.text = formatIsoDate(picked);
    _recalculate(validateIncomplete: true);
  }

  void _useToday() {
    _dateController.text = formatIsoDate(DateTime.now());
    _recalculate(validateIncomplete: true);
  }

  Future<void> _copyIcsReminder() async {
    final calc = _calculation;
    if (calc == null) {
      if (_dateController.text.trim().isNotEmpty) {
        _recalculate(validateIncomplete: true);
      } else {
        setState(() {
          _isWarning = true;
          _errorText = 'Enter a start date or tap Today';
          _statusMessage = 'Warning: Enter the start date first (or tap Today) to calculate the right deadline.';
        });
      }
      return;
    }
    final ics = IcsGenerator.generateEvent(
      targetDateUtc: calc.targetDateUtc,
      title: widget.clock.icsTitle,
      note:
          '${widget.clock.deadlineLabel}: ${widget.clock.consequence} '
          '(${widget.workflowTitle}; calculated locally on CivicDesk, not legal advice).',
      uidPrefix: widget.safetySensitive ? 'reminder' : widget.workflowId,
    );
    await Clipboard.setData(ClipboardData(text: ics));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied calendar reminder (.ics) for ${formatHumanWeekdayDate(calc.targetDateUtc)} (alerts 2 days early in your calendar app).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final clock = widget.clock;
    final alt = clock.alternateDays;
    final mailExtra = clock.mailExtraDays;
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final defaultDeadlineLabel = alt != null && _selectedDays == alt.days
        ? alt.label
        : clock.deadlineLabel;
    final deadlineDisplay = _calculation != null
        ? (_isPastDeadline
              ? '${formatHumanWeekdayDate(_calculation!.targetDateUtc)} (passed)'
              : formatHumanWeekdayDate(_calculation!.targetDateUtc))
        : defaultDeadlineLabel;

    return ClipRRect(
      borderRadius: palette.isHighContrast
          ? BorderRadius.circular(CivicDesignTokens.radiusMd)
          : const BorderRadius.horizontal(
              right: Radius.circular(CivicDesignTokens.radiusMd),
            ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.bgSubtle,
          border: palette.isHighContrast
              ? Border.all(color: palette.borderStrong, width: 2.0)
              : Border(
                  left: BorderSide(
                    color: palette.accentPrimary,
                    width: CivicDesignTokens.accentBarWidth,
                  ),
                ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CivicIcon('clock', size: 20, color: palette.accentPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${clock.startLabel} → $deadlineDisplay',
                          semanticsLabel:
                              '${clock.startLabel} to $deadlineDisplay',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${clock.afterLabel}: ${clock.consequence}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (clock.days > 0) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 160,
                        maxWidth: 280,
                      ),
                      child: TextField(
                        key: Key('clock-date-input-${widget.index}'),
                        controller: _dateController,
                        onChanged: (_) => _recalculate(),
                        onSubmitted: (_) =>
                            _recalculate(validateIncomplete: true),
                        keyboardType: TextInputType.datetime,
                        decoration: InputDecoration(
                          labelText: widget.dateLabel,
                          hintText: 'YYYY-MM-DD',
                          errorText: _errorText,
                          errorMaxLines: 3,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      key: Key('clock-today-btn-${widget.index}'),
                      onPressed: _useToday,
                      icon: CivicIcon(
                        'calendar',
                        size: 17,
                        color: palette.inkPrimary,
                      ),
                      label: const Text('Today'),
                    ),
                    OutlinedButton.icon(
                      key: Key('clock-pick-btn-${widget.index}'),
                      onPressed: _pickDate,
                      icon: CivicIcon(
                        'calendar',
                        size: 17,
                        color: palette.inkPrimary,
                      ),
                      label: const Text('Pick date'),
                    ),
                  ],
                ),
                if (alt != null || (mailExtra != null && mailExtra > 0)) ...[
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final verticalSegments =
                          constraints.maxWidth < 420 || textScale >= 1.5;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (alt != null)
                            SegmentedButton<int>(
                              key: Key('clock-days-toggle-${widget.index}'),
                              direction: verticalSegments
                                  ? Axis.vertical
                                  : Axis.horizontal,
                              segments: [
                                ButtonSegment<int>(
                                  value: clock.days,
                                  label: Text(
                                    clock.baseOptionLabel ??
                                        '${clock.days} days',
                                  ),
                                ),
                                ButtonSegment<int>(
                                  value: alt.days,
                                  label: Text(alt.label),
                                ),
                              ],
                              selected: {_selectedDays},
                              onSelectionChanged: (values) {
                                setState(() => _selectedDays = values.first);
                                _recalculate();
                              },
                            ),
                          if (mailExtra != null && mailExtra > 0)
                            Semantics(
                              container: true,
                              checked: _mailedExtra,
                              label: 'Sent by mail, adds $mailExtra days',
                              child: Material(
                                color: _mailedExtra
                                    ? palette.accentSoft
                                    : palette.bgSurface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    CivicDesignTokens.radiusMd,
                                  ),
                                  side: BorderSide(
                                    color: _mailFocused
                                        ? palette.focusRing
                                        : _mailedExtra
                                        ? palette.selectedBorder
                                        : palette.interactiveBorder,
                                    width: _mailFocused
                                        ? 2.5
                                        : _mailedExtra
                                        ? 2.0
                                        : palette.interactiveBorderWidth,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  key: Key('clock-mail-toggle-${widget.index}'),
                                  onFocusChange: (focused) =>
                                      setState(() => _mailFocused = focused),
                                  onTap: () {
                                    setState(
                                      () => _mailedExtra = !_mailedExtra,
                                    );
                                    _recalculate();
                                  },
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: 48,
                                      minWidth: 48,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 12),
                                      child: ExcludeSemantics(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            ExcludeFocus(
                                              child: IgnorePointer(
                                                child: Checkbox(
                                                  value: _mailedExtra,
                                                  onChanged: (_) {},
                                                ),
                                              ),
                                            ),
                                            Flexible(
                                              child: Text(
                                                'Mailed (+${mailExtra}d)',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: _mailedExtra
                                                      ? palette.ruleInk
                                                      : palette.inkPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    key: Key('clock-ics-btn-${widget.index}'),
                    onPressed: _copyIcsReminder,
                    icon: CivicIcon(
                      'calendar',
                      size: 18,
                      color: palette.accentOnPrimary,
                    ),
                    label: const Text('Copy .ics reminder'),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Copies a calendar reminder (.ics) that alerts 2 days early in your calendar app.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: _statusMessage == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: ClipRRect(
                            borderRadius: palette.isHighContrast
                                ? BorderRadius.circular(
                                    CivicDesignTokens.radiusSm,
                                  )
                                : const BorderRadius.horizontal(
                                    right: Radius.circular(
                                      CivicDesignTokens.radiusSm,
                                    ),
                                  ),
                            child: DecoratedBox(
                              key: Key('clock-preview-${widget.index}'),
                              decoration: BoxDecoration(
                                color: _isWarning
                                    ? palette.judgeBg
                                    : palette.bgSurface,
                                border: palette.isHighContrast
                                    ? Border.all(
                                        color: palette.borderStrong,
                                        width: 2.0,
                                      )
                                    : Border(
                                        left: BorderSide(
                                          color: _isWarning
                                              ? palette.judgeBorder
                                              : palette.accentPrimary,
                                          width:
                                              CivicDesignTokens.accentBarWidth,
                                        ),
                                      ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (_isWarning) ...[
                                      CivicIcon(
                                        'alert',
                                        size: 18,
                                        color: palette.judgeInk,
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Expanded(
                                      child: Text(
                                        _statusMessage!,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: _isWarning
                                              ? palette.judgeInk
                                              : palette.inkPrimary,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static DateTime? _parseIsoUtc(String raw) {
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    final dt = DateTime.utc(y, m, d);
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }
}

/// Unified multi-deadline calculator card for workflows with multiple tracks
/// sharing one trigger date (e.g., 10-day continued benefits + 90-day hearing).
class UnifiedClockCard extends StatefulWidget {
  const UnifiedClockCard({
    required this.clocks,
    required this.workflowTitle,
    required this.workflowId,
    required this.dateLabel,
    this.jurisdictionCode = 'us-or',
    this.safetySensitive = false,
    this.onPastLeadStepChanged,
    super.key,
  });

  final List<RuleClock> clocks;
  final String workflowTitle;
  final String workflowId;
  final String dateLabel;
  final String jurisdictionCode;
  final bool safetySensitive;
  final ValueChanged<int?>? onPastLeadStepChanged;

  @override
  State<UnifiedClockCard> createState() => _UnifiedClockCardState();
}

class _UnifiedClockCardState extends State<UnifiedClockCard> {
  final TextEditingController _dateController = TextEditingController();
  List<DeadlineCalculation>? _calculations;
  List<String?> _trackStatuses = const [];
  List<bool> _trackIsPast = const [];
  String? _sharedWarning;
  String? _errorText;
  bool _isWarning = false;

  @override
  void initState() {
    super.initState();
    _trackStatuses = List<String?>.filled(widget.clocks.length, null);
    _trackIsPast = List<bool>.filled(widget.clocks.length, false);
  }

  @override
  void didUpdateWidget(covariant UnifiedClockCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clocks.length != widget.clocks.length) {
      _calculations = null;
      _trackStatuses = List<String?>.filled(widget.clocks.length, null);
      _trackIsPast = List<bool>.filled(widget.clocks.length, false);
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  void _recalculate({bool validateIncomplete = false}) {
    final raw = _dateController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _calculations = null;
        _trackStatuses = List<String?>.filled(widget.clocks.length, null);
        _trackIsPast = List<bool>.filled(widget.clocks.length, false);
        _sharedWarning = null;
        _errorText = null;
        _isWarning = false;
      });
      widget.onPastLeadStepChanged?.call(null);
      return;
    }

    final parsed = _ClockCardState._parseIsoUtc(raw);
    if (parsed == null) {
      if (!validateIncomplete && raw.length < 10) {
        setState(() {
          _calculations = null;
          _trackStatuses = List<String?>.filled(widget.clocks.length, null);
          _trackIsPast = List<bool>.filled(widget.clocks.length, false);
          _sharedWarning = null;
          _errorText = null;
          _isWarning = false;
        });
        widget.onPastLeadStepChanged?.call(null);
        return;
      }
      setState(() {
        _calculations = null;
        _trackStatuses = List<String?>.filled(widget.clocks.length, null);
        _trackIsPast = List<bool>.filled(widget.clocks.length, false);
        _isWarning = true;
        _errorText = 'Use YYYY-MM-DD (for example 2026-12-01)';
        _sharedWarning = 'Warning: Enter a valid date as YYYY-MM-DD (for example 2026-12-01).';
      });
      widget.onPastLeadStepChanged?.call(null);
      return;
    }

    if (DeadlineCalculator.isOutOfBounds(parsed)) {
      setState(() {
        _calculations = null;
        _trackStatuses = List<String?>.filled(widget.clocks.length, null);
        _trackIsPast = List<bool>.filled(widget.clocks.length, false);
        _isWarning = true;
        _errorText = 'Must be within the past year or next 5 years';
        _sharedWarning = 'Warning: Check the year: enter a start date within the past year or next 5 years.';
      });
      widget.onPastLeadStepChanged?.call(null);
      return;
    }

    final now = DateTime.now();
    final todayUtc = DateTime.utc(now.year, now.month, now.day);
    final calcs = <DeadlineCalculation>[];
    final statuses = <String?>[];
    final pastFlags = <bool>[];
    int? pastLeadStep;
    for (final clk in widget.clocks) {
      final calc = DeadlineCalculator.compute(
        startDateUtc: parsed,
        baseDays: clk.days,
        mailExtraDays: 0,
        unit: clk.unit,
        statutoryCalendar: DeadlineCalculator.calendarForJurisdiction(
          widget.jurisdictionCode,
        ),
      );
      calcs.add(calc);
      final readable = formatHumanWeekdayDate(calc.targetDateUtc);
      final advisory = calc.advisoryNote != null ? ' ${calc.advisoryNote}' : '';
      final pastNote = clk.pastDeadlineNote;
      final isPast = pastNote != null && calc.targetDateUtc.isBefore(todayUtc);
      pastFlags.add(isPast);
      if (isPast && pastLeadStep == null && clk.pastLeadStep != null) {
        pastLeadStep = clk.pastLeadStep;
      }
      statuses.add(
        isPast
            ? 'Deadline passed: $readable (+${calc.totalDays} days). $pastNote$advisory'
            : 'Calculated deadline: $readable (+${calc.totalDays} days; calendar reminder alerts 2 days early in your calendar app).$advisory',
      );
    }

    setState(() {
      _calculations = calcs;
      _trackStatuses = statuses;
      _trackIsPast = pastFlags;
      _sharedWarning = null;
      _isWarning = false;
      _errorText = null;
    });
    widget.onPastLeadStepChanged?.call(pastLeadStep);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final parsed = parseIsoDateUtc(_dateController.text.trim());
    final initial = parsed != null
        ? DateTime(parsed.year, parsed.month, parsed.day)
        : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1, 1, 1),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null) return;
    _dateController.text = formatIsoDate(picked);
    _recalculate(validateIncomplete: true);
  }

  void _useToday() {
    _dateController.text = formatIsoDate(DateTime.now());
    _recalculate(validateIncomplete: true);
  }

  Future<void> _copyIcsReminder(int index) async {
    final calcs = _calculations;
    if (calcs == null || index >= calcs.length) {
      if (_dateController.text.trim().isNotEmpty) {
        _recalculate(validateIncomplete: true);
      } else {
        setState(() {
          _isWarning = true;
          _errorText = 'Enter a start date or tap Today';
          _sharedWarning = 'Warning: Enter the start date first (or tap Today) to calculate the right deadline.';
        });
      }
      return;
    }

    final clk = widget.clocks[index];
    final calc = calcs[index];
    final ics = IcsGenerator.generateEvent(
      targetDateUtc: calc.targetDateUtc,
      title: clk.icsTitle,
      note:
          '${clk.deadlineLabel}: ${clk.consequence} '
          '(${widget.workflowTitle}; calculated locally on CivicDesk, not legal advice).',
      uidPrefix: widget.safetySensitive ? 'reminder' : widget.workflowId,
    );
    await Clipboard.setData(ClipboardData(text: ics));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied calendar reminder (.ics) (${clk.days}-day) for ${formatHumanWeekdayDate(calc.targetDateUtc)} (alerts 2 days early in your calendar app).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);

    return ClipRRect(
      borderRadius: palette.isHighContrast
          ? BorderRadius.circular(CivicDesignTokens.radiusMd)
          : const BorderRadius.horizontal(
              right: Radius.circular(CivicDesignTokens.radiusMd),
            ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.bgSubtle,
          border: palette.isHighContrast
              ? Border.all(color: palette.borderStrong, width: 2.0)
              : Border(
                  left: BorderSide(
                    color: palette.accentPrimary,
                    width: CivicDesignTokens.accentBarWidth,
                  ),
                ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 160,
                      maxWidth: 280,
                    ),
                    child: TextField(
                      key: const Key('clock-date-input-0'),
                      controller: _dateController,
                      onChanged: (_) => _recalculate(),
                      onSubmitted: (_) =>
                          _recalculate(validateIncomplete: true),
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: widget.dateLabel,
                        hintText: 'YYYY-MM-DD',
                        errorText: _errorText,
                        errorMaxLines: 3,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const Key('clock-today-btn-0'),
                    onPressed: _useToday,
                    icon: CivicIcon(
                      'calendar',
                      size: 17,
                      color: palette.inkPrimary,
                    ),
                    label: const Text('Today'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('clock-pick-btn-0'),
                    onPressed: _pickDate,
                    icon: CivicIcon(
                      'calendar',
                      size: 17,
                      color: palette.inkPrimary,
                    ),
                    label: const Text('Pick date'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Copy .ics adds a calendar reminder that alerts 2 days early in your calendar app.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_isWarning && _sharedWarning != null) ...[
                const SizedBox(height: 10),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.judgeBg,
                    border: Border(
                      left: BorderSide(
                        color: palette.judgeBorder,
                        width: CivicDesignTokens.accentBarWidth,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CivicIcon('alert', size: 18, color: palette.judgeInk),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _sharedWarning!,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: palette.judgeInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              for (var i = 0; i < widget.clocks.length; i++) ...[
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CivicIcon('clock', size: 20, color: palette.accentPrimary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final trackPast =
                              i < _trackIsPast.length && _trackIsPast[i];
                          final deadlineDisplay =
                              _calculations != null && i < _calculations!.length
                              ? (trackPast
                                    ? '${formatHumanWeekdayDate(_calculations![i].targetDateUtc)} (passed)'
                                    : formatHumanWeekdayDate(
                                        _calculations![i].targetDateUtc,
                                      ))
                              : widget.clocks[i].deadlineLabel;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.clocks[i].startLabel} → $deadlineDisplay',
                                semanticsLabel:
                                    '${widget.clocks[i].startLabel} to $deadlineDisplay',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${widget.clocks[i].afterLabel}: ${widget.clocks[i].consequence}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    key: Key('clock-ics-btn-$i'),
                    onPressed: () => _copyIcsReminder(i),
                    icon: CivicIcon(
                      'calendar',
                      size: 18,
                      color: palette.accentOnPrimary,
                    ),
                    label: Text('Copy ${widget.clocks[i].days}-day .ics'),
                  ),
                ),
                Semantics(
                  container: true,
                  liveRegion: true,
                  child: i < _trackStatuses.length && _trackStatuses[i] != null
                      ? Builder(
                          builder: (context) {
                            final trackPast =
                                i < _trackIsPast.length && _trackIsPast[i];
                            return Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: ClipRRect(
                                borderRadius: palette.isHighContrast
                                    ? BorderRadius.circular(
                                        CivicDesignTokens.radiusSm,
                                      )
                                    : const BorderRadius.horizontal(
                                        right: Radius.circular(
                                          CivicDesignTokens.radiusSm,
                                        ),
                                      ),
                                child: DecoratedBox(
                                  key: Key('clock-preview-$i'),
                                  decoration: BoxDecoration(
                                    color: trackPast
                                        ? palette.judgeBg
                                        : palette.bgSurface,
                                    border: palette.isHighContrast
                                        ? Border.all(
                                            color: palette.borderStrong,
                                            width: 2.0,
                                          )
                                        : Border(
                                            left: BorderSide(
                                              color: trackPast
                                                  ? palette.judgeBorder
                                                  : palette.accentPrimary,
                                              width: CivicDesignTokens
                                                  .accentBarWidth,
                                            ),
                                          ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (trackPast) ...[
                                          CivicIcon(
                                            'alert',
                                            size: 18,
                                            color: palette.judgeInk,
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: Text(
                                            _trackStatuses[i]!,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: trackPast
                                                  ? palette.judgeInk
                                                  : palette.inkPrimary,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
