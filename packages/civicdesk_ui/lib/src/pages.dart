import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';

import 'theme.dart';
import 'ui_node.dart';

/// Shared zero-JavaScript page builders using Stitch tokens and UK Home Office rules.
final class CivicPages {
  const CivicPages._();

  static const String _brandMarkSvg =
      '<svg class="brand-mark" viewBox="0 0 32 32" fill="none" aria-hidden="true">'
      '<rect x="2" y="2" width="28" height="28" rx="8" fill="var(--cd-porcelain)" stroke="var(--cd-hairline-strong)" stroke-width="1.5"/>'
      '<path d="M11 9.5C11 8.67 11.67 8 12.5 8H18.2C18.64 8 19.06 8.19 19.34 8.53L21.5 11V17H11V9.5Z" fill="var(--cd-cobalt-top)"/>'
      '<path d="M13.5 11.5H17.5" stroke="#FFFFFF" stroke-width="1.4" stroke-linecap="round"/>'
      '<path d="M7 17H25" stroke="var(--cd-ink)" stroke-width="1.8" stroke-linecap="round"/>'
      '<path d="M9.5 17V24M22.5 17V24" stroke="var(--cd-ink)" stroke-width="1.7" stroke-linecap="round"/>'
      '<path d="M13 20H19" stroke="var(--cd-slate)" stroke-width="1.5" stroke-linecap="round"/>'
      '</svg>';

  static const String _topoWatermarkSvg =
      '<svg class="topo-watermark" viewBox="0 0 800 220" preserveAspectRatio="none" aria-hidden="true">'
      '<path d="M-20 42 C 160 15, 290 85, 470 42 C 620 6, 710 60, 820 28" fill="none" stroke="currentColor" stroke-width="1.5"/>'
      '<path d="M-20 82 C 140 52, 310 118, 490 74 C 635 38, 720 96, 820 64" fill="none" stroke="currentColor" stroke-width="1.5"/>'
      '<path d="M-20 124 C 155 96, 330 152, 515 108 C 655 74, 735 128, 820 100" fill="none" stroke="currentColor" stroke-width="1.5"/>'
      '</svg>';

  static const String _chevronSvg =
      '<svg class="chev-icon" viewBox="0 0 20 20" fill="none" aria-hidden="true">'
      '<path d="M5 7.5L10 12.5L15 7.5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>'
      '</svg>';

  static const String _externalIconSvg =
      '<svg class="btn-icon" viewBox="0 0 20 20" fill="none" aria-hidden="true">'
      '<path d="M7 13L13.5 6.5M13.5 6.5H8.5M13.5 6.5V11.5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>'
      '</svg>';

  static UiElement _el(
    String tag, {
    String? cls,
    String? id,
    Map<String, String> attrs = const {},
    List<UiNode> children = const [],
  }) {
    return UiElement(
      tag: tag,
      className: cls,
      id: id,
      attributes: attrs,
      children: children,
    );
  }

  static UiText _t(String text) => UiText(text);

  /// Wraps [mainChildren] in the common HTML document shell with auto night mode.
  static UiElement buildShell({
    required String title,
    required String description,
    required String stylesheetHref,
    required List<UiNode> mainChildren,
    CivicThemeMode theme = CivicThemeMode.auto,
    String? activeFormId,
  }) {
    UiElement themeOption(CivicThemeMode opt, String labelText) {
      final radioAttrs = <String, String>{
        'type': 'radio',
        'name': 'theme',
        'value': opt.value,
        if (theme == opt) 'checked': '',
        'form': ?activeFormId,
      };
      return _el(
        'span',
        children: [
          _el('input', id: 'theme-${opt.value}', attrs: radioAttrs),
          _el(
            'label',
            attrs: {'for': 'theme-${opt.value}'},
            children: [_t(labelText)],
          ),
        ],
      );
    }

    return _el(
      'html',
      attrs: {'lang': 'en'},
      children: [
        _el(
          'head',
          children: [
            _el('meta', attrs: {'charset': 'utf-8'}),
            _el(
              'meta',
              attrs: {
                'name': 'viewport',
                'content': 'width=device-width, initial-scale=1',
              },
            ),
            _el('title', children: [_t(title)]),
            _el(
              'meta',
              attrs: {'name': 'color-scheme', 'content': 'light dark'},
            ),
            _el('meta', attrs: {'name': 'description', 'content': description}),
            _el(
              'link',
              attrs: {
                'rel': 'icon',
                'href': '/favicon.svg',
                'type': 'image/svg+xml',
              },
            ),
            _el('link', attrs: {'rel': 'stylesheet', 'href': stylesheetHref}),
          ],
        ),
        _el(
          'body',
          children: [
            _el(
              'a',
              cls: 'skip-link',
              attrs: {'href': '#main-content'},
              children: [_t('Skip to main content')],
            ),
            _el(
              'header',
              cls: 'site-header',
              children: [
                _el(
                  'a',
                  cls: 'brand-link',
                  attrs: {'href': '/', 'aria-label': 'CivicDesk home'},
                  children: [
                    const UiRawSvg(_brandMarkSvg),
                    _el('span', children: [_t('CivicDesk')]),
                  ],
                ),
                _el(
                  'div',
                  cls: 'header-controls',
                  children: [
                    _el(
                      'fieldset',
                      cls: 'theme-pill',
                      children: [
                        _el(
                          'legend',
                          cls: 'sr-only',
                          children: [_t('Color theme preference')],
                        ),
                        themeOption(CivicThemeMode.auto, 'Auto'),
                        themeOption(CivicThemeMode.day, 'Day'),
                        themeOption(CivicThemeMode.night, 'Night'),
                      ],
                    ),
                    _el(
                      'a',
                      cls: 'escape-link',
                      attrs: {
                        'href': 'https://www.weather.gov',
                        'rel': 'noreferrer noopener',
                      },
                      children: [_t('Leave this site fast')],
                    ),
                  ],
                ),
              ],
            ),
            _el(
              'main',
              cls: 'page-main',
              id: 'main-content',
              children: mainChildren,
            ),
            _el(
              'footer',
              cls: 'site-footer',
              children: [
                _el(
                  'span',
                  children: [
                    _t(
                      'CivicDesk is not a law office. Humans write and review every guide card.',
                    ),
                  ],
                ),
                _el(
                  'nav',
                  cls: 'footer-links',
                  attrs: {'aria-label': 'Site links'},
                  children: [
                    _el(
                      'a',
                      cls: 'text-link',
                      attrs: {'href': '/directory/'},
                      children: [_t('Plain directory')],
                    ),
                    _el(
                      'a',
                      cls: 'text-link',
                      attrs: {'href': '/safety/'},
                      children: [_t('Safety help')],
                    ),
                    _el(
                      'a',
                      cls: 'text-link',
                      attrs: {'href': '/how-it-works/'},
                      children: [_t('How CivicDesk works')],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen 1: One calm box front door.
  static UiElement buildFrontDoorDocument({
    required String stylesheetHref,
    CivicThemeMode theme = CivicThemeMode.auto,
    String initialQuestion = '',
    String? errorNotice,
  }) {
    return buildShell(
      title: 'CivicDesk - How can we help?',
      description: 'Write what you need in your own words. CivicDesk points you to the one government office to start with and parks later steps in order.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      activeFormId: 'ask-form',
      mainChildren: [
        _el(
          'article',
          cls: 'porcelain-sheet',
          children: [
            _el(
              'div',
              cls: 'sheet-pad',
              children: [
                _el('h1', children: [_t('How can we help?')]),
                _el(
                  'p',
                  cls: 'prose-muted',
                  children: [
                    _t(
                      'Write what you need in your own words, however messy. We pick the one office to start with and park the rest for later.',
                    ),
                  ],
                ),
                if (errorNotice != null)
                  _el(
                    'p',
                    cls: 'fallback-notice',
                    attrs: {'role': 'status'},
                    children: [_t(errorNotice)],
                  ),
                _el(
                  'form',
                  id: 'ask-form',
                  cls: 'input-block',
                  attrs: {'action': '/ask', 'method': 'post'},
                  children: [
                    _el(
                      'label',
                      cls: 'sr-only',
                      attrs: {'for': 'question-input'},
                      children: [
                        _t(
                          'Describe what government service or ID change you need',
                        ),
                      ],
                    ),
                    _el(
                      'textarea',
                      cls: 'recessed-well',
                      id: 'question-input',
                      attrs: {
                        'name': 'question',
                        'rows': '4',
                        'maxlength': '600',
                        'required': '',
                        'placeholder': 'Example: I live in Salt Lake City, was born in Boise, and need to update my license and birth certificate.',
                      },
                      children: [
                        if (initialQuestion.isNotEmpty) _t(initialQuestion),
                      ],
                    ),
                    _el(
                      'div',
                      cls: 'action-row',
                      children: [
                        _el(
                          'button',
                          cls: 'tactile-cobalt',
                          attrs: {'type': 'submit'},
                          children: [_t('Show my next step')],
                        ),
                        _el(
                          'a',
                          cls: 'text-link',
                          attrs: {'href': '/directory/'},
                          children: [_t('Browse plain directory')],
                        ),
                      ],
                    ),
                  ],
                ),
                _el(
                  'p',
                  cls: 'privacy-foot',
                  children: [
                    _t(
                      'Sent only to Google Gemini Decision 2 after removing emails, phone numbers, addresses, and long numbers. CivicDesk keeps nothing.',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen 2a: One-tap tiebreaker when court-order status is ambiguous.
  static UiElement buildTiebreakDocument({
    required String stylesheetHref,
    required TiebreakResolution resolution,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    final stateName = resolution.resolvedState.name;
    final token = resolution.vector.toCompactToken();

    UiElement radioOption(
      String value,
      String titleText,
      String subText,
      bool checked,
    ) {
      return _el(
        'label',
        cls: 'choice-row',
        children: [
          _el(
            'input',
            attrs: {
              'type': 'radio',
              'name': 'court_done',
              'value': value,
              if (checked) 'checked': '',
            },
          ),
          _el(
            'span',
            children: [
              _el('span', cls: 'choice-title', children: [_t(titleText)]),
              _el('span', cls: 'choice-sub', children: [_t(subText)]),
            ],
          ),
        ],
      );
    }

    return buildShell(
      title: 'CivicDesk - One quick question',
      description:
          'Answer one question so CivicDesk can point to your first office.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      activeFormId: 'resolve-form',
      mainChildren: [
        _el(
          'article',
          cls: 'porcelain-sheet',
          children: [
            _el(
              'div',
              cls: 'sheet-pad',
              children: [
                _el('h1', children: [_t('One quick question')]),
                _el(
                  'p',
                  cls: 'prose-muted',
                  children: [
                    _t(
                      'Has a court already signed an order changing your legal name? Your answer sets which office you visit first.',
                    ),
                  ],
                ),
                _el(
                  'form',
                  id: 'resolve-form',
                  attrs: {'action': '/resolve', 'method': 'post'},
                  children: [
                    _el(
                      'input',
                      attrs: {'type': 'hidden', 'name': 'vec', 'value': token},
                    ),
                    _el(
                      'input',
                      attrs: {
                        'type': 'hidden',
                        'name': 'state',
                        'value': resolution.resolvedState.code,
                      },
                    ),
                    _el(
                      'fieldset',
                      cls: 'choice-fieldset',
                      children: [
                        _el(
                          'legend',
                          cls: 'sr-only',
                          children: [_t('Court order status')],
                        ),
                        _el(
                          'div',
                          cls: 'choice-list',
                          children: [
                            radioOption(
                              'no',
                              'Not yet',
                              'Start with the $stateName district court name-change step.',
                              true,
                            ),
                            radioOption(
                              'yes',
                              'Yes, I already have a signed court order',
                              'Skip the court step and start with Social Security and your $stateName ID.',
                              false,
                            ),
                            radioOption(
                              'unsure',
                              'I am not sure',
                              'See what a signed order looks like and keep both starting links handy.',
                              false,
                            ),
                          ],
                        ),
                      ],
                    ),
                    _el(
                      'div',
                      cls: 'action-row',
                      children: [
                        _el(
                          'button',
                          cls: 'tactile-cobalt',
                          attrs: {'type': 'submit'},
                          children: [_t('Show my starting office')],
                        ),
                        _el(
                          'a',
                          cls: 'text-link',
                          attrs: {'href': '/'},
                          children: [_t('Start over with a new question')],
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen 2b: Large tactile state picker when state confidence is below 0.80.
  static UiElement buildStateChoiceDocument({
    required String stylesheetHref,
    required StateChoiceResolution resolution,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    final token = resolution.vector.toCompactToken();

    UiElement stateRow(CivicState st, String note, bool checked) {
      return _el(
        'label',
        cls: 'choice-row',
        children: [
          _el(
            'input',
            attrs: {
              'type': 'radio',
              'name': 'state',
              'value': st.code,
              if (checked) 'checked': '',
            },
          ),
          _el(
            'span',
            children: [
              _el('span', cls: 'choice-title', children: [_t(st.name)]),
              _el('span', cls: 'choice-sub', children: [_t(note)]),
            ],
          ),
        ],
      );
    }

    return buildShell(
      title: 'CivicDesk - Which state do you need?',
      description:
          'Choose the state where you live or need a government record.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      activeFormId: 'resolve-form',
      mainChildren: [
        _el(
          'article',
          cls: 'porcelain-sheet',
          children: [
            _el(
              'div',
              cls: 'sheet-pad',
              children: [
                _el('h1', children: [_t('Which state do you live in?')]),
                _el(
                  'p',
                  cls: 'prose-muted',
                  children: [
                    _t(
                      'Your note did not clearly name a state. Pick one below and we will assemble your starting step with no extra typing.',
                    ),
                  ],
                ),
                _el(
                  'form',
                  id: 'resolve-form',
                  attrs: {'action': '/resolve', 'method': 'post'},
                  children: [
                    _el(
                      'input',
                      attrs: {'type': 'hidden', 'name': 'vec', 'value': token},
                    ),
                    _el(
                      'fieldset',
                      cls: 'choice-fieldset',
                      children: [
                        _el(
                          'legend',
                          cls: 'sr-only',
                          children: [_t('State where you live')],
                        ),
                        _el(
                          'div',
                          cls: 'choice-list',
                          children: [
                            stateRow(
                              CivicState.ut,
                              'Pilot live with verified Utah guides.',
                              true,
                            ),
                            stateRow(
                              CivicState.id,
                              'Shows available preview guides and Utah comparison.',
                              false,
                            ),
                            stateRow(
                              CivicState.mt,
                              'Shows federal and preview guides.',
                              false,
                            ),
                            stateRow(
                              CivicState.wy,
                              'Shows federal and preview guides.',
                              false,
                            ),
                          ],
                        ),
                      ],
                    ),
                    _el(
                      'div',
                      cls: 'action-row',
                      children: [
                        _el(
                          'button',
                          cls: 'tactile-cobalt',
                          attrs: {'type': 'submit'},
                          children: [_t('Show my starting office')],
                        ),
                        _el(
                          'a',
                          cls: 'text-link',
                          attrs: {'href': '/'},
                          children: [_t('Start over with a new question')],
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen 3: Neurodivergent-friendly 1 to 3 Step Route Pass.
  static UiElement buildRoutePassDocument({
    required String stylesheetHref,
    required RoutePassResolution resolution,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    final step1 = resolution.stepToday;
    final parked = resolution.parkedSteps;
    final fallbackNotice = resolution.vector.usedFallback
        ? 'Our automated AI router is paused under our budget cap, so our offline matcher picked this starting guide. Check the plain directory anytime.'
        : null;
    final pilotNotice = !resolution.residenceState.isPilotOpen
        ? '${resolution.residenceState.name} full state cards are still in review. Here is the closest verified starting guide.'
        : null;

    return buildShell(
      title: 'CivicDesk - ${step1.title}',
      description: step1.summary,
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _el(
          'article',
          cls: 'porcelain-sheet',
          children: [
            if (resolution.showCalmBanner)
              _el(
                'div',
                cls: 'calm-strip',
                children: [
                  _t(
                    parked.isEmpty
                        ? 'You only need to focus on this single step today.'
                        : 'You only need to do Step 1 today. We parked the remaining ${parked.length} ${parked.length == 1 ? 'step' : 'steps'} below in order so you do not have to hold them in your head.',
                  ),
                ],
              ),
            _el(
              'div',
              cls: 'topo-zone',
              children: [
                const UiRawSvg(_topoWatermarkSvg),
                _el(
                  'div',
                  cls: 'topo-content',
                  children: [
                    _el('h1', children: [_t(step1.title)]),
                    _el('p', cls: 'prose-muted', children: [_t(step1.summary)]),
                    _factGrid(step1),
                    if (fallbackNotice != null)
                      _el(
                        'p',
                        cls: 'fallback-notice',
                        children: [_t(fallbackNotice)],
                      ),
                    if (pilotNotice != null)
                      _el(
                        'p',
                        cls: 'fallback-notice',
                        children: [_t(pilotNotice)],
                      ),
                    if (resolution.aboutChild)
                      _el(
                        'p',
                        cls: 'fallback-notice',
                        children: [
                          _t(
                            'Adult parent or guardian note: CivicDesk is built for adults asking on behalf of a child. Check parent signature rules on the official page.',
                          ),
                        ],
                      ),
                    if (resolution.unclearCourtNote)
                      _el(
                        'p',
                        cls: 'fallback-notice',
                        children: [
                          _t(
                            'Look at home for a court paper stamped by a judge. If you already have one, jump down to Step 2.',
                          ),
                        ],
                      ),
                    _el(
                      'div',
                      cls: 'cta-block',
                      children: [
                        _el(
                          'a',
                          cls: 'tactile-cobalt',
                          attrs: {
                            'href': step1.officialUrl,
                            'target': '_blank',
                            'rel': 'noopener noreferrer',
                          },
                          children: [
                            _t(step1.ctaLabel),
                            const UiRawSvg(_externalIconSvg),
                          ],
                        ),
                        _el(
                          'p',
                          cls: 'meta-sm',
                          children: [
                            _t(
                              'Opens official ${step1.officialDomain} page in a new tab. Every word on this card was reviewed by a person.',
                            ),
                          ],
                        ),
                      ],
                    ),
                    _el(
                      'div',
                      cls: 'next-box',
                      children: [
                        _el(
                          'h2',
                          children: [
                            _t('What happens after you finish Step 1'),
                          ],
                        ),
                        _el(
                          'p',
                          cls: 'prose-muted',
                          children: [_t(step1.whatHappensNext)],
                        ),
                      ],
                    ),
                    _el(
                      'div',
                      cls: 'drawers',
                      children: [
                        _drawer(
                          summary:
                              'How to ask for a fee waiver${resolution.openFeeWaiver ? ' (opened because cost came up)' : ''}',
                          open: resolution.openFeeWaiver,
                          highlighted: resolution.openFeeWaiver,
                          bodyChildren: [
                            _el('p', children: [_t(step1.feeWaiverGuidance)]),
                          ],
                        ),
                        _drawer(
                          summary:
                              'Safety and public-record privacy${resolution.openPrivacySafety ? ' (opened because privacy came up)' : ''}',
                          open: resolution.openPrivacySafety,
                          highlighted: resolution.openPrivacySafety,
                          bodyChildren: [
                            _el(
                              'p',
                              children: [_t(step1.privacyAndSafetyGuidance)],
                            ),
                          ],
                        ),
                        _drawer(
                          summary:
                              'What you need before starting (${step1.beforeYouStartItems.length} items)',
                          open: resolution.openBeforeYouStart,
                          highlighted: resolution.openBeforeYouStart,
                          bodyChildren: [
                            _el(
                              'ul',
                              children: [
                                for (final item in step1.beforeYouStartItems)
                                  _el('li', children: [_t(item)]),
                              ],
                            ),
                          ],
                        ),
                        if (step1.contactChannels.isNotEmpty)
                          _drawer(
                            summary: 'Ways to reach this office (phone, text, and online)',
                            open: false,
                            highlighted: false,
                            bodyChildren: [
                              _el(
                                'ul',
                                cls: 'channel-list',
                                children: [
                                  for (final ch in step1.contactChannels)
                                    _el(
                                      'li',
                                      children: [
                                        _el('span', children: [_t(ch.label)]),
                                        _el(
                                          'span',
                                          cls: 'tnum',
                                          children: [_t(ch.value)],
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            if (parked.isNotEmpty) ...[
              _el(
                'div',
                cls: 'perforation-seam',
                attrs: {'aria-hidden': 'true'},
                children: [_el('span', cls: 'perforation-line')],
              ),
              _el(
                'section',
                cls: 'parked-zone',
                attrs: {'aria-labelledby': 'parked-heading'},
                children: [
                  _el(
                    'div',
                    cls: 'parked-head',
                    children: [
                      _el(
                        'h2',
                        id: 'parked-heading',
                        children: [_t('Parked for later, in exact order')],
                      ),
                      _el(
                        'p',
                        cls: 'meta-sm',
                        children: [
                          _t('Leave these alone until Step 1 is done.'),
                        ],
                      ),
                    ],
                  ),
                  _el(
                    'div',
                    cls: 'drawers',
                    children: [
                      for (var i = 0; i < parked.length; i++)
                        _drawer(
                          summary:
                              'Step ${i + 2}: ${parked[i].title} (${parked[i].feeSummary})',
                          open: false,
                          highlighted: false,
                          bodyChildren: [
                            _el('p', children: [_t(parked[i].summary)]),
                            _el(
                              'p',
                              cls: 'meta-sm tnum',
                              children: [
                                _t(
                                  'Office: ${parked[i].office}. Typical time: ${parked[i].typicalTimeline}.',
                                ),
                              ],
                            ),
                            _el(
                              'p',
                              children: [
                                _el(
                                  'a',
                                  cls: 'text-link',
                                  attrs: {'href': parked[i].routePath},
                                  children: [
                                    _t('Open Step ${i + 2} guide page'),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ],
            _el(
              'div',
              cls: 'sheet-pad',
              attrs: {'style': 'padding-top: 1.1rem; padding-bottom: 1.35rem;'},
              children: [
                _el(
                  'a',
                  cls: 'text-link',
                  attrs: {'href': '/'},
                  children: [_t('Start over with a new question')],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen 4: Immediate safety and protective-order screen.
  static UiElement buildSafetyDocument({
    required String stylesheetHref,
    required RouteCard card,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    return buildShell(
      title: 'CivicDesk - Get safe support right now',
      description: card.summary,
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _el(
          'article',
          cls: 'porcelain-sheet',
          children: [
            _el(
              'div',
              cls: 'crisis-strip',
              children: [
                _t(
                  'Your safety comes first. You do not need your driver license or birth certificate to ask for shelter or a protective order.',
                ),
              ],
            ),
            _el(
              'div',
              cls: 'sheet-pad',
              children: [
                _el('h1', children: [_t(card.title)]),
                _el('p', cls: 'prose-muted', children: [_t(card.summary)]),
                _el(
                  'dl',
                  cls: 'fact-grid tnum',
                  children: [
                    _factItem(
                      'Emergency',
                      '911 (call or text where available)',
                    ),
                    for (final ch in card.contactChannels.take(3))
                      _factItem(ch.label, ch.value),
                  ],
                ),
                _el(
                  'div',
                  cls: 'cta-block',
                  children: [
                    _el(
                      'a',
                      cls: 'tactile-crisis',
                      attrs: {
                        'href': card.officialUrl,
                        'target': '_blank',
                        'rel': 'noopener noreferrer',
                      },
                      children: [
                        _t(card.ctaLabel),
                        const UiRawSvg(_externalIconSvg),
                      ],
                    ),
                    _el(
                      'p',
                      cls: 'meta-sm tnum',
                      children: [
                        _t(
                          'Opens official ${card.officialDomain} page. ${card.feeSummary}.',
                        ),
                      ],
                    ),
                  ],
                ),
                _el(
                  'div',
                  cls: 'next-box',
                  children: [
                    _el('h2', children: [_t('What happens next')]),
                    _el(
                      'p',
                      cls: 'prose-muted',
                      children: [_t(card.whatHappensNext)],
                    ),
                  ],
                ),
                _el(
                  'div',
                  cls: 'drawers',
                  children: [
                    _drawer(
                      summary:
                          'What if my ID or birth papers are locked inside?',
                      open: true,
                      highlighted: false,
                      bodyChildren: [
                        _el(
                          'ul',
                          children: [
                            for (final item in card.beforeYouStartItems)
                              _el('li', children: [_t(item)]),
                          ],
                        ),
                      ],
                    ),
                    _drawer(
                      summary:
                          'How court protection keeps your address private',
                      open: false,
                      highlighted: false,
                      bodyChildren: [
                        _el('p', children: [_t(card.privacyAndSafetyGuidance)]),
                      ],
                    ),
                  ],
                ),
                _el(
                  'div',
                  cls: 'action-row',
                  children: [
                    _el(
                      'a',
                      cls: 'text-link',
                      attrs: {'href': '/'},
                      children: [_t('Start over with a new question')],
                    ),
                    _el(
                      'a',
                      cls: 'text-link',
                      attrs: {
                        'href': 'https://www.weather.gov',
                        'rel': 'noreferrer noopener',
                      },
                      children: [_t('Leave this site fast')],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Plain static directory page (zero AI cost, always available).
  static UiElement buildDirectoryDocument({
    required String stylesheetHref,
    required List<RouteCard> cards,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    final grouped = <CivicState, List<RouteCard>>{};
    for (final card in cards) {
      grouped.putIfAbsent(card.state, () => []).add(card);
    }

    return buildShell(
      title: 'CivicDesk - Plain directory of guides',
      description:
          'Browse every verified CivicDesk government guide without using AI.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _el(
          'article',
          cls: 'porcelain-sheet',
          children: [
            _el(
              'div',
              cls: 'sheet-pad',
              children: [
                _el('h1', children: [_t('Plain directory of official guides')]),
                _el(
                  'p',
                  cls: 'prose-muted',
                  children: [
                    _t(
                      'Pick any pre-written guide below. These pages are static HTML and always stay online with zero AI cost.',
                    ),
                  ],
                ),
                for (final state in [
                  CivicState.ut,
                  CivicState.us,
                  CivicState.id,
                  CivicState.mt,
                  CivicState.wy,
                ])
                  if (grouped[state] != null && grouped[state]!.isNotEmpty) ...[
                    _el(
                      'h2',
                      attrs: {'style': 'margin-top: 1.5rem;'},
                      children: [
                        _t(
                          '${state.name}${state.isPilotOpen ? '' : ' (preview)'}',
                        ),
                      ],
                    ),
                    _el(
                      'ul',
                      cls: 'directory-list',
                      children: [
                        for (final card in grouped[state]!)
                          _el(
                            'li',
                            children: [
                              _el(
                                'a',
                                cls: 'text-link',
                                attrs: {'href': card.routePath},
                                children: [_t(card.title)],
                              ),
                              _el(
                                'span',
                                cls: 'meta-sm tnum',
                                children: [_t(card.feeSummary)],
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                _el(
                  'div',
                  cls: 'action-row',
                  children: [
                    _el(
                      'a',
                      cls: 'tactile-cobalt',
                      attrs: {'href': '/'},
                      children: [_t('Back to the one-box front door')],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Plain explanation of how CivicDesk works and stays transparent.
  static UiElement buildHowItWorksDocument({
    required String stylesheetHref,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    return buildShell(
      title: 'CivicDesk - How it works',
      description: 'How CivicDesk uses Gemini Decision 2 for routing while people write every word.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _el(
          'article',
          cls: 'porcelain-sheet',
          children: [
            _el(
              'div',
              cls: 'sheet-pad',
              children: [
                _el('h1', children: [_t('How CivicDesk works')]),
                _el(
                  'p',
                  cls: 'prose-muted',
                  children: [
                    _t(
                      'An AI router reads your words and returns probabilities only. It never writes a single word that a visitor reads.',
                    ),
                  ],
                ),
                _el(
                  'h2',
                  attrs: {'style': 'margin-top: 1.35rem;'},
                  children: [_t('What crosses the network')],
                ),
                _el(
                  'p',
                  cls: 'prose-muted',
                  children: [
                    _t(
                      'Before your question leaves our Cloudflare Worker, code strips email addresses, phone numbers, street addresses, dates, and long case numbers. Your text is never saved to a database or log.',
                    ),
                  ],
                ),
                _el(
                  'h2',
                  attrs: {'style': 'margin-top: 1.35rem;'},
                  children: [_t('Why there is no JavaScript or tracking')],
                ),
                _el(
                  'p',
                  cls: 'prose-muted',
                  children: [
                    _t(
                      'Every public page ships with a strict security header that blocks scripts, cookies, and analytics. Even Auto, Day, and Night mode runs in pure CSS.',
                    ),
                  ],
                ),
                _el(
                  'div',
                  cls: 'action-row',
                  children: [
                    _el(
                      'a',
                      cls: 'tactile-cobalt',
                      attrs: {'href': '/'},
                      children: [_t('Back to the one-box front door')],
                    ),
                    _el(
                      'a',
                      cls: 'text-link',
                      attrs: {
                        'href': 'https://github.com/radiofreelove/civicdesk',
                        'target': '_blank',
                        'rel': 'noopener noreferrer',
                      },
                      children: [_t('Read the source code on GitHub')],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Friendly 404 page.
  static UiElement buildNotFoundDocument({
    required String stylesheetHref,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    return buildShell(
      title: 'CivicDesk - Page not found',
      description: 'That page is not here. Go back to the CivicDesk front door or plain directory.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _el(
          'article',
          cls: 'porcelain-sheet',
          children: [
            _el(
              'div',
              cls: 'sheet-pad',
              children: [
                _el('h1', children: [_t('That page is not here')]),
                _el(
                  'p',
                  cls: 'prose-muted',
                  children: [
                    _t(
                      'You can type what you need on the front door or browse the full list of guides.',
                    ),
                  ],
                ),
                _el(
                  'div',
                  cls: 'action-row',
                  children: [
                    _el(
                      'a',
                      cls: 'tactile-cobalt',
                      attrs: {'href': '/'},
                      children: [_t('Back to the one-box front door')],
                    ),
                    _el(
                      'a',
                      cls: 'text-link',
                      attrs: {'href': '/directory/'},
                      children: [_t('Browse plain directory')],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static UiElement _factGrid(RouteCard card) {
    return _el(
      'dl',
      cls: 'fact-grid tnum',
      children: [
        _factItem('Office', card.office),
        _factItem('Fee', card.feeSummary),
        _factItem('Typical wait', card.typicalTimeline),
        _factItem('Checked', card.lastChecked),
      ],
    );
  }

  static UiElement _factItem(String label, String value) {
    return _el(
      'div',
      children: [
        _el('dt', children: [_t(label)]),
        _el('dd', children: [_t(value)]),
      ],
    );
  }

  static UiElement _drawer({
    required String summary,
    required bool open,
    required bool highlighted,
    required List<UiNode> bodyChildren,
  }) {
    return _el(
      'details',
      cls: highlighted ? 'drawer is-highlighted' : 'drawer',
      attrs: {if (open) 'open': ''},
      children: [
        _el(
          'summary',
          children: [
            const UiRawSvg(_chevronSvg),
            _el('span', children: [_t(summary)]),
          ],
        ),
        _el('div', cls: 'drawer-body', children: bodyChildren),
      ],
    );
  }
}
