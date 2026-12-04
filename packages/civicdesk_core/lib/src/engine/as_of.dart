/// Date resolution and human-readable date formatting utilities.
library;

final RegExp _isoDateRe = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Resolves the canonical build `as_of` date (`YYYY-MM-DD`).
///
/// Precedence:
/// 1. Explicit [cliAsOf] (`--as-of=YYYY-MM-DD`)
/// 2. Explicit [envAsOf] (`CIVICDESK_AS_OF`)
/// 3. Current UTC date (clamped to never precede [floorDate] if provided),
///    ensuring scheduled temporal cutovers such as the `2027-01-01` Oregon
///    10.0% rent-cap transition take effect automatically without manual edits.
String resolveAsOfDate({
  String? cliAsOf,
  String? envAsOf,
  DateTime? nowUtc,
  String? floorDate,
}) {
  final explicit = cliAsOf ?? envAsOf;
  if (explicit != null && explicit.isNotEmpty) {
    if (!_isValidIsoDate(explicit)) {
      throw FormatException(
        'Invalid AS_OF date "$explicit" (expected valid YYYY-MM-DD)',
      );
    }
    return explicit;
  }

  final current = (nowUtc ?? DateTime.now().toUtc());
  final todayIso = formatIsoDate(current);
  if (floorDate != null &&
      _isValidIsoDate(floorDate) &&
      todayIso.compareTo(floorDate) < 0) {
    return floorDate;
  }
  return todayIso;
}

String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses a strict date-only `YYYY-MM-DD` string into a UTC calendar
/// [DateTime] without applying any local timezone offset shifts.
DateTime? parseIsoDateUtc(String iso) {
  final match = _isoDateRe.firstMatch(iso.trim());
  if (match == null) return null;
  final y = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  final d = int.parse(match.group(3)!);
  final dt = DateTime.utc(y, m, d);
  if (dt.year != y || dt.month != m || dt.day != d) return null;
  return dt;
}

bool _isValidIsoDate(String iso) => parseIsoDateUtc(iso) != null;

/// Formats `YYYY-MM-DD` as `Nov 30, 2026`.
String formatHumanDate(String iso) {
  final match = _isoDateRe.firstMatch(iso);
  if (match == null) return iso;
  final y = int.parse(match.group(1)!);
  final mIdx = int.parse(match.group(2)!) - 1;
  final d = int.parse(match.group(3)!);
  if (mIdx < 0 || mIdx >= _shortMonths.length) return iso;
  return '${_shortMonths[mIdx]} $d, $y';
}

const List<String> _shortWeekdays = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

/// Formats `YYYY-MM-DD` as `Nov 2026`.
String formatMonthYear(String iso) {
  final match = _isoDateRe.firstMatch(iso);
  if (match == null) return iso;
  final y = int.parse(match.group(1)!);
  final mIdx = int.parse(match.group(2)!) - 1;
  if (mIdx < 0 || mIdx >= _shortMonths.length) return iso;
  return '${_shortMonths[mIdx]} $y';
}

/// Formats a UTC [DateTime] consistently as `Sat, Dec 19, 2026`.
String formatHumanWeekdayDate(DateTime date) {
  final wd = _shortWeekdays[date.weekday - 1];
  final mo = _shortMonths[date.month - 1];
  return '$wd, $mo ${date.day}, ${date.year}';
}
