/// Distinct statutory and postal holiday calendars for CivicDesk deadline math.
///
/// Separates Oregon's statutory legal holidays (ORS 187.010) from federal USPS
/// postal holidays (5 U.S.C. § 6103) so judicial/court deadlines never falsely
/// skip Columbus Day while USPS mail rules accurately account for it.
library;

sealed class HolidayCalendar {
  const HolidayCalendar();

  String get calendarId;

  /// Returns whether [utcDate] (normalized to year/month/day) is a legal
  /// observed holiday under this calendar.
  bool isHoliday(DateTime utcDate);

  /// Returns an optional non-statutory closure advisory note when a date is not
  /// a statutory holiday but commonly carries court or agency closure variance.
  String? closureVarianceAdvisory(DateTime utcDate) => null;

  bool isWeekend(DateTime utcDate) =>
      utcDate.weekday == DateTime.saturday ||
      utcDate.weekday == DateTime.sunday;

  bool isWorkingDay(DateTime utcDate) =>
      !isWeekend(utcDate) && !isHoliday(utcDate);

  static DateTime _nthWeekdayOfMonth(
    int year,
    int month,
    int weekday,
    int nth,
  ) {
    final first = DateTime.utc(year, month, 1);
    final offset = (weekday - first.weekday + 7) % 7;
    return DateTime.utc(year, month, 1 + offset + (nth - 1) * 7);
  }

  static DateTime _lastWeekdayOfMonth(int year, int month, int weekday) {
    final last = DateTime.utc(year, month + 1, 0);
    final offset = (last.weekday - weekday + 7) % 7;
    return DateTime.utc(year, month, last.day - offset);
  }

  /// Applies standard statutory observance shift:
  /// - Saturday -> preceding Friday
  /// - Sunday   -> following Monday
  static DateTime _observedFixedDate(int year, int month, int day) {
    final d = DateTime.utc(year, month, day);
    return switch (d.weekday) {
      DateTime.saturday => d.subtract(const Duration(days: 1)),
      DateTime.sunday => d.add(const Duration(days: 1)),
      _ => d,
    };
  }

  static bool _matchesSameUtcDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Checks whether [date] matches an observed fixed holiday from [year],
  /// including boundary shifts (e.g. Jan 1 of year+1 landing on Saturday is
  /// observed on Dec 31 of [year]).
  static bool _isObservedFixed(DateTime date, int month, int day) {
    final y = date.year;
    if (_matchesSameUtcDay(date, _observedFixedDate(y, month, day))) {
      return true;
    }
    if (month == 1 && day == 1) {
      if (_matchesSameUtcDay(date, _observedFixedDate(y + 1, 1, 1))) {
        return true;
      }
    }
    if (month == 12 && day == 25) {
      if (_matchesSameUtcDay(date, _observedFixedDate(y - 1, 12, 25))) {
        return true;
      }
    }
    return false;
  }

  static bool _isSharedTenHoliday(
    DateTime date, {
    bool includeStandardJuneteenth = true,
  }) {
    final y = date.year;
    // Fixed-date holidays with Sat->Fri / Sun->Mon observance shift:
    // New Year's Day (Jan 1), Juneteenth (Jun 19), Independence Day (Jul 4),
    // Veterans Day (Nov 11), Christmas Day (Dec 25).
    if (_isObservedFixed(date, 1, 1)) return true;
    if (includeStandardJuneteenth && _isObservedFixed(date, 6, 19)) return true;
    if (_isObservedFixed(date, 7, 4)) return true;
    if (_isObservedFixed(date, 11, 11)) return true;
    if (_isObservedFixed(date, 12, 25)) return true;

    // Floating Monday / Thursday holidays:
    // MLK Jr. Day (3rd Mon Jan), Presidents Day (3rd Mon Feb),
    // Memorial Day (last Mon May), Labor Day (1st Mon Sep),
    // Thanksgiving Day (4th Thu Nov).
    if (_matchesSameUtcDay(
      date,
      _nthWeekdayOfMonth(y, 1, DateTime.monday, 3),
    )) {
      return true;
    }
    if (_matchesSameUtcDay(
      date,
      _nthWeekdayOfMonth(y, 2, DateTime.monday, 3),
    )) {
      return true;
    }
    if (_matchesSameUtcDay(date, _lastWeekdayOfMonth(y, 5, DateTime.monday))) {
      return true;
    }
    if (_matchesSameUtcDay(
      date,
      _nthWeekdayOfMonth(y, 9, DateTime.monday, 1),
    )) {
      return true;
    }
    if (_matchesSameUtcDay(
      date,
      _nthWeekdayOfMonth(y, 11, DateTime.thursday, 4),
    )) {
      return true;
    }
    return false;
  }
}

/// Oregon statutory legal holiday calendar under **ORS 187.010**.
///
/// - Includes Oregon's 10 statutory legal holidays with Saturday->Friday and
///   Sunday->Monday observed shifts (ORS 187.010(2)).
/// - Explicitly **excludes** Columbus Day (not a legal holiday in Oregon).
/// - Flags the **Friday after Thanksgiving** (day after 4th Thursday in
///   November) for state agency / Oregon Judicial Department closure variance
///   under **ORS 174.120**.
final class OregonStatutoryCalendar extends HolidayCalendar {
  const OregonStatutoryCalendar();

  @override
  String get calendarId => 'us-or-ors-187-010';

  @override
  bool isHoliday(DateTime utcDate) =>
      HolidayCalendar._isSharedTenHoliday(utcDate);

  /// Returns `true` if [utcDate] is the Friday immediately following
  /// Thanksgiving (4th Thursday of November).
  bool isFridayAfterThanksgiving(DateTime utcDate) {
    final thanksgiving = HolidayCalendar._nthWeekdayOfMonth(
      utcDate.year,
      11,
      DateTime.thursday,
      4,
    );
    final fridayAfter = thanksgiving.add(const Duration(days: 1));
    return HolidayCalendar._matchesSameUtcDay(utcDate, fridayAfter);
  }

  @override
  String? closureVarianceAdvisory(DateTime utcDate) {
    if (isFridayAfterThanksgiving(utcDate)) {
      return 'Note: Friday after Thanksgiving is not a statutory ORS 187.010 holiday, '
          'but many Oregon state offices and courts close or limit filing (ORS 174.120). '
          'Confirm with the clerk or file one day early.';
    }
    return null;
  }
}

/// Washington statutory legal holiday calendar under **RCW 1.16.050**.
///
/// - Includes the 10 shared statutory holidays PLUS **Native American Heritage
///   Day** (the Friday immediately following the 4th Thursday in November,
///   RCW 1.16.050(1)(j)), with Saturday->Friday and Sunday->Monday shifts
///   (RCW 1.16.050(2)–(3)).
/// - Excludes Columbus Day (not a legal holiday under RCW 1.16.050).
final class WashingtonStatutoryCalendar extends HolidayCalendar {
  const WashingtonStatutoryCalendar();

  @override
  String get calendarId => 'us-wa-rcw-1-16-050';

  @override
  bool isHoliday(DateTime utcDate) {
    if (HolidayCalendar._isSharedTenHoliday(utcDate)) return true;
    final thanksgiving = HolidayCalendar._nthWeekdayOfMonth(
      utcDate.year,
      11,
      DateTime.thursday,
      4,
    );
    final nativeAmericanHeritageDay = thanksgiving.add(
      const Duration(days: 1),
    );
    return HolidayCalendar._matchesSameUtcDay(
      utcDate,
      nativeAmericanHeritageDay,
    );
  }
}

/// Utah statutory legal holiday calendar under **Utah Code § 63G-1-301**.
///
/// - Includes the shared statutory holidays, year-gating **Juneteenth**:
///   - `<= 2026` (`§ 63G-1-301(2)(c)–(d)`): preceding Monday when Juneteenth
///     falls Tuesday–Friday (e.g., June 15, 2026), or following Monday when it
///     falls Saturday or Sunday.
///   - `>= 2027` (H.B. 309 / `§ 63G-1-301(1)(a)(ii)`): standard Sat->Fri /
///     Sun->Mon shift (e.g., June 18, 2027).
/// - Adds **Good Friday** for `>= 2027` (S.B. 193 / `§ 63G-1-301(1)(b)(iii)`,
///   Easter Sunday minus 2 days, e.g., March 26, 2027), with a
///   [closureVarianceAdvisory] noting the 4-hour state PTO rule under
///   `§ 63G-1-301(6)`.
/// - Includes **Pioneer Day** (July 24, observed Friday July 23 when Saturday /
///   Monday July 25 when Sunday under `§ 63G-1-301(2)`) and **Columbus Day**
///   (2nd Monday in October, `§ 63G-1-301(1)(b)(vii)`).
final class UtahStatutoryCalendar extends HolidayCalendar {
  const UtahStatutoryCalendar();

  @override
  String get calendarId => 'us-ut-63g-1-301';

  /// Utah Code § 63G-1-301(2)(c)–(d) pre-2027 Juneteenth rule:
  /// Monday stays Monday; Tue–Fri moves to preceding Monday; Sat/Sun moves to
  /// following Monday.
  static DateTime _utahLegacyJuneteenth(int year) {
    final jun19 = DateTime.utc(year, 6, 19);
    return switch (jun19.weekday) {
      DateTime.monday => jun19,
      DateTime.saturday => jun19.add(const Duration(days: 2)),
      DateTime.sunday => jun19.add(const Duration(days: 1)),
      _ => jun19.subtract(Duration(days: jun19.weekday - DateTime.monday)),
    };
  }

  /// Anonymous Gregorian (Meeus/Jones/Butcher) computus for Easter Sunday.
  static DateTime _gregorianEasterSunday(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime.utc(year, month, day);
  }

  /// Returns `true` if [utcDate] is Good Friday (Easter minus 2 days) in 2027
  /// or later under S.B. 193 / Utah Code § 63G-1-301(1)(b)(iii).
  bool isGoodFriday(DateTime utcDate) {
    if (utcDate.year < 2027) return false;
    final goodFriday = _gregorianEasterSunday(
      utcDate.year,
    ).subtract(const Duration(days: 2));
    return HolidayCalendar._matchesSameUtcDay(utcDate, goodFriday);
  }

  @override
  bool isHoliday(DateTime utcDate) {
    if (HolidayCalendar._isSharedTenHoliday(
      utcDate,
      includeStandardJuneteenth: utcDate.year >= 2027,
    )) {
      return true;
    }
    if (utcDate.year <= 2026 &&
        HolidayCalendar._matchesSameUtcDay(
          utcDate,
          _utahLegacyJuneteenth(utcDate.year),
        )) {
      return true;
    }
    if (isGoodFriday(utcDate)) return true;
    if (HolidayCalendar._isObservedFixed(utcDate, 7, 24)) return true;
    final columbusDay = HolidayCalendar._nthWeekdayOfMonth(
      utcDate.year,
      10,
      DateTime.monday,
      2,
    );
    return HolidayCalendar._matchesSameUtcDay(utcDate, columbusDay);
  }

  @override
  String? closureVarianceAdvisory(DateTime utcDate) {
    if (isGoodFriday(utcDate)) {
      return 'Note: Good Friday is a Utah statutory legal holiday starting in '
          '2027 (Utah Code § 63G-1-301(1)(b)(iii)), while state employees '
          'receive a 4-hour state PTO benefit under Utah Code § 63G-1-301(6). '
          'Court and agency filing hours may vary; confirm with the clerk or '
          'file one day early.';
    }
    return null;
  }
}

/// Federal USPS postal holiday calendar under **5 U.S.C. § 6103**.
///
/// Includes all 11 federal holidays (adding **Columbus Day**, 2nd Monday in
/// October) with Saturday->Friday and Sunday->Monday observance shifts.
final class FederalPostalCalendar extends HolidayCalendar {
  const FederalPostalCalendar();

  @override
  String get calendarId => 'us-fed-postal-5usc6103';

  @override
  bool isHoliday(DateTime utcDate) {
    if (HolidayCalendar._isSharedTenHoliday(utcDate)) return true;
    final columbusDay = HolidayCalendar._nthWeekdayOfMonth(
      utcDate.year,
      10,
      DateTime.monday,
      2,
    );
    return HolidayCalendar._matchesSameUtcDay(utcDate, columbusDay);
  }
}
