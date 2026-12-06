import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:test/test.dart';

void main() {
  group('OregonStatutoryCalendar (ORS 187.010) vs FederalPostalCalendar', () {
    const oregon = OregonStatutoryCalendar();
    const postal = FederalPostalCalendar();

    test('excludes Columbus Day in Oregon but includes it in USPS FederalPostalCalendar', () {
      // 2026-10-12 is 2nd Monday in October (Columbus Day / Indigenous Peoples' Day)
      final columbus2026 = DateTime.utc(2026, 10, 12);
      expect(oregon.isHoliday(columbus2026), isFalse);
      expect(postal.isHoliday(columbus2026), isTrue);
    });

    test('applies Saturday->Friday and Sunday->Monday observed shifts', () {
      // Independence Day 2026 is Saturday July 4 -> observed Friday July 3
      expect(oregon.isHoliday(DateTime.utc(2026, 7, 3)), isTrue);
      expect(postal.isHoliday(DateTime.utc(2026, 7, 3)), isTrue);
      expect(oregon.isHoliday(DateTime.utc(2026, 7, 4)), isFalse);

      // Independence Day 2027 is Sunday July 4 -> observed Monday July 5
      expect(oregon.isHoliday(DateTime.utc(2027, 7, 5)), isTrue);
      expect(postal.isHoliday(DateTime.utc(2027, 7, 5)), isTrue);

      // New Year's Day 2028 is Saturday Jan 1 -> observed Friday Dec 31, 2027
      expect(oregon.isHoliday(DateTime.utc(2027, 12, 31)), isTrue);
      expect(postal.isHoliday(DateTime.utc(2027, 12, 31)), isTrue);
    });

    test('flags Friday after Thanksgiving under ORS 174.120 without treating it as statutory ORS 187.010 holiday', () {
      // Thanksgiving 2026 is Thursday Nov 26; Friday after is Nov 27
      final thanksgiving = DateTime.utc(2026, 11, 26);
      final fridayAfter = DateTime.utc(2026, 11, 27);

      expect(oregon.isHoliday(thanksgiving), isTrue);
      expect(oregon.isHoliday(fridayAfter), isFalse);
      expect(oregon.isFridayAfterThanksgiving(fridayAfter), isTrue);
      expect(
        oregon.closureVarianceAdvisory(fridayAfter),
        contains('ORS 174.120'),
      );

      final calc = DeadlineCalculator.compute(
        startDateUtc: DateTime.utc(2026, 11, 25),
        baseDays: 1,
        unit: ClockUnit.judicial,
      );
      expect(calc.targetDateUtc, equals(fridayAfter));
      expect(calc.advisoryNote, contains('ORS 174.120'));
    });

    test(
      'computes 10/13-day nonpayment notice + 3-day mailed rule cleanly',
      () {
        final calc10 = DeadlineCalculator.compute(
          startDateUtc: DateTime.utc(2026, 12, 1),
          baseDays: 10,
          unit: ClockUnit.calendar,
        );
        expect(calc10.targetDateUtc, equals(DateTime.utc(2026, 12, 11)));
        expect(calc10.totalDays, equals(10));

        final calc16 = DeadlineCalculator.compute(
          startDateUtc: DateTime.utc(2026, 12, 1),
          baseDays: 13,
          mailExtraDays: 3,
          unit: ClockUnit.calendar,
        );
        expect(calc16.targetDateUtc, equals(DateTime.utc(2026, 12, 17)));
        expect(calc16.totalDays, equals(16));
      },
    );
  });

  group('IcsGenerator (RFC 5545)', () {
    test(
      'generates valid all-day VEVENT with -P2D alarm and 75-octet folding',
      () {
        final ics = IcsGenerator.generateEvent(
          targetDateUtc: DateTime.utc(2026, 12, 17),
          title: 'Oregon nonpayment notice deadline, check mail; keep copy',
          note: 'Earliest date. Add 3 days if only mailed (13-day notice if served day 5–7) and call 211 immediately for rental assistance.',
          nowUtc: DateTime.utc(2026, 12, 2, 12, 0, 0),
        );
        expect(ics, contains('DTSTART;VALUE=DATE:20261217\r\n'));
        expect(ics, contains('DTEND;VALUE=DATE:20261218\r\n'));
        expect(ics, contains('TRIGGER:-P2D\r\n'));
        expect(ics, contains(r'deadline\, check mail\; keep copy'));
        for (final line in ics.split('\r\n')) {
          expect(line.codeUnits.length, lessThanOrEqualTo(75));
        }
      },
    );

    test(
      'parseIsoDateUtc handles date-only YYYY-MM-DD strings without timezone off-by-one shifts across year boundaries and leap years',
      () {
        final dec31 = parseIsoDateUtc('2026-12-31');
        expect(dec31, equals(DateTime.utc(2026, 12, 31)));
        expect(formatIsoDate(dec31!), equals('2026-12-31'));

        final jan1 = DeadlineCalculator.addCalendarDays(dec31, 1);
        expect(jan1, equals(DateTime.utc(2027, 1, 1)));
        expect(formatIsoDate(jan1), equals('2027-01-01'));

        final leapDay = parseIsoDateUtc('2028-02-29');
        expect(leapDay, equals(DateTime.utc(2028, 2, 29)));
        expect(parseIsoDateUtc('2026-02-29'), isNull);

        // Pacific evening (Dec 3 22:30 PST = Dec 4 06:30Z) resolves to the
        // Oregon civil date, not the UTC date.
        final resolved = resolveAsOfDate(
          nowUtc: DateTime.utc(2026, 12, 4, 6, 30),
        );
        expect(resolved, equals('2026-12-03'));
      },
    );

    group('America/Los_Angeles as_of fallback (audit P1)', () {
      test('audit exact case: 2026-12-04T01:00Z resolves to 2026-12-03', () {
        expect(
          resolveAsOfDate(nowUtc: DateTime.utc(2026, 12, 4, 1)),
          equals('2026-12-03'),
        );
        expect(
          resolveAsOfDate(nowUtc: DateTime.utc(2026, 12, 4, 8)),
          equals('2026-12-04'),
        );
      });

      test('PST/PDT boundaries follow the US second-Sunday-March / '
          'first-Sunday-November rule', () {
        // 2026 DST: Mar 8 10:00Z → Nov 1 09:00Z.
        expect(
          toPacificWallClock(DateTime.utc(2026, 3, 8, 9, 59)).hour,
          equals(1),
        ); // 01:59 PST
        expect(
          toPacificWallClock(DateTime.utc(2026, 3, 8, 10)).hour,
          equals(3),
        ); // 03:00 PDT
        expect(
          toPacificWallClock(DateTime.utc(2026, 11, 1, 8, 59)).hour,
          equals(1),
        ); // 01:59 PDT
        expect(
          toPacificWallClock(DateTime.utc(2026, 11, 1, 9)).hour,
          equals(1),
        ); // 01:00 PST (repeated hour)
        // Summer evening: Jul 4 06:30Z = Jul 3 23:30 PDT.
        expect(
          resolveAsOfDate(nowUtc: DateTime.utc(2026, 7, 4, 6, 30)),
          equals('2026-07-03'),
        );
        expect(
          resolveAsOfDate(nowUtc: DateTime.utc(2026, 7, 4, 7)),
          equals('2026-07-04'),
        );
      });

      test('floorDate clamp and explicit overrides still win', () {
        expect(
          resolveAsOfDate(
            nowUtc: DateTime.utc(2026, 12, 4, 1),
            floorDate: '2026-12-10',
          ),
          equals('2026-12-10'),
        );
        expect(
          resolveAsOfDate(
            envAsOf: '2027-01-01',
            nowUtc: DateTime.utc(2026, 12, 4, 1),
          ),
          equals('2027-01-01'),
        );
        expect(asOfTimeZoneLabel, equals('PT'));
        expect(asOfTimeZoneId, equals('America/Los_Angeles'));
      });
    });

    group('JurisdictionConfig civil-time rule (Phase 3 readiness)', () {
      const utahStub = JurisdictionRegistry.utah;

      test('Oregon declares PT (-8/-7) consistent with defaultTimeZone', () {
        const or = JurisdictionRegistry.oregon;
        expect(identical(or.civilTime, CivilTimeRule.pacific), isTrue);
        expect(or.civilTime.standardUtcOffsetHours, equals(-8));
        expect(or.civilTime.observesUsDst, isTrue);
        expect(or.civilTime.label, equals('PT'));
        expect(or.civilTime.ianaId, equals(or.defaultTimeZone));
      });

      test('Mountain rule (Utah) uses MST -7 / MDT -6 boundaries', () {
        const mt = CivilTimeRule.mountain;
        expect(mt.label, equals('MT'));
        // 2026 MDT: Mar 8 09:00Z -> Nov 1 08:00Z.
        expect(toCivilWallClock(DateTime.utc(2026, 3, 8, 8, 59), mt).hour, 1);
        expect(toCivilWallClock(DateTime.utc(2026, 3, 8, 9), mt).hour, 3);
        expect(toCivilWallClock(DateTime.utc(2026, 11, 1, 7, 59), mt).hour, 1);
        expect(toCivilWallClock(DateTime.utc(2026, 11, 1, 8), mt).hour, 1);
        expect(
          formatIsoDate(toCivilWallClock(DateTime.utc(2026, 12, 4, 6, 30), mt)),
          equals('2026-12-03'),
        );
        expect(
          formatIsoDate(toCivilWallClock(DateTime.utc(2026, 12, 4, 7), mt)),
          equals('2026-12-04'),
        );
      });

      test('resolveAsOfDate follows the jurisdiction rule (PT vs MT)', () {
        final instant = DateTime.utc(2026, 12, 4, 7, 30);
        expect(resolveAsOfDate(nowUtc: instant), equals('2026-12-03'));
        expect(
          resolveAsOfDate(
            nowUtc: instant,
            jurisdiction: JurisdictionRegistry.oregon,
          ),
          equals('2026-12-03'),
        );
        expect(
          resolveAsOfDate(nowUtc: instant, jurisdiction: utahStub),
          equals('2026-12-04'),
        );
      });

      test('non-DST rule (e.g. Arizona MST) never shifts in summer', () {
        const mstOnly = CivilTimeRule(
          standardUtcOffsetHours: -7,
          observesUsDst: false,
          label: 'MST',
          ianaId: 'America/Phoenix',
        );
        final julyInstant = DateTime.utc(2026, 7, 4, 6, 30);
        expect(
          formatIsoDate(toCivilWallClock(julyInstant, mstOnly)),
          equals('2026-07-03'),
        );
        expect(
          formatIsoDate(toCivilWallClock(julyInstant, CivilTimeRule.mountain)),
          equals('2026-07-04'),
        );
        expect(
          toPacificWallClock(julyInstant),
          equals(toCivilWallClock(julyInstant, CivilTimeRule.pacific)),
        );
      });
    });
  });

  group('ClockUnit.calendarCourt (ORS 174.120 / ORCP 10 A roll-forward)', () {
    test('parses the calendar_court wire value', () {
      expect(ClockUnit.fromWire('calendar_court'), ClockUnit.calendarCourt);
      expect(ClockUnit.calendarCourt.wireValue, 'calendar_court');
    });

    test('Sunday final day rolls to Monday; plain calendar does not', () {
      final start = DateTime.utc(2026, 11, 27); // +30d = Sun, Dec 27, 2026
      final court = DeadlineCalculator.compute(
        startDateUtc: start,
        baseDays: 30,
        unit: ClockUnit.calendarCourt,
      );
      final plain = DeadlineCalculator.compute(
        startDateUtc: start,
        baseDays: 30,
        unit: ClockUnit.calendar,
      );
      expect(court.targetDateUtc, DateTime.utc(2026, 12, 28));
      expect(plain.targetDateUtc, DateTime.utc(2026, 12, 27));
    });

    test('ORS 187.010 holiday final day rolls past the weekend', () {
      // +30d = Fri, Dec 25, 2026 (Christmas) -> Sat, Sun -> Mon, Dec 28.
      final calc = DeadlineCalculator.compute(
        startDateUtc: DateTime.utc(2026, 11, 25),
        baseDays: 30,
        unit: ClockUnit.calendarCourt,
      );
      expect(calc.targetDateUtc, DateTime.utc(2026, 12, 28));
    });

    test('weekday final day is unchanged', () {
      final calc = DeadlineCalculator.compute(
        startDateUtc: DateTime.utc(2026, 12, 1),
        baseDays: 30,
        unit: ClockUnit.calendarCourt,
      );
      expect(calc.targetDateUtc, DateTime.utc(2026, 12, 31));
    });
  });

  group('Multi-state statutory calendars (WA RCW 1.16.050 & UT § 63G-1-301)', () {
    test('Washington includes Native American Heritage Day and excludes Columbus Day', () {
      const wa = WashingtonStatutoryCalendar();
      const orCal = OregonStatutoryCalendar();
      // Day after Thanksgiving 2026: Friday, Nov 27, 2026
      expect(wa.isHoliday(DateTime.utc(2026, 11, 27)), isTrue);
      expect(orCal.isHoliday(DateTime.utc(2026, 11, 27)), isFalse);
      // Columbus Day 2026: Monday, Oct 12, 2026
      expect(wa.isHoliday(DateTime.utc(2026, 10, 12)), isFalse);

      // 1 court day from Wed Nov 25, 2026 in WA skips Thu Nov 26 (Thanksgiving),
      // Fri Nov 27 (Native American Heritage Day), Sat, Sun -> Mon Nov 30, 2026.
      final waCalc = DeadlineCalculator.compute(
        startDateUtc: DateTime.utc(2026, 11, 25),
        baseDays: 1,
        unit: ClockUnit.judicial,
        statutoryCalendar: DeadlineCalculator.calendarForJurisdiction('us-wa'),
      );
      expect(waCalc.targetDateUtc, DateTime.utc(2026, 11, 30));
    });

    test('Utah observes Pioneer Day (July 24, with Sat/Sun shift) and Columbus Day', () {
      const ut = UtahStatutoryCalendar();
      // 2026-07-24 is Friday -> holiday on July 24
      expect(ut.isHoliday(DateTime.utc(2026, 7, 24)), isTrue);
      // 2027-07-24 is Saturday -> observed Friday July 23, 2027
      expect(ut.isHoliday(DateTime.utc(2027, 7, 23)), isTrue);
      // 2022-07-24 was Sunday -> observed Monday July 25, 2022
      expect(ut.isHoliday(DateTime.utc(2022, 7, 25)), isTrue);
      // Columbus Day (2nd Mon Oct): Oct 12, 2026 -> holiday in Utah
      expect(ut.isHoliday(DateTime.utc(2026, 10, 12)), isTrue);
      // Friday after Thanksgiving is NOT a state court holiday in Utah
      expect(ut.isHoliday(DateTime.utc(2026, 11, 27)), isFalse);

      // 3-day calendar_court deadline landing on Pioneer Day (Fri Jul 24, 2026)
      // rolls forward to Monday Jul 27, 2026.
      final utCalc = DeadlineCalculator.compute(
        startDateUtc: DateTime.utc(2026, 7, 21),
        baseDays: 3,
        unit: ClockUnit.calendarCourt,
        statutoryCalendar: DeadlineCalculator.calendarForJurisdiction('us-ut'),
      );
      expect(utCalc.targetDateUtc, DateTime.utc(2026, 7, 27));

      // resolveAsOfDate uses JurisdictionRegistry.utah Mountain Time
      expect(
        resolveAsOfDate(
          nowUtc: DateTime.utc(2026, 12, 4, 7, 30),
          jurisdiction: JurisdictionRegistry.utah,
        ),
        equals('2026-12-04'),
      );
    });

    test('ClockUnit.business skips state statutory holidays alongside weekends', () {
      // Thu, Jul 23, 2026 + 3 business days in Utah:
      // Fri Jul 24 (Pioneer Day holiday) & Sat/Sun skipped -> Mon Jul 27, Tue Jul 28, Wed Jul 29.
      final utBusiness = DeadlineCalculator.compute(
        startDateUtc: DateTime.utc(2026, 7, 23),
        baseDays: 3,
        unit: ClockUnit.business,
        statutoryCalendar: DeadlineCalculator.calendarForJurisdiction('us-ut'),
      );
      expect(utBusiness.targetDateUtc, DateTime.utc(2026, 7, 29));

      // Thu, Jul 2, 2026 + 1 business day in Oregon:
      // Fri Jul 3 (Independence Day observed under ORS 187.010) & Sat/Sun skipped -> Mon Jul 6.
      final orBusiness = DeadlineCalculator.compute(
        startDateUtc: DateTime.utc(2026, 7, 2),
        baseDays: 1,
        unit: ClockUnit.business,
        statutoryCalendar: DeadlineCalculator.calendarForJurisdiction('us-or'),
      );
      expect(orBusiness.targetDateUtc, DateTime.utc(2026, 7, 6));
    });
  });
}
