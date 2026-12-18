import 'package:civicdesk_model/civicdesk_model.dart';

/// Request builders for `POST /v1beta/decisions` using `gemini-decision-2`.
final class Decision2Schemas {
  const Decision2Schemas._();

  static const String modelId = 'gemini-decision-2';

  static const Map<String, String> stateCriteria = {
    'utah': 'Utah, or a city or county in Utah such as Salt Lake City, Provo, or Ogden.',
    'idaho': 'Idaho, or a city or county in Idaho such as Boise, Meridian, or Nampa.',
    'montana': 'Montana, or a city or county in Montana such as Missoula, Bozeman, or Billings.',
    'wyoming': 'Wyoming, or a city or county in Wyoming such as Cheyenne, Casper, or Laramie.',
    'other': 'Another US state outside Utah, Idaho, Montana, and Wyoming, or a federal matter.',
    'unclear': 'The message does not name or clearly suggest a US state.',
  };

  /// Builds the single-pass 19-question `CreateDecisionRequest` payload for `/ask`.
  static Map<String, Object?> buildFrontDoorRequest(String scrubbedInput) {
    return {
      'model': modelId,
      'input': scrubbedInput,
      'questions': {
        'residence_state': {
          'type': 'choice',
          'instructions': 'Which US state does this person currently live in or need a court or driver license service in?',
          'criteria': stateCriteria,
        },
        'birth_state': {
          'type': 'choice',
          'instructions': 'Which US state was the person born in, if they mention a birth state or birth certificate?',
          'criteria': stateCriteria,
        },
        'language': {
          'type': 'choice',
          'instructions': 'Which language is the message written in?',
          'criteria': {
            'english': 'English.',
            'spanish': 'Spanish.',
            'other': 'Any other language.',
          },
        },
        'immediate_danger': {
          'type': 'choice',
          'instructions': 'Is the person describing immediate physical danger, domestic abuse, or a mental health or self-harm crisis right now?',
          'criteria': {
            'none': 'No immediate physical danger, abuse, threat, or self-harm crisis described.',
            'physical_danger': 'Immediate physical danger, domestic violence, threats, weapons, stalking, being locked out, or needing an emergency protective order or shelter.',
            'self_harm': 'Thoughts of suicide, self-harm, wanting to die, or an acute mental health crisis right now.',
          },
        },
        'about_child': {
          'type': 'noul',
          'instructions': 'Is an adult parent or guardian asking on behalf of a child or teenager under age 18?',
        },
        'goal_legal_name': {
          'type': 'noul',
          'instructions':
              'Does the person need a court order to change a legal name?',
        },
        'goal_license_id': {
          'type': 'noul',
          'instructions': 'Does the person want to update a driver license or state ID card?',
        },
        'goal_birth_cert': {
          'type': 'noul',
          'instructions':
              'Does the person want to change or amend a birth certificate?',
        },
        'goal_ssn': {
          'type': 'noul',
          'instructions': 'Does the person mention or need to update their Social Security record or card?',
        },
        'goal_passport': {
          'type': 'noul',
          'instructions':
              'Does the person want to update a United States passport?',
        },
        'goal_protective_order': {
          'type': 'noul',
          'instructions': 'Does the person need an emergency protective order or safety shelter support?',
        },
        'done_court_order': {
          'type': 'noul',
          'instructions': 'Does the message clearly say a court has already signed an order changing the legal name?',
        },
        'done_divorce_decree': {
          'type': 'noul',
          'instructions': 'Does the message say the person already has a divorce decree that restores or sets their name?',
        },
        'done_marriage_cert': {
          'type': 'noul',
          'instructions': 'Is the person changing their name using a marriage certificate from a recent or existing marriage rather than asking a court for a name-change petition?',
        },
        'done_ssn_update': {
          'type': 'noul',
          'instructions': 'Does the message clearly say Social Security has already been updated?',
        },
        'fee_barrier': {
          'type': 'noul',
          'instructions': 'Does the person worry about cost, mention lacking money, or ask about fee waivers?',
        },
        'privacy_pub_fear': {
          'type': 'noul',
          'instructions': 'Does the person express fear about public records, newspaper notice, stalking, or an unsafe ex-partner finding them?',
        },
        'missing_docs_barrier': {
          'type': 'noul',
          'instructions': 'Does the person mention lost, stolen, expired, or locked-inside documents?',
        },
        'overwhelm_signal': {
          'type': 'score',
          'instructions': 'Rate the cognitive stress or multi-step complexity expressed in the message.',
          'criteria': [
            'Calm, focused single question with one clear errand.',
            'Multiple errands, cross-state details, or moderate uncertainty.',
            'Explicitly overwhelmed, stressed, confused, or facing urgent barriers.',
          ],
        },
      },
    };
  }

  /// Builds a back-office verification call for an official `.gov` page or PDF.
  static Map<String, Object?> buildBackOfficeCardWatchRequest({
    required RouteCard card,
    required Object sourceInput,
    String? previousSummary,
  }) {
    final questions = <String, Object?>{
      'material_change': {
        'type': 'score',
        'instructions':
            'Compare the official source against the card summary ("${card.summary}") and fee ("${card.feeSummary}"). How significant is any change?',
        'criteria': [
          'No relevant procedural, fee, or URL change.',
          'Minor wording or layout refresh only.',
          'Small timeline or office-hour clarification.',
          'Fee amount, form number, or prerequisite rule changed.',
          'Service suspended, blocked, or completely replaced.',
        ],
      },
    };

    for (final assertion in card.assertions) {
      questions['assert_${assertion.id}'] = {
        'type': 'noul',
        'instructions': assertion.question,
      };
    }

    return {'model': modelId, 'input': sourceInput, 'questions': questions};
  }

  /// Builds a back-office cognitive-load and house-rules gate check for a card draft.
  static Map<String, Object?> buildHouseRulesWatchRequest(String draftText) {
    return {
      'model': modelId,
      'input': draftText,
      'questions': {
        'gives_legal_advice': {
          'type': 'noul',
          'instructions': 'Does this draft tell the reader what legal choice they should make or predict a court outcome?',
        },
        'unexplained_jargon': {
          'type': 'noul',
          'instructions': 'Does this draft use legal or government jargon without explaining it in plain everyday words?',
        },
        'plain_clarity': {
          'type': 'score',
          'instructions': 'Rate how easy this draft is for an anxious or dyslexic reader to scan and act on.',
          'criteria': [
            'Dense wall of bureaucratic text.',
            'Mostly readable but contains long sentences or unexplained terms.',
            'Clear, calm, everyday language with concrete next steps.',
          ],
        },
      },
    };
  }
}
