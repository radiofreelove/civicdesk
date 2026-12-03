/// Uniform 24x24, 2px-stroke `currentColor` inline SVG icon catalog and
/// static visual helpers for CivicDesk.
library;

abstract final class CivicIcons {
  static const Map<String, String> paths = {
    'health': '<path d="M12 5v14M5 12h14"/><rect x="3" y="3" width="18" height="18" rx="4"/>',
    'home': '<path d="M3 10.5L12 3l9 7.5"/><path d="M5.5 9.5V20h13V9.5"/><path d="M9.5 20v-6h5v6"/>',
    'id_card': '<rect x="2.5" y="5" width="19" height="14" rx="2.5"/><circle cx="8.5" cy="11" r="2"/><path d="M5.5 16c.8-1.4 2-2 3-2s2.2.6 3 2"/><path d="M14 10h5M14 14h4"/>',
    'scale': '<path d="M12 3v18M6 21h12M4 7h16"/><path d="M6 7l-2.5 6a3 3 0 005 0L6 7zM18 7l-2.5 6a3 3 0 005 0L18 7z"/>',
    'document':
        '<path d="M6 3h8l4 4v14H6V3z"/><path d="M14 3v4h4M9 12h6M9 16h6"/>',
    'calendar': '<rect x="3" y="4.5" width="18" height="16.5" rx="2"/><path d="M3 9.5h18M8 2.5v4M16 2.5v4"/>',
    'shield': '<path d="M12 3l7.5 3v5.5c0 4.8-3.2 8.2-7.5 9.5-4.3-1.3-7.5-4.7-7.5-9.5V6L12 3z"/><path d="M9 12l2 2 4-4"/>',
    'key': '<circle cx="8" cy="12" r="4"/><path d="M12 12h9M17 12v3M20 12v2"/>',
    'check':
        '<circle cx="12" cy="12" r="9"/><path d="M8.5 12.5l2.5 2.5 4.8-5.5"/>',
    'alert': '<path d="M12 3.5L21 19.5H3L12 3.5z"/><path d="M12 9.5v4.5M12 16.8h.01"/>',
    'pin': '<path d="M12 21s6.5-5.6 6.5-11a6.5 6.5 0 10-13 0c0 5.4 6.5 11 6.5 11z"/><circle cx="12" cy="10" r="2.2"/>',
    'mail': '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3.5 6.5L12 13l8.5-6.5"/>',
    'phone': '<path d="M6.5 3.5h3l1.5 4-2 1.5a11 11 0 005.5 5.5l1.5-2 4 1.5v3a2 2 0 01-2.2 2A15.5 15.5 0 014.5 5.7 2 2 0 016.5 3.5z"/>',
    'globe': '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3a13 13 0 010 18M12 3a13 13 0 000 18"/>',
    'building': '<rect x="4" y="4" width="16" height="17" rx="1.5"/><path d="M9 21v-4h6v4M8 8h2M14 8h2M8 12h2M14 12h2"/>',
    'spark': '<path d="M12 3l2.2 6.2L20.5 11l-6.3 1.8L12 19l-2.2-6.2L3.5 11l6.3-1.8L12 3z"/>',
    'book': '<path d="M4 5.5A2.5 2.5 0 016.5 3H20v17H6.5A2.5 2.5 0 004 22V5.5z"/><path d="M4 19.5A2.5 2.5 0 016.5 17H20"/>',
    'badge': '<rect x="4" y="3" width="16" height="18" rx="2"/><circle cx="12" cy="10" r="3"/><path d="M8 17c1-1.6 2.5-2.4 4-2.4s3 .8 4 2.4"/>',
    'gavel': '<path d="M14 4l6 6-3 3-6-6 3-3z"/><path d="M12.5 8.5L5 16l3 3 7.5-7.5"/><path d="M4 21h10"/>',
    'compass': '<circle cx="12" cy="12" r="9"/><path d="M15.5 8.5l-2 5-5 2 2-5 5-2z"/>',
    'clock': '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.5 2"/>',
    'printer': '<path d="M7 8V4h10v4"/><rect x="4" y="8" width="16" height="8" rx="2"/><path d="M7 14h10v6H7v-6z"/>',
    'help': '<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 114.2 1.8c-.9.8-1.7 1.3-1.7 2.5"/><path d="M12 17h.01"/>',
    'external': '<path d="M14 4h6v6"/><path d="M10 14L20 4"/><path d="M20 14v5a1 1 0 01-1 1H5a1 1 0 01-1-1V5a1 1 0 011-1h5"/>',
    'chevron_down': '<path d="M6 9l6 6 6-6"/>',
    'arrow_left': '<path d="M19 12H5M11 6l-6 6 6 6"/>',
    'arrow_right': '<path d="M5 12h14M13 6l6 6-6 6"/>',
    'copy': '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15H4a2 2 0 01-2-2V4a2 2 0 012-2h9a2 2 0 012 2v1"/>',
    'users': '<circle cx="9" cy="8.5" r="3"/><path d="M3.5 19c.7-2.6 2.9-4 5.5-4s4.8 1.4 5.5 4"/><circle cx="16.5" cy="9.5" r="2.2"/><path d="M15.5 15.2c2 .3 3.7 1.4 4.5 3.8"/>',
    // Theme control icons (same uniform 24x24, 2px stroke currentColor set)
    'sun': '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M4.93 19.07l1.41-1.41M17.66 6.34l1.41-1.41"/>',
    'moon': '<path d="M20.5 14.5A8.5 8.5 0 119.5 3.5a7 7 0 0011 11z"/>',
    'sunset': '<path d="M12 3v3M4.9 8.9l2.1 2.1M19.1 8.9L17 11M3 16h18M7 16a5 5 0 0110 0M5 20h14"/>',
    'monitor': '<rect x="3" y="4" width="18" height="12" rx="2"/><path d="M8 20h8M12 16v4"/>',
  };

  /// Renders a decorative inline 24x24 SVG icon (`aria-hidden="true"`).
  static String renderSvg(String name, {String className = 'cd-icon'}) {
    final pathMarkup = paths[name];
    if (pathMarkup == null) {
      throw ArgumentError('Unknown icon name "$name" in CivicIcons.renderSvg');
    }
    return '<svg class="$className" viewBox="0 0 24 24" width="24" height="24" aria-hidden="true">$pathMarkup</svg>';
  }

  /// Renders the accessible sample-letter diagram pointing to [highlightLabel].
  static String renderNoticeMatcherSvg(String highlightLabel) {
    final safeLabel = _escXml(highlightLabel);
    return '<svg class="cd-notice-svg" viewBox="0 0 260 116" width="260" height="116" role="img" aria-label="Sample letter diagram pointing to $safeLabel at the top right corner">'
        '<rect x="6" y="6" width="248" height="104" rx="8" fill="none" stroke="currentColor" stroke-width="2"/>'
        '<rect x="20" y="20" width="90" height="10" rx="2" fill="currentColor" opacity="0.25"/>'
        '<rect x="20" y="38" width="70" height="8" rx="2" fill="currentColor" opacity="0.18"/>'
        '<rect x="148" y="16" width="94" height="32" rx="5" fill="none" stroke="currentColor" stroke-width="2.5" stroke-dasharray="5 3"/>'
        '<text x="195" y="36" text-anchor="middle" font-size="11" font-weight="700" fill="currentColor">$safeLabel</text>'
        '<line x1="20" y1="64" x2="236" y2="64" stroke="currentColor" stroke-width="1.5" opacity="0.25"/>'
        '<line x1="20" y1="78" x2="208" y2="78" stroke="currentColor" stroke-width="1.5" opacity="0.25"/>'
        '<line x1="20" y1="92" x2="176" y2="92" stroke="currentColor" stroke-width="1.5" opacity="0.25"/>'
        '</svg>';
  }

  static const String faviconSvg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">\n'
      '  <rect x="1.5" y="1.5" width="21" height="21" rx="3.5" fill="#0B3D91"/>\n'
      '  <path d="M8 12.5l2.8 2.8L16.5 9" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>\n'
      '</svg>\n';

  static String _escXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
