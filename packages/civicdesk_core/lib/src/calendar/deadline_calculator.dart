import '../models/enums.dart';
import 'statutory_calendar.dart';

class const DeadlineCalculation({
  required final DateTime startDateUtc,
  required final DateTime targetDateUtc,
  required final int totalDays,
  required final ClockUnit unit,
  final String? advisoryNote,
});

/// Computes statutory, business, and judicial deadlines using state-specific
/// [HolidayCalendar] (`OregonStatutoryCalendar`, `WashingtonStatutoryCalendar`,
/// `UtahStatutoryCalendar`) and [FederalPostalCalendar] rules.
abstract final class DeadlineCalculator {
  static const OregonStatutoryCalendar oregonCalendar =
      OregonStatutoryCalendar();
  static const WashingtonStatutoryCalendar washingtonCalendar =
      WashingtonStatutoryCalendar();
  static const UtahStatutoryCalendar utahCalendar = UtahStatutoryCalendar();
  static const FederalPostalCalendar postalCalendar = FederalPostalCalendar();

  /// Resolves the state statutory holiday calendar for [jurisdictionCode].
  static HolidayCalendar calendarForJurisdiction(String? jurisdictionCode) =>
      switch (jurisdictionCode) {
        'us-wa' => washingtonCalendar,
        'us-ut' => utahCalendar,
        _ => oregonCalendar,
      };

  /// Checks whether [startDateUtc] is outside the safe resident sanity window
  /// (`-366` days to `+1826` days relative to [referenceUtc]).
  static bool isOutOfBounds(DateTime startDateUtc, {DateTime? referenceUtc}) {
    final now = referenceUtc ?? DateTime.now().toUtc();
    final diffDays = startDateUtc.difference(now).inMilliseconds / 86400000.0;
    return diffDays < -366 || diffDays > 1826;
  }

  /// Adds [days] calendar days to [baseUtc].
  static DateTime addCalendarDays(DateTime baseUtc, int days) =>
      DateTime.utc(baseUtc.year, baseUtc.month, baseUtc.day + days);

  /// Adds [days] working days to [baseUtc].
  ///
  /// When [calendar] is non-null (e.g., [OregonStatutoryCalendar] for judicial
  /// clocks or [FederalPostalCalendar] for USPS postal deadlines), legal
  /// observed holidays on that calendar are also skipped.
  static DateTime addWorkingDays(
    DateTime baseUtc,
    int days, {
    HolidayCalendar? calendar,
  }) {
    var cursor = DateTime.utc(baseUtc.year, baseUtc.month, baseUtc.day);
    var added = 0;
    while (added < days) {
      cursor = DateTime.utc(cursor.year, cursor.month, cursor.day + 1);
      final isWeekend =
          cursor.weekday == DateTime.saturday ||
          cursor.weekday == DateTime.sunday;
      if (isWeekend) continue;
      if (calendar != null && calendar.isHoliday(cursor)) continue;
      added++;
    }
    return cursor;
  }

  /// Rolls [dateUtc] forward past Saturdays, Sundays, and [calendar] holidays
  /// to the next court day (ORS 174.120; ORCP 10 A).
  static DateTime rollForwardToCourtDay(
    DateTime dateUtc,
    HolidayCalendar calendar,
  ) {
    var cursor = DateTime.utc(dateUtc.year, dateUtc.month, dateUtc.day);
    while (cursor.weekday == DateTime.saturday ||
        cursor.weekday == DateTime.sunday ||
        calendar.isHoliday(cursor)) {
      cursor = DateTime.utc(cursor.year, cursor.month, cursor.day + 1);
    }
    return cursor;
  }

  /// For ORS 105.159(1)(b) 4-day Notice of Restitution deadlines: if [dateUtc]
  /// lands on a Saturday, Sunday, or [calendar] legal holiday, extends through
  /// 11:59 p.m. on the day immediately preceding the next judicial day.
  static DateTime rollToNightBeforeCourtDay(
    DateTime dateUtc,
    HolidayCalendar calendar,
  ) {
    final base = DateTime.utc(dateUtc.year, dateUtc.month, dateUtc.day);
    final isNonJudicial =
        base.weekday == DateTime.saturday ||
        base.weekday == DateTime.sunday ||
        calendar.isHoliday(base);
    if (!isNonJudicial) return base;
    final nextCourtDay = rollForwardToCourtDay(base, calendar);
    return addCalendarDays(nextCourtDay, -1);
  }

  static DateTime _computeCalendarCourt({
    required DateTime startDateUtc,
    required int baseDays,
    required int mailExtraDays,
    required HolidayCalendar statutoryCalendar,
  }) {
    // ORCP 10 A: Oregon court periods shorter than 7 days exclude intermediate
    // Saturdays, Sundays, and ORS 187.010 legal holidays.
    if (statutoryCalendar is OregonStatutoryCalendar &&
        baseDays > 0 &&
        baseDays < 7) {
      final baseTarget = addWorkingDays(
        startDateUtc,
        baseDays,
        calendar: statutoryCalendar,
      );
      if (mailExtraDays > 0) {
        return rollForwardToCourtDay(
          addCalendarDays(baseTarget, mailExtraDays),
          statutoryCalendar,
        );
      }
      return baseTarget;
    }
    return rollForwardToCourtDay(
      addCalendarDays(startDateUtc, baseDays + mailExtraDays),
      statutoryCalendar,
    );
  }

  /// Computes a deadline for [startDateUtc], optional [mailExtraDays], and [unit].
  ///
  /// Flags Oregon ORS 174.120 Friday-after-Thanksgiving closure variance if the
  /// resulting date (or judicial path) lands on that day.
  static DeadlineCalculation compute({
    required DateTime startDateUtc,
    required int baseDays,
    int mailExtraDays = 0,
    required ClockUnit unit,
    HolidayCalendar statutoryCalendar = oregonCalendar,
  }) {
    final totalDays = baseDays + mailExtraDays;
    final target = switch (unit) {
      ClockUnit.judicial => addWorkingDays(
        startDateUtc,
        totalDays,
        calendar: statutoryCalendar,
      ),
      ClockUnit.business => addWorkingDays(startDateUtc, totalDays),
      ClockUnit.calendar => addCalendarDays(startDateUtc, totalDays),
      ClockUnit.calendarCourt => _computeCalendarCourt(
        startDateUtc: startDateUtc,
        baseDays: baseDays,
        mailExtraDays: mailExtraDays,
        statutoryCalendar: statutoryCalendar,
      ),
      ClockUnit.calendarBeforeCourt => rollToNightBeforeCourtDay(
        addCalendarDays(startDateUtc, totalDays),
        statutoryCalendar,
      ),
    };

    String? advisory = statutoryCalendar.closureVarianceAdvisory(target);
    if (advisory == null &&
        mailExtraDays > 0 &&
        postalCalendar.isHoliday(target)) {
      advisory =
          'Note: Falls on a USPS federal postal holiday (no mail delivery).';
    }

    return DeadlineCalculation(
      startDateUtc: DateTime.utc(
        startDateUtc.year,
        startDateUtc.month,
        startDateUtc.day,
      ),
      targetDateUtc: target,
      totalDays: totalDays,
      unit: unit,
      advisoryNote: advisory,
    );
  }
}
