import type { IconName } from "../engine/types.js";

type UiIconName = IconName | "chevron_down" | "arrow_left" | "arrow_right";

const ICON_PATHS: Record<UiIconName, string> = {
  health:
    '<path d="M12 5v14M5 12h14"/><rect x="3" y="3" width="18" height="18" rx="4"/>',
  home:
    '<path d="M3 10.5L12 3l9 7.5"/><path d="M5.5 9.5V20h13V9.5"/><path d="M9.5 20v-6h5v6"/>',
  id_card:
    '<rect x="2.5" y="5" width="19" height="14" rx="2.5"/><circle cx="8.5" cy="11" r="2"/><path d="M5.5 16c.8-1.4 2-2 3-2s2.2.6 3 2"/><path d="M14 10h5M14 14h4"/>',
  scale:
    '<path d="M12 3v18M6 21h12M4 7h16"/><path d="M6 7l-2.5 6a3 3 0 005 0L6 7zM18 7l-2.5 6a3 3 0 005 0L18 7z"/>',
  document:
    '<path d="M6 3h8l4 4v14H6V3z"/><path d="M14 3v4h4M9 12h6M9 16h6"/>',
  calendar:
    '<rect x="3" y="4.5" width="18" height="16.5" rx="2"/><path d="M3 9.5h18M8 2.5v4M16 2.5v4"/>',
  shield:
    '<path d="M12 3l7.5 3v5.5c0 4.8-3.2 8.2-7.5 9.5-4.3-1.3-7.5-4.7-7.5-9.5V6L12 3z"/><path d="M9 12l2 2 4-4"/>',
  key:
    '<circle cx="8" cy="12" r="4"/><path d="M12 12h9M17 12v3M20 12v2"/>',
  check:
    '<circle cx="12" cy="12" r="9"/><path d="M8.5 12.5l2.5 2.5 4.8-5.5"/>',
  alert:
    '<path d="M12 3.5L21 19.5H3L12 3.5z"/><path d="M12 9.5v4.5M12 16.8h.01"/>',
  pin:
    '<path d="M12 21s6.5-5.6 6.5-11a6.5 6.5 0 10-13 0c0 5.4 6.5 11 6.5 11z"/><circle cx="12" cy="10" r="2.2"/>',
  mail:
    '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3.5 6.5L12 13l8.5-6.5"/>',
  phone:
    '<path d="M6.5 3.5h3l1.5 4-2 1.5a11 11 0 005.5 5.5l1.5-2 4 1.5v3a2 2 0 01-2.2 2A15.5 15.5 0 014.5 5.7 2 2 0 016.5 3.5z"/>',
  globe:
    '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3a13 13 0 010 18M12 3a13 13 0 000 18"/>',
  building:
    '<rect x="4" y="4" width="16" height="17" rx="1.5"/><path d="M9 21v-4h6v4M8 8h2M14 8h2M8 12h2M14 12h2"/>',
  spark:
    '<path d="M12 3l2.2 6.2L20.5 11l-6.3 1.8L12 19l-2.2-6.2L3.5 11l6.3-1.8L12 3z"/>',
  chevron_down: '<path d="M6 9l6 6 6-6"/>',
  arrow_left: '<path d="M19 12H5M11 6l-6 6 6 6"/>',
  arrow_right: '<path d="M5 12h14M13 6l6 6-6 6"/>',
};

export function renderIcon(name: string, className = "cd-icon"): string {
  const pathMarkup =
    ICON_PATHS[
      (name as UiIconName) in ICON_PATHS ? (name as UiIconName) : "document"
    ];
  return `<svg class="${className}" viewBox="0 0 24 24" width="24" height="24" aria-hidden="true">${pathMarkup}</svg>`;
}

export function renderNoticeMatcherSvg(highlightLabel: string): string {
  const safeLabel = highlightLabel
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;");
  return `<svg class="cd-notice-svg" viewBox="0 0 260 116" width="260" height="116" role="img" aria-label="Sample letter diagram pointing to ${safeLabel} at the top right corner">
  <rect x="6" y="6" width="248" height="104" rx="8" fill="none" stroke="currentColor" stroke-width="2"/>
  <rect x="20" y="20" width="90" height="10" rx="2" fill="currentColor" opacity="0.25"/>
  <rect x="20" y="38" width="70" height="8" rx="2" fill="currentColor" opacity="0.18"/>
  <rect x="148" y="16" width="94" height="32" rx="5" fill="none" stroke="currentColor" stroke-width="2.5" stroke-dasharray="5 3"/>
  <text x="195" y="36" text-anchor="middle" font-size="11" font-weight="700" fill="currentColor">${safeLabel}</text>
  <line x1="20" y1="64" x2="236" y2="64" stroke="currentColor" stroke-width="1.5" opacity="0.25"/>
  <line x1="20" y1="78" x2="208" y2="78" stroke="currentColor" stroke-width="1.5" opacity="0.25"/>
  <line x1="20" y1="92" x2="176" y2="92" stroke="currentColor" stroke-width="1.5" opacity="0.25"/>
</svg>`;
}
