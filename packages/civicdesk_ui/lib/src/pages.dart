import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';

import 'theme.dart';
import 'ui_node.dart';

/// Pure-HTML, zero-JavaScript Editorial System page builders.
final class CivicPages {
  const CivicPages._();

  static const String _brandMarkSvg =
      '<svg class="brand-mark" viewBox="0 0 32 32" fill="none" aria-hidden="true">'
      '<rect x="2" y="2" width="28" height="28" rx="6" class="brand-mark__bg" stroke-width="1.5"/>'
      '<path d="M11 9.5C11 8.67 11.67 8 12.5 8H18.2C18.64 8 19.06 8.19 19.34 8.53L21.5 11V17H11V9.5Z" class="brand-mark__doc"/>'
      '<path d="M13.5 11.5H17.5" class="brand-mark__doc-line" stroke-width="1.4" stroke-linecap="round"/>'
      '<path d="M7 17H25" class="brand-mark__ink" stroke-width="1.8" stroke-linecap="round"/>'
      '<path d="M9.5 17V24M22.5 17V24" class="brand-mark__ink" stroke-width="1.7" stroke-linecap="round"/>'
      '<path d="M13 20H19" class="brand-mark__muted" stroke-width="1.5" stroke-linecap="round"/>'
      '</svg>';

  static const String _logoutIconSvg =
      '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'
      '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>'
      '<polyline points="16 17 21 12 16 7"/>'
      '<line x1="21" y1="12" x2="9" y2="12"/>'
      '</svg>';

  static const String _arrowForwardSvg =
      '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'
      '<line x1="5" y1="12" x2="19" y2="12"/>'
      '<polyline points="12 5 19 12 12 19"/>'
      '</svg>';

  static const String _arrowBackSvg =
      '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'
      '<line x1="19" y1="12" x2="5" y2="12"/>'
      '<polyline points="12 19 5 12 12 5"/>'
      '</svg>';

  static const String _shieldLockSvg =
      '<svg class="icon privacy-strip__icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'
      '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>'
      '<rect x="9" y="11" width="6" height="5" rx="1"/>'
      '<path d="M10 11V9a2 2 0 0 1 4 0v2"/>'
      '</svg>';

  static const String _chevronSvg =
      '<svg class="icon drawer__chevron" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'
      '<polyline points="6 9 12 15 18 9"/>'
      '</svg>';

  static const String _externalIconSvg =
      '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'
      '<path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>'
      '<polyline points="15 3 21 3 21 9"/>'
      '<line x1="10" y1="14" x2="21" y2="3"/>'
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

  /// Wraps [mainChildren] in the Editorial System shell with zero JS.
  static UiElement buildShell({
    required String title,
    required String description,
    required String stylesheetHref,
    required List<UiNode> mainChildren,
    CivicThemeMode theme = CivicThemeMode.auto,
    bool centerMain = false,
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
        'label',
        cls: 'theme-option',
        attrs: {'for': 'theme-${opt.value}'},
        children: [
          _el('input', id: 'theme-${opt.value}', attrs: radioAttrs),
          _el('span', children: [_t(labelText)]),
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
            _el(
              'meta',
              attrs: {'name': 'color-scheme', 'content': 'light dark'},
            ),
            _el(
              'meta',
              attrs: {'name': 'format-detection', 'content': 'telephone=no'},
            ),
            _el('meta', attrs: {'name': 'description', 'content': description}),
            _el('title', children: [_t(title)]),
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
              'div',
              cls: 'page-shell',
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
                      'div',
                      cls: 'frame header-inner',
                      children: [
                        _el(
                          'a',
                          cls: 'brand-link',
                          attrs: {'href': '/'},
                          children: [
                            const UiRawSvg(_brandMarkSvg),
                            _el(
                              'span',
                              cls: 'brand-name',
                              children: [_t('CivicDesk')],
                            ),
                            _el(
                              'span',
                              cls: 'brand-tagline',
                              children: [
                                _t('Independent public-interest rules'),
                              ],
                            ),
                          ],
                        ),
                        _el(
                          'a',
                          cls: 'quick-exit-btn',
                          attrs: {
                            'href': 'https://www.weather.gov/',
                            'rel': 'noopener noreferrer',
                            'referrerpolicy': 'no-referrer',
                          },
                          children: [
                            const UiRawSvg(_logoutIconSvg),
                            _el('span', children: [_t('Leave this site fast')]),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                _el(
                  'main',
                  id: 'main-content',
                  cls: centerMain
                      ? 'editorial-main editorial-main--centered'
                      : 'editorial-main',
                  children: [
                    _el('div', cls: 'editorial-col', children: mainChildren),
                  ],
                ),
                _el(
                  'footer',
                  cls: 'site-footer',
                  children: [
                    _el(
                      'div',
                      cls: 'frame footer-inner',
                      children: [
                        _el(
                          'div',
                          cls: 'footer-copy',
                          children: [
                            _el(
                              'p',
                              cls: 'body-sm',
                              children: [
                                _t(
                                  'CivicDesk is not a law office. Humans write and review every guide card.',
                                ),
                              ],
                            ),
                            _el(
                              'nav',
                              cls: 'footer-nav',
                              attrs: {'aria-label': 'Footer navigation'},
                              children: [
                                _el(
                                  'a',
                                  cls: 'text-link text-link--md',
                                  attrs: {'href': '/directory/'},
                                  children: [_t('Plain directory')],
                                ),
                                _el(
                                  'a',
                                  cls: 'text-link text-link--md',
                                  attrs: {'href': '/safety/'},
                                  children: [_t('Safety and 988 help')],
                                ),
                                _el(
                                  'a',
                                  cls: 'text-link text-link--md',
                                  attrs: {'href': '/how-it-works/'},
                                  children: [_t('How CivicDesk works')],
                                ),
                                _el(
                                  'a',
                                  cls: 'text-link text-link--md',
                                  attrs: {'href': '/privacy/'},
                                  children: [_t('Privacy details')],
                                ),
                              ],
                            ),
                          ],
                        ),
                        _el(
                          'div',
                          cls: 'theme-switcher',
                          attrs: {'role': 'group', 'aria-label': 'Appearance'},
                          children: [
                            themeOption(CivicThemeMode.auto, 'Auto'),
                            themeOption(CivicThemeMode.day, 'Day'),
                            themeOption(CivicThemeMode.night, 'Night'),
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
    );
  }

  /// Screen 1: One calm Editorial box front door.
  static UiElement buildFrontDoorDocument({
    required String stylesheetHref,
    CivicThemeMode theme = CivicThemeMode.auto,
    String initialQuestion = '',
    String? errorNotice,
    String? infoNoticeTitle,
    String? infoNotice,
  }) {
    return buildShell(
      title: 'CivicDesk - How can we help?',
      description: 'Plain-language starting steps for Utah, Idaho birth record preview, and federal identity and safety guides.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      centerMain: true,
      activeFormId: 'ask-form',
      mainChildren: [
        _el(
          'div',
          cls: 'page-intro',
          children: [
            _el('h1', cls: 'display-title', children: [_t('How can we help?')]),
            _el(
              'p',
              cls: 'lead-copy',
              children: [
                _t(
                  'Write what you need in your own words, however messy. We pick the one office to start with and park the rest for later.',
                ),
              ],
            ),
            _el(
              'p',
              cls: 'body-copy muted-copy',
              children: [
                _t(
                  'Covers Utah guides, Idaho birth record preview, national safety contacts, Social Security, and passports.',
                ),
              ],
            ),
          ],
        ),
        if (infoNotice != null && infoNotice.isNotEmpty)
          _noticeBanner(
            title: infoNoticeTitle ?? 'Start a new question',
            body: infoNotice,
          ),
        if (errorNotice != null && errorNotice.isNotEmpty)
          _el(
            'div',
            cls: 'notice-banner notice-banner--error',
            attrs: {'role': 'alert'},
            children: [
              _el(
                'p',
                cls: 'notice-banner__title',
                children: [_t('Please add a few details first')],
              ),
              _el('p', cls: 'notice-banner__body', children: [_t(errorNotice)]),
            ],
          ),
        _el(
          'form',
          id: 'ask-form',
          cls: 'intake-form',
          attrs: {'method': 'post', 'action': '/ask'},
          children: [
            _el(
              'div',
              cls: 'field-group',
              children: [
                _el(
                  'label',
                  cls: 'field-label',
                  attrs: {'for': 'question-input'},
                  children: [_t('Describe your situation')],
                ),
                _el(
                  'p',
                  id: 'question-hint',
                  cls: 'field-hint',
                  children: [
                    _t(
                      'Share your state and what you need to update. Do not enter your full name, birthday, address, or phone number.',
                    ),
                  ],
                ),
                _el(
                  'textarea',
                  id: 'question-input',
                  cls: 'textarea-input',
                  attrs: {
                    'name': 'question',
                    'rows': '4',
                    'maxlength': '400',
                    'required': '',
                    'aria-describedby': 'question-hint',
                    'placeholder': 'Example: I live in Salt Lake City, was born in Boise, and need to update my license and birth certificate.',
                  },
                  children: [
                    if (initialQuestion.isNotEmpty) _t(initialQuestion),
                  ],
                ),
              ],
            ),
            _el(
              'div',
              cls: 'form-actions',
              children: [
                _el(
                  'button',
                  cls: 'btn-primary',
                  attrs: {'type': 'submit'},
                  children: [_t('Show my next step')],
                ),
                _el(
                  'a',
                  cls: 'text-link text-link--lg',
                  attrs: {'href': '/directory/'},
                  children: [
                    _el('span', children: [_t('Browse plain directory')]),
                    const UiRawSvg(_arrowForwardSvg),
                  ],
                ),
              ],
            ),
          ],
        ),
        _el(
          'div',
          cls: 'privacy-strip',
          children: [
            const UiRawSvg(_shieldLockSvg),
            _el(
              'p',
              cls: 'body-sm',
              children: [
                _t(
                  'We scrub personal details before calling Google Gemini Decision 2, and CivicDesk stores no questions. Google may briefly log API requests to stop abuse. ',
                ),
                _el(
                  'a',
                  cls: 'text-link text-link--md',
                  attrs: {'href': '/privacy/'},
                  children: [_t('Read privacy details')],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen 2b: Explicit state choice when residence_state is unclear or low confidence.
  static UiElement buildStateChoiceDocument({
    required String stylesheetHref,
    required StateChoiceResolution resolution,
    CivicThemeMode theme = CivicThemeMode.auto,
    String? errorNotice,
  }) {
    final token = resolution.vector.toCompactToken();
    return buildShell(
      title: 'CivicDesk - Pick your state first',
      description: 'Tell CivicDesk which state applies before loading your official guide.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      activeFormId: 'resolve-form',
      mainChildren: [
        _backLink('/', 'Back to the one-box front door'),
        _el(
          'div',
          cls: 'page-intro',
          children: [
            _el(
              'h1',
              cls: 'headline-lg',
              children: [_t('Where should we start?')],
            ),
            _el(
              'p',
              cls: 'lead-copy',
              children: [
                _t(
                  'Your question did not name a state clearly. Pick the state that fits this step so we do not show the wrong office.',
                ),
              ],
            ),
          ],
        ),
        if (resolution.isSpanish) _spanishSupportBanner(),
        if (errorNotice != null && errorNotice.isNotEmpty)
          _noticeBanner(
            title: 'Choose one option below',
            body: errorNotice,
            isError: true,
          ),
        _el(
          'form',
          id: 'resolve-form',
          cls: 'intake-form',
          attrs: {'method': 'post', 'action': '/resolve'},
          children: [
            _el(
              'input',
              attrs: {'type': 'hidden', 'name': 'vec', 'value': token},
            ),
            _el(
              'fieldset',
              cls: 'radio-fieldset',
              children: [
                _el(
                  'legend',
                  cls: 'radio-legend',
                  children: [_t('Pick the state for this step')],
                ),
                _radioCard(
                  id: 'state-ut',
                  name: 'state',
                  value: 'ut',
                  title: 'Utah',
                  description: 'Living in Utah, or updating a Utah court order, driver license, or birth record.',
                  required: true,
                ),
                _radioCard(
                  id: 'state-id',
                  name: 'state',
                  value: 'id',
                  title: 'Idaho (preview)',
                  description: 'Updating an Idaho birth certificate after a court name change.',
                ),
                _radioCard(
                  id: 'state-other',
                  name: 'state',
                  value: 'other',
                  title: 'My state is not listed',
                  description: 'You live outside Utah, or want federal United States guides first.',
                ),
              ],
            ),
            _el(
              'div',
              cls: 'form-actions',
              children: [
                _el(
                  'button',
                  cls: 'btn-primary',
                  attrs: {'type': 'submit'},
                  children: [_t('Show my next step')],
                ),
                _el(
                  'a',
                  cls: 'text-link text-link--md',
                  attrs: {'href': '/directory/'},
                  children: [_t('Browse plain directory instead')],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen 2a: One-tap tiebreaker when court-order completion is uncertain.
  static UiElement buildTiebreakDocument({
    required String stylesheetHref,
    required TiebreakResolution resolution,
    CivicThemeMode theme = CivicThemeMode.auto,
    String? errorNotice,
  }) {
    final stateName = resolution.resolvedState.name;
    final token = resolution.vector.toCompactToken();
    return buildShell(
      title: 'CivicDesk - One quick question',
      description:
          'Confirm whether a judge has already signed your court order.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      activeFormId: 'resolve-form',
      mainChildren: [
        _backLink('/', 'Back to the one-box front door'),
        _el(
          'div',
          cls: 'page-intro',
          children: [
            _el(
              'h1',
              cls: 'headline-lg',
              children: [_t('One quick question before showing your guide')],
            ),
            _el(
              'p',
              cls: 'lead-copy',
              children: [
                _t(
                  'Before picking between a court filing or Social Security for $stateName, tell us if a judge already signed your order.',
                ),
              ],
            ),
          ],
        ),
        if (resolution.isSpanish) _spanishSupportBanner(),
        if (errorNotice != null && errorNotice.isNotEmpty)
          _noticeBanner(
            title: 'Choose one option below',
            body: errorNotice,
            isError: true,
          ),
        _el(
          'form',
          id: 'resolve-form',
          cls: 'intake-form',
          attrs: {'method': 'post', 'action': '/resolve'},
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
              'input',
              attrs: {'type': 'hidden', 'name': 'step', 'value': 'tiebreak'},
            ),
            _el(
              'fieldset',
              cls: 'radio-fieldset',
              children: [
                _el(
                  'legend',
                  cls: 'radio-legend',
                  children: [_t('Have you finished the court order step?')],
                ),
                _radioCard(
                  id: 'court-yes',
                  name: 'court_done',
                  value: 'yes',
                  title: 'Yes, I already have a signed court order or divorce decree',
                  description:
                      'Go straight to Social Security and then agency updates.',
                  required: true,
                ),
                _radioCard(
                  id: 'court-no',
                  name: 'court_done',
                  value: 'no',
                  title: 'No, I have not asked a court yet',
                  description: 'Start with the district court petition and fee waiver guide.',
                ),
                _radioCard(
                  id: 'court-unsure',
                  name: 'court_done',
                  value: 'unsure',
                  title: 'I am not sure',
                  description: 'Show the court guide first with a quick check on existing orders.',
                ),
              ],
            ),
            _el(
              'div',
              cls: 'form-actions',
              children: [
                _el(
                  'button',
                  cls: 'btn-primary',
                  attrs: {'type': 'submit'},
                  children: [_t('Show my next step')],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen for visitors outside Utah and Idaho preview coverage.
  static UiElement buildOutOfScopeDocument({
    required String stylesheetHref,
    required OutOfScopeResolution resolution,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    final optionalBirth = resolution.optionalBirthCard;
    return buildShell(
      title: 'CivicDesk - Guides outside your state',
      description: 'CivicDesk currently covers Utah and Idaho birth records, plus United States federal guides.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _backLink('/', 'Back to the one-box front door'),
        _el(
          'div',
          cls: 'page-intro page-intro--ruled',
          children: [
            _el(
              'h1',
              cls: 'headline-lg',
              children: [_t('State rules outside Utah and Idaho')],
            ),
            _el(
              'p',
              cls: 'lead-copy',
              children: [
                _t(
                  'State courts, driver licenses, and birth records follow rules set by each state. CivicDesk only maintains local steps for Utah and Idaho birth certificates right now.',
                ),
              ],
            ),
            if (resolution.unclearBirthState)
              _el(
                'p',
                cls: 'body-copy muted-copy',
                children: [
                  _t(
                    'If you were born in another state, contact that vital records office after finishing your local court order.',
                  ),
                ],
              ),
          ],
        ),
        if (resolution.isSpanish) _spanishSupportBanner(),
        if (resolution.vector.usedFallback) _fallbackNotice(resolution.vector),
        if (optionalBirth != null)
          _el(
            'section',
            cls: 'section-block',
            children: [
              _el(
                'h2',
                cls: 'headline-md',
                children: [_t('Guide for your birth state')],
              ),
              _el(
                'p',
                cls: 'body-copy',
                children: [
                  _t(
                    'Once you hold a signed court order or divorce decree from your home state, you can still use this birth certificate guide.',
                  ),
                ],
              ),
              _el(
                'ul',
                cls: 'directory-list',
                children: [_directoryItem(optionalBirth)],
              ),
            ],
          ),
        if (resolution.federalCards.isNotEmpty)
          _directorySection(
            'United States federal guides you can use anywhere',
            'out-of-scope-federal',
            resolution.federalCards,
          ),
        _el(
          'div',
          cls: 'panel panel--tinted',
          children: [
            _el(
              'h2',
              cls: 'title-md',
              children: [_t('Find official contacts in your state')],
            ),
            _el(
              'p',
              cls: 'body-copy',
              children: [
                _t(
                  'Look up your state court or vital records office in the official United States government directory.',
                ),
              ],
            ),
            _el(
              'p',
              cls: 'body-copy',
              children: [
                _el(
                  'a',
                  cls: 'text-link text-link--lg',
                  attrs: {
                    'href': 'https://www.usa.gov/state-governments',
                    'rel': 'noopener noreferrer',
                  },
                  children: [_t('Open official state government finder')],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Screen 3: One-step guide card plus optional parked steps in order.
  static UiElement buildRoutePassDocument({
    required String stylesheetHref,
    required RoutePassResolution resolution,
    CivicThemeMode theme = CivicThemeMode.auto,
    bool isStaticGuide = false,
  }) {
    final card = resolution.stepToday;
    return buildShell(
      title: 'CivicDesk - ${card.title}',
      description: card.summary,
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _backLink(
          isStaticGuide ? '/directory/' : '/',
          isStaticGuide
              ? 'Back to plain directory'
              : 'Back to the one-box front door',
        ),
        if (!isStaticGuide && resolution.isSpanish) _spanishSupportBanner(),
        if (!isStaticGuide && resolution.vector.usedFallback)
          _fallbackNotice(resolution.vector),
        if (resolution.showCalmBanner)
          _noticeBanner(
            title: 'Take one step at a time',
            body: 'You do not have to finish everything today. Start with the one office below and park later errands for after this step completes.',
          ),
        if (resolution.unmappedBirthState)
          _noticeBanner(
            title: 'Birth state outside Utah and Idaho',
            body: 'Birth certificates follow the rules of the state where you were born. Finish your local step first, then contact that state vital records office.',
          ),
        if (resolution.aboutChild)
          _noticeBanner(
            title: 'Updating records for a child',
            body: 'Requests for minors under 18 usually need parent or guardian signatures and court notice rules. Check the court eligibility note first.',
          ),
        if (resolution.unclearCourtNote)
          _noticeBanner(
            title: 'Check whether you already hold a signed court order',
            body: 'If a judge already signed your name change or divorce order, take a certified copy straight to Social Security instead.',
          ),
        _renderCardPanel(
          card: card,
          openFeeWaiver: resolution.openFeeWaiver,
          openPrivacySafety: resolution.openPrivacySafety,
          openBeforeYouStart: resolution.openBeforeYouStart,
          kicker: 'Step 1 - ${card.office}',
          showDirectLink: !isStaticGuide,
        ),
        if (resolution.parkedSteps.isNotEmpty)
          _el(
            'section',
            cls: 'section-block',
            attrs: {'aria-labelledby': 'parked-steps-heading'},
            children: [
              _el(
                'h2',
                id: 'parked-steps-heading',
                cls: 'headline-md',
                children: [_t('Parked for later, in exact order')],
              ),
              _el(
                'p',
                cls: 'body-copy muted-copy',
                children: [
                  _t(
                    'Wait until Step 1 finishes before sending paperwork to these offices.',
                  ),
                ],
              ),
              _el(
                'ul',
                cls: 'directory-list',
                children: [
                  for (final parked in resolution.parkedSteps)
                    _directoryItem(parked),
                ],
              ),
            ],
          ),
      ],
    );
  }

  /// Immediate safety or crisis support page.
  static UiElement buildSafetyDocument({
    required String stylesheetHref,
    required RouteCard card,
    RouteCard? secondaryCard,
    bool isSelfHarmCrisis = false,
    CivicState? resolvedState,
    bool isStaticHub = false,
    bool isSpanish = false,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    final headline = isSelfHarmCrisis
        ? 'Free confidential support right now'
        : 'Your safety comes first';

    return buildShell(
      title: 'CivicDesk - ${card.title}',
      description: card.summary,
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _backLink(
          isStaticHub ? '/directory/' : '/',
          isStaticHub
              ? 'Back to plain directory'
              : 'Back to the one-box front door',
        ),
        if (!isStaticHub && isSpanish) _spanishSupportBanner(),
        _el(
          'section',
          cls: 'panel panel--urgent',
          attrs: {'aria-labelledby': 'urgent-safety-heading'},
          children: [
            _el(
              'h1',
              id: 'urgent-safety-heading',
              cls: 'headline-lg',
              children: [_t(headline)],
            ),
            _el(
              'p',
              cls: 'body-copy',
              children: [
                _t(
                  'If you or someone near you is in immediate physical danger, contact emergency services right away.',
                ),
              ],
            ),
            _el(
              'div',
              cls: 'form-actions',
              children: [
                _el(
                  'a',
                  cls: 'btn-danger',
                  attrs: {'href': 'tel:911'},
                  children: [_t('Call 911 right now')],
                ),
                if (isSelfHarmCrisis)
                  _el(
                    'a',
                    cls: 'btn-primary',
                    attrs: {'href': 'tel:988'},
                    children: [_t('Call 988 Lifeline')],
                  ),
              ],
            ),
            _el(
              'p',
              cls: 'body-sm',
              children: [
                _t(
                  'The Leave this site fast button opens weather.gov, but it does not erase pages in your browser history. ',
                ),
                _el(
                  'a',
                  cls: 'text-link text-link--md',
                  attrs: {
                    'href': 'https://www.thehotline.org/plan-for-safety/internet-safety/',
                    'rel': 'noopener noreferrer',
                  },
                  children: [_t('Read digital safety tips')],
                ),
              ],
            ),
          ],
        ),
        _renderCardPanel(
          card: card,
          openFeeWaiver: false,
          openPrivacySafety: true,
          openBeforeYouStart: false,
          kicker: 'Immediate support - ${card.office}',
          headingAsH2: true,
        ),
        if (secondaryCard != null)
          _renderCardPanel(
            card: secondaryCard,
            openFeeWaiver: false,
            openPrivacySafety: true,
            openBeforeYouStart: false,
            kicker: _safetySecondaryKicker(secondaryCard, resolvedState),
            headingAsH2: true,
          ),
        if (isStaticHub)
          _el(
            'section',
            cls: 'section-block',
            children: [
              _el(
                'h2',
                cls: 'headline-md',
                children: [_t('More urgent safety guides')],
              ),
              _el(
                'ul',
                cls: 'directory-list',
                children: [
                  _safetyHubItem(
                    '/us/crisis-lifeline-988/',
                    'Call or text 988 Suicide and Crisis Lifeline',
                    'Free, confidential, 24/7 support by phone, text, or chat.',
                  ),
                  _safetyHubItem(
                    '/ut/protective-order-safety/',
                    'Get safe support and a free protective order right now',
                    r'$0 filing fee in Utah district courts.',
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  /// Plain directory listing all pre-written cards grouped by jurisdiction.
  static UiElement buildDirectoryDocument({
    required String stylesheetHref,
    required List<RouteCard> cards,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    final utah = cards.where((c) => c.state == CivicState.ut).toList();
    final federal = cards.where((c) => c.state == CivicState.us).toList();
    final idaho = cards.where((c) => c.state == CivicState.id).toList();
    final other = cards
        .where(
          (c) =>
              c.state != CivicState.ut &&
              c.state != CivicState.us &&
              c.state != CivicState.id,
        )
        .toList();

    return buildShell(
      title: 'CivicDesk - Plain directory of official guides',
      description: 'Browse every human-written CivicDesk guide by jurisdiction without calling AI.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _backLink('/', 'Back to the one-box front door'),
        _el(
          'div',
          cls: 'page-intro page-intro--ruled',
          children: [
            _el(
              'h1',
              cls: 'display-title',
              children: [_t('Plain directory of official guides')],
            ),
            _el(
              'p',
              cls: 'lead-copy',
              children: [
                _t(
                  'Pick any pre-written guide below. These are simple web pages that always stay online with zero AI cost.',
                ),
              ],
            ),
          ],
        ),
        if (utah.isNotEmpty)
          _directorySection('Utah', 'jurisdiction-utah', utah),
        if (federal.isNotEmpty)
          _directorySection('United States', 'jurisdiction-us', federal),
        if (idaho.isNotEmpty)
          _directorySection('Idaho (preview)', 'jurisdiction-idaho', idaho),
        if (other.isNotEmpty)
          _directorySection('Other guides', 'jurisdiction-other', other),
      ],
    );
  }

  /// Architecture and accuracy transparency page.
  static UiElement buildHowItWorksDocument({
    required String stylesheetHref,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    return buildShell(
      title: 'CivicDesk - How CivicDesk works',
      description: 'How CivicDesk routes messy questions without generative text, cookies, or JavaScript.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _backLink('/', 'Back to the one-box front door'),
        _el(
          'div',
          cls: 'page-intro page-intro--ruled',
          children: [
            _el(
              'h1',
              cls: 'display-title',
              children: [_t('How CivicDesk works')],
            ),
            _el(
              'p',
              cls: 'lead-copy',
              children: [
                _t(
                  'Humans write every word you read on this site. A small model only scores 19 fixed questions to pick which human guide card to show.',
                ),
              ],
            ),
          ],
        ),
        _howSection(
          '1. Personal details are stripped before any routing happens',
          'Your question is capped at 400 characters and scrubbed in our worker before any external API request. We remove emails, phone numbers, Social Security numbers, birth dates, court case numbers, street addresses, and Utah grid coordinates.',
        ),
        _howSection(
          '2. Decision 2 returns calibrated numbers with zero generated prose',
          'Google Gemini Decision 2 evaluates 19 fixed yes-or-no and choice questions with zero output tokens. Deterministic Dart code reads those probabilities and picks the first safe official step.',
        ),
        _howSection(
          '3. Hard spend caps switch smoothly to built-in rules',
          'If front-door API usage hits its monthly cap, or if the API is unreachable, CivicDesk switches smoothly to a built-in typo-tolerant matcher. The plain directory and safety pages always stay online.',
        ),
        _el(
          'div',
          cls: 'panel panel--tinted',
          children: [
            _el(
              'h2',
              cls: 'title-md',
              children: [_t('Read full privacy details')],
            ),
            _el(
              'p',
              cls: 'body-copy',
              children: [
                _t(
                  'See what CivicDesk avoids collecting and what third-party API rules apply.',
                ),
              ],
            ),
            _el(
              'p',
              cls: 'body-copy',
              children: [
                _el(
                  'a',
                  cls: 'text-link text-link--lg',
                  attrs: {'href': '/privacy/'},
                  children: [_t('Open privacy details page')],
                ),
              ],
            ),
            _el(
              'p',
              cls: 'body-copy',
              children: [
                _el(
                  'a',
                  cls: 'text-link text-link--md',
                  attrs: {
                    'href': 'https://github.com/radiofreelove/civicdesk',
                    'rel': 'noopener noreferrer',
                  },
                  children: [_t('Read the public source code on GitHub')],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Dedicated privacy and retention disclosure page.
  static UiElement buildPrivacyDocument({
    required String stylesheetHref,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    return buildShell(
      title: 'CivicDesk - Privacy details',
      description: 'How CivicDesk handles questions, scrubs personal data, avoids cookies and JavaScript, and limits retention.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _backLink('/', 'Back to the one-box front door'),
        _el(
          'div',
          cls: 'page-intro page-intro--ruled',
          children: [
            _el('h1', cls: 'display-title', children: [_t('Privacy details')]),
            _el(
              'p',
              cls: 'lead-copy',
              children: [
                _t(
                  'CivicDesk does not ask for logins, does not set cookies, and runs zero JavaScript on every public page.',
                ),
              ],
            ),
          ],
        ),
        _howSection(
          'What we never store or run',
          'Public pages enforce strict Content-Security-Policy headers and load self-hosted fonts only. We never save your typed questions, never set cookies, and disable Worker logs and tracing.',
        ),
        _howSection(
          'What our database records',
          'Our D1 spend ledger stores only daily and monthly aggregate spend totals and call counts. No address, browser fingerprint, or question text is ever written to storage. Cloudflare handles client IP addresses transiently at the edge for DDoS protection and the 10-per-minute rate limit without saving them to D1.',
        ),
        _howSection(
          'What goes to Google Gemini Decision 2',
          'We scrub emails, phone numbers, dates, case numbers, names, and addresses before sending your summary. The front-door cap is 400 characters, and Google may briefly log API requests for abuse checks.',
        ),
        _howSection(
          'Browser history safety on shared devices',
          'The Leave this site fast button opens weather.gov right away, but it cannot clear pages from your browser history. Use private browsing or visit the safety page for device safety steps.',
        ),
        _el(
          'div',
          cls: 'form-actions section-block',
          children: [
            _el(
              'a',
              cls: 'btn-primary',
              attrs: {'href': '/directory/'},
              children: [_t('Browse plain directory with zero AI')],
            ),
            _el(
              'a',
              cls: 'btn-secondary',
              attrs: {'href': '/safety/'},
              children: [_t('Open safety help')],
            ),
          ],
        ),
        _el(
          'p',
          cls: 'body-copy',
          children: [
            _el(
              'a',
              cls: 'text-link text-link--md',
              attrs: {
                'href': 'https://github.com/radiofreelove/civicdesk',
                'rel': 'noopener noreferrer',
              },
              children: [_t('Read the public source code on GitHub')],
            ),
          ],
        ),
      ],
    );
  }

  /// Rate limit notice page returned with HTTP 429 and Retry-After.
  static UiElement buildRateLimitedDocument({
    required String stylesheetHref,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    return buildShell(
      title: 'CivicDesk - Wait one minute and try again',
      description: 'Rate limit reached for front-door routing requests.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      mainChildren: [
        _backLink('/', 'Back to the one-box front door'),
        _el(
          'div',
          cls: 'notice-banner notice-banner--error',
          attrs: {'role': 'alert'},
          children: [
            _el(
              'h1',
              cls: 'headline-lg',
              children: [_t('Wait one minute and try again')],
            ),
            _el(
              'p',
              cls: 'body-copy',
              children: [
                _t(
                  'Too many questions came from this connection. Static guides in the directory and safety pages still work right now with no wait.',
                ),
              ],
            ),
          ],
        ),
        _el(
          'div',
          cls: 'form-actions',
          children: [
            _el(
              'a',
              cls: 'btn-primary',
              attrs: {'href': '/directory/'},
              children: [_t('Browse plain directory')],
            ),
            _el(
              'a',
              cls: 'btn-secondary',
              attrs: {'href': '/safety/'},
              children: [_t('Open safety help')],
            ),
          ],
        ),
      ],
    );
  }

  /// Clean 404 page matching the Editorial System.
  static UiElement buildNotFoundDocument({
    required String stylesheetHref,
    CivicThemeMode theme = CivicThemeMode.auto,
  }) {
    return buildShell(
      title: 'CivicDesk - Page not found',
      description: 'That page could not be found on CivicDesk.',
      stylesheetHref: stylesheetHref,
      theme: theme,
      centerMain: true,
      mainChildren: [
        _el(
          'div',
          cls: 'page-intro',
          children: [
            _el('h1', cls: 'headline-lg', children: [_t('Page not found')]),
            _el(
              'p',
              cls: 'lead-copy',
              children: [
                _t(
                  'We could not find that page. Return to the front door or pick a guide from the plain directory.',
                ),
              ],
            ),
          ],
        ),
        _el(
          'div',
          cls: 'form-actions',
          children: [
            _el(
              'a',
              cls: 'btn-primary',
              attrs: {'href': '/'},
              children: [_t('Open one-box front door')],
            ),
            _el(
              'a',
              cls: 'text-link text-link--lg',
              attrs: {'href': '/directory/'},
              children: [
                _el('span', children: [_t('Browse plain directory')]),
                const UiRawSvg(_arrowForwardSvg),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static UiElement _directorySection(
    String heading,
    String headingId,
    List<RouteCard> cards,
  ) {
    return _el(
      'section',
      cls: 'section-block',
      attrs: {'aria-labelledby': headingId},
      children: [
        _el('h2', id: headingId, cls: 'headline-md', children: [_t(heading)]),
        _el(
          'ul',
          cls: 'directory-list',
          children: [for (final card in cards) _directoryItem(card)],
        ),
      ],
    );
  }

  static UiElement _directoryItem(RouteCard card) {
    return _el(
      'li',
      cls: 'directory-list__item',
      children: [
        _el(
          'a',
          cls: 'directory-list__link',
          attrs: {'href': card.routePath},
          children: [
            _el(
              'span',
              cls: 'directory-list__title',
              children: [_t(card.title)],
            ),
            _el('span', cls: 'mono-meta', children: [_t(card.feeSummary)]),
          ],
        ),
      ],
    );
  }

  static UiElement _safetyHubItem(String href, String title, String meta) {
    return _el(
      'li',
      cls: 'directory-list__item',
      children: [
        _el(
          'a',
          cls: 'directory-list__link',
          attrs: {'href': href},
          children: [
            _el('span', cls: 'directory-list__title', children: [_t(title)]),
            _el('span', cls: 'mono-meta', children: [_t(meta)]),
          ],
        ),
      ],
    );
  }

  static UiElement _howSection(String title, String body) {
    return _el(
      'section',
      cls: 'section-block',
      children: [
        _el('h2', cls: 'headline-md', children: [_t(title)]),
        _el('p', cls: 'body-copy', children: [_t(body)]),
      ],
    );
  }

  static UiElement _renderCardPanel({
    required RouteCard card,
    required bool openFeeWaiver,
    required bool openPrivacySafety,
    required bool openBeforeYouStart,
    required String kicker,
    bool headingAsH2 = false,
    bool showDirectLink = false,
  }) {
    final sourceUrl = card.sources.isNotEmpty
        ? card.sources.first.url
        : card.officialUrl;
    final sectionTag = headingAsH2 ? 'h3' : 'h2';
    final isHotlineCard =
        card.service == CivicServiceId.crisisSupport ||
        card.id == 'us_national_safety_support';
    final missingDocs = card.missingDocumentsGuidance?.trim();
    return _el(
      'article',
      cls: 'panel',
      children: [
        _el('p', cls: 'card-kicker', children: [_t(kicker)]),
        _el(
          headingAsH2 ? 'h2' : 'h1',
          cls: 'headline-lg',
          children: [_t(card.title)],
        ),
        _el('p', cls: 'lead-copy', children: [_t(card.summary)]),
        _el(
          'div',
          cls: 'fact-grid',
          children: [
            _el(
              'div',
              children: [
                _el('p', cls: 'fact-item__label', children: [_t('Cost')]),
                _el(
                  'p',
                  cls: 'fact-item__value',
                  children: [_t(card.feeSummary)],
                ),
              ],
            ),
            _el(
              'div',
              children: [
                _el(
                  'p',
                  cls: 'fact-item__label',
                  children: [_t('How long it usually takes')],
                ),
                _el(
                  'p',
                  cls: 'fact-item__value',
                  children: [_t(card.typicalTimeline)],
                ),
              ],
            ),
          ],
        ),
        if (card.beforeYouStartItems.isNotEmpty)
          _el(
            'div',
            cls: 'section-block',
            children: [
              _el(
                sectionTag,
                cls: 'title-md',
                children: [_t('What to prepare')],
              ),
              _el(
                'ul',
                cls: 'prose-list',
                children: [
                  for (final item in card.beforeYouStartItems)
                    _el('li', children: [_t(item)]),
                ],
              ),
            ],
          ),
        _el(
          'div',
          cls: 'section-block',
          children: [
            _el(
              sectionTag,
              cls: 'title-md',
              children: [_t('What happens next')],
            ),
            _el('p', cls: 'body-copy', children: [_t(card.whatHappensNext)]),
          ],
        ),
        if (card.contactChannels.isNotEmpty)
          _el(
            'div',
            cls: 'section-block',
            children: [
              _el(
                sectionTag,
                cls: 'title-md',
                children: [
                  _t(
                    isHotlineCard
                        ? 'How to reach support'
                        : 'How to reach this office',
                  ),
                ],
              ),
              _el(
                'ul',
                cls: 'channel-list',
                children: [
                  for (final channel in card.contactChannels)
                    _renderChannelRow(channel),
                ],
              ),
            ],
          ),
        _el(
          'div',
          cls: 'section-block',
          children: [
            _el(
              'a',
              cls: 'btn-primary',
              attrs: {'href': card.officialUrl, 'rel': 'noopener noreferrer'},
              children: [
                _el('span', children: [_t(card.ctaLabel)]),
                const UiRawSvg(_externalIconSvg),
              ],
            ),
          ],
        ),
        if (card.showFeeWaiverDrawer)
          _drawer(
            summary: 'Can I ask for a fee waiver?',
            highlighted: openFeeWaiver,
            open: openFeeWaiver,
            bodyChildren: [
              _el(
                'p',
                cls: 'body-copy',
                children: [_t(card.feeWaiverGuidance)],
              ),
            ],
          ),
        _drawer(
          summary: 'Privacy and record safety',
          highlighted: openPrivacySafety,
          open: openPrivacySafety,
          bodyChildren: [
            _el(
              'p',
              cls: 'body-copy',
              children: [_t(card.privacyAndSafetyGuidance)],
            ),
          ],
        ),
        if (missingDocs != null && missingDocs.isNotEmpty)
          _drawer(
            summary: 'Missing your ID or court papers?',
            highlighted: openBeforeYouStart,
            open: openBeforeYouStart,
            bodyChildren: [
              _el('p', cls: 'body-copy', children: [_t(missingDocs)]),
            ],
          ),
        _el(
          'div',
          cls: 'source-meta',
          children: [
            if (showDirectLink)
              _el(
                'p',
                cls: 'body-sm',
                children: [
                  _el(
                    'a',
                    cls: 'text-link text-link--md',
                    attrs: {'href': card.routePath},
                    children: [_t('Direct link to save or share this guide')],
                  ),
                ],
              ),
            _el(
              'p',
              cls: 'body-sm',
              children: [
                _t('Official source: '),
                _el(
                  'a',
                  cls: 'text-link text-link--md',
                  attrs: {'href': sourceUrl, 'rel': 'noopener noreferrer'},
                  children: [_t('${card.office} official page')],
                ),
              ],
            ),
            _el(
              'p',
              cls: 'mono-meta',
              children: [_t('Last checked ${card.lastChecked}')],
            ),
          ],
        ),
      ],
    );
  }

  static String _safetySecondaryKicker(
    RouteCard secondaryCard,
    CivicState? resolvedState,
  ) {
    if (secondaryCard.service == CivicServiceId.crisisSupport) {
      return '24/7 mental health crisis support - ${secondaryCard.office}';
    }
    if (secondaryCard.id == 'us_national_safety_support') {
      return '24/7 confidential safety advocacy - ${secondaryCard.office}';
    }
    return 'State court protective order (${resolvedState?.name ?? secondaryCard.state.name}) - ${secondaryCard.office}';
  }

  static UiElement _renderChannelRow(CardContactChannel channel) {
    final href = _channelLinkHref(channel);
    final isExternalWeb =
        href != null &&
        (href.startsWith('https://') || href.startsWith('http://'));
    return _el(
      'li',
      cls: 'channel-row',
      children: [
        _el(
          'div',
          children: [
            if (isExternalWeb)
              _el(
                'a',
                cls: 'text-link text-link--md',
                attrs: {'href': href, 'rel': 'noopener noreferrer'},
                children: [_t(channel.label)],
              )
            else ...[
              _el(
                'span',
                cls: 'channel-row__label',
                children: [_t('${channel.label}: ')],
              ),
              if (href != null)
                _el(
                  'a',
                  cls: 'text-link text-link--md',
                  attrs: {'href': href},
                  children: [_t(channel.value)],
                )
              else
                _el(
                  'span',
                  cls: 'channel-row__meta',
                  children: [_t(channel.value)],
                ),
            ],
          ],
        ),
      ],
    );
  }

  static String? _channelLinkHref(CardContactChannel channel) {
    final raw = channel.value.trim();
    switch (channel.type) {
      case ContactChannelType.voice:
      case ContactChannelType.tty:
        final phone = _extractDialNumber(raw);
        return phone == null ? null : 'tel:$phone';
      case ContactChannelType.sms:
        final phone = _extractDialNumber(raw);
        if (phone == null) {
          return null;
        }
        final smsBody = channel.smsBody?.trim();
        if (smsBody != null && smsBody.isNotEmpty) {
          return 'sms:$phone?&body=${Uri.encodeComponent(smsBody)}';
        }
        return 'sms:$phone';
      case ContactChannelType.email:
        final match = RegExp(
          r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}',
        ).firstMatch(raw);
        return match == null ? null : 'mailto:${match.group(0)!}';
      case ContactChannelType.webchat:
      case ContactChannelType.web:
      case ContactChannelType.onlineFiling:
      case ContactChannelType.inPerson:
      case ContactChannelType.mail:
        if (raw.startsWith('https://') || raw.startsWith('http://')) {
          return raw;
        }
        final urlMatch = RegExp(r'https?://\S+').firstMatch(raw);
        return urlMatch?.group(0);
    }
  }

  static String? _extractDialNumber(String text) {
    final match = RegExp(r'\+?\d[\d\-]{1,}\d|\b988\b|\b911\b').firstMatch(text);
    return match?.group(0)!.replaceAll('-', '');
  }

  static UiElement _drawer({
    required String summary,
    required bool highlighted,
    required bool open,
    required List<UiNode> bodyChildren,
  }) {
    return _el(
      'details',
      cls: highlighted ? 'drawer is-highlighted' : 'drawer',
      attrs: {if (open) 'open': ''},
      children: [
        _el(
          'summary',
          cls: 'drawer__summary',
          children: [
            _el('span', children: [_t(summary)]),
            const UiRawSvg(_chevronSvg),
          ],
        ),
        _el('div', cls: 'drawer__body', children: bodyChildren),
      ],
    );
  }

  static UiElement _radioCard({
    required String id,
    required String name,
    required String value,
    required String title,
    required String description,
    bool required = false,
  }) {
    return _el(
      'label',
      cls: 'radio-card',
      attrs: {'for': id},
      children: [
        _el(
          'input',
          id: id,
          attrs: {
            'type': 'radio',
            'name': name,
            'value': value,
            if (required) 'required': '',
          },
        ),
        _el(
          'span',
          children: [
            _el('span', cls: 'radio-card__title', children: [_t(title)]),
            _el('span', cls: 'radio-card__desc', children: [_t(description)]),
          ],
        ),
      ],
    );
  }

  static UiElement _backLink(String href, String label) {
    return _el(
      'div',
      cls: 'back-bar',
      children: [
        _el(
          'a',
          cls: 'text-link text-link--md',
          attrs: {'href': href},
          children: [
            const UiRawSvg(_arrowBackSvg),
            _el('span', children: [_t(label)]),
          ],
        ),
      ],
    );
  }

  static UiElement _spanishSupportBanner() {
    return _el(
      'div',
      cls: 'notice-banner',
      attrs: {'lang': 'es'},
      children: [
        _el(
          'p',
          cls: 'notice-banner__title',
          children: [_t('Ayuda en español por teléfono y texto')],
        ),
        _el(
          'p',
          cls: 'notice-banner__body',
          children: [
            _t(
              'Las guías escritas de CivicDesk están en inglés por ahora. Ayuda de crisis y seguridad: 988 opción 2 o texto AYUDA, y Línea Nacional 1-800-799-7233. Para trámites: Seguro Social 1-800-772-1213 y Utah Courts Self-Help 1-888-683-0009.',
            ),
          ],
        ),
      ],
    );
  }

  static UiElement _fallbackNotice(DecisionVector vector) {
    if (vector.fallbackReason == FallbackReason.budgetCap) {
      return _noticeBanner(
        title: 'Built-in rule matcher used',
        body: 'Monthly AI budget limit was reached, so CivicDesk used its built-in rule matcher. Every word on this page is still human-written.',
      );
    }
    return _noticeBanner(
      title: 'Built-in rule matcher used',
      body: 'Decision 2 could not be reached right now, so CivicDesk used its built-in rule matcher. Every word on this page is still human-written.',
    );
  }

  static UiElement _noticeBanner({
    required String title,
    required String body,
    bool isError = false,
  }) {
    return _el(
      'div',
      cls: isError ? 'notice-banner notice-banner--error' : 'notice-banner',
      attrs: {if (isError) 'role': 'alert'},
      children: [
        _el('p', cls: 'notice-banner__title', children: [_t(title)]),
        _el('p', cls: 'notice-banner__body', children: [_t(body)]),
      ],
    );
  }
}
