import 'package:civicdesk_core/civicdesk_core.dart';

/// Typed structural CSS builder emitting clean, compact, syntactically safe
/// stylesheets directly from [CivicDesignTokens] — replacing fragile regex
/// CSS minification.
class _CssBlock {
  const _CssBlock(this.selector, this.declarations);

  final String selector;
  final List<(String, String)> declarations;

  String render() {
    final buf = StringBuffer(selector)..write('{');
    for (var i = 0; i < declarations.length; i++) {
      final (prop, val) = declarations[i];
      if (i > 0) buf.write(';');
      buf
        ..write(prop)
        ..write(':')
        ..write(val);
    }
    buf.write('}');
    return buf.toString();
  }
}

class _CssAtRule {
  const _CssAtRule(this.prelude, this.blocks);

  final String prelude;
  final List<_CssBlock> blocks;

  String render() {
    final buf = StringBuffer(prelude)..write('{');
    for (final block in blocks) {
      buf.write(block.render());
    }
    buf.write('}');
    return buf.toString();
  }
}

abstract final class CivicStylesheet {
  static List<(String, String)> _paletteVars(CivicColorPalette p) => [
    ('--bg-page', p.bgPage),
    ('--bg-surface', p.bgSurface),
    ('--bg-subtle', p.bgSubtle),
    ('--bg-tile-hover', p.bgTileHover),
    ('--ink-primary', p.inkPrimary),
    ('--ink-secondary', p.inkSecondary),
    ('--accent-primary', p.accentPrimary),
    ('--accent-hover', p.accentHover),
    ('--accent-soft', p.accentSoft),
    ('--accent-soft-hover', p.accentSoftHover),
    ('--accent-on-primary', p.accentOnPrimary),
    ('--border-subtle', p.borderSubtle),
    ('--border-default', p.borderDefault),
    ('--border-strong', p.borderStrong),
    ('--focus-ring', p.focusRing),
    ('--rule-bg', p.ruleBg),
    ('--rule-ink', p.ruleInk),
    ('--rule-border', p.ruleBorder),
    ('--judge-bg', p.judgeBg),
    ('--judge-ink', p.judgeInk),
    ('--judge-border', p.judgeBorder),
    ('--court-bg', p.courtBg),
    ('--court-ink', p.courtInk),
    ('--court-border', p.courtBorder),
    ('--local-bg', p.localBg),
    ('--local-ink', p.localInk),
    ('--local-border', p.localBorder),
    ('--shadow-card', p.shadowCard),
    ('--shadow-hover', p.shadowHover),
  ];

  /// Compiles the complete CivicDesk WCAG 2.2 AA + AAA Light & Dark stylesheet.
  static String compile() {
    final parts = <String>[
      // Self-hosted Atkinson Hyperlegible Next Latin webfonts (OFL 1.1)
      const _CssBlock('@font-face', [
        ('font-family', '"Atkinson Hyperlegible Next"'),
        ('font-style', 'normal'),
        ('font-weight', '400'),
        ('font-display', 'swap'),
        (
          'src',
          'url("/assets/fonts/atkinson-hyperlegible-next-latin-400-normal.woff2") format("woff2")',
        ),
      ]).render(),
      const _CssBlock('@font-face', [
        ('font-family', '"Atkinson Hyperlegible Next"'),
        ('font-style', 'normal'),
        ('font-weight', '700'),
        ('font-display', 'swap'),
        (
          'src',
          'url("/assets/fonts/atkinson-hyperlegible-next-latin-700-normal.woff2") format("woff2")',
        ),
      ]).render(),

      // Root tokens: default Light palette ("Courthouse Stone & Federal Cobalt"),
      // shared architectural radii from CivicDesignTokens, and strict 3-size body scale
      _CssBlock(':root', [
        ('color-scheme', 'light dark'),
        ..._paletteVars(CivicDesignTokens.light),
        ('--radius-sm', '${CivicDesignTokens.radiusSm.toInt()}px'),
        ('--radius-md', '${CivicDesignTokens.radiusMd.toInt()}px'),
        ('--radius-lg', '${CivicDesignTokens.radiusLg.toInt()}px'),
        ('--text-heading', '1.25rem'),
        ('--text-body', '1.0625rem'),
        ('--text-sm', '0.9375rem'),
      ]).render(),

      // OS dark preference default on screen (overridable in session RAM via data-theme)
      _CssAtRule('@media screen and (prefers-color-scheme:dark)', [
        _CssBlock(':root:not([data-theme="light"])', [
          ..._paletteVars(CivicDesignTokens.dark),
        ]),
      ]).render(),

      // Explicit session-RAM overrides (Dark / Solar night / Light / Solar day)
      _CssBlock(':root[data-theme="dark"]', [
        ('color-scheme', 'dark'),
        ..._paletteVars(CivicDesignTokens.dark),
      ]).render(),
      _CssBlock(':root[data-theme="light"]', [
        ('color-scheme', 'light'),
        ..._paletteVars(CivicDesignTokens.light),
      ]).render(),

      // Base resets & typography (edge-to-edge 4px Courthouse Cobalt top rule)
      const _CssBlock('*,*::before,*::after', [
        ('box-sizing', 'border-box'),
      ]).render(),
      const _CssBlock('html', [
        ('font-size', '100%'),
        ('scroll-padding-top', '1.5rem'),
        ('accent-color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('html:has(.cd-exit-bar)', [
        ('scroll-padding-top', '6.5rem'),
      ]).render(),
      _CssBlock('body', [
        ('margin', '0'),
        (
          'border-block-start',
          '${CivicDesignTokens.topRuleWidth.toInt()}px solid var(--accent-primary)',
        ),
        ('background-color', 'var(--bg-page)'),
        ('color', 'var(--ink-primary)'),
        (
          'font-family',
          '"Atkinson Hyperlegible Next","Atkinson Hyperlegible",-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,"Helvetica Neue",Arial,sans-serif',
        ),
        ('font-size', 'var(--text-body)'),
        ('line-height', '1.55'),
        ('text-align', 'start'),
      ]).render(),
      const _CssBlock('a', [
        ('color', 'var(--accent-primary)'),
        ('text-decoration-thickness', '2px'),
        ('text-underline-offset', '0.18em'),
      ]).render(),
      const _CssBlock('a:hover', [('color', 'var(--accent-hover)')]).render(),
      const _CssBlock(':focus-visible', [
        ('outline', '3px solid var(--focus-ring)'),
        ('outline-offset', '2px'),
      ]).render(),

      // Skip links
      const _CssBlock('.cd-skip-links', [('position', 'relative')]).render(),
      const _CssBlock('.cd-skip', [
        ('position', 'absolute'),
        ('inset-block-start', '0.5rem'),
        ('inset-inline-start', '0.5rem'),
        ('z-index', '120'),
        ('width', '1px'),
        ('height', '1px'),
        ('margin', '0'),
        ('padding', '0'),
        ('overflow', 'hidden'),
        ('clip-path', 'inset(50%)'),
        ('white-space', 'nowrap'),
        ('background', 'var(--ink-primary)'),
        ('color', 'var(--bg-surface)'),
        ('border', '2px solid var(--bg-surface)'),
        ('border-radius', 'var(--radius-sm)'),
        ('font-weight', '700'),
        ('text-decoration', 'none'),
      ]).render(),
      const _CssBlock('.cd-skip:focus', [
        ('width', 'auto'),
        ('height', 'auto'),
        ('min-height', '44px'),
        ('padding', '0.5rem 1rem'),
        ('overflow', 'visible'),
        ('clip-path', 'none'),
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('inset-inline-start', '0.75rem'),
      ]).render(),

      // Page shell & single-line typographic Courthouse header
      const _CssBlock('.cd-shell', [
        ('max-width', '50rem'),
        ('margin-inline', 'auto'),
        ('padding-inline', 'clamp(0.75rem,3.5vw,1.25rem)'),
        ('padding-block', '0.25rem 2.75rem'),
      ]).render(),
      const _CssBlock('.cd-header', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.5rem 0.85rem'),
        ('padding-block', '0.85rem 0.85rem'),
        ('margin-block-end', '1.65rem'),
        ('border-block-end', '1px solid var(--border-subtle)'),
      ]).render(),
      const _CssBlock('.cd-brand', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.55rem'),
        ('min-height', '44px'),
        ('color', 'var(--ink-primary)'),
        ('font-size', 'var(--text-heading)'),
        ('letter-spacing', '-0.025em'),
        ('font-weight', '700'),
        ('text-decoration', 'none'),
      ]).render(),
      const _CssBlock('.cd-brand-mark', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('justify-content', 'center'),
        ('width', '1.9rem'),
        ('height', '1.9rem'),
        ('border-radius', 'var(--radius-sm)'),
        ('background', 'var(--accent-primary)'),
        ('color', 'var(--accent-on-primary)'),
      ]).render(),
      const _CssBlock('.cd-header-end', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.4rem 0.8rem'),
        ('max-width', '100%'),
      ]).render(),
      const _CssBlock('.cd-nav', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.15rem 0.85rem'),
      ]).render(),
      const _CssBlock('.cd-nav a', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('min-height', '44px'),
        ('padding', '0.3rem 0.15rem'),
        ('border-block-end', '2px solid transparent'),
        ('color', 'var(--ink-secondary)'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('text-decoration', 'none'),
        (
          'transition',
          'color 160ms cubic-bezier(0.22,1,0.36,1),border-color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-nav a:hover', [
        ('color', 'var(--ink-primary)'),
        ('border-block-end-color', 'var(--border-default)'),
      ]).render(),
      const _CssBlock('.cd-nav a[aria-current="page"]', [
        ('color', 'var(--accent-primary)'),
        ('border-block-end-color', 'var(--accent-primary)'),
      ]).render(),

      // Accessible RAM-only Theme Switcher (System / Solar Auto / Light / Dark)
      const _CssBlock('.cd-theme-menu', [
        ('position', 'relative'),
        ('max-width', '100%'),
      ]).render(),
      const _CssBlock('.cd-theme-trigger', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.4rem'),
        ('min-height', '44px'),
        ('max-width', '100%'),
        ('padding', '0.35rem 0.72rem'),
        ('background', 'var(--bg-surface)'),
        ('color', 'var(--ink-primary)'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-md)'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('cursor', 'pointer'),
        ('list-style', 'none'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),border-color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-theme-trigger::-webkit-details-marker', [
        ('display', 'none'),
      ]).render(),
      const _CssBlock('.cd-theme-trigger:hover', [
        ('background', 'var(--bg-subtle)'),
        ('border-color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-theme-menu[open] > .cd-theme-trigger', [
        ('background', 'var(--accent-soft)'),
        ('color', 'var(--rule-ink)'),
        ('border-color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-theme-panel', [
        ('margin-block-start', '0.45rem'),
        ('padding', '0.6rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-md)'),
        ('box-shadow', 'var(--shadow-hover)'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.35rem'),
        ('max-width', '100%'),
      ]).render(),
      const _CssAtRule('@media (min-width:34rem)', [
        _CssBlock('.cd-theme-panel', [
          ('position', 'absolute'),
          ('inset-inline-end', '0'),
          ('top', 'calc(100% + 0.35rem)'),
          ('margin-block-start', '0'),
          ('min-width', '14.5rem'),
          ('z-index', '80'),
        ]),
      ]).render(),
      const _CssBlock('.cd-theme-option', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.5rem'),
        ('width', '100%'),
        ('min-height', '44px'),
        ('padding', '0.4rem 0.72rem'),
        ('background', 'var(--bg-surface)'),
        ('color', 'var(--ink-primary)'),
        ('border', '1.5px solid var(--border-subtle)'),
        ('border-radius', 'var(--radius-sm)'),
        ('font-family', 'inherit'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('text-align', 'start'),
        ('cursor', 'pointer'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),border-color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-theme-option:hover', [
        ('background', 'var(--bg-subtle)'),
        ('border-color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-theme-option[aria-pressed="true"]', [
        ('background', 'var(--accent-soft)'),
        ('color', 'var(--rule-ink)'),
        ('border', '2px solid var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-theme-status', [
        ('margin', '0.2rem 0 0 0'),
        ('padding-inline', '0.25rem'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('overflow-wrap', 'anywhere'),
      ]).render(),

      // Strictly scoped sticky Quick Exit (safety_sensitive: true routes only)
      const _CssBlock('.cd-exit-bar', [
        ('position', 'sticky'),
        ('top', '0.35rem'),
        ('z-index', '50'),
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.75rem'),
        ('padding', '0.65rem 0.95rem'),
        ('margin-block-end', '1.15rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '2px solid var(--border-strong)'),
        ('border-radius', 'var(--radius-md)'),
        ('box-shadow', 'var(--shadow-card)'),
      ]).render(),
      const _CssBlock('.cd-exit-hint', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-exit-btn', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('justify-content', 'center'),
        ('gap', '0.45rem'),
        ('min-height', '44px'),
        ('padding', '0.5rem 0.95rem'),
        ('background', 'var(--ink-primary)'),
        ('color', 'var(--bg-surface)'),
        ('border', '2px solid var(--ink-primary)'),
        ('border-radius', 'var(--radius-md)'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('text-decoration', 'none'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),border-color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-exit-btn:hover', [
        ('background', 'var(--accent-hover)'),
        ('border-color', 'var(--accent-hover)'),
        ('color', 'var(--accent-on-primary)'),
      ]).render(),
      const _CssAtRule('@media (max-width:30rem)', [
        _CssBlock('.cd-exit-btn', [('width', '100%')]),
      ]).render(),

      // Support line & typographic front-door lead row (zero eyebrow capsule)
      const _CssBlock('.cd-support-bar', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.5rem'),
        ('padding', '0.65rem 0.9rem'),
        ('margin-block-end', '1.15rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-inline-start', '4px solid var(--accent-primary)'),
        ('border-radius', 'var(--radius-md)'),
        ('font-size', 'var(--text-sm)'),
        ('overflow-wrap', 'anywhere'),
      ]).render(),
      const _CssBlock('.cd-support-link', [
        ('display', 'inline-flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.35rem'),
        ('min-height', '44px'),
        ('max-width', '100%'),
        ('padding', '0.3rem 0.65rem'),
        ('border', '1.5px solid var(--accent-primary)'),
        ('border-radius', 'var(--radius-sm)'),
        ('font-weight', '700'),
        ('text-decoration', 'none'),
        ('overflow-wrap', 'anywhere'),
      ]).render(),
      // Step meta, plain progress text, and scope notes (zero eyebrow pill chrome)
      const _CssBlock('[hidden]', [('display', 'none !important')]).render(),
      const _CssBlock('.cd-step-meta', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.5rem'),
        ('margin-block-end', '1rem'),
      ]).render(),
      const _CssBlock('.cd-step-actions', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.5rem'),
      ]).render(),
      const _CssBlock('.cd-step-progress', [
        ('margin', '0 0 0.9rem 0'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-secondary)'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),
      const _CssBlock('.cd-scope-note', [
        ('margin', '0 0 1.15rem 0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('max-width', '62ch'),
      ]).render(),
      const _CssBlock('.cd-scope-note a,.cd-sequence-note a', [
        ('font-weight', '700'),
      ]).render(),
      const _CssBlock('.cd-sequence-note', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-back-link', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.4rem'),
        ('min-height', '44px'),
        ('padding', '0.35rem 0.8rem'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-md)'),
        ('background', 'var(--bg-surface)'),
        ('color', 'var(--ink-primary)'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('text-decoration', 'none'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),border-color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-back-link:hover', [
        ('border-color', 'var(--accent-primary)'),
        ('background', 'var(--bg-subtle)'),
      ]).render(),

      // Headings & lead copy (architectural H1 + strict 3-size body scale)
      const _CssBlock('h1', [
        ('margin', '0 0 0.5rem 0'),
        ('font-size', 'clamp(1.6rem,4.5vw,2.6rem)'),
        ('line-height', '1.1'),
        ('letter-spacing', '-0.03em'),
        ('color', 'var(--ink-primary)'),
        ('overflow-wrap', 'break-word'),
      ]).render(),
      const _CssBlock('h2', [
        ('margin', '0 0 0.5rem 0'),
        ('font-size', 'var(--text-heading)'),
        ('line-height', '1.25'),
        ('letter-spacing', '-0.015em'),
        ('color', 'var(--ink-primary)'),
        ('overflow-wrap', 'break-word'),
      ]).render(),
      const _CssBlock('h3', [
        ('margin', '0 0 0.35rem 0'),
        ('font-size', 'var(--text-body)'),
        ('font-weight', '700'),
        ('line-height', '1.35'),
        ('overflow-wrap', 'break-word'),
      ]).render(),
      const _CssBlock('.cd-lead', [
        ('margin', '0 0 1.25rem 0'),
        ('color', 'var(--ink-secondary)'),
        ('font-size', 'var(--text-body)'),
        ('max-width', '62ch'),
      ]).render(),
      const _CssBlock('.cd-chain-note', [
        ('margin', '-0.65rem 0 1.25rem 0'),
        ('color', 'var(--ink-secondary)'),
        ('font-size', 'var(--text-sm)'),
        ('max-width', '62ch'),
      ]).render(),
      const _CssBlock('.cd-chain-note a', [('font-weight', '700')]).render(),

      // Architectural Courthouse choice & topic grids (4px corners + 3px Cobalt top bar)
      const _CssBlock('.cd-tile-grid', [
        ('display', 'grid'),
        ('grid-template-columns', 'minmax(0,1fr)'),
        ('gap', '0.75rem'),
        ('margin-block-end', '1.35rem'),
      ]).render(),
      const _CssAtRule('@media (min-width:34rem)', [
        _CssBlock('.cd-tile-grid', [
          ('grid-template-columns', 'repeat(2,minmax(0,1fr))'),
        ]),
        _CssBlock('.cd-tile-grid > .cd-tile:last-child:nth-child(odd)', [
          ('grid-column', '1 / -1'),
        ]),
      ]).render(),
      _CssBlock('.cd-tile', [
        ('display', 'flex'),
        ('align-items', 'flex-start'),
        ('gap', '0.85rem'),
        ('min-height', '74px'),
        ('min-width', '0'),
        ('max-width', '100%'),
        ('padding', '1rem 1.05rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-default)'),
        (
          'border-block-start',
          '${CivicDesignTokens.tileTopRuleWidth.toInt()}px solid var(--accent-primary)',
        ),
        ('border-radius', 'var(--radius-md)'),
        ('color', 'var(--ink-primary)'),
        ('text-decoration', 'none'),
        ('overflow-wrap', 'anywhere'),
        (
          'transition',
          'border-color 160ms cubic-bezier(0.22,1,0.36,1),background-color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-tile:hover', [
        ('border-color', 'var(--accent-primary)'),
        ('background-color', 'var(--bg-tile-hover)'),
      ]).render(),
      const _CssBlock('.cd-tile-icon', [
        ('flex', '0 0 auto'),
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('justify-content', 'center'),
        ('padding-block-start', '0.15rem'),
        ('color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-tile-body', [
        ('flex', '1 1 auto'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.2rem'),
        ('min-width', '0'),
      ]).render(),
      const _CssBlock('.cd-tile-title', [
        ('font-size', 'var(--text-body)'),
        ('font-weight', '700'),
        ('letter-spacing', '-0.01em'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      const _CssBlock('.cd-tile-cue', [
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-tile-arrow', [
        ('flex', '0 0 auto'),
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('padding-block-start', '0.2rem'),
        ('color', 'var(--accent-primary)'),
        (
          'transition',
          'transform 160ms cubic-bezier(0.22,1,0.36,1),color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-tile:hover .cd-tile-arrow', [
        ('transform', 'translateX(3px)'),
        ('color', 'var(--accent-hover)'),
      ]).render(),
      const _CssBlock('.cd-tile-wide', [
        ('grid-column', '1 / -1'),
        ('align-items', 'center'),
      ]).render(),
      const _CssBlock('.cd-helper-callout', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.65rem'),
        ('padding-block-start', '0.9rem'),
        ('border-block-start', '1px solid var(--border-subtle)'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-helper-callout a', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.4rem'),
        ('min-height', '44px'),
        ('font-weight', '700'),
        ('color', 'var(--accent-primary)'),
      ]).render(),

      // Uniform 24x24, 2px stroke currentColor icons
      const _CssBlock('.cd-icon,.cd-icon-sm', [
        ('flex', '0 0 auto'),
        ('fill', 'none'),
        ('stroke', 'currentColor'),
        ('stroke-width', '2'),
        ('stroke-linecap', 'round'),
        ('stroke-linejoin', 'round'),
      ]).render(),
      const _CssBlock('.cd-icon', [
        ('width', '1.35rem'),
        ('height', '1.35rem'),
      ]).render(),
      const _CssBlock('.cd-icon-sm', [
        ('width', '1.05rem'),
        ('height', '1.05rem'),
      ]).render(),

      // Layer 1: Courthouse Pocket Legal Slip (1-Card Action Pass — zero nested card cages)
      _CssBlock('.cd-pass', [
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-default)'),
        (
          'border-block-start',
          '${CivicDesignTokens.topRuleWidth.toInt()}px solid var(--accent-primary)',
        ),
        ('border-radius', 'var(--radius-lg)'),
        ('box-shadow', 'var(--shadow-card)'),
        ('padding', 'clamp(1.1rem,3vw,1.65rem)'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '1.1rem'),
      ]).render(),
      const _CssBlock('.cd-pass-head', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'flex-start'),
        ('justify-content', 'space-between'),
        ('gap', '0.75rem'),
        ('padding-block-end', '0.95rem'),
        ('border-block-end', '1px solid var(--border-subtle)'),
      ]).render(),
      const _CssBlock('.cd-pass-title-group', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.25rem'),
        ('min-width', '0'),
        ('flex', '1 1 14rem'),
      ]).render(),
      const _CssBlock('.cd-pass-head h1', [
        ('margin', '0'),
        ('min-width', '0'),
        ('max-width', '100%'),
        ('overflow-wrap', 'anywhere'),
        ('font-size', 'clamp(1.5rem,3.6vw,1.95rem)'),
        ('line-height', '1.15'),
        ('letter-spacing', '-0.025em'),
      ]).render(),
      const _CssBlock('.cd-pass-head h2', [
        ('margin', '0'),
        ('min-width', '0'),
        ('max-width', '100%'),
        ('overflow-wrap', 'anywhere'),
        ('font-size', 'var(--text-heading)'),
        ('line-height', '1.25'),
        ('letter-spacing', '-0.015em'),
      ]).render(),
      const _CssBlock('.cd-scenario-line', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.25rem 0.35rem'),
      ]).render(),
      const _CssBlock(':root:not([data-cd-js="true"]) .cd-js-only', [
        ('display', 'none !important'),
      ]).render(),
      const _CssBlock('.cd-pass-purpose-row', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.4rem 0.65rem'),
        ('margin-block-start', '0.35rem'),
      ]).render(),
      const _CssBlock('.cd-pass-purpose', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('max-width', '62ch'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),
      const _CssBlock('.cd-scenario-change', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('justify-content', 'center'),
        ('min-height', '44px'),
        ('min-width', '44px'),
        ('padding', '0.2rem 0.45rem'),
        ('margin-block', '-0.45rem'),
        ('font-weight', '700'),
        ('color', 'var(--accent-primary)'),
        ('border-radius', 'var(--radius-sm)'),
      ]).render(),
      const _CssBlock('.cd-scenario-chip', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('min-height', '44px'),
        ('min-width', '44px'),
        ('margin-block', '-0.45rem'),
        ('color', 'inherit'),
        ('text-decoration', 'underline'),
        ('text-underline-offset', '0.18em'),
        ('border-radius', 'var(--radius-sm)'),
      ]).render(),
      const _CssBlock('.cd-pass-section', [
        ('padding-block-start', '1rem'),
        ('border-block-start', '1px solid var(--border-subtle)'),
      ]).render(),
      const _CssBlock('.cd-pass-head + .cd-pass-section', [
        ('padding-block-start', '0'),
        ('border-block-start', '0'),
      ]).render(),

      // Flattened inline typographic authority indicators (forced-colors borders preserved below)
      const _CssBlock('.cd-auth-inline', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.3rem'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '400'),
        ('color', 'var(--ink-secondary)'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),
      const _CssBlock('.cd-auth-inline-sm', [
        ('font-size', 'var(--text-sm)'),
      ]).render(),
      const _CssBlock('.cd-auth-rule_bound', [
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-auth-judgment_bound', [
        ('color', 'var(--judge-ink)'),
        ('font-weight', '700'),
      ]).render(),
      const _CssBlock('.cd-auth-in_court', [
        ('color', 'var(--court-ink)'),
        ('font-weight', '700'),
      ]).render(),
      const _CssBlock('.cd-auth-local_varies', [
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-auth-mixed', [
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-auth-head', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('align-items', 'flex-end'),
        ('text-align', 'end'),
        ('gap', '0.15rem'),
      ]).render(),
      const _CssBlock('.cd-auth-sub', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('line-height', '1.35'),
        ('max-width', '34ch'),
      ]).render(),

      // Visual Deadline / Clock Strip (tonal left-ruled band, zero outer box cage)
      const _CssBlock('.cd-clock-stack', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.75rem'),
      ]).render(),
      _CssBlock('.cd-clock-box', [
        ('background', 'var(--bg-subtle)'),
        (
          'border-inline-start',
          '${CivicDesignTokens.accentBarWidth.toInt()}px solid var(--accent-primary)',
        ),
        ('border-radius', '0 var(--radius-md) var(--radius-md) 0'),
        ('padding', '0.95rem 1rem'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.65rem'),
      ]).render(),
      const _CssBlock('.cd-clock-field', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.3rem'),
      ]).render(),
      const _CssBlock('.cd-clock-box .cd-tools-row', [
        ('gap', '0.45rem'),
      ]).render(),
      const _CssBlock('.cd-clock-subtrack', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.5rem'),
        ('padding-block-start', '0.65rem'),
        ('border-block-start', '1px solid var(--border-subtle)'),
      ]).render(),
      const _CssBlock('.cd-clock-subactions', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.5rem'),
      ]).render(),
      const _CssBlock('.cd-clock-track', [
        ('display', 'grid'),
        ('grid-template-columns', 'minmax(0,1fr)'),
        ('gap', '0.5rem'),
        ('list-style', 'none'),
        ('margin', '0'),
        ('padding', '0'),
      ]).render(),
      const _CssAtRule('@media (max-width:33.99rem)', [
        _CssBlock('.cd-auth-head', [
          ('align-items', 'flex-start'),
          ('text-align', 'start'),
        ]),
        _CssBlock('.cd-clock-track', [
          ('border-inline-start', '2px solid var(--border-default)'),
          ('padding-inline-start', '0.7rem'),
        ]),
      ]).render(),
      const _CssAtRule('@media (min-width:34rem)', [
        _CssBlock('.cd-clock-track', [
          ('grid-template-columns', 'repeat(3,minmax(0,1fr))'),
        ]),
      ]).render(),
      const _CssBlock('.cd-clock-node', [
        ('background', 'var(--bg-surface)'),
        ('border-radius', 'var(--radius-sm)'),
        ('padding', '0.55rem 0.7rem'),
        ('font-size', 'var(--text-sm)'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),
      const _CssBlock('.cd-clock-node strong', [
        ('display', 'block'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      const _CssBlock('.cd-clock-note', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-primary)'),
        ('max-width', '65ch'),
      ]).render(),
      const _CssBlock('.cd-clock-hint', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('line-height', '1.4'),
        ('max-width', '65ch'),
      ]).render(),
      const _CssBlock('.cd-date-label', [
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      const _CssBlock('.cd-deadline-preview', [
        ('margin', '0'),
        ('padding', '0.55rem 0.75rem'),
        ('border-radius', 'var(--radius-sm)'),
        ('background', 'var(--bg-surface)'),
        ('border-inline-start', '3px solid var(--accent-primary)'),
        ('color', 'var(--ink-primary)'),
        ('font-size', 'var(--text-sm)'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),
      const _CssBlock('.cd-deadline-preview:empty', [
        ('display', 'none'),
      ]).render(),
      const _CssBlock('.cd-deadline-preview.is-warning', [
        ('background', 'var(--judge-bg)'),
        ('color', 'var(--judge-ink)'),
        ('border-inline-start', '4px solid var(--judge-border)'),
        ('font-weight', '700'),
      ]).render(),
      const _CssBlock('.cd-deadline-preview.is-saved', [
        ('background', 'var(--rule-bg)'),
        ('color', 'var(--rule-ink)'),
        ('border-inline-start', '4px solid var(--rule-border)'),
        ('font-weight', '700'),
      ]).render(),

      // Proof strip & oververification shield (flat typographic list + tonal shield)
      const _CssBlock('.cd-section-label', [
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-secondary)'),
        ('margin', '0 0 0.45rem 0'),
      ]).render(),
      const _CssBlock('.cd-proof-row', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.45rem 1rem'),
      ]).render(),
      const _CssBlock('.cd-proof-chip', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.35rem'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      const _CssBlock('.cd-proof-choice-group', [
        ('display', 'inline-flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'baseline'),
        ('gap', '0.35rem 0.55rem'),
      ]).render(),
      const _CssBlock('.cd-or-sep', [
        ('color', 'var(--ink-secondary)'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '400'),
        ('padding-inline', '0.1rem'),
      ]).render(),
      _CssBlock('.cd-shield-box', [
        ('background', 'var(--judge-bg)'),
        (
          'border-inline-start',
          '${CivicDesignTokens.accentBarWidth.toInt()}px solid var(--judge-border)',
        ),
        ('border-radius', '0 var(--radius-sm) var(--radius-sm) 0'),
        ('padding', '0.8rem 0.95rem'),
        ('color', 'var(--judge-ink)'),
        ('font-size', 'var(--text-sm)'),
      ]).render(),

      // Notice matcher diagram (tonal left-ruled band)
      _CssBlock('.cd-notice-box', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.85rem'),
        ('padding', '0.85rem 0.95rem'),
        ('background', 'var(--bg-subtle)'),
        (
          'border-inline-start',
          '${CivicDesignTokens.accentBarWidth.toInt()}px solid var(--border-strong)',
        ),
        ('border-radius', '0 var(--radius-sm) var(--radius-sm) 0'),
      ]).render(),
      const _CssBlock('.cd-notice-svg', [
        ('max-width', '100%'),
        ('height', 'auto'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      const _CssBlock('.cd-notice-text', [
        ('flex', '1 1 13rem'),
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
      ]).render(),

      // Action steps (flat hairline-divided Courthouse ledger rows — zero nested card cages)
      const _CssBlock('.cd-steps', [
        ('list-style', 'none'),
        ('margin', '0'),
        ('padding', '0'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
      ]).render(),
      const _CssBlock('.cd-step-item', [
        ('display', 'flex'),
        ('align-items', 'flex-start'),
        ('gap', '0.75rem'),
        ('padding-block', '0.85rem'),
        ('border-block-end', '1px solid var(--border-subtle)'),
      ]).render(),
      const _CssBlock('.cd-step-item:first-child', [
        ('padding-block-start', '0.2rem'),
      ]).render(),
      const _CssBlock('.cd-step-item:last-child', [
        ('padding-block-end', '0.2rem'),
        ('border-block-end', '0'),
      ]).render(),
      _CssBlock('.cd-step-item.is-lead-step', [
        ('background', 'var(--judge-bg)'),
        (
          'border-inline-start',
          '${CivicDesignTokens.accentBarWidth.toInt()}px solid var(--judge-border)',
        ),
        ('border-radius', '0 var(--radius-sm) var(--radius-sm) 0'),
        ('padding', '0.75rem 0.85rem'),
        ('margin-block-end', '0.35rem'),
      ]).render(),
      const _CssBlock('.cd-step-lead-tag', [
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--judge-ink)'),
      ]).render(),
      const _CssBlock('.cd-step-item.is-past-step .cd-step-title', [
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-step-num', [
        ('flex', '0 0 auto'),
        ('min-width', '1.65rem'),
        ('color', 'var(--accent-primary)'),
        ('font-weight', '700'),
        ('font-size', 'var(--text-heading)'),
        ('line-height', '1.3'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),
      const _CssBlock('.cd-step-body', [
        ('flex', '1 1 auto'),
        ('min-width', '0'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.35rem'),
      ]).render(),
      const _CssBlock('.cd-step-title', [
        ('margin', '0'),
        ('max-width', '65ch'),
        ('font-size', 'var(--text-body)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      _CssBlock('.cd-step-callout', [
        ('margin', '0.1rem 0 0 0'),
        ('padding', '0.55rem 0.75rem'),
        ('background', 'var(--bg-subtle)'),
        (
          'border-inline-start',
          '${CivicDesignTokens.accentBarWidth.toInt()}px solid var(--accent-primary)',
        ),
        ('border-radius', '0 var(--radius-sm) var(--radius-sm) 0'),
        ('color', 'var(--ink-primary)'),
        ('font-size', 'var(--text-sm)'),
        ('max-width', '65ch'),
      ]).render(),
      const _CssBlock('.cd-step-callout-in_court', [
        ('background', 'var(--court-bg)'),
        ('border-inline-start-color', 'var(--court-border)'),
        ('color', 'var(--court-ink)'),
        ('font-weight', '700'),
      ]).render(),
      const _CssBlock('.cd-step-meta-line', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),
      const _CssBlock('.cd-meta-row', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.5rem'),
        ('margin-block-start', '0.15rem'),
      ]).render(),
      const _CssBlock('.cd-official-link', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.35rem'),
        ('min-height', '44px'),
        ('padding', '0.32rem 0.78rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--accent-primary)'),
        ('border-radius', 'var(--radius-md)'),
        ('color', 'var(--accent-primary)'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('text-decoration', 'none'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-official-link:hover', [
        ('background', 'var(--accent-primary)'),
        ('color', 'var(--accent-on-primary)'),
      ]).render(),

      // Unlock box (Cobalt left-ruled tonal band)
      _CssBlock('.cd-unlock-box', [
        ('background', 'var(--accent-soft)'),
        (
          'border-inline-start',
          '${CivicDesignTokens.accentBarWidth.toInt()}px solid var(--accent-primary)',
        ),
        ('border-radius', '0 var(--radius-md) var(--radius-md) 0'),
        ('padding', '0.85rem 1rem'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.5rem'),
      ]).render(),
      const _CssBlock('.cd-unlock-box .cd-section-label', [
        ('color', 'var(--rule-ink)'),
        ('margin-bottom', '0'),
      ]).render(),
      const _CssBlock('.cd-unlock-list', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('gap', '0.5rem'),
      ]).render(),
      const _CssBlock('.cd-unlock-chip', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.35rem'),
        ('min-height', '44px'),
        ('padding', '0.38rem 0.78rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--accent-primary)'),
        ('border-radius', 'var(--radius-md)'),
        ('color', 'var(--ink-primary)'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('text-decoration', 'none'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-unlock-chip:hover', [
        ('background', 'var(--accent-primary)'),
        ('color', 'var(--accent-on-primary)'),
      ]).render(),

      // Tools, buttons, inputs (crisp 4px Courthouse geometry)
      const _CssBlock('.cd-tools-row', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('gap', '0.5rem'),
      ]).render(),
      const _CssBlock('.cd-btn', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('justify-content', 'center'),
        ('gap', '0.42rem'),
        ('min-height', '44px'),
        ('min-width', '44px'),
        ('padding', '0.45rem 0.9rem'),
        ('background', 'var(--accent-primary)'),
        ('color', 'var(--accent-on-primary)'),
        ('border', '1.5px solid var(--accent-primary)'),
        ('border-radius', 'var(--radius-md)'),
        ('font-family', 'inherit'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('cursor', 'pointer'),
        ('text-decoration', 'none'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),border-color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-btn:hover', [
        ('background', 'var(--accent-hover)'),
        ('border-color', 'var(--accent-hover)'),
        ('color', 'var(--accent-on-primary)'),
      ]).render(),
      const _CssBlock('.cd-btn-secondary', [
        ('background', 'var(--bg-surface)'),
        ('color', 'var(--ink-primary)'),
        ('border-color', 'var(--border-default)'),
      ]).render(),
      const _CssBlock('.cd-btn-secondary:hover', [
        ('background', 'var(--bg-subtle)'),
        ('border-color', 'var(--accent-primary)'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      const _CssBlock('.cd-btn-compact', [
        ('padding', '0.35rem 0.78rem'),
        ('font-size', 'var(--text-sm)'),
      ]).render(),
      const _CssBlock('.cd-date-input,.cd-inline-select', [
        ('min-height', '44px'),
        ('max-width', '100%'),
        ('padding', '0.38rem 0.6rem'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-md)'),
        ('background', 'var(--bg-surface)'),
        ('color', 'var(--ink-primary)'),
        ('font-family', 'inherit'),
        ('font-size', 'var(--text-sm)'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),
      const _CssBlock('.cd-inline-check', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.4rem'),
        ('min-height', '44px'),
        ('padding', '0.35rem 0.7rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-md)'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('cursor', 'pointer'),
      ]).render(),
      const _CssBlock('.cd-pill-group', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('gap', '0.4rem'),
        ('margin-block-end', '0.6rem'),
      ]).render(),
      const _CssBlock('.cd-pill:has(input:checked)', [
        ('border-color', 'var(--accent-primary)'),
        ('box-shadow', 'inset 0 0 0 1px var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-inline-check input', [
        ('width', '1.15rem'),
        ('height', '1.15rem'),
        ('accent-color', 'var(--accent-primary)'),
      ]).render(),

      // Layer 2: Details drawers
      const _CssBlock('.cd-details', [('margin', '0')]).render(),
      const _CssBlock('.cd-details > summary', [
        ('display', 'flex'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.75rem'),
        ('min-height', '48px'),
        ('padding', '0.6rem 0.9rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-md)'),
        ('cursor', 'pointer'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-primary)'),
        ('list-style', 'none'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),border-color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-details > summary::-webkit-details-marker', [
        ('display', 'none'),
      ]).render(),
      const _CssBlock('.cd-details > summary:hover', [
        ('background', 'var(--bg-subtle)'),
        ('border-color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-details[open] > summary', [
        ('background', 'var(--bg-subtle)'),
        ('border-color', 'var(--accent-primary)'),
        ('border-radius', 'var(--radius-md) var(--radius-md) 0 0'),
      ]).render(),
      const _CssBlock('.cd-summary-label', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.55rem'),
        ('min-width', '0'),
      ]).render(),
      const _CssBlock('.cd-chevron', [
        ('flex', '0 0 auto'),
        ('color', 'var(--ink-secondary)'),
        (
          'transition',
          'transform 160ms cubic-bezier(0.22,1,0.36,1),color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-details[open] > summary .cd-chevron', [
        ('transform', 'rotate(180deg)'),
        ('color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-details-body', [
        ('padding', '0.9rem 1rem'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-subtle)'),
        ('border-top', '0'),
        ('border-radius', '0 0 var(--radius-md) var(--radius-md)'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.7rem'),
        ('font-size', 'var(--text-sm)'),
      ]).render(),
      const _CssBlock('.cd-details-body > p,.cd-proof-list li', [
        ('max-width', '65ch'),
      ]).render(),
      const _CssBlock('.cd-proof-list', [
        ('margin', '0'),
        ('padding-inline-start', '1.25rem'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.55rem'),
      ]).render(),

      // Safety branch RAM-only WAI-ARIA segmented controls (zero history mutations)
      const _CssBlock('.cd-seg-stack', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.85rem'),
        ('margin-block-end', '1.15rem'),
      ]).render(),
      const _CssBlock('.cd-seg-group', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.35rem'),
      ]).render(),
      const _CssBlock('.cd-seg-prompt', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      const _CssBlock('.cd-seg-track', [
        ('display', 'inline-flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'stretch'),
        ('align-self', 'flex-start'),
        ('gap', '0.25rem'),
        ('max-width', '100%'),
        ('padding', '0.25rem'),
        ('background', 'var(--bg-subtle)'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-md)'),
      ]).render(),
      const _CssBlock('.cd-seg-track-wrap', [
        ('display', 'grid'),
        ('width', '100%'),
        (
          'grid-template-columns',
          'repeat(auto-fit,minmax(min(100%,13.5rem),1fr))',
        ),
      ]).render(),
      const _CssBlock('.cd-seg-track-standalone', [
        ('margin-block-end', '1.15rem'),
      ]).render(),
      const _CssBlock('.cd-seg-controls', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('align-items', 'flex-start'),
        ('gap', '0.35rem'),
      ]).render(),
      const _CssBlock('.cd-seg-controls[hidden],.cd-seg-note[hidden]', [
        ('display', 'none'),
      ]).render(),
      const _CssBlock('.cd-seg-note', [
        ('margin', '0.15rem 0 0 0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('line-height', '1.45'),
        ('max-width', '65ch'),
      ]).render(),
      const _CssBlock('.cd-seg-btn', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('justify-content', 'center'),
        ('flex', '1 1 auto'),
        ('min-height', '44px'),
        ('min-width', '44px'),
        ('padding', '0.42rem 0.85rem'),
        ('background', 'transparent'),
        ('border', '1.5px solid transparent'),
        ('border-radius', 'var(--radius-sm)'),
        ('color', 'var(--ink-primary)'),
        ('font-family', 'inherit'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('text-align', 'center'),
        ('text-decoration', 'none'),
        ('cursor', 'pointer'),
        (
          'transition',
          'background-color 160ms cubic-bezier(0.22,1,0.36,1),border-color 160ms cubic-bezier(0.22,1,0.36,1),color 160ms cubic-bezier(0.22,1,0.36,1)',
        ),
      ]).render(),
      const _CssBlock('.cd-seg-btn:hover', [
        ('background', 'var(--bg-surface)'),
      ]).render(),
      const _CssBlock(
        '.cd-seg-btn[aria-checked="true"],.cd-seg-btn[aria-current="page"]',
        [
          ('background', 'var(--bg-surface)'),
          ('border', '2px solid var(--accent-primary)'),
          ('color', 'var(--rule-ink)'),
          ('box-shadow', 'var(--shadow-card)'),
        ],
      ).render(),
      const _CssAtRule('@media (max-width:28rem)', [
        _CssBlock('.cd-seg-track', [('width', '100%')]),
        _CssBlock('.cd-seg-btn', [
          ('flex', '1 1 100%'),
          ('justify-content', 'flex-start'),
          ('text-align', 'start'),
        ]),
      ]).render(),
      const _CssBlock(
        '.cd-branch-group[data-cd-branch-enhanced="true"] > .cd-branch-details:not([open]),.cd-branch-group[data-cd-branch-enhanced="true"] > .cd-branch-details[hidden]',
        [('display', 'none')],
      ).render(),
      const _CssBlock(
        '.cd-branch-group[data-cd-branch-enhanced="true"] > .cd-branch-details > summary',
        [('display', 'none')],
      ).render(),
      const _CssBlock(
        '.cd-branch-group[data-cd-branch-enhanced="true"] > .cd-branch-details > .cd-details-body',
        [('padding', '0'), ('border', '0'), ('background', 'transparent')],
      ).render(),

      // Cover slip
      const _CssBlock('.cd-cover-slip', [
        ('background', 'var(--bg-page)'),
        ('border', '1.5px dashed var(--accent-primary)'),
        ('border-radius', 'var(--radius-md)'),
        ('padding', '0.95rem 1.05rem'),
      ]).render(),
      const _CssBlock('.cd-cover-slip p:first-child', [
        ('margin-top', '0'),
      ]).render(),
      const _CssBlock('.cd-cover-slip p:last-child', [
        ('margin-bottom', '0'),
      ]).render(),
      const _CssBlock('.cd-slip-blanks', [
        ('padding-top', '0.5rem'),
        ('border-top', '1px solid var(--border-subtle)'),
        ('font-size', 'var(--text-sm)'),
      ]).render(),
      const _CssBlock('.cd-slip-es,.cd-slip-bilingual-only', [
        ('display', 'none'),
      ]).render(),
      const _CssBlock(
        '.cd-cover-slip[data-cd-bilingual="true"] .cd-slip-es,:root:not([data-cd-js="true"]) .cd-slip-es',
        [('display', 'block'), ('margin-block-end', '0.45rem')],
      ).render(),
      const _CssBlock(
        '.cd-cover-slip[data-cd-bilingual="true"] .cd-slip-bilingual-only,:root:not([data-cd-js="true"]) .cd-slip-bilingual-only',
        [('display', 'inline')],
      ).render(),
      const _CssBlock(
        '.cd-cover-slip[data-cd-bilingual="true"] .cd-slip-en-only,:root:not([data-cd-js="true"]) .cd-slip-en-only',
        [('display', 'none')],
      ).render(),
      const _CssBlock('[data-cd-slip-bilingual][aria-pressed="true"]', [
        ('background', 'var(--accent-soft)'),
        ('color', 'var(--rule-ink)'),
        ('border', '2px solid var(--accent-primary)'),
      ]).render(),

      // Bridges static filter nav
      const _CssBlock('.cd-filter-nav', [
        ('margin', '0 0 1rem 0'),
      ]).render(),
      const _CssBlock('.cd-status-row', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.6rem'),
        ('margin-block-end', '0.85rem'),
      ]).render(),
      const _CssBlock('.cd-status-row .cd-section-label', [
        ('margin', '0'),
      ]).render(),
      const _CssBlock('.cd-tools-row + .cd-card-stack', [
        ('margin-block-start', '0.95rem'),
      ]).render(),

      // Cards & deep links (crisp 4px Courthouse cards)
      const _CssBlock('.cd-card-stack', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '1.1rem'),
      ]).render(),
      const _CssBlock('.cd-card', [
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-subtle)'),
        ('border-radius', 'var(--radius-md)'),
        ('padding', '1.1rem 1.2rem'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.65rem'),
      ]).render(),
      const _CssBlock('.cd-card + .cd-card,.cd-card-stack + .cd-card', [
        ('margin-block-start', '1.1rem'),
      ]).render(),
      const _CssBlock('.cd-card-stack > .cd-card', [
        ('margin-block-start', '0'),
      ]).render(),
      const _CssBlock('.cd-card[id],.cd-toc-target[id]', [
        ('scroll-margin-top', '1.5rem'),
      ]).render(),
      const _CssBlock('.cd-card[id]:target', [
        ('border', '2px solid var(--accent-primary)'),
        ('box-shadow', '0 0 0 4px var(--accent-soft)'),
      ]).render(),
      const _CssBlock('.cd-hidden', [('display', 'none')]).render(),
      const _CssBlock('.cd-sr-only', [
        ('position', 'fixed'),
        ('width', '1px'),
        ('height', '1px'),
        ('padding', '0'),
        ('margin', '-1px'),
        ('overflow', 'hidden'),
        ('clip-path', 'inset(50%)'),
        ('white-space', 'nowrap'),
        ('border', '0'),
      ]).render(),

      // Chips, schedule box, pass footer
      const _CssBlock('.cd-chip-label', [
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-chip-reset', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('min-height', '44px'),
        ('padding', '0.25rem 0.5rem'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--accent-primary)'),
      ]).render(),
      _CssBlock('.cd-schedule-box', [
        ('background', 'var(--bg-subtle)'),
        (
          'border-inline-start',
          '${CivicDesignTokens.accentBarWidth.toInt()}px solid var(--accent-primary)',
        ),
        ('border-radius', '0 var(--radius-sm) var(--radius-sm) 0'),
        ('padding', '0.7rem 0.95rem'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-primary)'),
      ]).render(),
      const _CssBlock('.cd-schedule-box p', [('margin', '0')]).render(),
      const _CssBlock('.cd-pass-footer', [
        ('padding-block-start', '0.9rem'),
        ('border-block-start', '1px solid var(--border-subtle)'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.4rem'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-pass-help', [
        ('margin', '0'),
        ('color', 'var(--ink-primary)'),
        ('max-width', '65ch'),
      ]).render(),
      const _CssBlock('.cd-pass-help a', [('font-weight', '700')]).render(),
      const _CssBlock('.cd-pass-disclaimer', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('max-width', '65ch'),
      ]).render(),
      const _CssBlock('.cd-copy-status', [
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--rule-ink)'),
      ]).render(),
      const _CssBlock('.cd-copy-status:empty', [('display', 'none')]).render(),

      // Open rules TOC
      const _CssBlock('.cd-toc', [
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-subtle)'),
        ('border-radius', 'var(--radius-md)'),
        ('padding', '0.8rem 1rem'),
        ('margin-block-end', '1.15rem'),
      ]).render(),
      const _CssBlock('.cd-toc-title', [
        ('margin', '0 0 0.45rem 0'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-toc-list', [
        ('list-style', 'none'),
        ('margin', '0'),
        ('padding', '0'),
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('gap', '0.45rem 0.85rem'),
      ]).render(),
      const _CssBlock('.cd-toc-list a', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('min-height', '44px'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
      ]).render(),

      // Printable 1-page Helper Flyer & QR box (always crisp light paper even in Dark Mode)
      _CssBlock('.cd-flyer', [
        ('color-scheme', 'only light'),
        ..._paletteVars(CivicDesignTokens.light),
        ('background', CivicDesignTokens.light.bgSurface),
        ('color', CivicDesignTokens.light.inkPrimary),
        ('border', '2px solid var(--accent-primary)'),
        ('border-radius', 'var(--radius-lg)'),
        ('padding', 'clamp(0.75rem,3.5vw,1.35rem)'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '1rem'),
      ]).render(),
      const _CssBlock('.cd-flyer-head', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '1rem'),
        ('padding-block-end', '0.9rem'),
        ('border-block-end', '2px solid var(--border-subtle)'),
      ]).render(),
      const _CssBlock('.cd-flyer-title-wrap', [
        ('flex', '1 1 14rem'),
        ('min-width', '0'),
      ]).render(),
      const _CssBlock('.cd-flyer-url', [
        ('margin', '0.35rem 0 0 0'),
        ('font-size', 'var(--text-heading)'),
        ('font-weight', '700'),
        ('color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-qr-box', [
        ('flex', '0 1 auto'),
        ('max-width', '100%'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('align-items', 'center'),
        ('gap', '0.25rem'),
        ('padding', '0.45rem'),
        ('background', '#FFFFFF'),
        ('color', '#0F172A'),
        ('border', '1.5px solid var(--border-strong)'),
        ('border-radius', 'var(--radius-md)'),
      ]).render(),
      const _CssBlock('.cd-qr-svg', [
        ('display', 'block'),
        ('width', '132px'),
        ('height', '132px'),
        ('max-width', '100%'),
      ]).render(),
      const _CssBlock('.cd-qr-caption', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('font-weight', '700'),
        ('color', '#0F172A'),
        ('text-align', 'center'),
        ('overflow-wrap', 'anywhere'),
      ]).render(),
      const _CssBlock('.cd-flyer-grid', [
        ('list-style', 'none'),
        ('margin', '0'),
        ('padding', '0'),
        ('display', 'grid'),
        ('grid-template-columns', 'minmax(0,1fr)'),
        ('gap', '0.65rem'),
      ]).render(),
      const _CssAtRule('@media (min-width:34rem)', [
        _CssBlock('.cd-flyer-grid', [
          ('grid-template-columns', 'repeat(2,minmax(0,1fr))'),
        ]),
        _CssBlock('.cd-flyer-item-wide', [
          ('grid-column', '1 / -1'),
        ]),
      ]).render(),
      const _CssBlock('.cd-flyer-item', [
        ('background', 'var(--bg-page)'),
        ('border', '1px solid var(--border-subtle)'),
        ('border-radius', 'var(--radius-md)'),
        ('padding', '0.7rem 0.85rem'),
      ]).render(),
      const _CssBlock('.cd-flyer-item h2', [
        ('font-size', 'var(--text-body)'),
        ('margin', '0 0 0.2rem 0'),
      ]).render(),
      const _CssBlock('.cd-flyer-item p', [
        ('margin', '0'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),

      // Overflow hardening & comparison lists
      const _CssBlock(
        '.cd-pass,.cd-card,.cd-details-body,.cd-footer,.cd-helper-callout,.cd-flyer',
        [('overflow-wrap', 'anywhere')],
      ).render(),
      const _CssBlock('.cd-compare-list', [
        ('list-style', 'none'),
        ('margin', '0'),
        ('padding', '0'),
        ('display', 'grid'),
        ('grid-template-columns', 'minmax(0,1fr)'),
        ('gap', '0.75rem'),
      ]).render(),
      _CssBlock('.cd-compare-item', [
        ('min-width', '0'),
        ('overflow-wrap', 'anywhere'),
        ('background', 'var(--bg-subtle)'),
        (
          'border-inline-start',
          '${CivicDesignTokens.tileTopRuleWidth.toInt()}px solid var(--accent-primary)',
        ),
        ('border-radius', '0 var(--radius-sm) var(--radius-sm) 0'),
        ('padding', '0.8rem 0.95rem'),
      ]).render(),

      // Phase 2 Packet Prep & Minimal-Disclosure Preview (lazy-mounted inside Layer 2 <details>)
      const _CssBlock('.cd-pkt-box', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.7rem'),
        ('padding-block-start', '0.5rem'),
        ('border-block-start', '1px solid var(--border-subtle)'),
      ]).render(),
      const _CssBlock('.cd-pkt-label-row', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.25rem 0.75rem'),
      ]).render(),
      const _CssBlock('.cd-pkt-label', [('font-weight', '700')]).render(),
      const _CssBlock('.cd-pkt-field .cd-pkt-include', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('gap', '0.4rem'),
        ('min-height', '44px'),
        ('min-width', '44px'),
        ('padding-inline', '0.25rem'),
        ('font-weight', '400'),
        ('cursor', 'pointer'),
      ]).render(),
      const _CssBlock('.cd-pkt-include input', [
        ('width', '1.5rem'),
        ('height', '1.5rem'),
        ('accent-color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-pkt-withheld', [
        ('margin', '0.25rem 0 0'),
        ('padding-inline-start', '1.15rem'),
        ('color', 'var(--ink-secondary)'),
      ]).render(),
      const _CssBlock('.cd-pkt-grid', [
        ('display', 'grid'),
        ('grid-template-columns', 'repeat(auto-fit,minmax(220px,1fr))'),
        ('gap', '0.65rem'),
      ]).render(),
      const _CssBlock('.cd-pkt-field', [
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.25rem'),
      ]).render(),
      const _CssBlock('.cd-pkt-field label', [('font-weight', '700')]).render(),
      const _CssBlock('.cd-pkt-input', [
        ('min-height', '44px'),
        ('padding', '0.5rem 0.65rem'),
        ('font', 'inherit'),
        ('font-size', 'max(1rem,1em)'),
        ('color', 'var(--ink-primary)'),
        ('background', 'var(--bg-surface)'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-sm)'),
      ]).render(),
      const _CssBlock('.cd-pkt-check-row', [
        ('display', 'flex'),
        ('align-items', 'center'),
        ('gap', '0.5rem'),
        ('min-height', '44px'),
      ]).render(),
      const _CssBlock('.cd-pkt-check-row input', [
        ('width', '1.2rem'),
        ('height', '1.2rem'),
        ('accent-color', 'var(--accent-primary)'),
      ]).render(),
      const _CssBlock('.cd-pkt-row', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('align-items', 'center'),
        ('justify-content', 'space-between'),
        ('gap', '0.5rem'),
      ]).render(),
      const _CssBlock('.cd-notice-print', [
        ('padding', '0.85rem'),
        ('background', 'var(--bg-subtle)'),
        ('border', '1.5px solid var(--border-default)'),
        ('border-radius', 'var(--radius-sm)'),
      ]).render(),

      // Footer
      const _CssBlock('.cd-footer', [
        ('margin-block-start', '2.25rem'),
        ('padding-block-start', '1rem'),
        ('border-block-start', '1px solid var(--border-subtle)'),
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('display', 'flex'),
        ('flex-direction', 'column'),
        ('gap', '0.45rem'),
      ]).render(),
      const _CssBlock('.cd-footer p', [('margin', '0')]).render(),
      const _CssBlock('.cd-footer-links', [
        ('display', 'flex'),
        ('flex-wrap', 'wrap'),
        ('gap', '0.5rem 0.95rem'),
      ]).render(),
      const _CssBlock('.cd-footer-links a', [
        ('display', 'inline-flex'),
        ('align-items', 'center'),
        ('min-height', '44px'),
        ('font-weight', '700'),
      ]).render(),
      const _CssBlock('.cd-build-stamp', [
        ('font-size', 'var(--text-sm)'),
        ('color', 'var(--ink-secondary)'),
        ('font-variant-numeric', 'tabular-nums'),
      ]).render(),

      // Layer 1 Precedence: Forced Colors / OS High Contrast always wins
      const _CssAtRule('@media (forced-colors:active)', [
        _CssBlock(
          '.cd-tile,.cd-pass,.cd-card,.cd-btn,.cd-exit-btn,.cd-details > summary,.cd-theme-trigger,.cd-theme-panel,.cd-theme-option,.cd-seg-track,.cd-seg-btn,.cd-schedule-box,.cd-clock-box,.cd-shield-box,.cd-unlock-box,.cd-step-callout,.cd-step-item.is-lead-step,.cd-toc,.cd-flyer,.cd-pkt-input,.cd-notice-print',
          [('border', '2px solid ButtonText')],
        ),
        _CssBlock('.cd-auth-inline', [('padding', '0.15rem 0.45rem')]),
        _CssBlock('.cd-auth-rule_bound', [('border', '2px solid ButtonText')]),
        _CssBlock('.cd-auth-judgment_bound', [
          ('border', '2px dashed ButtonText'),
        ]),
        _CssBlock('.cd-auth-in_court', [('border', '4px double ButtonText')]),
        _CssBlock('.cd-auth-local_varies', [
          ('border', '2px dotted ButtonText'),
        ]),
        _CssBlock('.cd-auth-mixed', [('border', '2px solid ButtonText')]),
        _CssBlock(
          '.cd-nav a[aria-current="page"],.cd-seg-btn[aria-checked="true"],.cd-seg-btn[aria-current="page"],.cd-theme-option[aria-pressed="true"],[data-cd-slip-bilingual][aria-pressed="true"],.cd-card[id]:target',
          [('border', '2px solid Highlight')],
        ),
        _CssBlock(':focus-visible', [('outline', '3px solid Highlight')]),
      ]).render(),

      // Reduced motion
      const _CssAtRule('@media (prefers-reduced-motion:reduce)', [
        _CssBlock('*,*::before,*::after', [
          ('scroll-behavior', 'auto'),
          ('transition', 'none'),
          ('animation', 'none'),
        ]),
      ]).render(),

      // Layer 2 Precedence: Print always locks to crisp black-on-white paper output
      _CssAtRule('@media print', [
        _CssBlock(
          ':root,:root:not([data-theme="light"]),:root[data-theme="dark"],:root[data-theme="light"]',
          [('color-scheme', 'light'), ..._paletteVars(CivicDesignTokens.light)],
        ),
        const _CssBlock('body', [
          ('border-block-start', '0'),
          ('background', '#FFFFFF'),
          ('color', '#000000'),
          ('font-size', '11pt'),
        ]),
        const _CssBlock(
          '.cd-header,.cd-nav,.cd-theme-menu,.cd-exit-bar,.cd-back-link,.cd-tools-row,.cd-clock-subactions,.cd-seg-stack,.cd-seg-track-standalone,.cd-scenario-change,.cd-filter-nav,.cd-footer,.cd-no-print',
          [('display', 'none !important')],
        ),
        const _CssBlock('body[data-cd-printing-notice="true"] [data-cd-packet="true"]', [
          ('display', 'block !important'),
        ]),
        const _CssBlock(
          'body[data-cd-printing-card="true"] [data-cd-print-card]:not([data-cd-print-target="true"]),body[data-cd-printing-card="true"] main h1,body[data-cd-printing-card="true"] .cd-lead,body[data-cd-printing-card="true"] .cd-status-row',
          [('display', 'none !important')],
        ),
        const _CssBlock('.cd-official-link', [
          ('border', '0'),
          ('padding', '0'),
          ('min-height', '0'),
          ('color', '#000000'),
          ('text-decoration', 'underline'),
        ]),
        const _CssBlock('.cd-official-link::after', [
          ('content', '" (" attr(href) ")"'),
          ('font-weight', '400'),
          ('font-size', '9.5pt'),
          ('word-break', 'break-all'),
        ]),
        const _CssBlock('.cd-pass,.cd-cover-slip,.cd-flyer,.cd-notice-print', [
          ('border', '2px solid #000000'),
          ('box-shadow', 'none'),
          ('break-inside', 'avoid'),
        ]),
        const _CssBlock('.cd-flyer-grid', [
          ('grid-template-columns', 'repeat(2,minmax(0,1fr))'),
        ]),
        const _CssBlock('.cd-flyer-item-wide', [('grid-column', '1 / -1')]),
      ]).render(),
    ];

    return parts.join('');
  }
}
