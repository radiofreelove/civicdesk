/// Date resolution and human-readable date formatting utilities.
library;

import '../models/jurisdiction.dart';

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

/// Short visible zone label for the default jurisdiction's civil time
/// (`PT` for Oregon). Rendered beside build stamps.
String get asOfTimeZoneLabel =>
    JurisdictionRegistry.defaultJurisdiction.civilTime.label;

/// IANA identifier of the default jurisdiction's civil time zone.
String get asOfTimeZoneId =>
    JurisdictionRegistry.defaultJurisdiction.civilTime.ianaId;

/// Converts an instant to the wall-clock reading of a [CivilTimeRule].
///
/// Pure Dart (no tz database). When [CivilTimeRule.observesUsDst] is true the
/// US Energy Policy Act of 2005 rule applies: daylight time (standard + 1 h)
/// from the second Sunday of March at 02:00 local standard time until the
/// first Sunday of November at 02:00 local daylight time (PT: 10:00Z → 09:00Z;
/// MT: 09:00Z → 08:00Z). The returned value is flagged `isUtc` but its fields
/// hold civil time; use it only for calendar-field extraction.
DateTime toCivilWallClock(DateTime instant, CivilTimeRule rule) {
  final utc = instant.toUtc();
  final std = rule.standardUtcOffsetHours;
  var offset = std;
  if (rule.observesUsDst) {
    final y = utc.year;
    final dstStart = DateTime.utc(y, 3, _nthSundayOfMonth(y, 3, 2), 2 - std);
    final dstEnd = DateTime.utc(y, 11, _nthSundayOfMonth(y, 11, 1), 1 - std);
    if (!utc.isBefore(dstStart) && utc.isBefore(dstEnd)) offset = std + 1;
  }
  return utc.add(Duration(hours: offset));
}

/// Pacific (`America/Los_Angeles`) wall clock; see [toCivilWallClock].
DateTime toPacificWallClock(DateTime instant) =>
    toCivilWallClock(instant, CivilTimeRule.pacific);

int _nthSundayOfMonth(int year, int month, int n) {
  final first = DateTime.utc(year, month, 1);
  final offsetToSunday = (DateTime.sunday - first.weekday) % 7;
  return 1 + offsetToSunday + 7 * (n - 1);
}

/// Resolves the canonical build `as_of` date (`YYYY-MM-DD`).
///
/// Precedence:
/// 1. Explicit [cliAsOf] (`--as-of=YYYY-MM-DD`)
/// 2. Explicit [envAsOf] (`CIVICDESK_AS_OF`)
/// 3. Current civil date of [jurisdiction] (default: Oregon, Pacific time),
///    derived from [nowUtc] via [toCivilWallClock] and the jurisdiction's
///    [CivilTimeRule] (clamped to never precede [floorDate]
///    if provided), ensuring scheduled temporal cutovers such as the
///    `2027-01-01` Oregon 10.0% rent-cap transition take effect at Pacific
///    midnight — not 4 p.m. the previous day — without manual edits.
String resolveAsOfDate({
  String? cliAsOf,
  String? envAsOf,
  DateTime? nowUtc,
  String? floorDate,
  JurisdictionConfig? jurisdiction,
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
  final rule = (jurisdiction ?? JurisdictionRegistry.defaultJurisdiction)
      .civilTime;
  final todayIso = formatIsoDate(toCivilWallClock(current, rule));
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
