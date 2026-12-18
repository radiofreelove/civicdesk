/// Strips direct personal identifiers before any visitor message reaches Gemini.
///
/// The front door asks visitors to leave out names, birth dates, case numbers,
/// and street addresses; this scrubber caps raw input at 400 characters,
/// removes emails, phone numbers, SSNs, street/PO Box/Utah grid addresses,
/// numeric/ISO/written dates, case numbers, self-introduced names, and long
/// numeric IDs, and allows scrubbed placeholders to expand up to 520 chars.
final class PiiScrubber {
  const PiiScrubber._();

  static const int maxLength = 400;
  static const int maxScrubbedLength = 520;

  static final RegExp _emailRe = RegExp(
    r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}',
    caseSensitive: false,
  );
  static final RegExp _ssnRe = RegExp(r'\b\d{3}[-.\s]?\d{2}[-.\s]?\d{4}\b');
  static final RegExp _phoneRe = RegExp(
    r'(?:\+?1[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}\b',
  );
  static final RegExp _utahGridRe = RegExp(
    r'\b\d{1,5}\s+(?:N|S|E|W|North|South|East|West)\.?\s+\d{1,5}\s+'
    r'(?:N|S|E|W|North|South|East|West)\.?'
    r'(?:,?\s+(?:Apt|Apartment|Unit|Ste|Suite|#)\.?\s*[A-Za-z0-9-]+)?\b',
    caseSensitive: false,
  );
  static final RegExp _poBoxRe = RegExp(
    r'\bP\.?\s*O\.?\s*Box\s+\d{1,6}\b',
    caseSensitive: false,
  );
  static final RegExp _streetRe = RegExp(
    r'\b\d{1,5}\s+'
    r'(?:(?:NE|NW|SE|SW|N|S|E|W|North|South|East|West)\.?\s+)?'
    r'(?:(?!'
    r'(?:years?|months?|weeks?|days?|hours?|minutes?|seconds?|'
    r'kids?|children|persons?|people|cop(?:y|ies)|steps?|forms?|pages?|'
    r'cases?|courts?|dates?|times?|way|ago|and|or|but|for|with|without|'
    r'need|needs|needed|want|wants|wanted|have|has|had|get|got|getting|'
    r'make|made|take|took|find|found|use|used|wait|waited|waiting|'
    r'live|lived|living|born|work|works|worked|file|filed|filing|'
    r'to|in|on|at|of|by|from|into|about|over|after|before|until|since|'
    r'during|the|a|an|my|our|your|his|her|their|its|is|are|was|were|'
    r'be|been|being|do|does|did|can|could|will|would|should|may|might|must|'
    r'go|going|went|district|county|family|federal|clerk|judge|orders?)\b)'
    r"(?:\d{1,4}(?:st|nd|rd|th)|[A-Za-z][A-Za-z0-9'-]*)\s+){1,2}"
    r'(?:st|street|ave|avenue|rd|road|blvd|boulevard|dr|drive|ln|lane|way|'
    r'ct|cir|circle|pl|place|pkwy|parkway|trl|trail|ter|terrace|hollow|hlw|'
    r'loop|hwy|highway)\b\.?'
    r'(?:,?\s+(?:Apt|Apartment|Unit|Ste|Suite|#)\.?\s*[A-Za-z0-9-]+)?',
    caseSensitive: false,
  );
  static final RegExp _isoDateRe = RegExp(
    r'\b(?:19|20)\d{2}[-/.]\d{1,2}[-/.]\d{1,2}\b',
  );
  static final RegExp _writtenDateMonthFirstRe = RegExp(
    r'\b(?:jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|'
    r'jul(?:y)?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|'
    r'dec(?:ember)?)\.?\s+\d{1,2}(?:st|nd|rd|th)?(?:\s*,\s*|\s+)'
    r'(?:19|20)\d{2}\b',
    caseSensitive: false,
  );
  static final RegExp _writtenDateDayFirstRe = RegExp(
    r'\b\d{1,2}(?:st|nd|rd|th)?\s+'
    r'(?:jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|'
    r'jul(?:y)?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|'
    r'dec(?:ember)?)\.?(?:\s*,\s*|\s+)(?:19|20)\d{2}\b',
    caseSensitive: false,
  );
  static final RegExp _writtenMonthDayRe = RegExp(
    r'\b(?:jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|'
    r'jul(?:y)?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|'
    r'dec(?:ember)?)\.?\s+\d{1,2}(?:st|nd|rd|th)?\b',
    caseSensitive: false,
  );
  static final RegExp _dobRe = RegExp(r'\b\d{1,2}[/.-]\d{1,2}[/.-]\d{2,4}\b');
  static final RegExp _labeledCaseRe = RegExp(
    r'\b(?:case|docket|file)\s*(?:no\.?|number|#|:)\s*[A-Za-z0-9-]{4,20}\b',
    caseSensitive: false,
  );
  static final RegExp _multiSegmentCaseRe = RegExp(
    r'\b(?!(?:DS|SS)-?\d+\b)[A-Z]{1,4}\d{0,2}-\d{2,4}-\d{3,8}\b',
    caseSensitive: false,
  );
  static final RegExp _alnumCaseRe = RegExp(
    r'\b(?!(?:DS|SS)-?\d+\b)(?:\d{2,4}-?[A-Z]{1,4}-?\d{3,8}|[A-Z]{2,4}-?\d{4,10})\b',
    caseSensitive: false,
  );
  static final RegExp _selfIntroNameRe = RegExp(
    r'\b[Mm][Yy]\s+(?:[Ff][Uu][Ll][Ll]\s+|[Ll][Ee][Gg][Aa][Ll]\s+)?'
    r'[Nn][Aa][Mm][Ee]\s+[Ii][Ss]\s+'
    r'[A-Z][a-z]+(?:\s+[A-Z][a-z]+){0,2}\b',
  );
  static final RegExp _longDigitsRe = RegExp(r'\b\d{5,}\b');
  static final RegExp _whitespaceRe = RegExp(r'\s+');

  /// Returns a scrubbed copy of [raw] after capping input at [maxLength].
  static String scrub(String raw) {
    var text = raw.replaceAll(_whitespaceRe, ' ').trim();
    if (text.length > maxLength) {
      text = text.substring(0, maxLength).trimRight();
    }
    text = text.replaceAll(_emailRe, '[email removed]');
    text = text.replaceAll(_ssnRe, '[id removed]');
    text = text.replaceAll(_phoneRe, '[phone removed]');
    text = text.replaceAll(_utahGridRe, '[address removed]');
    text = text.replaceAll(_poBoxRe, '[address removed]');
    text = text.replaceAll(_streetRe, '[address removed]');
    text = text.replaceAll(_isoDateRe, '[date removed]');
    text = text.replaceAll(_writtenDateMonthFirstRe, '[date removed]');
    text = text.replaceAll(_writtenDateDayFirstRe, '[date removed]');
    text = text.replaceAll(_writtenMonthDayRe, '[date removed]');
    text = text.replaceAll(_dobRe, '[date removed]');
    text = text.replaceAll(_labeledCaseRe, '[case number removed]');
    text = text.replaceAll(_multiSegmentCaseRe, '[case number removed]');
    text = text.replaceAll(_alnumCaseRe, '[case number removed]');
    text = text.replaceAll(_selfIntroNameRe, 'my name is [name removed]');
    text = text.replaceAll(_longDigitsRe, '[number removed]');
    text = text.replaceAll(_whitespaceRe, ' ').trim();
    if (text.length > maxScrubbedLength) {
      text = text.substring(0, maxScrubbedLength).trimRight();
    }
    return text;
  }
}
