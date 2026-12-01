import zlib from "node:zlib";
import type { IconName } from "../engine/types.js";

type UiIconName =
  | IconName
  | "chevron_down"
  | "arrow_left"
  | "arrow_right"
  | "copy"
  | "users";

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
  book:
    '<path d="M4 5.5A2.5 2.5 0 016.5 3H20v17H6.5A2.5 2.5 0 004 22V5.5z"/><path d="M4 19.5A2.5 2.5 0 016.5 17H20"/>',
  badge:
    '<rect x="4" y="3" width="16" height="18" rx="2"/><circle cx="12" cy="10" r="3"/><path d="M8 17c1-1.6 2.5-2.4 4-2.4s3 .8 4 2.4"/>',
  gavel:
    '<path d="M14 4l6 6-3 3-6-6 3-3z"/><path d="M12.5 8.5L5 16l3 3 7.5-7.5"/><path d="M4 21h10"/>',
  compass:
    '<circle cx="12" cy="12" r="9"/><path d="M15.5 8.5l-2 5-5 2 2-5 5-2z"/>',
  clock:
    '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.5 2"/>',
  printer:
    '<path d="M7 8V4h10v4"/><rect x="4" y="8" width="16" height="8" rx="2"/><path d="M7 14h10v6H7v-6z"/>',
  help:
    '<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 114.2 1.8c-.9.8-1.7 1.3-1.7 2.5"/><path d="M12 17h.01"/>',
  external:
    '<path d="M14 4h6v6"/><path d="M10 14L20 4"/><path d="M20 14v5a1 1 0 01-1 1H5a1 1 0 01-1-1V5a1 1 0 011-1h5"/>',
  chevron_down: '<path d="M6 9l6 6 6-6"/>',
  arrow_left: '<path d="M19 12H5M11 6l-6 6 6 6"/>',
  arrow_right: '<path d="M5 12h14M13 6l6 6-6 6"/>',
  copy:
    '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15H4a2 2 0 01-2-2V4a2 2 0 012-2h9a2 2 0 012 2v1"/>',
  users:
    '<circle cx="9" cy="8.5" r="3"/><path d="M3.5 19c.7-2.6 2.9-4 5.5-4s4.8 1.4 5.5 4"/><circle cx="16.5" cy="9.5" r="2.2"/><path d="M15.5 15.2c2 .3 3.7 1.4 4.5 3.8"/>',
};

export function renderIcon(name: string, className = "cd-icon"): string {
  if (!((name as UiIconName) in ICON_PATHS)) {
    throw new Error(`Unknown icon name "${name}" in renderIcon`);
  }
  const pathMarkup = ICON_PATHS[name as UiIconName];
  return `<svg class="${className}" viewBox="0 0 24 24" width="24" height="24" aria-hidden="true">${pathMarkup}</svg>`;
}

export const FAVICON_SVG = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">
  <rect x="1.5" y="1.5" width="21" height="21" rx="5" fill="#1B4D3E"/>
  <path d="M8 12.5l2.8 2.8L16.5 9" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
`;

function crc32(buf: Buffer): number {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c ^= buf[i];
    for (let k = 0; k < 8; k++) {
      c = (c >>> 1) ^ (c & 1 ? 0xedb88320 : 0);
    }
  }
  return (c ^ 0xffffffff) >>> 0;
}

function pngChunk(type: string, data: Buffer): Buffer {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const typeBuf = Buffer.from(type, "ascii");
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(Buffer.concat([typeBuf, data])), 0);
  return Buffer.concat([len, typeBuf, data, crcBuf]);
}

function pointToSegmentDist(
  px: number,
  py: number,
  x1: number,
  y1: number,
  x2: number,
  y2: number
): number {
  const dx = x2 - x1;
  const dy = y2 - y1;
  const lenSq = dx * dx + dy * dy;
  const t = lenSq === 0 ? 0 : Math.max(0, Math.min(1, ((px - x1) * dx + (py - y1) * dy) / lenSq));
  return Math.hypot(px - (x1 + t * dx), py - (y1 + t * dy));
}

/**
 * Generates a compact, valid 32x32 PNG-in-ICO matching FAVICON_SVG (#1B4D3E badge + white checkmark)
 * so legacy /favicon.ico requests return 200 OK instead of 404.
 */
export function buildFaviconIco(): Buffer {
  const size = 32;
  const raw = Buffer.alloc(size * (1 + size * 4));
  const rx = 6;
  const pad = 2;

  for (let y = 0; y < size; y++) {
    const rowStart = y * (1 + size * 4);
    raw[rowStart] = 0; // PNG filter type 0
    for (let x = 0; x < size; x++) {
      const cx = x + 0.5;
      const cy = y + 0.5;
      const dx = Math.max(pad + rx - cx, 0, cx - (size - pad - rx));
      const dy = Math.max(pad + rx - cy, 0, cy - (size - pad - rx));
      const insideBadge = Math.hypot(dx, dy) <= rx;

      const d1 = pointToSegmentDist(cx, cy, 10.2, 16.6, 14.3, 20.6);
      const d2 = pointToSegmentDist(cx, cy, 14.3, 20.6, 22.2, 11.8);
      const onCheck = Math.min(d1, d2) <= 1.85;

      const idx = rowStart + 1 + x * 4;
      if (onCheck && insideBadge) {
        raw[idx] = 255;
        raw[idx + 1] = 255;
        raw[idx + 2] = 255;
        raw[idx + 3] = 255;
      } else if (insideBadge) {
        raw[idx] = 0x1b;
        raw[idx + 1] = 0x4d;
        raw[idx + 2] = 0x3e;
        raw[idx + 3] = 255;
      } else {
        raw[idx] = 0;
        raw[idx + 1] = 0;
        raw[idx + 2] = 0;
        raw[idx + 3] = 0;
      }
    }
  }

  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(size, 0);
  ihdr.writeUInt32BE(size, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;

  const png = Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    pngChunk("IHDR", ihdr),
    pngChunk("IDAT", zlib.deflateSync(raw, { level: 9 })),
    pngChunk("IEND", Buffer.alloc(0)),
  ]);

  const icoHeader = Buffer.alloc(22);
  icoHeader.writeUInt16LE(0, 0); // reserved
  icoHeader.writeUInt16LE(1, 2); // ICO type
  icoHeader.writeUInt16LE(1, 4); // 1 image
  icoHeader[6] = size; // width
  icoHeader[7] = size; // height
  icoHeader[8] = 0; // color palette
  icoHeader[9] = 0; // reserved
  icoHeader.writeUInt16LE(1, 10); // color planes
  icoHeader.writeUInt16LE(32, 12); // bits per pixel
  icoHeader.writeUInt32LE(png.length, 14); // PNG byte length
  icoHeader.writeUInt32LE(22, 18); // offset to PNG payload

  return Buffer.concat([icoHeader, png]);
}

function gfMul(a: number, b: number): number {
  let res = 0;
  let aa = a;
  let bb = b;
  while (bb > 0) {
    if (bb & 1) res ^= aa;
    aa <<= 1;
    if (aa & 0x100) aa ^= 0x11d;
    bb >>= 1;
  }
  return res;
}

function rsEncode(data: number[], ecLen: number): number[] {
  let gen = [1];
  let root = 1;
  for (let i = 0; i < ecLen; i++) {
    const next = new Array<number>(gen.length + 1).fill(0);
    for (let j = 0; j < gen.length; j++) {
      next[j] ^= gen[j];
      next[j + 1] ^= gfMul(gen[j], root);
    }
    gen = next;
    root = gfMul(root, 2);
  }
  const rem = new Array<number>(ecLen).fill(0);
  for (const byte of data) {
    const factor = byte ^ rem[0];
    rem.shift();
    rem.push(0);
    for (let i = 0; i < ecLen; i++) {
      rem[i] ^= gfMul(gen[i + 1], factor);
    }
  }
  return rem;
}

function computeFormatBitsM(mask: number): number {
  const data5 = (0b00 << 3) | (mask & 0x7); // ECC level M = 00
  let rem = data5 << 10;
  for (let bit = 14; bit >= 10; bit--) {
    if ((rem >> bit) & 1) {
      rem ^= 0x537 << (bit - 10);
    }
  }
  return ((data5 << 10) | rem) ^ 0x5412;
}

function maskBit(mask: number, r: number, c: number): boolean {
  switch (mask) {
    case 0:
      return (r + c) % 2 === 0;
    case 1:
      return r % 2 === 0;
    case 2:
      return c % 3 === 0;
    case 3:
      return (r + c) % 3 === 0;
    case 4:
      return (Math.floor(r / 2) + Math.floor(c / 3)) % 2 === 0;
    case 5:
      return ((r * c) % 2) + ((r * c) % 3) === 0;
    case 6:
      return (((r * c) % 2) + ((r * c) % 3)) % 2 === 0;
    default:
      return (((r + c) % 2) + ((r * c) % 3)) % 2 === 0;
  }
}

/**
 * Encodes an ASCII/UTF-8 string (up to 26 bytes) as an ISO/IEC 18004 QR Version 2-M
 * (25x25 modules, ECC level M) boolean matrix.
 */
export function encodeQrVersion2M(text: string): boolean[][] {
  const bytes = Array.from(Buffer.from(text, "utf8"));
  if (bytes.length > 26) {
    throw new Error(`QR Version 2-M payload too long (${bytes.length} > 26 bytes)`);
  }

  const bits: number[] = [];
  const pushBits = (val: number, len: number) => {
    for (let i = len - 1; i >= 0; i--) bits.push((val >> i) & 1);
  };
  pushBits(0b0100, 4); // Byte mode
  pushBits(bytes.length, 8);
  for (const b of bytes) pushBits(b, 8);
  for (let i = 0; i < 4 && bits.length < 28 * 8; i++) bits.push(0);
  while (bits.length % 8 !== 0) bits.push(0);

  const dataCw: number[] = [];
  for (let i = 0; i < bits.length; i += 8) {
    let v = 0;
    for (let j = 0; j < 8; j++) v = (v << 1) | bits[i + j];
    dataCw.push(v);
  }
  const padBytes = [0xec, 0x11];
  let pIdx = 0;
  while (dataCw.length < 28) {
    dataCw.push(padBytes[pIdx % 2]);
    pIdx++;
  }

  const allCw = [...dataCw, ...rsEncode(dataCw, 16)];
  const streamBits: number[] = [];
  for (const cw of allCw) {
    for (let b = 7; b >= 0; b--) streamBits.push((cw >> b) & 1);
  }
  for (let i = 0; i < 7; i++) streamBits.push(0); // Version 2 remainder bits

  const size = 25;
  const isFunc = Array.from({ length: size }, () => new Array<boolean>(size).fill(false));
  const base = Array.from({ length: size }, () => new Array<boolean>(size).fill(false));

  const setFunc = (r: number, c: number, dark: boolean) => {
    if (r >= 0 && r < size && c >= 0 && c < size) {
      isFunc[r][c] = true;
      base[r][c] = dark;
    }
  };

  // Finder patterns + separators
  const drawFinder = (tr: number, tc: number) => {
    for (let dr = -1; dr <= 7; dr++) {
      for (let dc = -1; dc <= 7; dc++) {
        const inOuter = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
        const onRing = inOuter && (dr === 0 || dr === 6 || dc === 0 || dc === 6);
        const inCore = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4;
        setFunc(tr + dr, tc + dc, onRing || inCore);
      }
    }
  };
  drawFinder(0, 0);
  drawFinder(0, size - 7);
  drawFinder(size - 7, 0);

  // Version 2 alignment pattern centered at (18, 18)
  for (let dr = -2; dr <= 2; dr++) {
    for (let dc = -2; dc <= 2; dc++) {
      const dist = Math.max(Math.abs(dr), Math.abs(dc));
      setFunc(18 + dr, 18 + dc, dist !== 1);
    }
  }

  // Timing patterns
  for (let i = 8; i <= size - 9; i++) {
    setFunc(6, i, i % 2 === 0);
    setFunc(i, 6, i % 2 === 0);
  }

  // Reserve format info + fixed dark module (17, 8)
  for (let i = 0; i <= 8; i++) {
    if (i !== 6) {
      setFunc(8, i, false);
      setFunc(i, 8, false);
    }
  }
  for (let i = 0; i < 8; i++) {
    setFunc(8, size - 8 + i, false);
    setFunc(size - 8 + i, 8, false);
  }
  setFunc(17, 8, true);

  // Place data + EC bits in standard upward/downward zigzag
  let bitIdx = 0;
  let upward = true;
  for (let col = size - 1; col >= 1; col -= 2) {
    if (col === 6) col--;
    for (let step = 0; step < size; step++) {
      const r = upward ? size - 1 - step : step;
      for (const c of [col, col - 1]) {
        if (!isFunc[r][c]) {
          base[r][c] = streamBits[bitIdx++] === 1;
        }
      }
    }
    upward = !upward;
  }

  const applyMask = (mask: number): boolean[][] => {
    const grid = base.map((row, r) =>
      row.map((val, c) => (isFunc[r][c] ? val : val !== maskBit(mask, r, c)))
    );
    const fmt = computeFormatBitsM(mask);
    const bitAt = (pos: number) => ((fmt >> pos) & 1) === 1;
    // Top-left format copy (MSB bit 14 -> LSB bit 0)
    const tlCoords: Array<[number, number]> = [
      [8, 0], [8, 1], [8, 2], [8, 3], [8, 4], [8, 5], [8, 7], [8, 8],
      [7, 8], [5, 8], [4, 8], [3, 8], [2, 8], [1, 8], [0, 8],
    ];
    for (let i = 0; i < 15; i++) {
      const [r, c] = tlCoords[i];
      grid[r][c] = bitAt(14 - i);
    }
    // Split format copy: bottom-left (b14..b8) & top-right (b7..b0)
    for (let i = 0; i < 7; i++) {
      grid[size - 1 - i][8] = bitAt(14 - i);
    }
    for (let i = 0; i < 8; i++) {
      grid[8][size - 8 + i] = bitAt(7 - i);
    }
    return grid;
  };

  const scorePenalty = (grid: boolean[][]): number => {
    let penalty = 0;
    for (let r = 0; r < size; r++) {
      let run = 1;
      for (let c = 1; c < size; c++) {
        if (grid[r][c] === grid[r][c - 1]) run++;
        else {
          if (run >= 5) penalty += 3 + (run - 5);
          run = 1;
        }
      }
      if (run >= 5) penalty += 3 + (run - 5);
    }
    for (let c = 0; c < size; c++) {
      let run = 1;
      for (let r = 1; r < size; r++) {
        if (grid[r][c] === grid[r - 1][c]) run++;
        else {
          if (run >= 5) penalty += 3 + (run - 5);
          run = 1;
        }
      }
      if (run >= 5) penalty += 3 + (run - 5);
    }
    for (let r = 0; r < size - 1; r++) {
      for (let c = 0; c < size - 1; c++) {
        const v = grid[r][c];
        if (v === grid[r][c + 1] && v === grid[r + 1][c] && v === grid[r + 1][c + 1]) {
          penalty += 3;
        }
      }
    }
    let darkCount = 0;
    for (let r = 0; r < size; r++) {
      for (let c = 0; c < size; c++) {
        if (grid[r][c]) darkCount++;
      }
    }
    const pct = Math.abs((darkCount * 100) / (size * size) - 50);
    penalty += Math.floor(pct / 5) * 10;
    return penalty;
  };

  let bestGrid = applyMask(0);
  let bestScore = scorePenalty(bestGrid);
  for (let m = 1; m < 8; m++) {
    const candidate = applyMask(m);
    const sc = scorePenalty(candidate);
    if (sc < bestScore) {
      bestScore = sc;
      bestGrid = candidate;
    }
  }
  return bestGrid;
}

export function renderQrCodeSvg(text: string, ariaLabel: string): string {
  const grid = encodeQrVersion2M(text);
  const quiet = 4;
  const total = grid.length + quiet * 2;
  const segments: string[] = [];
  for (let r = 0; r < grid.length; r++) {
    let c = 0;
    while (c < grid.length) {
      if (!grid[r][c]) {
        c++;
        continue;
      }
      const start = c;
      while (c < grid.length && grid[r][c]) c++;
      segments.push(`M${start + quiet},${r + quiet}h${c - start}v1h-${c - start}z`);
    }
  }
  const safeLabel = ariaLabel
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
  return `<svg class="cd-qr-svg" viewBox="0 0 ${total} ${total}" width="160" height="160" role="img" aria-label="${safeLabel}" shape-rendering="crispEdges"><rect width="${total}" height="${total}" fill="#FFFFFF"/><path fill="#141B24" d="${segments.join("")}"/></svg>`;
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
