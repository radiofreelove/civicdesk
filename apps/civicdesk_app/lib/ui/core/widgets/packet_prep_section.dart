import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/vault_memory_store.dart';
import '../../core/theme/civic_theme.dart';
import 'civic_icon.dart';

/// Layer 2 OOTS Minimal-Disclosure Preview, RAM-only field entry, 1-tap portal
/// transfer copy, and offline `%PDF-1.7` packet generator for Flutter 3.50.
class PacketPrepSection extends StatefulWidget {
  const PacketPrepSection({
    required this.workflow,
    required this.evaluation,
    required this.forms,
    this.store,
    this.asOfDate,
    super.key,
  });

  final RuleWorkflow workflow;
  final EvaluationResult evaluation;
  final List<FormDefinition> forms;
  final VaultMemoryStore? store;
  final String? asOfDate;

  @override
  State<PacketPrepSection> createState() => _PacketPrepSectionState();
}

class _PacketPrepSectionState extends State<PacketPrepSection> {
  late int _selectedFormIndex;
  bool _servedByMail = false;
  int _lastPdfBytes = 0;
  final Map<String, TextEditingController> _controllers = {};

  VaultMemoryStore get _store => widget.store ?? VaultMemoryStore.instance;

  @override
  void initState() {
    super.initState();
    _selectedFormIndex = 0;
    _store.addListener(_syncControllersFromStore);
  }

  @override
  void didUpdateWidget(covariant PacketPrepSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedFormIndex >= widget.forms.length) {
      _selectedFormIndex = 0;
    }
    if (oldWidget.store != widget.store) {
      (oldWidget.store ?? VaultMemoryStore.instance).removeListener(
        _syncControllersFromStore,
      );
      _store.addListener(_syncControllersFromStore);
    }
  }

  void _syncControllersFromStore() {
    for (final entry in _controllers.entries) {
      final expected = _store.valueFor(entry.key);
      if (entry.value.text != expected) {
        entry.value.text = expected;
      }
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_syncControllersFromStore);
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    _controllers.clear();
    super.dispose();
  }

  TextEditingController _controllerFor(FormFieldSpec field) {
    return _controllers.putIfAbsent(field.fieldId, () {
      return TextEditingController(
        text: _store.valueFor(field.fieldId, fallback: field.defaultValue),
      );
    });
  }

  String _renderNoticeText(
    FormDefinition form,
    MinimalDisclosurePreview preview,
  ) {
    final nt = form.noticeTemplate;
    if (nt == null) return '';
    final vals = {
      for (final item in preview.exportableFields)
        item.field.fieldId: item.value.trim().isEmpty
            ? '________________'
            : item.value.trim(),
    };
    final buf = StringBuffer()
      ..writeln(nt.heading)
      ..writeln('To: ${nt.statutoryRecipientLabel}');
    if (_servedByMail && nt.supportsMailPlusDays != null) {
      buf.writeln(
        'First-class mail service (+${nt.supportsMailPlusDays} calendar days under ORS 90.155).',
      );
    }
    buf.writeln();
    for (final para in nt.bodyParagraphs) {
      var line = para;
      vals.forEach((k, v) {
        line = line.replaceAll('{{$k}}', v);
      });
      line = line.replaceAll(RegExp(r'\{\{[a-z0-9_]+\}\}'), '________________');
      buf
        ..writeln(line)
        ..writeln();
    }
    buf.write('${nt.signatureLabel}: ______________________  Date: __________');
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.forms.isEmpty) return const SizedBox.shrink();

    final palette = CivicPaletteExtension.of(context);
    final form = widget.forms[_selectedFormIndex.clamp(0, widget.forms.length - 1)];
    final usesDeeming = form.usesBenefitDeeming;
    final benefitDeeming =
        usesDeeming &&
        (_store.benefitDeemingOverride ?? widget.evaluation.hasConfirmedBenefitLetter);
    final preview = evaluateDisclosure(
      form,
      vaultFacts: _store.facts,
      omittedOptionalIds: _store.omittedOptionalIds,
      hasBenefitDeeming: benefitDeeming,
    );

    return Material(
      color: palette.bgSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
        side: BorderSide(
          color: palette.interactiveBorder,
          width: palette.interactiveBorderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: const Key('packet-prep-drawer'),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CivicIcon('document', size: 20, color: palette.accentPrimary),
        title: const Text(
          'Form packet prep (optional)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Optional filled forms and notices (${widget.forms.length}) · Clears when app closes',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          if (form.safetySensitive || widget.workflow.safetySensitive) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                border: Border.all(color: palette.borderStrong),
                borderRadius: BorderRadius.circular(CivicDesignTokens.radiusSm),
              ),
              child: Text(
                form.sharedComputerWarning ??
                    'Keep files only on a personal device you control. Use Exit this page to clear.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          if (widget.forms.length > 1) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < widget.forms.length; i++)
                  OutlinedButton(
                    key: Key('select-form-${widget.forms[i].formId}'),
                    onPressed: () => setState(() => _selectedFormIndex = i),
                    child: Text(
                      widget.forms[i].shortTitle,
                      style: TextStyle(
                        fontWeight: i == _selectedFormIndex
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              form.displayHeading,
              key: const Key('packet-form-heading'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 6),
          if (usesDeeming)
            CheckboxListTile(
              key: const Key('packet-deeming-toggle'),
              contentPadding: EdgeInsets.zero,
              value: benefitDeeming,
              onChanged: (val) {
                _store.setBenefitDeemingOverride(val ?? false);
              },
              title: Text(
                'Active OHP, SNAP, TANF, SSI, or WIC proof (hides unnecessary income lines)',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          if (preview.withheldFields.isNotEmpty) ...[
            Material(
              color: palette.bgSurface,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: palette.borderSubtle),
                borderRadius: BorderRadius.circular(CivicDesignTokens.radiusSm),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Protected: ${preview.withheldFields.length} unneeded items left out, ${preview.exportableFields.length} lines filled below',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    for (final w in preview.withheldFields)
                      Padding(
                        key: Key('withheld-field-${w.field.fieldId}'),
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${w.field.label}: ${w.reason}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: palette.inkSecondary),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (final item in preview.disclosedFields)
            Padding(
              key: Key('pkt-field-row-${item.field.fieldId}'),
              padding: const EdgeInsets.only(bottom: 10),
              child: item.isRequired
                  ? TextField(
                      key: Key('vault-input-${item.field.fieldId}'),
                      controller: _controllerFor(item.field),
                      maxLines:
                          item.field.inputType == FormFieldInputType.textarea
                          ? 2
                          : 1,
                      decoration: InputDecoration(
                        labelText: '${item.field.label} *',
                        hintText: item.field.placeholder,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (v) => _store.setFact(item.field.fieldId, v),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: item.userIncluded
                              ? WrapAlignment.end
                              : WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (!item.userIncluded)
                              Text(
                                item.field.label,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            _OptionalIncludeToggle(
                              fieldKey: Key(
                                'optional-field-${item.field.fieldId}',
                              ),
                              fieldLabel: item.field.label,
                              included: item.userIncluded,
                              onToggle: () => _store.setOptionalIncluded(
                                item.field.fieldId,
                                !item.userIncluded,
                              ),
                            ),
                          ],
                        ),
                        if (item.userIncluded) ...[
                          const SizedBox(height: 6),
                          TextField(
                            key: Key('vault-input-${item.field.fieldId}'),
                            controller: _controllerFor(item.field),
                            maxLines:
                                item.field.inputType ==
                                    FormFieldInputType.textarea
                                ? 2
                                : 1,
                            decoration: InputDecoration(
                              labelText: item.field.label,
                              hintText: item.field.placeholder,
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (v) =>
                                _store.setFact(item.field.fieldId, v),
                          ),
                        ],
                      ],
                    ),
            ),
          if (form.noticeTemplate case final nt?) ...[
            if (nt.supportsMailPlusDays != null)
              CheckboxListTile(
                key: const Key('packet-mail-plus-days'),
                contentPadding: EdgeInsets.zero,
                value: _servedByMail,
                onChanged: (val) =>
                    setState(() => _servedByMail = val ?? false),
                title: Text(
                  'Served by first-class mail (+${nt.supportsMailPlusDays} calendar days ORS 90.155)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                border: Border.all(color: palette.borderStrong),
                borderRadius: BorderRadius.circular(CivicDesignTokens.radiusSm),
              ),
              child: Text(
                _renderNoticeText(form, preview),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (form.targetType == FormTargetType.portalTransferSheet ||
              form.targetType == FormTargetType.officialAcroformPdf) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                form.targetType == FormTargetType.portalTransferSheet
                    ? 'Portal transfer values'
                    : 'Packet preview (included fields only)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            const SizedBox(height: 4),
            for (final item in preview.exportableFields)
              ListTile(
                key: Key('packet-preview-${item.field.fieldId}'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  form.targetType == FormTargetType.portalTransferSheet
                      ? item.field.portalFieldLabel
                      : item.field.label,
                ),
                subtitle: Text(item.value.isEmpty ? '(enter above)' : item.value),
                trailing: IconButton(
                  tooltip:
                      'Copy ${form.targetType == FormTargetType.portalTransferSheet ? item.field.portalFieldLabel : item.field.label}',
                  onPressed: item.value.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(
                            ClipboardData(text: item.value),
                          );
                        },
                  icon: CivicIcon('copy', size: 18, color: palette.accentPrimary),
                ),
              ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const Key('generate-offline-pdf-btn'),
                onPressed: () async {
                  final dateIso = widget.asOfDate ?? resolveAsOfDate();
                  final pdfBytes = buildCivicPacketPdf(
                    form: form,
                    preview: preview,
                    generatedDateIso: dateIso,
                    servedByMail: _servedByMail,
                    overrides: {
                      for (final it in preview.exportableFields)
                        it.field.fieldId: _controllerFor(it.field).text,
                    },
                  );
                  setState(() => _lastPdfBytes = pdfBytes.length);
                  if (!context.mounted) return;
                  await showDialog<void>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Offline %PDF-1.7 packet ready'),
                      content: Text(
                        'Generated ${pdfBytes.length} bytes with ${preview.exportableFields.length} interactive AcroForm fields (${preview.withheldFields.length} left out).',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dCtx).pop(),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('Build offline %PDF-1.7'),
              ),
              OutlinedButton.icon(
                key: const Key('copy-packet-text-btn'),
                onPressed: () async {
                  final text = form.noticeTemplate != null
                      ? _renderNoticeText(form, preview)
                      : [
                          for (final it in preview.exportableFields)
                            '${it.field.portalFieldLabel}: ${it.value}',
                        ].join('\n');
                  await Clipboard.setData(ClipboardData(text: text));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied packet lines to clipboard.')),
                  );
                },
                icon: CivicIcon('copy', size: 17, color: palette.inkPrimary),
                label: Text(
                  form.noticeTemplate != null ? 'Copy notice text' : 'Copy lines',
                ),
              ),
              OutlinedButton.icon(
                key: const Key('wipe-vault-btn'),
                onPressed: () {
                  _store.wipe();
                  setState(() {
                    _lastPdfBytes = 0;
                    _servedByMail = false;
                  });
                },
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: const Text('Wipe entered facts'),
              ),
            ],
          ),
          if (_lastPdfBytes > 0) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Last offline PDF packet: $_lastPdfBytes bytes (clears when app closes).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionalIncludeToggle extends StatefulWidget {
  const _OptionalIncludeToggle({
    required this.fieldKey,
    required this.fieldLabel,
    required this.included,
    required this.onToggle,
  });

  final Key fieldKey;
  final String fieldLabel;
  final bool included;
  final VoidCallback onToggle;

  @override
  State<_OptionalIncludeToggle> createState() => _OptionalIncludeToggleState();
}

class _OptionalIncludeToggleState extends State<_OptionalIncludeToggle> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    return Semantics(
      container: true,
      checked: widget.included,
      label: 'Include ${widget.fieldLabel}',
      child: Material(
        color: widget.included ? palette.accentSoft : palette.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
          side: BorderSide(
            color: _focused
                ? palette.focusRing
                : widget.included
                ? palette.selectedBorder
                : palette.interactiveBorder,
            width: _focused
                ? 2.5
                : widget.included
                ? 2.0
                : palette.interactiveBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: widget.fieldKey,
          onFocusChange: (f) => setState(() => _focused = f),
          onTap: widget.onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IgnorePointer(
                      child: Checkbox(
                        value: widget.included,
                        onChanged: (_) {},
                      ),
                    ),
                    Text(
                      'Include',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
