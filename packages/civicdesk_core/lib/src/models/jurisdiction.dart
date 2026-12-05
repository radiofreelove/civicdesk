/// Typed jurisdiction and project configuration to eliminate hardcoded
/// state-specific UI chrome ahead of Phase 2 multi-state expansion.
library;

class const SolarCoordinates({
  required final double latitude,
  required final double longitude,
  required final String label,
});

/// Civil-time rule used to derive a jurisdiction's calendar date (`as_of`)
/// from a UTC instant without a tz database.
///
/// [standardUtcOffsetHours] is the standard-time offset (PT `-8`, MT `-7`).
/// When [observesUsDst] is true the US Energy Policy Act of 2005 rule applies:
/// +1 h from the second Sunday of March at 02:00 local standard time until the
/// first Sunday of November at 02:00 local daylight time.
class const CivilTimeRule({
  required final int standardUtcOffsetHours,
  required final bool observesUsDst,
  required final String label,
  required final String ianaId,
}) {
  /// Pacific Time (Oregon, Washington): PST −8 / PDT −7.
  static const CivilTimeRule pacific = CivilTimeRule(
    standardUtcOffsetHours: -8,
    observesUsDst: true,
    label: 'PT',
    ianaId: 'America/Los_Angeles',
  );

  /// Mountain Time (Utah, Phase 3): MST −7 / MDT −6.
  static const CivilTimeRule mountain = CivilTimeRule(
    standardUtcOffsetHours: -7,
    observesUsDst: true,
    label: 'MT',
    ianaId: 'America/Denver',
  );
}

class const JurisdictionConfig({
  required final String code,
  required final String name,
  required final String allTopicsLabel,
  required final String contextPrefix,
  required final String helplineHeading,
  required final String helplinePurpose,
  required final String helplineShortPhone,
  required final String helplineTollFreeDisplay,
  required final String helplineTollFreeHref,
  required final String helplineSmsCode,
  required final String helplineSmsNote,
  required final String legalAidName,
  required final String legalAidPurpose,
  required final String legalAidDirectoryUrl,
  required final String legalAidDisplayHost,
  required final String defaultTimeZone,
  required final CivilTimeRule civilTime,
  required final SolarCoordinates solarCentroid,
  required final String statutoryCalendarId,
});

class const SiteStewardConfig({
  required final String siteName,
  required final String siteOrigin,
  required final String siteHost,
  required final String repoUrl,
  required final String stewardName,
  required final String stewardEmail,
  required final String quickExitUrl,
});

abstract final class JurisdictionRegistry {
  /// Single canonical production origin shared across sitemap, robots.txt,
  /// canonical links, OpenGraph URLs, and JSON-LD structured data.
  static const String canonicalOrigin = 'https://civicdesk.net';

  static const SiteStewardConfig steward = SiteStewardConfig(
    siteName: 'CivicDesk',
    siteOrigin: canonicalOrigin,
    siteHost: 'civicdesk.net',
    repoUrl: 'https://github.com/radiofreelove/civicdesk',
    stewardName: 'Theia',
    stewardEmail: 'rocicorp@muse.ai',
    quickExitUrl: 'https://www.weather.gov',
  );

  /// Phase 1 Oregon pilot configuration (Salem / Willamette Valley centroid).
  static const JurisdictionConfig oregon = JurisdictionConfig(
    code: 'us-or',
    name: 'Oregon',
    allTopicsLabel: 'All Oregon topics',
    contextPrefix: 'Oregon',
    helplineHeading: 'Talk to a person in Oregon:',
    helplinePurpose: 'Shelter, rent & local help',
    helplineShortPhone: '211',
    helplineTollFreeDisplay: '1-866-698-6155',
    helplineTollFreeHref: 'tel:18666986155',
    helplineSmsCode: '898211',
    helplineSmsNote: 'text your ZIP code to 898211 (English & Spanish)',
    legalAidName: 'Oregon Law Help',
    legalAidPurpose: 'Legal aid',
    legalAidDirectoryUrl:
        'https://oregonlawhelp.org/Search-for-lawyers-legal-help',
    legalAidDisplayHost: 'oregonlawhelp.org',
    defaultTimeZone: 'America/Los_Angeles',
    civilTime: CivilTimeRule.pacific,
    solarCentroid: SolarCoordinates(
      latitude: 44.9429,
      longitude: -123.0351,
      label: 'Oregon',
    ),
    statutoryCalendarId: 'us-or-ors-187-010',
  );

  static const JurisdictionConfig defaultJurisdiction = oregon;

  static const Map<String, JurisdictionConfig> byCode = {'us-or': oregon};

  static JurisdictionConfig resolve(String? jurisdictionCode) =>
      byCode[jurisdictionCode] ?? defaultJurisdiction;
}
