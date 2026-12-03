import 'dart:math' as math;

import '../models/jurisdiction.dart';

/// Result of an offline NOAA solar sunrise/sunset evaluation for a single instant.
class const SolarScheduleSnapshot({
  required final DateTime evaluatedAtUtc,
  required final DateTime? sunriseUtc,
  required final DateTime? sunsetUtc,
  required final bool isNight,
  required final DateTime nextTransitionUtc,
  required final SolarCoordinates coordinates,
});

/// Pure offline NOAA solar elevation calculator (zero GPS, zero network, zero PII).
///
/// Resolves approximate coordinates from a device's IANA time zone identifier
/// (falling back to the active [JurisdictionConfig] centroid or UTC-offset
/// meridian approximation), calculates sunrise and sunset at standard solar
/// zenith (`90.833°`, i.e., `-0.833°` accounting for atmospheric refraction),
/// and returns the exact UTC instant of the next light/dark transition.
abstract final class SolarScheduleCalculator {
  static const double _zenithDeg = 90.833;
  static const double _degToRad = math.pi / 180.0;
  static const double _radToDeg = 180.0 / math.pi;

  /// Representative coordinates for common IANA time zones (zero PII).
  static const Map<String, SolarCoordinates> timeZoneCentroids = {
    'America/Los_Angeles': SolarCoordinates(
      latitude: 44.9429,
      longitude: -123.0351,
      label: 'Pacific Time',
    ),
    'America/Boise': SolarCoordinates(
      latitude: 43.6150,
      longitude: -116.2023,
      label: 'Mountain Time (ID/OR)',
    ),
    'America/Denver': SolarCoordinates(
      latitude: 39.7392,
      longitude: -104.9903,
      label: 'Mountain Time',
    ),
    'America/Phoenix': SolarCoordinates(
      latitude: 33.4484,
      longitude: -112.0740,
      label: 'Arizona Time',
    ),
    'America/Chicago': SolarCoordinates(
      latitude: 41.8781,
      longitude: -87.6298,
      label: 'Central Time',
    ),
    'America/New_York': SolarCoordinates(
      latitude: 40.7128,
      longitude: -74.0060,
      label: 'Eastern Time',
    ),
    'America/Anchorage': SolarCoordinates(
      latitude: 61.2181,
      longitude: -149.9003,
      label: 'Alaska Time',
    ),
    'Pacific/Honolulu': SolarCoordinates(
      latitude: 21.3069,
      longitude: -157.8583,
      label: 'Hawaii Time',
    ),
    'America/Puerto_Rico': SolarCoordinates(
      latitude: 18.4655,
      longitude: -66.1057,
      label: 'Atlantic Time',
    ),
    'America/Vancouver': SolarCoordinates(
      latitude: 49.2827,
      longitude: -123.1207,
      label: 'Pacific Time',
    ),
    'America/Toronto': SolarCoordinates(
      latitude: 43.6532,
      longitude: -79.3832,
      label: 'Eastern Time',
    ),
    'Europe/London': SolarCoordinates(
      latitude: 51.5072,
      longitude: -0.1276,
      label: 'UK Time',
    ),
    'Europe/Berlin': SolarCoordinates(
      latitude: 52.5200,
      longitude: 13.4050,
      label: 'Central European Time',
    ),
    'Asia/Tokyo': SolarCoordinates(
      latitude: 35.6762,
      longitude: 139.6503,
      label: 'Japan Time',
    ),
    'Australia/Sydney': SolarCoordinates(
      latitude: -33.8688,
      longitude: 151.2093,
      label: 'Australian Eastern Time',
    ),
  };

  /// Resolves approximate [SolarCoordinates] without GPS or network calls.
  static SolarCoordinates resolveCoordinates({
    String? ianaTimeZone,
    Duration? utcOffset,
    JurisdictionConfig fallbackJurisdiction =
        JurisdictionRegistry.defaultJurisdiction,
  }) {
    if (ianaTimeZone != null) {
      if (timeZoneCentroids[ianaTimeZone] case final match?) {
        return match;
      }
    }
    if (utcOffset != null) {
      final lon = (utcOffset.inMinutes / 4.0).clamp(-180.0, 180.0);
      return SolarCoordinates(
        latitude: fallbackJurisdiction.solarCentroid.latitude,
        longitude: lon,
        label: 'Local time zone',
      );
    }
    return fallbackJurisdiction.solarCentroid;
  }

  /// Computes UTC sunrise and sunset for the UTC calendar date of [dayUtc]
  /// at [coordinates]. Returns `(null, null)` only under polar day/night.
  static ({DateTime? sunriseUtc, DateTime? sunsetUtc, bool polarNight})
  computeSunTimesForUtcDate(DateTime dayUtc, SolarCoordinates coordinates) {
    final dayStart = DateTime.utc(dayUtc.year, dayUtc.month, dayUtc.day);
    final dayOfYear =
        dayStart.difference(DateTime.utc(dayUtc.year, 1, 1)).inDays + 1;

    // Fractional year (radians) at solar noon approximation (NOAA equations).
    final gamma = (2.0 * math.pi / 365.0) * (dayOfYear - 1);

    // Equation of time in minutes.
    final eqTime =
        229.18 *
        (0.000075 +
            0.001868 * math.cos(gamma) -
            0.032077 * math.sin(gamma) -
            0.014615 * math.cos(2 * gamma) -
            0.040849 * math.sin(2 * gamma));

    // Solar declination angle in radians.
    final decl =
        0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.00148 * math.sin(3 * gamma);

    final latRad = coordinates.latitude * _degToRad;
    final cosHa =
        (math.cos(_zenithDeg * _degToRad) /
            (math.cos(latRad) * math.cos(decl))) -
        math.tan(latRad) * math.tan(decl);

    if (cosHa > 1.0) {
      // Polar night (sun never rises above horizon).
      return (sunriseUtc: null, sunsetUtc: null, polarNight: true);
    }
    if (cosHa < -1.0) {
      // Midnight sun (sun never sets).
      return (sunriseUtc: null, sunsetUtc: null, polarNight: false);
    }

    final haDeg = math.acos(cosHa) * _radToDeg;
    final sunriseMinutesUtc =
        720.0 - 4.0 * (coordinates.longitude + haDeg) - eqTime;
    final sunsetMinutesUtc =
        720.0 - 4.0 * (coordinates.longitude - haDeg) - eqTime;

    final sunriseUtc = dayStart.add(
      Duration(seconds: (sunriseMinutesUtc * 60.0).round()),
    );
    final sunsetUtc = dayStart.add(
      Duration(seconds: (sunsetMinutesUtc * 60.0).round()),
    );
    return (sunriseUtc: sunriseUtc, sunsetUtc: sunsetUtc, polarNight: false);
  }

  /// Evaluates whether [instantUtc] is currently night or day at [coordinates],
  /// along with the exact UTC instant of the next sunrise/sunset transition.
  static SolarScheduleSnapshot evaluate({
    required DateTime instantUtc,
    required SolarCoordinates coordinates,
  }) {
    final now = instantUtc.toUtc();
    // Estimate local solar calendar date from longitude so late-evening UTC
    // dates in Western Hemisphere zones (e.g. Oregon at 21:00 PST = 05:00 UTC
    // next day) pair with the same local day's sunrise and sunset.
    final approxSolarOffset = Duration(
      minutes: (coordinates.longitude * 4.0).round(),
    );
    final localSolarDate = now.add(approxSolarOffset);
    final baseDayUtc = DateTime.utc(
      localSolarDate.year,
      localSolarDate.month,
      localSolarDate.day,
    );

    final today = computeSunTimesForUtcDate(baseDayUtc, coordinates);
    if (today.sunriseUtc == null || today.sunsetUtc == null) {
      return SolarScheduleSnapshot(
        evaluatedAtUtc: now,
        sunriseUtc: null,
        sunsetUtc: null,
        isNight: today.polarNight,
        nextTransitionUtc: now.add(const Duration(hours: 6)),
        coordinates: coordinates,
      );
    }

    final sunrise = today.sunriseUtc!;
    final sunset = today.sunsetUtc!;
    final isDay = !now.isBefore(sunrise) && now.isBefore(sunset);

    final DateTime nextTransition;
    if (now.isBefore(sunrise)) {
      nextTransition = sunrise;
    } else if (now.isBefore(sunset)) {
      nextTransition = sunset;
    } else {
      final tomorrow = computeSunTimesForUtcDate(
        baseDayUtc.add(const Duration(days: 1)),
        coordinates,
      );
      nextTransition =
          tomorrow.sunriseUtc ?? now.add(const Duration(hours: 12));
    }

    return SolarScheduleSnapshot(
      evaluatedAtUtc: now,
      sunriseUtc: sunrise,
      sunsetUtc: sunset,
      isNight: !isDay,
      nextTransitionUtc: nextTransition,
      coordinates: coordinates,
    );
  }
}
