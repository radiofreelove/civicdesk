import 'dart:convert';

import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:cryptography/cryptography.dart' show Sha256;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/civic_bundle_codec.dart';
import '../../../data/packet_file_exporter.dart';
import '../../../data/vault_memory_store.dart';
import '../../core/theme/civic_theme.dart';
import 'civic_icon.dart';

/// Layer 2 OOTS Minimal-Disclosure Preview, RAM-only field entry, 1-tap portal
/// transfer copy, and offline `%PDF-1.7` packet generator for Flutter 3.50.
///
/// Generated PDFs (court prep sheet + untouched blank court form, notices,
/// transfer sheets) and encrypted `.civicbundle` files are handed to the
/// device's own save dialog or share sheet; nothing is uploaded.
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

  bool get safetySensitive =>
      workflow.safetySensitive || forms.any((f) => f.safetySensitive);

  @override
  State<PacketPrepSection> createState() => _PacketPrepSectionState();
}

class _PacketPrepSectionState extends State<PacketPrepSection> {
  late int _selectedFormIndex;
  bool _servedByMail = false;
  // ignore: unused_field
  int _lastPdfBytes = 0;
  bool _busy = false;
  bool _showPass = false;
  bool _statusIsError = false;
  String? _status;
  final Map<String, TextEditingController> _controllers = {};
  final TextEditingController _passCtrl = TextEditingController();
  final CivicBundleCodec _codec = CivicBundleCodec();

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
    _passCtrl.dispose();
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
      final mailCite =
          JurisdictionRegistry.byCode[form.jurisdiction]?.mailServiceCite ??
          'state mail-service rule';
      buf.writeln(
        'First-class mail service (+${nt.supportsMailPlusDays} calendar days under $mailCite).',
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
    final form =
        widget.forms[_selectedFormIndex.clamp(0, widget.forms.length - 1)];
    final usesDeeming = form.usesBenefitDeeming;
    final benefitDeeming =
        usesDeeming &&
        (_store.benefitDeemingOverride ??
            widget.evaluation.hasConfirmedBenefitLetter);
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
                form.sharedComputerWarning ?? 'Keep files only on a personal device you control. Use Exit this page to clear.',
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
                'Active Medicaid, SNAP, TANF, SSI, or WIC letter (hides extra income/asset fields)',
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
                      autocorrect: false,
                      enableSuggestions: false,
                      enableIMEPersonalizedLearning: false,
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
                            autocorrect: false,
                            enableSuggestions: false,
                            enableIMEPersonalizedLearning: false,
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
                  'Served by first-class mail (+${nt.supportsMailPlusDays} calendar days ${JurisdictionRegistry.byCode[form.jurisdiction]?.mailServiceCite ?? 'mail rule'})',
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
                    : 'Prep sheet: copy each line onto the court form',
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
                subtitle: Text(
                  item.value.isEmpty ? '(enter above)' : item.value,
                ),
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
                  icon: CivicIcon(
                    'copy',
                    size: 18,
                    color: palette.accentPrimary,
                  ),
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
                onPressed: _busy ? null : () => _savePacket(form, preview),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: Text(_saveButtonLabel(form)),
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
                    const SnackBar(
                      content: Text('Copied packet lines to clipboard.'),
                    ),
                  );
                },
                icon: CivicIcon('copy', size: 17, color: palette.inkPrimary),
                label: Text(
                  form.noticeTemplate != null
                      ? 'Copy notice text'
                      : 'Copy lines',
                ),
              ),
              OutlinedButton.icon(
                key: const Key('wipe-vault-btn'),
                onPressed: _wipeVault,
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: const Text('Wipe entered facts'),
              ),
            ],
          ),
          if (_status case final status?) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  status,
                  key: const Key('packet-save-status'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _statusIsError ? palette.inkPrimary : null,
                    fontWeight: _statusIsError ? FontWeight.w700 : null,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          _buildBundleDrawer(context, palette),
        ],
      ),
    );
  }

  String _saveButtonLabel(FormDefinition form) => switch (form.targetType) {
    FormTargetType.officialAcroformPdf => courtPrepSheetButtonLabel,
    FormTargetType.printableStatutoryNotice => 'Save notice PDF',
    FormTargetType.portalTransferSheet => 'Save transfer sheet PDF',
  };

  void _setStatus(String message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _statusIsError = error;
    });
  }

  Future<Uint8List?> _loadBlankCourtForm(FormDefinition form) async {
    final rel = form.bundledPdfAsset;
    if (rel == null) return null;
    final data = await rootBundle.load('assets/forms/${rel.split('/').last}');
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final expected = form.bundledPdfSha256;
    if (expected != null) {
      final digest = await Sha256().hash(bytes);
      final hex = digest.bytes
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      if (hex != expected) {
        throw const CivicBundleException(
          'Blank court form failed its SHA-256 check. Use the official link instead.',
        );
      }
    }
    return bytes;
  }

  Future<void> _savePacket(
    FormDefinition form,
    MinimalDisclosurePreview preview,
  ) async {
    setState(() => _busy = true);
    try {
      final dateIso =
          widget.asOfDate ??
          resolveAsOfDate(
            jurisdiction: JurisdictionRegistry.resolve(form.jurisdiction),
          );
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
      final safety = form.safetySensitive || widget.workflow.safetySensitive;
      final files = <ExportFile>[
        ExportFile(
          name: safety ? 'document.pdf' : packetDownloadFilename(form),
          mimeType: 'application/pdf',
          bytes: pdfBytes,
        ),
      ];
      if (form.targetType == FormTargetType.officialAcroformPdf) {
        final blank = await _loadBlankCourtForm(form);
        if (blank != null) {
          files.add(
            ExportFile(
              name: safety
                  ? 'document-form.pdf'
                  : form.bundledPdfAsset!.split('/').last,
              mimeType: 'application/pdf',
              bytes: blank,
            ),
          );
        }
      }
      if (mounted) setState(() => _lastPdfBytes = pdfBytes.length);
      final ok = await PacketFileExporter.instance.saveFiles(files);
      _setStatus(
        ok
            ? (files.length > 1
                  ? 'Saved prep sheet + blank court form (${files.length} files). Copy each line by hand.'
                  : 'Saved ${files.first.name} to your device.')
            : 'Not saved. Nothing left this device. Try again.',
        error: !ok,
      );
    } on Object catch (err) {
      _setStatus(
        err is CivicBundleException ? err.message : 'Could not save the PDF.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _wipeVault() {
    _store.wipe();
    _passCtrl.clear();
    Clipboard.setData(const ClipboardData(text: ''));
    setState(() {
      _lastPdfBytes = 0;
      _servedByMail = false;
      _showPass = false;
      _status = null;
      _statusIsError = false;
    });
  }

  Future<void> _exportBundle() async {
    final pass = _passCtrl.text;
    setState(() => _busy = true);
    try {
      final json = await _codec.encrypt(
        pass,
        CivicBundlePayload(
          facts: _store.facts,
          omittedOptionalIds: _store.omittedOptionalIds,
          benefitDeeming:
              _store.benefitDeemingOverride ??
              widget.evaluation.hasConfirmedBenefitLetter,
        ),
      );
      _passCtrl.clear();
      final ok = await PacketFileExporter.instance.saveFiles([
        ExportFile(
          name: widget.safetySensitive
              ? 'backup.civicbundle'
              : 'civicdesk-vault.civicbundle',
          mimeType: 'application/json',
          bytes: Uint8List.fromList(utf8.encode(json)),
        ),
      ]);
      _setStatus(
        ok
            ? 'Saved encrypted .civicbundle file to your device.'
            : 'Not saved. Try again.',
        error: !ok,
      );
    } on CivicBundleException catch (err) {
      _setStatus(err.message, error: true);
    } on Object {
      _setStatus('Could not encrypt .civicbundle.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBundle() async {
    setState(() => _busy = true);
    try {
      final bytes = await PacketFileExporter.instance.pickBundleFile();
      if (bytes == null) return;
      final payload = await _codec.decrypt(utf8.decode(bytes), _passCtrl.text);
      _store.replaceAll(
        facts: payload.facts,
        omittedOptionalIds: payload.omittedOptionalIds,
        benefitDeeming: payload.benefitDeeming,
      );
      _setStatus(
        'Unlocked .civicbundle (${payload.facts.length} lines loaded).',
      );
    } on CivicBundleException catch (err) {
      _setStatus('Unlock failed: ${err.message}', error: true);
    } on Object {
      _setStatus(
        'Unlock failed: wrong passphrase or tampered bundle.',
        error: true,
      );
    } finally {
      _passCtrl.clear();
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _buildBundleDrawer(
    BuildContext context,
    CivicPaletteExtension palette,
  ) {
    return ExpansionTile(
      key: const Key('civicbundle-drawer'),
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      title: const Text(
        'Save or load encrypted .civicbundle (personal device only)',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      children: [
        Text(
          'A .civicbundle file holds your entered form facts, encrypted on this device with your passphrase. Only you can reopen it with that passphrase; CivicDesk never sees or stores it.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('civicbundle-passphrase'),
          controller: _passCtrl,
          obscureText: !_showPass,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          autofillHints: null,
          decoration: InputDecoration(
            labelText: 'Bundle passphrase (min 8 characters)',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: _showPass ? 'Hide passphrase' : 'Show passphrase',
              onPressed: () => setState(() => _showPass = !_showPass),
              icon: Icon(
                _showPass
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              key: const Key('civicbundle-export-btn'),
              onPressed: _busy ? null : _exportBundle,
              child: const Text('Save encrypted .civicbundle'),
            ),
            OutlinedButton(
              key: const Key('civicbundle-import-btn'),
              onPressed: _busy ? null : _importBundle,
              child: const Text('Load encrypted .civicbundle'),
            ),
          ],
        ),
      ],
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
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w700),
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
