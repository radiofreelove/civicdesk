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

class const FacilitatorLink({
  required final String label,
  required final String url,
});

class const JurisdictionConfig({
  required final String code,
  required final String slugPrefix,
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
  required final String statutoryNoticeHeader,
  required final String mailServiceCite,
  required final String facilitatorHeading,
  required final String facilitatorSummary,
  required final List<FacilitatorLink> facilitatorLinks,
});

class const SiteStewardConfig({
  required final String siteName,
  required final String siteOrigin,
  required final String siteHost,
  required final String repoUrl,
  required final String stewardName,
  required final String stewardEmail,
  required final String quickExitUrl,
}) {
  /// Capitalized form for sentence starts and standalone metadata labels
  /// (e.g. `'The Editor'` from `'the Editor'`).
  String get stewardTitle => stewardName.isEmpty
      ? stewardName
      : '${stewardName[0].toUpperCase()}${stewardName.substring(1)}';
}

abstract final class JurisdictionRegistry {
  /// Single canonical production origin shared across sitemap, robots.txt,
  /// canonical links, OpenGraph URLs, and JSON-LD structured data.
  static const String canonicalOrigin = 'https://civicdesk.net';

  static const SiteStewardConfig steward = SiteStewardConfig(
    siteName: 'CivicDesk',
    siteOrigin: canonicalOrigin,
    siteHost: 'civicdesk.net',
    repoUrl: 'https://github.com/radiofreelove/civicdesk',
    stewardName: 'the Editor',
    stewardEmail: 'editor@civicdesk.net',
    quickExitUrl: 'https://www.weather.gov',
  );

  /// Oregon configuration (Salem / Willamette Valley centroid).
  static const JurisdictionConfig oregon = JurisdictionConfig(
    code: 'us-or',
    slugPrefix: 'or',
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
    statutoryNoticeHeader: 'OREGON STATUTORY NOTICE - PRINT, SIGN & SERVE',
    mailServiceCite: 'ORS 90.155',
    facilitatorHeading: 'Oregon court facilitators & Licensed Paralegals',
    facilitatorSummary:
        'In Oregon housing and family court cases, free county Family Law Facilitators (ORS 3.428) check form packets without giving legal advice. Licensed Paralegals handle residential landlord-tenant and non-FAPA family matters, but cannot handle FAPA restraining orders (RLP 11.1(b)(13)), out-of-state order modifications, or QDRO drafting.',
    facilitatorLinks: [
      FacilitatorLink(
        label: 'Family Law Facilitators (ORS 3.428)',
        url:
            'https://www.courts.oregon.gov/programs/family/courtinfo/Pages/default.aspx',
      ),
      FacilitatorLink(
        label: 'OSB Legal Referral & Modest Means',
        url: 'https://www.osbar.org/public/ris/',
      ),
      FacilitatorLink(
        label: 'Oregon Law Help',
        url: 'https://oregonlawhelp.org/',
      ),
    ],
  );

  /// Washington configuration (Olympia / Puget Sound centroid).
  static const JurisdictionConfig washington = JurisdictionConfig(
    code: 'us-wa',
    slugPrefix: 'wa',
    name: 'Washington',
    allTopicsLabel: 'All Washington topics',
    contextPrefix: 'Washington',
    helplineHeading: 'Talk to a person in Washington:',
    helplinePurpose: 'Shelter, rent & local help',
    helplineShortPhone: '211',
    helplineTollFreeDisplay: '1-877-211-9274',
    helplineTollFreeHref: 'tel:18772119274',
    helplineSmsCode: '898211',
    helplineSmsNote: 'text 211WAOD and your ZIP code to 898211',
    legalAidName: 'Washington LawHelp',
    legalAidPurpose: 'Legal aid',
    legalAidDirectoryUrl: 'https://www.washingtonlawhelp.org/',
    legalAidDisplayHost: 'washingtonlawhelp.org',
    defaultTimeZone: 'America/Los_Angeles',
    civilTime: CivilTimeRule.pacific,
    solarCentroid: SolarCoordinates(
      latitude: 47.0379,
      longitude: -122.9007,
      label: 'Washington',
    ),
    statutoryCalendarId: 'us-wa-rcw-1-16-050',
    statutoryNoticeHeader: 'WASHINGTON STATUTORY NOTICE - PRINT, SIGN & SERVE',
    mailServiceCite: 'RCW 59.12.040',
    facilitatorHeading: 'Washington courthouse facilitators & eviction counsel',
    facilitatorSummary:
        'County Superior Court Family Law Facilitators (RCW 26.12.240) review family court packets for procedural completeness without giving legal advice. Indigent tenants facing unlawful detainer have a statutory right to appointed counsel (RCW 59.18.640) via the Eviction Defense Screening Line (1-855-657-8387); other civil residents outside King County call CLEAR (1-888-201-1014).',
    facilitatorLinks: [
      FacilitatorLink(
        label: 'WA Courts Courthouse Facilitators',
        url: 'https://www.courts.wa.gov/court_dir/?fa=court_dir.facils',
      ),
      FacilitatorLink(
        label: 'Northwest Justice Project (CLEAR)',
        url: 'https://www.nwjustice.org/get-legal-help/clear-intake-line/',
      ),
      FacilitatorLink(
        label: 'Washington LawHelp',
        url: 'https://www.washingtonlawhelp.org/',
      ),
    ],
  );

  /// Utah configuration (Salt Lake City / Wasatch Front centroid).
  static const JurisdictionConfig utah = JurisdictionConfig(
    code: 'us-ut',
    slugPrefix: 'ut',
    name: 'Utah',
    allTopicsLabel: 'All Utah topics',
    contextPrefix: 'Utah',
    helplineHeading: 'Talk to a person in Utah:',
    helplinePurpose: 'Shelter, rent & local help',
    helplineShortPhone: '211',
    helplineTollFreeDisplay: '1-888-826-9790',
    helplineTollFreeHref: 'tel:18888269790',
    helplineSmsCode: '898211',
    helplineSmsNote: 'text your ZIP code to 898211',
    legalAidName: 'Utah Legal Services',
    legalAidPurpose: 'Legal aid',
    legalAidDirectoryUrl: 'https://www.utahlegalservices.org/',
    legalAidDisplayHost: 'utahlegalservices.org',
    defaultTimeZone: 'America/Denver',
    civilTime: CivilTimeRule.mountain,
    solarCentroid: SolarCoordinates(
      latitude: 40.7608,
      longitude: -111.8910,
      label: 'Utah',
    ),
    statutoryCalendarId: 'us-ut-63g-1-301',
    statutoryNoticeHeader: 'UTAH STATUTORY NOTICE - PRINT, SIGN & SERVE',
    mailServiceCite: 'Utah Code Sec. 78B-6-805',
    facilitatorHeading:
        'Utah Courts Self-Help Center & Licensed Paralegal Practitioners',
    facilitatorSummary:
        'The Utah State Courts Self-Help Center provides free procedural form help by phone, text, and email in English and Spanish without giving legal advice. Utah Licensed Paralegal Practitioners (SCRPP Rules 4-802 & 5-701) can prepare pleadings and negotiate in family law, forcible entry and detainer (eviction), and debt collection matters within statutory caps, but do not appear at contested trials.',
    facilitatorLinks: [
      FacilitatorLink(
        label: 'Utah Courts Self-Help Center',
        url: 'https://www.utcourts.gov/en/self-help/services/contact.html',
      ),
      FacilitatorLink(
        label: 'Licensed Paralegal Practitioners (SCRPP Rules 4-802 & 5-701)',
        url: 'https://www.utahbar.org/licensed-paralegal-practitioner/',
      ),
      FacilitatorLink(
        label: 'Utah Legal Services',
        url: 'https://www.utahlegalservices.org/',
      ),
    ],
  );

  static const JurisdictionConfig defaultJurisdiction = oregon;

  static const List<JurisdictionConfig> allStates = [oregon, washington, utah];

  static const Map<String, JurisdictionConfig> byCode = {
    'us-or': oregon,
    'us-wa': washington,
    'us-ut': utah,
  };

  static const Map<String, JurisdictionConfig> bySlugPrefix = {
    'or': oregon,
    'wa': washington,
    'ut': utah,
  };

  static JurisdictionConfig resolve(String? jurisdictionCode) {
    if (jurisdictionCode == null || jurisdictionCode.isEmpty) {
      return defaultJurisdiction;
    }
    return byCode[jurisdictionCode] ??
        (throw ArgumentError.value(
          jurisdictionCode,
          'jurisdictionCode',
          'Unknown jurisdiction code',
        ));
  }

  static JurisdictionConfig? fromRoutePath(String routePath) {
    final trimmed = routePath.replaceFirst(RegExp(r'^/+'), '');
    if (trimmed.isEmpty) return null;
    final firstSeg = trimmed.split('/').first;
    return bySlugPrefix[firstSeg];
  }
}
