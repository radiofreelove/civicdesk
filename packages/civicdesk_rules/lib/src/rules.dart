import 'package:civicdesk_model/civicdesk_model.dart';

import 'finding.dart';

/// Plain-language, UK Home Office accessibility, and legal-boundary rules.
///
/// Every check is pure Dart with no network dependencies.
final class CopyRules {
  const CopyRules._();

  /// Map from legalese or bureaucratic jargon to everyday plain-English alternatives.
  static const Map<String, String> legaleseReplacements = {
    'in forma pauperis': 'fee waiver request',
    'ex parte': 'emergency temporary order before a full hearing',
    'affidavit': 'signed written statement',
    'petitioner': 'person asking the court',
    'respondent': 'other person named in the filing',
    'pursuant to': 'under',
    'hereinafter': 'from now on',
    'thereof': 'of that',
    'therein': 'in that',
    'thereto': 'to that',
    'aforementioned': 'already mentioned',
    'wherefore': 'because of this',
    'hereto': 'to this',
    'inter alia': 'among other things',
    'pro se': 'representing yourself without a lawyer',
    'adjudicate': 'decide',
    'promulgate': 'publish',
    'remit': 'send',
    'domicile': 'home state',
    'furnish': 'provide or bring',
    'commence': 'start',
    'prior to': 'before',
    'subsequent to': 'after',
    'utilize': 'use',
    'utilization': 'use',
    'statute': 'state law',
    'statutory': 'by law',
    'jurisdiction': 'state or county court area',
    'venue': 'county court location',
    'stipulation': 'written agreement',
    'subpoena': 'court order to appear or send records',
    'indigent': 'low income',
    'adjudication': 'court decision',
    'mandamus': 'court order to an agency',
    'litigant': 'person in a court case',
    'pleading': 'court form',
    'docket': 'court schedule or record',
    'service of process': 'delivering court papers officially',
    'waiver of publication': 'permission to skip newspaper notice',
    'decree absolute': 'final signed court order',
    'certiorari': 'higher court review',
    'jurisprudence': 'court rulings',
    'notwithstanding': 'even though',
    'null and void': 'canceled or invalid',
    'force and effect': 'legal effect',
  };

  /// Idioms and figures of speech flagged by the UK Home Office Autism & Deaf posters.
  static const List<String> idioms = [
    'red tape',
    'jump through hoops',
    'catch-22',
    'rule of thumb',
    'ballpark',
    'in limbo',
    'rubber stamp',
    'fall through the cracks',
    'green light',
    'on the same page',
    'piece of cake',
    'hands are tied',
    'raining cats and dogs',
    'cut corners',
    'bite the bullet',
    'up in the air',
    'silver bullet',
  ];

  /// Vague CTA labels flagged by the UK Home Office Autism & Screen Reader posters.
  static const Set<String> vagueActions = {
    'click here',
    'learn more',
    'read more',
    'submit',
    'continue',
    'go',
    'here',
    'details',
    'link',
    'more',
    'more info',
    'tap here',
  };

  /// Action verbs expected at the start of primary CTA labels.
  static const Set<String> actionVerbs = {
    'open',
    'download',
    'read',
    'start',
    'view',
    'check',
    'call',
    'text',
    'use',
    'ask',
    'visit',
    'file',
    'find',
    'show',
    'browse',
    'leave',
  };

  /// Directive or outcome-predicting phrases crossing the legal-advice boundary.
  static const List<String> legalAdvicePhrases = [
    'you should',
    'you must file',
    'your best option',
    'we recommend',
    'we advise',
    'guaranteed',
    'the judge will approve',
    'you will win',
    'you automatically qualify',
    'you are legally entitled',
    'hire an attorney now',
  ];

  /// Allowed uppercase acronyms (4+ uppercase chars). Anything else fails Dyslexia formatting.
  static const Set<String> allowedAcronyms = {
    'DMV',
    'DLD',
    'BCI',
    'PDF',
    'TTY',
    'SMS',
    'SSN',
    'URL',
    'HTML',
    'JSON',
    'WCAG',
    'LINK',
    'HTTPS',
    'HTTP',
    'START',
    'AYUDA',
  };

  static final RegExp _statutoryCodeRe = RegExp(
    r'\b(?:U\.?C\.?A\.?|U\.?S\.?C\.?|C\.?F\.?R\.?|MCA|I\.?C\.?|W\.?S\.?)\s*§?\s*\d+[A-Za-z]?[-.\dA-Za-z]*\b',
  );
  static final RegExp _uppercaseWordRe = RegExp(r'\b[A-Z]{4,}\b');
  static final RegExp _emojiRe = RegExp(
    r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
    unicode: true,
  );
  static final RegExp _dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Runs all 9 rules across a [RouteCard].
  static List<RuleFinding> checkRouteCard(RouteCard card) {
    final findings = <RuleFinding>[];
    final allowedLower = {
      for (final term in card.allowedOfficialTerms) term.toLowerCase(),
    };

    final proseFields = <(String field, String value)>[
      ('title', card.title),
      ('summary', card.summary),
      ('office', card.office),
      ('fee_summary', card.feeSummary),
      ('typical_timeline', card.typicalTimeline),
      ('what_happens_next', card.whatHappensNext),
      ('fee_waiver_guidance', card.feeWaiverGuidance),
      ('privacy_and_safety_guidance', card.privacyAndSafetyGuidance),
      if (card.missingDocumentsGuidance != null)
        ('missing_documents_guidance', card.missingDocumentsGuidance!),
      for (var i = 0; i < card.beforeYouStartItems.length; i++)
        ('before_you_start_items[$i]', card.beforeYouStartItems[i]),
      for (var i = 0; i < card.contactChannels.length; i++)
        ('contact_channels[$i].label', card.contactChannels[i].label),
    ];

    for (final (field, text) in proseFields) {
      findings.addAll(checkHouseStyle(field, text));
      findings.addAll(
        checkPlainLanguage(field, text, allowedOfficialTerms: allowedLower),
      );
      findings.addAll(checkNoIdioms(field, text));
      findings.addAll(checkDyslexiaUppercase(field, text));
      findings.addAll(checkNoLegalAdvice(field, text));
      if (field != 'office' &&
          field != 'fee_summary' &&
          field != 'typical_timeline' &&
          !field.startsWith('contact_channels')) {
        findings.addAll(
          checkSentenceAndDensity(
            field,
            text,
            maxSentences: field == 'title' ? 1 : 3,
          ),
        );
      }
    }

    // 4. Before-you-start list item count check.
    if (card.beforeYouStartItems.length < 2 ||
        card.beforeYouStartItems.length > 6) {
      findings.add(
        RuleFinding(
          ruleId: 'sentence_and_density',
          field: 'before_you_start_items',
          message:
              'Expected 2 to 6 short checklist items, found ${card.beforeYouStartItems.length}.',
          suggestion: 'Keep checklists short and concrete so visitors can scan quickly.',
        ),
      );
    }

    // 5. Descriptive actions rule.
    findings.addAll(checkHouseStyle('cta_label', card.ctaLabel));
    findings.addAll(checkDescriptiveCta('cta_label', card.ctaLabel));

    // 7. Anxiety expectations rule.
    findings.addAll(checkAnxietyExpectations(card));

    // 8. Deaf / hard-of-hearing non-phone channel rule.
    findings.addAll(checkDeafChannels(card));

    return findings;
  }

  /// Checks arbitrary prose text with the standalone text rules (used by CLI `--text`).
  static List<RuleFinding> checkStandaloneText(
    String field,
    String text, {
    Set<String> allowedOfficialTerms = const {},
  }) {
    return [
      ...checkHouseStyle(field, text),
      ...checkPlainLanguage(
        field,
        text,
        allowedOfficialTerms: allowedOfficialTerms,
      ),
      ...checkNoIdioms(field, text),
      ...checkSentenceAndDensity(field, text),
      ...checkDyslexiaUppercase(field, text),
      ...checkNoLegalAdvice(field, text),
    ];
  }

  /// Rule 1: Straight quotes, no em/en dashes, no emoji, no Unicode arrows, no '!'.
  static List<RuleFinding> checkHouseStyle(String field, String text) {
    final findings = <RuleFinding>[];
    if (text.contains('\u2014') || text.contains('\u2013')) {
      findings.add(
        RuleFinding(
          ruleId: 'house_style',
          field: field,
          message: 'Contains an em-dash or en-dash.',
          suggestion: 'Replace with a comma, colon, parentheses, or "to".',
        ),
      );
    }
    if (text.contains('\u201C') ||
        text.contains('\u201D') ||
        text.contains('\u2018') ||
        text.contains('\u2019')) {
      findings.add(
        RuleFinding(
          ruleId: 'house_style',
          field: field,
          message: 'Contains curly quotes.',
          suggestion: 'Use straight ASCII quotes (" or \').',
        ),
      );
    }
    if (text.contains('!')) {
      findings.add(
        RuleFinding(
          ruleId: 'house_style',
          field: field,
          message: 'Contains an exclamation mark.',
          suggestion: 'End sentences calmly with a period.',
        ),
      );
    }
    if (text.contains('\u2197') ||
        text.contains('\u2190') ||
        text.contains('\u2192') ||
        text.contains('\u2198')) {
      findings.add(
        RuleFinding(
          ruleId: 'house_style',
          field: field,
          message: 'Contains a decorative Unicode arrow character.',
          suggestion:
              'Remove arrows from text; render icons as aria-hidden SVG.',
        ),
      );
    }
    if (_emojiRe.hasMatch(text)) {
      findings.add(
        RuleFinding(
          ruleId: 'house_style',
          field: field,
          message: 'Contains emoji characters.',
          suggestion: 'Use plain text only.',
        ),
      );
    }
    return findings;
  }

  /// Rule 2: Plain everyday words first unless an official term is quoted, allowlisted, and explained.
  static List<RuleFinding> checkPlainLanguage(
    String field,
    String text, {
    Set<String> allowedOfficialTerms = const {},
  }) {
    final findings = <RuleFinding>[];
    final lower = text.toLowerCase();

    for (final entry in legaleseReplacements.entries) {
      final term = entry.key;
      final pattern = RegExp(r'\b' + RegExp.escape(term) + r'\b');
      if (!pattern.hasMatch(lower)) {
        continue;
      }
      final isQuoted = RegExp('"$term"|"$term[^"]*"').hasMatch(lower);
      final isAllowlisted = allowedOfficialTerms.any(
        (allowed) => allowed.contains(term) || term.contains(allowed),
      );
      final hasExplanation =
          lower.contains('means') ||
          lower.contains('called') ||
          lower.contains('which lets') ||
          lower.contains('that means') ||
          lower.contains('(') ||
          lower.contains(entry.value.split(' ').first);

      if (isQuoted && isAllowlisted && hasExplanation) {
        continue;
      }

      findings.add(
        RuleFinding(
          ruleId: 'plain_language',
          field: field,
          message: 'Uses legal or bureaucratic term "$term".',
          suggestion:
              'Use "${entry.value}" instead, or quote and explain the form name.',
        ),
      );
    }

    if (_statutoryCodeRe.hasMatch(text)) {
      findings.add(
        RuleFinding(
          ruleId: 'plain_language',
          field: field,
          message: 'Contains a raw statutory code citation in visitor text.',
          suggestion: 'Move code citations to sources and describe the rule in plain English.',
        ),
      );
    }

    return findings;
  }

  /// Rule 3: No figures of speech or idioms (UK Home Office Autism & Deaf posters).
  static List<RuleFinding> checkNoIdioms(String field, String text) {
    final findings = <RuleFinding>[];
    final lower = text.toLowerCase();
    for (final idiom in idioms) {
      final pattern = RegExp(r'\b' + RegExp.escape(idiom) + r'\b');
      if (pattern.hasMatch(lower)) {
        findings.add(
          RuleFinding(
            ruleId: 'no_idioms',
            field: field,
            message: 'Contains idiom or figure of speech "$idiom".',
            suggestion: 'Say literally what happens.',
          ),
        );
      }
    }
    return findings;
  }

  /// Rule 4: Short sentences (<= 24 words) and short paragraphs (<= 3 sentences).
  static List<RuleFinding> checkSentenceAndDensity(
    String field,
    String text, {
    int maxWordsPerSentence = 24,
    int maxSentences = 3,
  }) {
    final findings = <RuleFinding>[];
    final sentences = _splitSentences(text);
    if (sentences.length > maxSentences) {
      findings.add(
        RuleFinding(
          ruleId: 'sentence_and_density',
          field: field,
          message:
              'Has ${sentences.length} sentences (limit is $maxSentences).',
          suggestion: 'Trim secondary details or move them to a checklist.',
        ),
      );
    }
    for (final sentence in sentences) {
      final words = sentence
          .trim()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .length;
      if (words > maxWordsPerSentence) {
        findings.add(
          RuleFinding(
            ruleId: 'sentence_and_density',
            field: field,
            message:
                'Sentence has $words words (limit is $maxWordsPerSentence): "$sentence"',
            suggestion: 'Split into two short sentences.',
          ),
        );
      }
    }
    return findings;
  }

  /// Rule 5: Descriptive CTA labels starting with a clear action verb.
  static List<RuleFinding> checkDescriptiveCta(String field, String label) {
    final findings = <RuleFinding>[];
    final trimmed = label.trim();
    final lower = trimmed.toLowerCase();
    if (vagueActions.contains(lower)) {
      findings.add(
        RuleFinding(
          ruleId: 'descriptive_actions',
          field: field,
          message: 'Vague button label "$trimmed".',
          suggestion: 'Name the exact action and destination, such as "Open Utah Courts guide".',
        ),
      );
      return findings;
    }
    final words = trimmed
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length < 3 || words.length > 9) {
      findings.add(
        RuleFinding(
          ruleId: 'descriptive_actions',
          field: field,
          message:
              'Button label "$trimmed" should be 3 to 9 words (found ${words.length}).',
        ),
      );
    }
    if (words.isNotEmpty && !actionVerbs.contains(words.first.toLowerCase())) {
      findings.add(
        RuleFinding(
          ruleId: 'descriptive_actions',
          field: field,
          message:
              'Button label "$trimmed" should start with a plain action verb like Open, Start, or Read.',
        ),
      );
    }
    return findings;
  }

  /// Rule 6a: Rejects 4+ uppercase-letter words outside the allowlist (UK Home Office Dyslexia poster).
  static List<RuleFinding> checkDyslexiaUppercase(String field, String text) {
    final findings = <RuleFinding>[];
    for (final match in _uppercaseWordRe.allMatches(text)) {
      final token = match.group(0)!;
      if (!allowedAcronyms.contains(token)) {
        findings.add(
          RuleFinding(
            ruleId: 'dyslexia_formatting',
            field: field,
            message: 'Uses 4+ uppercase letters "$token".',
            suggestion: 'Use normal sentence case so readers with dyslexia can scan word shapes.',
          ),
        );
      }
    }
    return findings;
  }

  /// Rule 6b: Rejects italics, underlines, and justified/centered prose in rendered HTML.
  static List<RuleFinding> checkDyslexiaHtml(String fileName, String html) {
    final findings = <RuleFinding>[];
    if (RegExp(
      r'<\s*(?:em|i|u)(?:\s|>)',
      caseSensitive: false,
    ).hasMatch(html)) {
      findings.add(
        RuleFinding(
          ruleId: 'dyslexia_formatting',
          field: fileName,
          message: 'HTML contains <em>, <i>, or <u> tags.',
          suggestion: 'Use font weight or spacing instead of italics or underlined prose.',
        ),
      );
    }
    if (RegExp(
      r'text-align\s*:\s*(?:justify|center)',
      caseSensitive: false,
    ).hasMatch(html)) {
      findings.add(
        RuleFinding(
          ruleId: 'dyslexia_formatting',
          field: fileName,
          message: 'HTML contains centered or justified text alignment.',
          suggestion: 'Align prose strictly to the left.',
        ),
      );
    }
    return findings;
  }

  /// Rule 7: Anxiety poster checks (clear next-step expectations, fees, dates, HTTPS domain match).
  static List<RuleFinding> checkAnxietyExpectations(RouteCard card) {
    final findings = <RuleFinding>[];
    final nextLower = card.whatHappensNext.toLowerCase();
    final mentionsTimeOrSequence =
        nextLower.contains('day') ||
        nextLower.contains('week') ||
        nextLower.contains('month') ||
        nextLower.contains('hour') ||
        nextLower.contains('after') ||
        nextLower.contains('same day') ||
        nextLower.contains('minute');
    if (!mentionsTimeOrSequence) {
      findings.add(
        const RuleFinding(
          ruleId: 'anxiety_expectations',
          field: 'what_happens_next',
          message: 'what_happens_next must state when or in what order the next thing happens.',
        ),
      );
    }
    if (!_dateRe.hasMatch(card.lastChecked)) {
      findings.add(
        const RuleFinding(
          ruleId: 'anxiety_expectations',
          field: 'last_checked',
          message: 'last_checked must use YYYY-MM-DD format.',
        ),
      );
    }
    final uri = Uri.tryParse(card.officialUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != card.officialDomain) {
      findings.add(
        RuleFinding(
          ruleId: 'anxiety_expectations',
          field: 'official_url',
          message:
              'official_url must use https and match official_domain (${card.officialDomain}).',
        ),
      );
    }
    for (var i = 0; i < card.contactChannels.length; i++) {
      final channel = card.contactChannels[i];
      if (channel.type == ContactChannelType.web ||
          channel.type == ContactChannelType.webchat ||
          channel.type == ContactChannelType.onlineFiling) {
        final channelUri = Uri.tryParse(channel.value);
        if (channelUri == null ||
            channelUri.scheme != 'https' ||
            channelUri.host.isEmpty) {
          findings.add(
            RuleFinding(
              ruleId: 'anxiety_expectations',
              field: 'contact_channels[$i].value',
              message:
                  'URL-typed contact channel must use a valid https:// URL.',
            ),
          );
        }
      }
    }
    for (var i = 0; i < card.sources.length; i++) {
      final sourceUri = Uri.tryParse(card.sources[i].url);
      if (sourceUri == null ||
          sourceUri.scheme != 'https' ||
          sourceUri.host.isEmpty) {
        findings.add(
          RuleFinding(
            ruleId: 'anxiety_expectations',
            field: 'sources[$i].url',
            message: 'source url must use a valid https:// URL.',
          ),
        );
      }
    }
    return findings;
  }

  /// Rule 8: If voice phone support is listed, a non-voice channel must appear too.
  static List<RuleFinding> checkDeafChannels(RouteCard card) {
    final hasVoice = card.contactChannels.any(
      (c) => c.type == ContactChannelType.voice,
    );
    if (!hasVoice) {
      return const [];
    }
    final hasNonVoice = card.contactChannels.any(
      (c) =>
          c.type == ContactChannelType.sms ||
          c.type == ContactChannelType.tty ||
          c.type == ContactChannelType.webchat ||
          c.type == ContactChannelType.web ||
          c.type == ContactChannelType.email ||
          c.type == ContactChannelType.onlineFiling,
    );
    if (!hasNonVoice) {
      return const [
        RuleFinding(
          ruleId: 'deaf_non_phone_channel',
          field: 'contact_channels',
          message: 'Card lists a voice phone number without any text, TTY, chat, web, email, or online option.',
          suggestion: 'Add at least one SMS, TTY, webchat, web, email, or online filing channel.',
        ),
      ];
    }
    return const [];
  }

  /// Rule 9: Rejects legal advice or outcome predictions.
  static List<RuleFinding> checkNoLegalAdvice(String field, String text) {
    final findings = <RuleFinding>[];
    final lower = text.toLowerCase();
    for (final phrase in legalAdvicePhrases) {
      final pattern = RegExp(r'\b' + RegExp.escape(phrase) + r'\b');
      if (pattern.hasMatch(lower)) {
        findings.add(
          RuleFinding(
            ruleId: 'no_legal_advice',
            field: field,
            message: 'Uses directive or predictive phrasing "$phrase".',
            suggestion: 'State what the official office requires instead of advising or predicting.',
          ),
        );
      }
    }
    return findings;
  }

  static List<String> _splitSentences(String text) {
    // Preserve common decimal numbers and dollar figures, split on sentence-ending punctuation.
    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      return const [];
    }
    final parts = cleaned.split(RegExp(r'(?<=[.?])\s+'));
    return [
      for (final part in parts)
        if (part.trim().isNotEmpty) part.trim(),
    ];
  }
}
