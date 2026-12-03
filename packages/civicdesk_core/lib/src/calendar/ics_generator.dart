import 'dart:convert';

import 'deadline_calculator.dart';

/// Pure Dart RFC 5545 `.ics` calendar reminder generator with text escaping and
/// 75-octet UTF-8 line folding.
abstract final class IcsGenerator {
  static String formatIcsDate(DateTime utcDate) {
    final y = utcDate.year.toString().padLeft(4, '0');
    final m = utcDate.month.toString().padLeft(2, '0');
    final d = utcDate.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  static String formatUtcTimestamp(DateTime utcTime) {
    final u = utcTime.toUtc();
    final y = u.year.toString().padLeft(4, '0');
    final m = u.month.toString().padLeft(2, '0');
    final d = u.day.toString().padLeft(2, '0');
    final h = u.hour.toString().padLeft(2, '0');
    final min = u.minute.toString().padLeft(2, '0');
    final s = u.second.toString().padLeft(2, '0');
    return '$y$m${d}T$h$min${s}Z';
  }

  static String escapeText(String raw) => raw
      .replaceAll(r'\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll('\r\n', r'\n')
      .replaceAll('\n', r'\n');

  /// Folds a single iCalendar content line so no segment exceeds 75 UTF-8 octets
  /// (RFC 5545 § 3.1).
  static String foldLine(String line) {
    if (utf8.encode(line).length <= 75) return line;
    final out = StringBuffer();
    final chunk = StringBuffer();
    var chunkBytes = 0;
    var isFirst = true;

    for (final rune in line.runes) {
      final ch = String.fromCharCode(rune);
      final bLen = utf8.encode(ch).length;
      final limit = isFirst ? 75 : 74;
      if (chunkBytes + bLen > limit) {
        if (!isFirst) out.write('\r\n ');
        out.write(chunk);
        chunk
          ..clear()
          ..write(ch);
        chunkBytes = bLen;
        isFirst = false;
      } else {
        chunk.write(ch);
        chunkBytes += bLen;
      }
    }
    if (chunk.isNotEmpty) {
      if (!isFirst) out.write('\r\n ');
      out.write(chunk);
    }
    return out.toString();
  }

  /// Generates a complete RFC 5545 all-day deadline reminder with a `-P2D` alarm.
  static String generateEvent({
    required DateTime targetDateUtc,
    required String title,
    required String note,
    DateTime? nowUtc,
    String uidPrefix = 'civicdesk',
  }) {
    final now = (nowUtc ?? DateTime.now().toUtc()).toUtc();
    final endDay = DeadlineCalculator.addCalendarDays(targetDateUtc, 1);
    final ymd = formatIcsDate(targetDateUtc);
    final stamp = formatUtcTimestamp(now);
    final uid = '$uidPrefix-${now.millisecondsSinceEpoch}-$ymd@civicdesk.net';

    final lines = <String>[
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//CivicDesk//Local Reminder//EN',
      'BEGIN:VEVENT',
      'UID:$uid',
      'DTSTAMP:$stamp',
      'DTSTART;VALUE=DATE:$ymd',
      'DTEND;VALUE=DATE:${formatIcsDate(endDay)}',
      'SUMMARY:${escapeText(title)}',
      'DESCRIPTION:${escapeText(note)}',
      'BEGIN:VALARM',
      'ACTION:DISPLAY',
      'TRIGGER:-P2D',
      'DESCRIPTION:${escapeText('2 days until $title')}',
      'END:VALARM',
      'END:VEVENT',
      'END:VCALENDAR',
    ].map(foldLine);

    return '${lines.join('\r\n')}\r\n';
  }
}
