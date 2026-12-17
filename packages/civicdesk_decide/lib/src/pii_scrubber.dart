/// Strips direct personal identifiers before any visitor message reaches Gemini.
///
/// The front door asks visitors to leave out names and case numbers; this
/// scrubber removes emails, phone numbers, SSNs, street addresses, dates of
/// birth, and long numeric IDs, then caps the message at 400 characters.
final class PiiScrubber {
  const PiiScrubber._();

  static const int maxLength = 400;

  static final RegExp _emailRe = RegExp(
    r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}',
    caseSensitive: false,
  );
  static final RegExp _ssnRe = RegExp(r'\b\d{3}[-.\s]?\d{2}[-.\s]?\d{4}\b');
  static final RegExp _phoneRe = RegExp(
    r'(?:\+?1[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}\b',
  );
  static final RegExp _streetRe = RegExp(
    r'\b\d{1,5}\s+(?:[NSEW]\.?\s+)?[A-Za-z0-9.\s]{2,28}\s+'
    r'(?:st|street|ave|avenue|rd|road|blvd|boulevard|dr|drive|ln|lane|way|ct|court|cir|circle|pl|place|pkwy|parkway)\b\.?',
    caseSensitive: false,
  );
  static final RegExp _dobRe = RegExp(r'\b\d{1,2}[/-]\d{1,2}[/-]\d{2,4}\b');
  static final RegExp _longDigitsRe = RegExp(r'\b\d{5,}\b');
  static final RegExp _whitespaceRe = RegExp(r'\s+');

  /// Returns a scrubbed copy of [raw] capped at [maxLength] characters.
  static String scrub(String raw) {
    var text = raw.replaceAll(_whitespaceRe, ' ').trim();
    text = text.replaceAll(_emailRe, '[email removed]');
    text = text.replaceAll(_ssnRe, '[id removed]');
    text = text.replaceAll(_phoneRe, '[phone removed]');
    text = text.replaceAll(_streetRe, '[address removed]');
    text = text.replaceAll(_dobRe, '[date removed]');
    text = text.replaceAll(_longDigitsRe, '[number removed]');
    text = text.replaceAll(_whitespaceRe, ' ').trim();
    if (text.length > maxLength) {
      text = text.substring(0, maxLength).trimRight();
    }
    return text;
  }
}
