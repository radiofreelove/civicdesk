import 'dart:convert';
import 'dart:typed_data';

import '../engine/disclosure_evaluator.dart';
import '../models/enums.dart';
import '../models/form_definition.dart';
import '../models/jurisdiction.dart';

/// How-to lines printed on every court prep sheet (mirrors the web packet in
/// `src/client/vault_packet.ts`). CivicDesk never draws onto flat court forms.
const List<String> courtPrepSheetSteps = [
  '1. CivicDesk did not fill in or change the court form. The official blank court form is saved with this sheet, untouched.',
  '2. Find each box named below on the court form. Copy the answer by hand in blue or black ink.',
  '3. Leave a box blank if it does not apply. Read the court form\'s own instructions before you sign.',
  '4. File only the court form pages. Keep this prep sheet for yourself - do not file it.',
];

/// Button copy for official court forms on every surface.
const String courtPrepSheetButtonLabel =
    'Download prep sheet + blank court form';

/// Neutral filename for generated packets (no form id when safety-sensitive).
String packetDownloadFilename(FormDefinition form) {
  if (form.safetySensitive) return 'document.pdf';
  return form.targetType == FormTargetType.officialAcroformPdf
      ? '${form.formId}-prep-sheet.pdf'
      : '${form.formId}-packet.pdf';
}

/// Builds a self-contained, offline `%PDF-1.7` packet: interactive `/AcroForm`
/// fields for statutory tenant notices and portal transfer sheets, or a plain
/// box-by-box prep sheet (no fillable fields) for flat official court forms.
///
/// Generated strictly in RAM from [MinimalDisclosurePreview] without network
/// requests, third-party fonts, or persistent storage.
Uint8List buildCivicPacketPdf({
  required FormDefinition form,
  required MinimalDisclosurePreview preview,
  required String generatedDateIso,
  String? timeZoneLabel,
  bool servedByMail = false,
  Map<String, String> overrides = const {},
}) {
  final writer = _PdfPacketBuilder();
  final jurisdiction = JurisdictionRegistry.byCode[form.jurisdiction];
  final tzLabel = timeZoneLabel ?? jurisdiction?.civilTime.label ?? 'UTC';
  final isPrepSheet = form.targetType == FormTargetType.officialAcroformPdf;
  final resolvedValues = <String, String>{
    for (final item in preview.exportableFields)
      item.field.fieldId: overrides[item.field.fieldId] ?? item.value,
  };

  final headerSubtitle = switch (form.targetType) {
    FormTargetType.officialAcroformPdf =>
      'COURT FORM PREP SHEET - COPY EACH LINE ONTO THE BLANK COURT FORM',
    FormTargetType.printableStatutoryNotice =>
      jurisdiction?.statutoryNoticeHeader ??
          'STATUTORY NOTICE - PRINT, SIGN & SERVE',
    FormTargetType.portalTransferSheet =>
      'CIVICDESK PORTAL TRANSFER & MINIMAL-DISCLOSURE SHEET',
  };

  writer.drawHeading(headerSubtitle, size: 9, bold: true);
  writer.drawWrappedText(form.title, size: 15, bold: true, lineGap: 4);
  writer.drawWrappedText(
    'Authority: ${form.cite} | Prepared: $generatedDateIso ($tzLabel)',
    size: 9,
    bold: false,
    lineGap: 6,
  );
  writer.drawRule();

  if (form.safetySensitive && form.sharedComputerWarning != null) {
    writer.drawBoxedCallout(
      'SHARED DEVICE SAFETY NOTICE',
      form.sharedComputerWarning!,
    );
  }

  if (preview.benefitDeemingActive && form.deemingSummary != null) {
    writer.drawBoxedCallout('STATUTORY DEEMING ACTIVE', form.deemingSummary!);
  }

  final notice = form.noticeTemplate;
  if (notice != null) {
    writer.drawHeading(notice.heading, size: 11, bold: true);
    writer.drawWrappedText(
      'Recipient: ${notice.statutoryRecipientLabel}',
      size: 10,
      bold: true,
      lineGap: 4,
    );
    if (servedByMail && notice.supportsMailPlusDays != null) {
      final mailCite = jurisdiction?.mailServiceCite ?? 'state mail-service rule';
      writer.drawWrappedText(
        'First-class mail service selected: add +${notice.supportsMailPlusDays} calendar days per $mailCite.',
        size: 10,
        bold: true,
        lineGap: 4,
      );
    }
    for (final para in notice.bodyParagraphs) {
      writer.drawWrappedText(
        _interpolateTokens(para, resolvedValues),
        size: 10,
        bold: false,
        lineGap: 4,
      );
    }
    writer.moveDown(4);
  }

  if (isPrepSheet) {
    writer.drawHeading('HOW TO USE THIS SHEET', size: 10, bold: true);
    for (final step in courtPrepSheetSteps) {
      writer.drawWrappedText(step, size: 9.5, bold: false, lineGap: 3);
    }
    writer.moveDown(6);
    writer.drawHeading(
      'BOX-BY-BOX ANSWERS (${preview.exportableFields.length} of ${form.fields.length})',
      size: 10,
      bold: true,
    );
    var n = 0;
    for (final item in preview.exportableFields) {
      n++;
      final val = (resolvedValues[item.field.fieldId] ?? '').trim();
      writer.drawWrappedText(
        '$n. ${item.field.portalFieldLabel}:',
        size: 9.5,
        bold: true,
        lineGap: 2,
      );
      writer.drawWrappedText(
        val.isEmpty ? '________________' : val,
        size: 10,
        bold: false,
        lineGap: 5,
        indent: 14,
      );
    }
  } else {
    writer.drawHeading(
      'INCLUDED FIELDS (${preview.exportableFields.length} of ${form.fields.length})',
      size: 10,
      bold: true,
    );
    for (final item in preview.exportableFields) {
      final val = resolvedValues[item.field.fieldId] ?? '';
      writer.drawFormFieldRow(
        fieldId: item.field.fieldId,
        label: item.field.portalFieldLabel,
        value: val,
        multiline: item.field.inputType == FormFieldInputType.textarea,
      );
    }
  }

  if (preview.withheldFields.isNotEmpty) {
    writer.moveDown(6);
    writer.drawHeading(
      isPrepSheet
          ? 'LEAVE THESE BOXES BLANK (${preview.withheldFields.length} - NOT NEEDED BY LAW)'
          : 'LEFT OUT BY LAW (${preview.withheldFields.length} - NOT NEEDED)',
      size: 10,
      bold: true,
    );
    for (final w in preview.withheldFields) {
      writer.drawWrappedText(
        '[WITHHELD] ${w.field.portalFieldLabel}: ${w.reason}',
        size: 9,
        bold: false,
        lineGap: 3,
      );
    }
  }

  if (notice != null) {
    writer.moveDown(10);
    writer.drawRule();
    writer.drawWrappedText(
      '${notice.signatureLabel}: ________________________________    Date: ________________',
      size: 10,
      bold: false,
      lineGap: 4,
    );
  }

  if (form.bundledPdfAsset != null || form.officialPdfUrl != null) {
    writer.moveDown(8);
    writer.drawRule();
    if (form.bundledPdfAsset != null) {
      writer.drawWrappedText(
        isPrepSheet
            ? 'Blank court form saved with this sheet: ${form.bundledPdfAsset!.split('/').last} (SHA-256 checked, untouched)'
            : 'Attach behind this sheet: ${form.bundledPdfAsset} (SHA-256 verified offline bundle)',
        size: 8.5,
        bold: false,
        lineGap: 2,
      );
    }
    if (form.officialPdfUrl != null) {
      writer.drawWrappedText(
        'Official source: ${form.officialPdfUrl}',
        size: 8.5,
        bold: false,
        lineGap: 2,
      );
    }
  }

  return writer.finalize();
}

String _interpolateTokens(String template, Map<String, String> values) {
  var result = template;
  values.forEach((key, value) {
    result = result.replaceAll(
      '{{$key}}',
      value.trim().isEmpty ? '________________' : value,
    );
  });
  return result.replaceAll(RegExp(r'\{\{[a-z0-9_]+\}\}'), '________________');
}

class _PdfFieldAnnot {
  _PdfFieldAnnot({
    required this.pageIndex,
    required this.fieldId,
    required this.value,
    required this.left,
    required this.bottom,
    required this.right,
    required this.top,
    required this.multiline,
  });

  final int pageIndex;
  final String fieldId;
  final String value;
  final double left;
  final double bottom;
  final double right;
  final double top;
  final bool multiline;
}

class _PdfPacketBuilder {
  static const double pageWidth = 612;
  static const double pageHeight = 792;
  static const double margin = 54;
  static const double contentWidth = pageWidth - (margin * 2);

  final List<StringBuffer> _pages = [StringBuffer()];
  final List<_PdfFieldAnnot> _fields = [];
  double _y = pageHeight - margin;

  StringBuffer get _stream => _pages.last;

  void _ensureSpace(double neededHeight) {
    if (_y - neededHeight < margin) {
      _pages.add(StringBuffer());
      _y = pageHeight - margin;
    }
  }

  void moveDown(double points) {
    _y -= points;
  }

  void drawRule() {
    _ensureSpace(10);
    _stream.writeln(
      'q 0.45 0.49 0.55 RG 0.7 w $margin ${_y.toStringAsFixed(2)} m '
      '${(pageWidth - margin).toStringAsFixed(2)} ${_y.toStringAsFixed(2)} l S Q',
    );
    _y -= 10;
  }

  void drawHeading(String text, {required double size, bool bold = true}) {
    drawWrappedText(text, size: size, bold: bold, lineGap: 3);
  }

  void drawWrappedText(
    String text, {
    required double size,
    required bool bold,
    double lineGap = 3,
    double indent = 0,
  }) {
    final maxChars = ((contentWidth - indent) / (size * 0.52)).floor().clamp(
      24,
      110,
    );
    final lines = _wrapText(_winAnsiSafe(text), maxChars);
    final lineHeight = size + lineGap;
    _ensureSpace(lines.length * lineHeight + 2);
    final font = bold ? '/F2' : '/F1';
    for (final line in lines) {
      final yPos = _y - size;
      _stream.writeln(
        'BT $font ${size.toStringAsFixed(1)} Tf 0.08 0.11 0.16 rg '
        '${(margin + indent).toStringAsFixed(2)} ${yPos.toStringAsFixed(2)} Td '
        '(${_escapePdfString(line)}) Tj ET',
      );
      _y -= lineHeight;
    }
  }

  void drawBoxedCallout(String title, String body) {
    final maxChars = ((contentWidth - 16) / (9.5 * 0.52)).floor().clamp(30, 96);
    final bodyLines = _wrapText(_winAnsiSafe(body), maxChars);
    final boxHeight = 20 + (bodyLines.length * 12.5) + 8;
    _ensureSpace(boxHeight + 8);
    final boxBottom = _y - boxHeight;
    _stream.writeln(
      'q 0.94 0.96 0.99 rg 0.22 0.32 0.48 RG 1 w '
      '$margin ${boxBottom.toStringAsFixed(2)} ${contentWidth.toStringAsFixed(2)} '
      '${boxHeight.toStringAsFixed(2)} re B Q',
    );
    _y -= 6;
    drawWrappedText(title, size: 9.5, bold: true, lineGap: 2, indent: 8);
    drawWrappedText(body, size: 9.5, bold: false, lineGap: 3, indent: 8);
    _y = boxBottom - 8;
  }

  void drawFormFieldRow({
    required String fieldId,
    required String label,
    required String value,
    required bool multiline,
  }) {
    final fieldHeight = multiline ? 42.0 : 20.0;
    _ensureSpace(14 + fieldHeight + 8);
    drawWrappedText(label, size: 9, bold: true, lineGap: 2);
    final boxBottom = _y - fieldHeight;
    final boxTop = _y;
    _stream.writeln(
      'q 0.98 0.99 1 rg 0.55 0.62 0.72 RG 0.8 w '
      '$margin ${boxBottom.toStringAsFixed(2)} ${contentWidth.toStringAsFixed(2)} '
      '${fieldHeight.toStringAsFixed(2)} re B Q',
    );
    final safeVal = _winAnsiSafe(value);
    if (safeVal.isNotEmpty) {
      final valueLines = _wrapText(
        safeVal,
        84,
      ).take(multiline ? 3 : 1).toList();
      var textY = boxTop - 13;
      for (final line in valueLines) {
        _stream.writeln(
          'BT /F1 9.5 Tf 0.05 0.08 0.12 rg '
          '${(margin + 6).toStringAsFixed(2)} ${textY.toStringAsFixed(2)} Td '
          '(${_escapePdfString(line)}) Tj ET',
        );
        textY -= 11.5;
      }
    }
    _fields.add(
      _PdfFieldAnnot(
        pageIndex: _pages.length - 1,
        fieldId: _winAnsiSafe(fieldId),
        value: safeVal,
        left: margin,
        bottom: boxBottom,
        right: pageWidth - margin,
        top: boxTop,
        multiline: multiline,
      ),
    );
    _y = boxBottom - 6;
  }

  Uint8List finalize() {
    // Object numbering:
    // 1: Catalog, 2: Pages, 3: Font F1 (Helvetica), 4: Font F2 (Helvetica-Bold),
    // Then for each page i: pageObj, contentObj
    // Then each AcroForm widget field object.
    final pageCount = _pages.length;
    final pageObjIds = <int>[];
    final contentObjIds = <int>[];
    var nextId = 5;
    for (var i = 0; i < pageCount; i++) {
      pageObjIds.add(nextId++);
      contentObjIds.add(nextId++);
    }
    final fieldObjIds = <int>[
      for (var i = 0; i < _fields.length; i++) nextId++,
    ];

    final pageAnnotIds = <int, List<int>>{
      for (var i = 0; i < pageCount; i++) i: <int>[],
    };
    for (var i = 0; i < _fields.length; i++) {
      pageAnnotIds[_fields[i].pageIndex]!.add(fieldObjIds[i]);
    }

    final totalObjects = nextId - 1;
    final objectBodies = <int, List<int>>{};

    final fieldRefsStr = [for (final id in fieldObjIds) '$id 0 R'].join(' ');
    objectBodies[1] = latin1.encode(
      _fields.isEmpty
          ? '<< /Type /Catalog /Pages 2 0 R >>'
          : '<< /Type /Catalog /Pages 2 0 R '
                '/AcroForm << /Fields [$fieldRefsStr] '
                '/NeedAppearances true '
                '/DR << /Font << /F1 3 0 R /F2 4 0 R >> >> >> >>',
    );

    final kidsStr = [for (final id in pageObjIds) '$id 0 R'].join(' ');
    objectBodies[2] = latin1.encode(
      '<< /Type /Pages /Kids [$kidsStr] /Count $pageCount >>',
    );
    objectBodies[3] = latin1.encode(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
      '/Encoding /WinAnsiEncoding >>',
    );
    objectBodies[4] = latin1.encode(
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold '
      '/Encoding /WinAnsiEncoding >>',
    );

    for (var i = 0; i < pageCount; i++) {
      final pObj = pageObjIds[i];
      final cObj = contentObjIds[i];
      final annots = pageAnnotIds[i]!;
      final annotEntry = annots.isEmpty
          ? ''
          : '/Annots [${annots.map((id) => '$id 0 R').join(' ')}] ';
      objectBodies[pObj] = latin1.encode(
        '<< /Type /Page /Parent 2 0 R '
        '/MediaBox [0 0 ${pageWidth.toStringAsFixed(0)} ${pageHeight.toStringAsFixed(0)}] '
        '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> '
        '$annotEntry/Contents $cObj 0 R >>',
      );
      final streamBytes = latin1.encode(_pages[i].toString());
      final headerBytes = latin1.encode(
        '<< /Length ${streamBytes.length} >>\nstream\n',
      );
      final footerBytes = latin1.encode('\nendstream');
      objectBodies[cObj] = [...headerBytes, ...streamBytes, ...footerBytes];
    }

    for (var i = 0; i < _fields.length; i++) {
      final f = _fields[i];
      final fObj = fieldObjIds[i];
      final pObj = pageObjIds[f.pageIndex];
      final ffFlag = f.multiline ? 4096 : 0;
      objectBodies[fObj] = latin1.encode(
        '<< /Type /Annot /Subtype /Widget /FT /Tx '
        '/P $pObj 0 R /F 4 /Ff $ffFlag '
        '/Rect [${f.left.toStringAsFixed(2)} ${f.bottom.toStringAsFixed(2)} '
        '${f.right.toStringAsFixed(2)} ${f.top.toStringAsFixed(2)}] '
        '/T (${_escapePdfString(f.fieldId)}) '
        '/V (${_escapePdfString(f.value)}) '
        '/DA (/F1 9.5 Tf 0.05 0.08 0.12 rg) >>',
      );
    }

    final out = BytesBuilder(copy: false);
    out.add(latin1.encode('%PDF-1.7\n'));
    out.add(const [0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);

    final offsets = List<int>.filled(totalObjects + 1, 0);
    for (var objId = 1; objId <= totalObjects; objId++) {
      offsets[objId] = out.length;
      out.add(latin1.encode('$objId 0 obj\n'));
      out.add(objectBodies[objId]!);
      out.add(latin1.encode('\nendobj\n'));
    }

    final xrefOffset = out.length;
    out.add(latin1.encode('xref\n0 ${totalObjects + 1}\n'));
    out.add(latin1.encode('0000000000 65535 f \n'));
    for (var objId = 1; objId <= totalObjects; objId++) {
      final off = offsets[objId].toString().padLeft(10, '0');
      out.add(latin1.encode('$off 00000 n \n'));
    }
    out.add(
      latin1.encode(
        'trailer\n<< /Size ${totalObjects + 1} /Root 1 0 R >>\n'
        'startxref\n$xrefOffset\n%%EOF\n',
      ),
    );
    return out.toBytes();
  }
}

List<String> _wrapText(String text, int maxChars) {
  if (text.trim().isEmpty) return const [''];
  final out = <String>[];
  for (final rawLine in text.split('\n')) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) {
      out.add('');
      continue;
    }
    var current = StringBuffer();
    for (final word in trimmed.split(RegExp(r'\s+'))) {
      if (current.isEmpty) {
        current.write(word);
      } else if (current.length + 1 + word.length <= maxChars) {
        current.write(' ');
        current.write(word);
      } else {
        out.add(current.toString());
        current = StringBuffer(word);
      }
    }
    if (current.isNotEmpty) out.add(current.toString());
  }
  return out;
}

String _winAnsiSafe(String input) {
  final sb = StringBuffer();
  for (final rune in input.runes) {
    switch (rune) {
      case 0x2013:
      case 0x2014:
        sb.write('-');
      case 0x2018:
      case 0x2019:
        sb.write("'");
      case 0x201C:
      case 0x201D:
        sb.write('"');
      case 0x00A0:
        sb.write(' ');
      case 0x00AD:
        break;
      case 0x00A7:
        sb.write('Sec. ');
      default:
        if ((rune >= 0x20 && rune <= 0x7E) ||
            (rune >= 0xA1 && rune <= 0xFF) ||
            rune == 0x0A) {
          sb.writeCharCode(rune);
        } else {
          sb.write(' ');
        }
    }
  }
  return sb.toString();
}

String _escapePdfString(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll('(', r'\(')
    .replaceAll(')', r'\)')
    .replaceAll('\r', ' ')
    .replaceAll('\n', ' ');
