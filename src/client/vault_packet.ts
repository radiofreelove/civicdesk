import { PDFDocument, StandardFonts, rgb } from "pdf-lib";

export const BUNDLE_FORMAT = "civicbundle-v1";
export const BUNDLE_VERSION = 1;
export const PBKDF2_ITERATIONS = 600_000;
/** Upper bound on imported bundle iterations so a crafted file cannot freeze the tab. */
export const PBKDF2_MAX_ITERATIONS = 10_000_000;
export const SALT_BYTES = 16;
export const IV_BYTES = 12;

export interface FormFieldSpec {
  field_id: string;
  label: string;
  portal_field_label: string;
  input_type: "text" | "date" | "checkbox" | "currency" | "textarea";
  fact_ref: string;
  optional?: boolean;
  sensitive?: boolean;
  placeholder?: string | null;
  help_note?: string | null;
  default_value?: string | null;
  deemed_not_required_when?: Record<string, unknown> | null;
  deeming_reason?: string | null;
}

export interface NoticeTemplateSpec {
  heading: string;
  statutory_recipient_label: string;
  supports_mail_plus_days?: number | null;
  body_paragraphs: string[];
  signature_label: string;
}

export interface FormDefinition {
  form_id: string;
  title: string;
  short_title: string;
  target_type:
    | "official_acroform_pdf"
    | "printable_statutory_notice"
    | "portal_transfer_sheet";
  jurisdiction: string;
  workflow_ids: string[];
  cite: string;
  source_url: string;
  source_retrieved: string;
  form_revision_date?: string | null;
  official_pdf_url?: string | null;
  bundled_pdf_asset?: string | null;
  bundled_pdf_sha256?: string | null;
  safety_sensitive: boolean;
  deeming_summary?: string | null;
  shared_computer_warning?: string | null;
  required_fields: string[];
  redacted_by_default_fields: string[];
  notice_template?: NoticeTemplateSpec | null;
  fields: FormFieldSpec[];
}

export interface EncryptedCivicBundle {
  format: typeof BUNDLE_FORMAT;
  version: number;
  kdf: "PBKDF2-SHA256";
  iterations: number;
  cipher: "AES-256-GCM";
  salt_b64: string;
  iv_b64: string;
  ciphertext_b64: string;
}

export interface DisclosedItem {
  field: FormFieldSpec;
  isRequired: boolean;
  included: boolean;
  value: string;
}

export interface WithheldItem {
  field: FormFieldSpec;
  reason: string;
  statutoryDeeming: boolean;
}

export interface DisclosurePreview {
  benefitDeemingActive: boolean;
  disclosed: DisclosedItem[];
  withheld: WithheldItem[];
  exportable: DisclosedItem[];
}

interface MountedPanelHandle {
  refreshFromVault: () => void;
  setStatus: (msg: string, isError?: boolean) => void;
}

// Volatile in-memory closure vault (never writes to Web Storage, cookies, or IndexedDB).
const vaultFacts = new Map<string, string>();
const omittedOptional = new Set<string>();
const formCache = new Map<string, FormDefinition>();
const mountedPanels = new Set<MountedPanelHandle>();
let benefitDeemingOverride: boolean | null = null;
let mountCounter = 0;

function toAb(bytes: Uint8Array): ArrayBuffer {
  const copy = new Uint8Array(bytes.byteLength);
  copy.set(bytes);
  return copy.buffer;
}

/** Zero an ArrayBuffer copy that held passphrase or plaintext bytes. */
function zeroAb(buf: ArrayBuffer): void {
  new Uint8Array(buf).fill(0);
}

function bytesToBase64(bytes: Uint8Array): string {
  let bin = "";
  for (let i = 0; i < bytes.length; i++) {
    bin += String.fromCharCode(bytes[i]);
  }
  return btoa(bin);
}

function base64ToBytes(b64: string): Uint8Array {
  const bin = atob(b64.trim());
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) {
    out[i] = bin.charCodeAt(i);
  }
  return out;
}

export async function sha256Hex(bytes: Uint8Array): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", toAb(bytes));
  return Array.from(new Uint8Array(digest), (b) =>
    b.toString(16).padStart(2, "0")
  ).join("");
}

export function isJsonLogicTruthy(value: unknown): boolean {
  if (value === null || value === undefined) return false;
  if (typeof value === "boolean") return value;
  if (typeof value === "number") return value !== 0 && !Number.isNaN(value);
  if (typeof value === "string") return value.length > 0;
  if (Array.isArray(value)) return value.length > 0;
  return true;
}

function toJsonLogicNum(value: unknown): number | null {
  if (typeof value === "number") return value;
  if (typeof value === "string") {
    const trimmed = value.trim();
    if (trimmed.length === 0) return null;
    const parsed = Number(trimmed);
    return Number.isNaN(parsed) ? null : parsed;
  }
  if (typeof value === "boolean") return value ? 1 : 0;
  return null;
}

function looseEquals(a: unknown, b: unknown): boolean {
  const normA = a === undefined ? null : a;
  const normB = b === undefined ? null : b;
  if (normA === normB) return true;
  if (normA === null || normB === null) return false;
  const na = toJsonLogicNum(normA);
  const nb = toJsonLogicNum(normB);
  if (na !== null && nb !== null) return na === nb;
  return String(normA) === String(normB);
}

function isPlainRuleObject(
  value: unknown
): value is Record<string, unknown> {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function evalVar(args: unknown[], data: Record<string, unknown>): unknown {
  const keyObj = args.length === 0 ? null : evalJsonLogic(args[0], data);
  const fallback = args.length > 1 ? evalJsonLogic(args[1], data) : null;
  if (keyObj === null || keyObj === undefined || keyObj === "") {
    return data;
  }
  const segments = String(keyObj).split(".");
  let current: unknown = data;
  for (const seg of segments) {
    if (isPlainRuleObject(current)) {
      if (Object.prototype.hasOwnProperty.call(current, seg)) {
        current = current[seg];
      } else {
        return fallback;
      }
    } else if (Array.isArray(current)) {
      if (/^(0|[1-9]\d*)$/.test(seg)) {
        const idx = Number(seg);
        if (idx >= 0 && idx < current.length) {
          current = current[idx];
        } else {
          return fallback;
        }
      } else {
        return fallback;
      }
    } else {
      return fallback;
    }
  }
  return current ?? fallback;
}

export function evalJsonLogic(
  rule: unknown,
  data: Record<string, unknown>
): unknown {
  if (Array.isArray(rule)) {
    return rule.map((item) => evalJsonLogic(item, data));
  }
  if (!isPlainRuleObject(rule)) {
    return rule;
  }
  const keys = Object.keys(rule);
  if (keys.length !== 1) {
    return rule;
  }

  const op = keys[0];
  const rawArgs = rule[op];
  const args = Array.isArray(rawArgs) ? rawArgs : [rawArgs];

  const evalArg = (index: number): unknown =>
    index < args.length ? evalJsonLogic(args[index], data) : null;

  const compareChain = (cmp: (a: number, b: number) => boolean): boolean => {
    if (args.length < 2) return false;
    const nums: number[] = [];
    for (const arg of args) {
      const v = toJsonLogicNum(evalJsonLogic(arg, data));
      if (v === null) return false;
      nums.push(v);
    }
    for (let i = 0; i < nums.length - 1; i++) {
      if (!cmp(nums[i], nums[i + 1])) return false;
    }
    return true;
  };

  switch (op) {
    case "var":
      return evalVar(args, data);
    case "==":
      return looseEquals(evalArg(0), evalArg(1));
    case "===":
      return (evalArg(0) ?? null) === (evalArg(1) ?? null);
    case "!=":
      return !looseEquals(evalArg(0), evalArg(1));
    case "!==":
      return (evalArg(0) ?? null) !== (evalArg(1) ?? null);
    case "!":
      return !isJsonLogicTruthy(evalArg(0));
    case "!!":
      return isJsonLogicTruthy(evalArg(0));
    case "and": {
      let last: unknown = null;
      for (const arg of args) {
        last = evalJsonLogic(arg, data);
        if (!isJsonLogicTruthy(last)) return last;
      }
      return last;
    }
    case "or": {
      let last: unknown = null;
      for (const arg of args) {
        last = evalJsonLogic(arg, data);
        if (isJsonLogicTruthy(last)) return last;
      }
      return last;
    }
    case "in": {
      const needle = evalArg(0);
      const haystack = evalArg(1);
      if (Array.isArray(haystack)) {
        return haystack.some((el) => looseEquals(el, needle));
      }
      if (typeof haystack === "string" && needle !== null && needle !== undefined) {
        return haystack.includes(String(needle));
      }
      return false;
    }
    case "if":
    case "?:": {
      let i = 0;
      while (i < args.length - 1) {
        if (isJsonLogicTruthy(evalJsonLogic(args[i], data))) {
          return evalJsonLogic(args[i + 1], data);
        }
        i += 2;
      }
      return i < args.length ? evalJsonLogic(args[i], data) : null;
    }
    case "<":
      return compareChain((a, b) => a < b);
    case "<=":
      return compareChain((a, b) => a <= b);
    case ">":
      return compareChain((a, b) => a > b);
    case ">=":
      return compareChain((a, b) => a >= b);
    case "missing": {
      const missing: string[] = [];
      const keyList =
        args.length === 1 && Array.isArray(args[0]) ? args[0] : args;
      for (const k of keyList) {
        const keyVal = evalJsonLogic(k, data);
        if (keyVal === null || keyVal === undefined) continue;
        const keyStr = String(keyVal);
        const resolved = evalVar([keyStr], data);
        if (resolved === null || resolved === undefined || resolved === "") {
          missing.push(keyStr);
        }
      }
      return missing;
    }
    default:
      throw new Error(`Unsupported JSON-Logic operator: "${op}"`);
  }
}

export function evalSimpleJsonLogic(
  rule: unknown,
  data: Record<string, unknown>
): boolean {
  return isJsonLogicTruthy(evalJsonLogic(rule, data));
}

const TRAILING_CITE_SUFFIX_RE =
  /\s*\((?:[^()]|\([^()]*\))*(?:ORS|OAR|RCW|WAC|Utah Code|UCJA|GR|C\.F\.R\.|U\.S\.C\.)(?:[^()]|\([^()]*\))*\)\s*$/;

function resolveNoticeJurisdictionMeta(jurisdiction: string): {
  header: string;
  mailCite: string;
  ianaTz: string;
  tzLabel: string;
} {
  switch (jurisdiction) {
    case "us-or":
      return {
        header: "OREGON STATUTORY NOTICE - PRINT, SIGN & SERVE",
        mailCite: "ORS 90.155",
        ianaTz: "America/Los_Angeles",
        tzLabel: "PT",
      };
    case "us-wa":
      return {
        header: "WASHINGTON STATUTORY NOTICE - PRINT, SIGN & SERVE",
        mailCite: "RCW 59.12.040",
        ianaTz: "America/Los_Angeles",
        tzLabel: "PT",
      };
    case "us-ut":
      return {
        header: "UTAH STATUTORY NOTICE - PRINT, SIGN & SERVE",
        mailCite: "Utah Code Sec. 78B-6-805",
        ianaTz: "America/Denver",
        tzLabel: "MT",
      };
    default:
      return {
        header: "STATUTORY NOTICE - PRINT, SIGN & SERVE",
        mailCite: "state mail-service rule",
        ianaTz: "UTC",
        tzLabel: "UTC",
      };
  }
}

export function formatPreparedDateForJurisdiction(
  jurisdiction: string,
  now: Date = new Date()
): { dateIso: string; tzLabel: string } {
  const jurMeta = resolveNoticeJurisdictionMeta(jurisdiction);
  try {
    const parts = new Intl.DateTimeFormat("en-US", {
      timeZone: jurMeta.ianaTz,
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).formatToParts(now);
    const y = parts.find((p) => p.type === "year")?.value;
    const m = parts.find((p) => p.type === "month")?.value;
    const d = parts.find((p) => p.type === "day")?.value;
    if (y && m && d) {
      return { dateIso: `${y}-${m}-${d}`, tzLabel: jurMeta.tzLabel };
    }
  } catch {
    // Fallback to UTC below if Intl timezone is unavailable.
  }
  return { dateIso: now.toISOString().slice(0, 10), tzLabel: "UTC" };
}

export function formUsesBenefitDeeming(form: FormDefinition): boolean {
  const mentionsBenefitVar = (node: unknown): boolean => {
    if (!node || typeof node !== "object") return false;
    if (Array.isArray(node)) return node.some(mentionsBenefitVar);
    const rec = node as Record<string, unknown>;
    if (
      rec.var === "active_means_tested_benefit" ||
      (Array.isArray(rec.var) && rec.var[0] === "active_means_tested_benefit")
    ) {
      return true;
    }
    return Object.values(rec).some(mentionsBenefitVar);
  };
  return form.fields.some(
    (f) =>
      f.deemed_not_required_when != null &&
      mentionsBenefitVar(f.deemed_not_required_when)
  );
}

export function formatFormHeading(form: FormDefinition): string {
  const trimmed = form.title.trim();
  const suffix = `(${form.cite})`;
  const cleanTitle = trimmed.endsWith(suffix)
    ? trimmed.slice(0, trimmed.length - suffix.length).trimEnd()
    : trimmed.replace(TRAILING_CITE_SUFFIX_RE, "").trimEnd();
  return `${cleanTitle} (${form.cite})`;
}

export function evaluateFormDisclosure(
  form: FormDefinition,
  hasBenefitDeeming: boolean,
  factsMap: ReadonlyMap<string, string> = vaultFacts,
  omittedSet: ReadonlySet<string> = omittedOptional
): DisclosurePreview {
  const requiredSet = new Set(form.required_fields);
  const redactedSet = new Set(form.redacted_by_default_fields);
  const ctx: Record<string, unknown> = {};
  factsMap.forEach((v, k) => {
    ctx[k] = v;
  });
  ctx.active_means_tested_benefit = hasBenefitDeeming;

  const disclosed: DisclosedItem[] = [];
  const withheld: WithheldItem[] = [];

  for (const field of form.fields) {
    const deemedOut =
      field.deemed_not_required_when != null &&
      evalSimpleJsonLogic(field.deemed_not_required_when, ctx);

    if (deemedOut) {
      withheld.push({
        field,
        reason:
          field.deeming_reason ??
          "Not required - withheld under statutory deeming",
        statutoryDeeming: true,
      });
      continue;
    }

    if (redactedSet.has(field.field_id) && !requiredSet.has(field.field_id)) {
      withheld.push({
        field,
        reason:
          field.deeming_reason ??
          "Withheld by default to protect privacy unless needed",
        statutoryDeeming: false,
      });
      continue;
    }

    const isReq = requiredSet.has(field.field_id) && !field.optional;
    const included = isReq || !omittedSet.has(field.field_id);
    const val = factsMap.get(field.field_id) ?? field.default_value ?? "";
    disclosed.push({
      field,
      isRequired: isReq,
      included,
      value: val,
    });
  }

  return {
    benefitDeemingActive: hasBenefitDeeming,
    disclosed,
    withheld,
    exportable: disclosed.filter((d) => d.included),
  };
}

export async function exportCivicBundle(
  passphrase: string,
  extraMeta?: { benefitDeeming?: boolean | null }
): Promise<EncryptedCivicBundle> {
  if (passphrase.trim().length < 8) {
    throw new Error("Passphrase must be at least 8 characters.");
  }
  const encoder = new TextEncoder();
  const salt = crypto.getRandomValues(new Uint8Array(SALT_BYTES));
  const iv = crypto.getRandomValues(new Uint8Array(IV_BYTES));
  const passBytes = encoder.encode(passphrase);
  const passAb = toAb(passBytes);
  const payloadObj: Record<string, string> = {};
  vaultFacts.forEach((val, key) => {
    if (val.length > 0) payloadObj[key] = val;
  });
  const plainBytes = encoder.encode(
    JSON.stringify({
      format: BUNDLE_FORMAT,
      facts: payloadObj,
      omitted: Array.from(omittedOptional),
      benefit_deeming:
        extraMeta?.benefitDeeming !== undefined
          ? extraMeta.benefitDeeming
          : benefitDeemingOverride,
    })
  );
  const plainAb = toAb(plainBytes);

  try {
    const baseKey = await crypto.subtle.importKey(
      "raw",
      passAb,
      "PBKDF2",
      false,
      ["deriveKey"]
    );
    const aesKey = await crypto.subtle.deriveKey(
      {
        name: "PBKDF2",
        hash: "SHA-256",
        salt: toAb(salt),
        iterations: PBKDF2_ITERATIONS,
      },
      baseKey,
      { name: "AES-GCM", length: 256 },
      false,
      ["encrypt"]
    );
    const cipherBuf = await crypto.subtle.encrypt(
      { name: "AES-GCM", iv: toAb(iv), tagLength: 128 },
      aesKey,
      plainAb
    );
    return {
      format: BUNDLE_FORMAT,
      version: BUNDLE_VERSION,
      kdf: "PBKDF2-SHA256",
      iterations: PBKDF2_ITERATIONS,
      cipher: "AES-256-GCM",
      salt_b64: bytesToBase64(salt),
      iv_b64: bytesToBase64(iv),
      ciphertext_b64: bytesToBase64(new Uint8Array(cipherBuf)),
    };
  } finally {
    passBytes.fill(0);
    plainBytes.fill(0);
    zeroAb(passAb);
    zeroAb(plainAb);
  }
}

export async function importCivicBundle(
  bundleJson: string,
  passphrase: string
): Promise<number> {
  if (!passphrase) {
    throw new Error("Enter the passphrase to unlock this bundle.");
  }
  let parsed: EncryptedCivicBundle;
  try {
    parsed = JSON.parse(bundleJson) as EncryptedCivicBundle;
  } catch {
    throw new Error("Invalid .civicbundle JSON file.");
  }
  if (!parsed || parsed.format !== BUNDLE_FORMAT) {
    throw new Error(
      `Unsupported .civicbundle format version: ${String(parsed?.format ?? "unknown")}.`
    );
  }
  if (
    parsed.kdf !== "PBKDF2-SHA256" ||
    parsed.cipher !== "AES-256-GCM" ||
    !Number.isInteger(parsed.iterations) ||
    parsed.iterations < PBKDF2_ITERATIONS ||
    parsed.iterations > PBKDF2_MAX_ITERATIONS
  ) {
    throw new Error("Unsupported or downgraded .civicbundle parameters.");
  }

  const salt = base64ToBytes(parsed.salt_b64);
  const iv = base64ToBytes(parsed.iv_b64);
  const ciphertext = base64ToBytes(parsed.ciphertext_b64);
  if (salt.byteLength !== SALT_BYTES || iv.byteLength !== IV_BYTES) {
    throw new Error("This .civicbundle file is damaged and cannot be opened.");
  }

  const encoder = new TextEncoder();
  const passBytes = encoder.encode(passphrase);
  const passAb = toAb(passBytes);
  let decryptedBytes: Uint8Array | null = null;
  try {
    const baseKey = await crypto.subtle.importKey(
      "raw",
      passAb,
      "PBKDF2",
      false,
      ["deriveKey"]
    );
    const aesKey = await crypto.subtle.deriveKey(
      {
        name: "PBKDF2",
        hash: "SHA-256",
        salt: toAb(salt),
        iterations: parsed.iterations,
      },
      baseKey,
      { name: "AES-GCM", length: 256 },
      false,
      ["decrypt"]
    );
    const plainBuf = await crypto.subtle.decrypt(
      { name: "AES-GCM", iv: toAb(iv), tagLength: 128 },
      aesKey,
      toAb(ciphertext)
    );
    decryptedBytes = new Uint8Array(plainBuf);
    const decoded = JSON.parse(new TextDecoder().decode(decryptedBytes)) as {
      format?: string;
      facts?: Record<string, string>;
      omitted?: string[];
      benefit_deeming?: boolean | null;
    };
    if (decoded.format !== BUNDLE_FORMAT || typeof decoded.facts !== "object") {
      throw new Error("Invalid inner .civicbundle structure.");
    }
    vaultFacts.clear();
    omittedOptional.clear();
    let count = 0;
    for (const [k, v] of Object.entries(decoded.facts ?? {})) {
      if (typeof v === "string") {
        vaultFacts.set(k, v);
        count++;
      }
    }
    for (const o of decoded.omitted ?? []) {
      if (typeof o === "string") omittedOptional.add(o);
    }
    benefitDeemingOverride =
      typeof decoded.benefit_deeming === "boolean"
        ? decoded.benefit_deeming
        : null;
    mountedPanels.forEach((h) => h.refreshFromVault());
    return count;
  } finally {
    passBytes.fill(0);
    zeroAb(passAb);
    if (decryptedBytes) decryptedBytes.fill(0);
  }
}

export function wipeVaultMemory(): void {
  vaultFacts.clear();
  omittedOptional.clear();
  benefitDeemingOverride = null;
  if (typeof document !== "undefined") {
    document
      .querySelectorAll<HTMLInputElement>("[data-cd-date-input]")
      .forEach((inp) => {
        if (inp.value) {
          inp.value = "";
          inp.dispatchEvent(new Event("input", { bubbles: true }));
        }
      });
  }
  mountedPanels.forEach((h) => {
    h.refreshFromVault();
    h.setStatus("Entered facts wiped from browser memory.");
  });
}

if (typeof window !== "undefined") {
  (window as unknown as { __cdVaultWipe?: () => void }).__cdVaultWipe =
    wipeVaultMemory;
}

export function winAnsiSafe(text: string): string {
  return text
    .normalize("NFC")
    .replace(/\u2013|\u2014/g, "-")
    .replace(/\u2018|\u2019/g, "'")
    .replace(/\u201C|\u201D/g, '"')
    .replace(/\u00A0/g, " ")
    .replace(/\u00AD/g, "")
    .replace(/\u00A7/g, "Sec. ")
    .replace(/[^\x20-\x7E\xA1-\xFF\n]/g, " ");
}

function wrapLines(text: string, maxChars: number): string[] {
  const safe = winAnsiSafe(text);
  const lines: string[] = [];
  for (const para of safe.split("\n")) {
    const trimmed = para.trim();
    if (!trimmed) {
      lines.push("");
      continue;
    }
    let current = "";
    for (const word of trimmed.split(/\s+/)) {
      if (!current) {
        current = word;
      } else if (current.length + 1 + word.length <= maxChars) {
        current += " " + word;
      } else {
        lines.push(current);
        current = word;
      }
    }
    if (current) lines.push(current);
  }
  return lines;
}

function interpolateNotice(
  template: string,
  values: Map<string, string>
): string {
  return template.replace(/\{\{([a-z0-9_]+)\}\}/g, (_m, key: string) => {
    const v = (values.get(key) ?? "").trim();
    return v.length > 0 ? v : "________________";
  });
}

const COURT_PREP_SHEET_STEPS: readonly string[] = [
  "1. CivicDesk did not fill in or change the court form. The official blank form follows this sheet, untouched.",
  "2. Find each box named below on the court form. Copy the answer by hand in blue or black ink.",
  "3. Leave a box blank if it does not apply. Read the court form's own instructions before you sign.",
  "4. File only the court form pages. Keep this prep sheet for yourself - do not file it.",
];

/** Neutral filename for safety-sensitive downloads (no form id in the name). */
export function packetDownloadFilename(form: FormDefinition): string {
  if (form.safety_sensitive) return "document.pdf";
  return form.target_type === "official_acroform_pdf"
    ? `${form.form_id}-prep-sheet-and-blank-form.pdf`
    : `${form.form_id}-packet.pdf`;
}

export async function generatePacketPdfBytes(
  form: FormDefinition,
  preview: DisclosurePreview,
  servedByMail: boolean,
  now: Date = new Date()
): Promise<Uint8Array> {
  const pdfDoc = await PDFDocument.create();
  const fontRegular = await pdfDoc.embedFont(StandardFonts.Helvetica);
  const fontBold = await pdfDoc.embedFont(StandardFonts.HelveticaBold);
  const acroForm = pdfDoc.getForm();

  const width = 612;
  const height = 792;
  const margin = 52;
  const maxWidth = width - margin * 2;
  let page = pdfDoc.addPage([width, height]);
  let y = height - margin;

  const ensureSpace = (needed: number) => {
    if (y - needed < margin) {
      page = pdfDoc.addPage([width, height]);
      y = height - margin;
    }
  };

  const drawTextLines = (
    text: string,
    opts: { size: number; bold?: boolean; gap?: number }
  ) => {
    const font = opts.bold ? fontBold : fontRegular;
    const maxChars = Math.max(30, Math.floor(maxWidth / (opts.size * 0.52)));
    const lines = wrapLines(text, maxChars);
    const lineH = opts.size + (opts.gap ?? 3);
    ensureSpace(lines.length * lineH + 4);
    for (const line of lines) {
      y -= opts.size;
      page.drawText(line, {
        x: margin,
        y,
        size: opts.size,
        font,
        color: rgb(0.08, 0.11, 0.16),
      });
      y -= opts.gap ?? 3;
    }
  };

  // Official OJD court PDFs are flat (no /AcroForm fields). CivicDesk never
  // draws onto them: it builds an honest prep sheet and appends the untouched
  // official form so the person copies each answer into the matching box.
  const jurMeta = resolveNoticeJurisdictionMeta(form.jurisdiction);
  const prepared = formatPreparedDateForJurisdiction(form.jurisdiction, now);
  const isCourtPrepSheet = form.target_type === "official_acroform_pdf";
  const subtitle =
    isCourtPrepSheet
      ? "CIVICDESK PREP SHEET - COPY ONTO THE BLANK COURT FORM THAT FOLLOWS"
      : form.target_type === "printable_statutory_notice"
        ? jurMeta.header
        : "CIVICDESK PORTAL TRANSFER & MINIMAL-DISCLOSURE SHEET";

  drawTextLines(subtitle, { size: 9, bold: true });
  drawTextLines(form.title, { size: 14, bold: true, gap: 4 });
  drawTextLines(
    `Authority: ${form.cite} | Prepared: ${prepared.dateIso} (${prepared.tzLabel})`,
    { size: 9, gap: 6 }
  );

  if (isCourtPrepSheet) {
    drawTextLines("HOW TO USE THIS PREP SHEET", { size: 10, bold: true, gap: 3 });
    for (const line of COURT_PREP_SHEET_STEPS) {
      drawTextLines(line, { size: 9.5, gap: 3 });
    }
    y -= 4;
  }

  if (preview.benefitDeemingActive && form.deeming_summary) {
    drawTextLines(`STATUTORY DEEMING ACTIVE: ${form.deeming_summary}`, {
      size: 9.5,
      bold: true,
      gap: 4,
    });
  }

  const valuesMap = new Map<string, string>();
  for (const item of preview.exportable) {
    valuesMap.set(item.field.field_id, item.value);
  }

  if (form.notice_template) {
    const nt = form.notice_template;
    drawTextLines(`Recipient: ${nt.statutory_recipient_label}`, {
      size: 10,
      bold: true,
      gap: 4,
    });
    if (servedByMail && nt.supports_mail_plus_days != null) {
      drawTextLines(
        `First-class mail service selected: add +${nt.supports_mail_plus_days} calendar days under ${jurMeta.mailCite}.`,
        { size: 10, bold: true, gap: 4 }
      );
    }
    for (const para of nt.body_paragraphs) {
      drawTextLines(interpolateNotice(para, valuesMap), { size: 10, gap: 5 });
    }
    y -= 4;
  }

  drawTextLines(
    isCourtPrepSheet
      ? `BOX-BY-BOX ANSWERS (${preview.exportable.length} of ${form.fields.length})`
      : `INCLUDED FIELDS (${preview.exportable.length} of ${form.fields.length})`,
    { size: 10, bold: true, gap: 4 }
  );

  if (isCourtPrepSheet) {
    preview.exportable.forEach((item, idx) => {
      drawTextLines(`${idx + 1}. Court form box: ${item.field.portal_field_label}`, {
        size: 9.5,
        bold: true,
        gap: 2,
      });
      drawTextLines(
        `   Write: ${winAnsiSafe(item.value) || "(left blank - fill in by hand)"}`,
        { size: 10, gap: 5 }
      );
    });
  }

  for (const item of isCourtPrepSheet ? [] : preview.exportable) {
    const isTextarea = item.field.input_type === "textarea";
    const fieldH = isTextarea ? 38 : 22;
    ensureSpace(fieldH + 22);
    drawTextLines(item.field.portal_field_label, {
      size: 9,
      bold: true,
      gap: 2,
    });
    const boxY = y - fieldH;
    const tf = acroForm.createTextField(item.field.field_id);
    if (isTextarea) tf.enableMultiline();
    tf.setText(winAnsiSafe(item.value));
    tf.addToPage(page, {
      x: margin,
      y: boxY,
      width: maxWidth,
      height: fieldH,
      borderWidth: 1,
      borderColor: rgb(0.35, 0.42, 0.52),
      backgroundColor: rgb(0.98, 0.99, 1),
    });
    y = boxY - 8;
  }

  if (preview.withheld.length > 0) {
    y -= 4;
    drawTextLines(
      `LEFT OUT BY LAW (${preview.withheld.length} - NOT NEEDED)`,
      { size: 10, bold: true, gap: 3 }
    );
    for (const w of preview.withheld) {
      drawTextLines(`[WITHHELD] ${w.field.portal_field_label}: ${w.reason}`, {
        size: 9,
        gap: 3,
      });
    }
  }

  if (form.notice_template) {
    y -= 10;
    drawTextLines(
      `${form.notice_template.signature_label}: ______________________________  Date: ______________`,
      { size: 10, gap: 4 }
    );
  }

  if (form.bundled_pdf_asset && form.bundled_pdf_sha256) {
    const res = await fetch(form.bundled_pdf_asset, { credentials: "same-origin" });
    if (!res.ok) {
      throw new Error(`Could not load official form PDF (${res.status}).`);
    }
    const officialBytes = new Uint8Array(await res.arrayBuffer());
    const actualHash = await sha256Hex(officialBytes);
    if (actualHash !== form.bundled_pdf_sha256) {
      throw new Error(
        `SHA-256 verification failed for ${form.bundled_pdf_asset} (expected ${form.bundled_pdf_sha256}, got ${actualHash}).`
      );
    }
    const officialDoc = await PDFDocument.load(officialBytes, {
      ignoreEncryption: true,
    });
    const copiedPages = await pdfDoc.copyPages(
      officialDoc,
      officialDoc.getPageIndices()
    );
    for (const p of copiedPages) {
      pdfDoc.addPage(p);
    }
  }

  return await pdfDoc.save();
}

function triggerDownload(
  bytes: Uint8Array | string,
  filename: string,
  mimeType: string
): void {
  const blob =
    typeof bytes === "string"
      ? new Blob([bytes], { type: mimeType })
      : new Blob([toAb(bytes)], { type: mimeType });
  const url = URL.createObjectURL(blob);
  const anchor = document.createElement("a");
  anchor.href = url;
  anchor.download = filename;
  anchor.style.display = "none";
  document.body.appendChild(anchor);
  anchor.click();
  setTimeout(() => {
    URL.revokeObjectURL(url);
    anchor.remove();
  }, 1000);
}

async function fetchFormDefinition(formId: string): Promise<FormDefinition> {
  const cached = formCache.get(formId);
  if (cached) return cached;
  const res = await fetch(`/v1/forms/${formId}.json`, {
    credentials: "same-origin",
  });
  if (!res.ok) {
    throw new Error(`Unable to load form metadata (${formId}: ${res.status}).`);
  }
  const json = (await res.json()) as FormDefinition;
  formCache.set(formId, json);
  return json;
}

export async function mountPacketPanel(detailsEl: HTMLDetailsElement): Promise<void> {
  if (detailsEl.dataset.cdPacketMounted === "true") return;
  const mountNode = detailsEl.querySelector<HTMLElement>("[data-cd-packet-mount]");
  if (!mountNode) return;
  detailsEl.dataset.cdPacketMounted = "true";

  const formIds = (detailsEl.dataset.formIds ?? "")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
  if (formIds.length === 0) return;

  const uid = `cdp-${++mountCounter}-`;
  const statusEl = document.createElement("p");
  statusEl.className = "cd-copy-status";
  statusEl.setAttribute("aria-live", "polite");

  const setStatus = (msg: string, isError = false) => {
    statusEl.textContent = msg;
    statusEl.dataset.cdError = isError ? "true" : "false";
  };

  const fallbackNode = detailsEl.querySelector<HTMLElement>("[data-cd-packet-fallback]");
  detailsEl.setAttribute("aria-busy", "true");
  let forms: FormDefinition[];
  try {
    forms = await Promise.all(formIds.map(fetchFormDefinition));
  } catch (err) {
    detailsEl.removeAttribute("aria-busy");
    setStatus(
      err instanceof Error ? err.message : "Could not load form prep module.",
      true
    );
    mountNode.replaceChildren(statusEl);
    return;
  }

  let selectedForm = forms[0];
  const initialDeeming = detailsEl.dataset.benefitDeeming === "true";
  let mailPlusSelected = false;
  let cryptoDrawerOpen = false;

  const root = document.createElement("div");
  root.className = "cd-pkt-box";

  const renderPanel = () => {
    const usesDeeming = formUsesBenefitDeeming(selectedForm);
    const activeDeeming =
      usesDeeming &&
      (benefitDeemingOverride !== null ? benefitDeemingOverride : initialDeeming);
    const preview = evaluateFormDisclosure(selectedForm, activeDeeming);
    root.replaceChildren();

    if (selectedForm.safety_sensitive || detailsEl.dataset.safety === "true") {
      const warn = document.createElement("div");
      warn.className = "cd-shield-box";
      const strongEl = document.createElement("strong");
      strongEl.textContent = "Personal device safety note: ";
      warn.appendChild(strongEl);
      warn.appendChild(
        document.createTextNode(
          selectedForm.shared_computer_warning ??
            "Only download PDFs or encrypted bundles on a personal device you control."
        )
      );
      root.appendChild(warn);
    }

    if (forms.length > 1) {
      const selBar = document.createElement("div");
      selBar.className = "cd-tools-row";
      for (const f of forms) {
        const btn = document.createElement("button");
        btn.type = "button";
        btn.className =
          f.form_id === selectedForm.form_id
            ? "cd-btn"
            : "cd-btn cd-btn-secondary";
        btn.textContent = f.short_title;
        btn.setAttribute(
          "aria-pressed",
          f.form_id === selectedForm.form_id ? "true" : "false"
        );
        btn.addEventListener("click", () => {
          selectedForm = f;
          renderPanel();
        });
        selBar.appendChild(btn);
      }
      root.appendChild(selBar);
    }

    const heading = document.createElement("p");
    heading.className = "cd-section-label";
    heading.dataset.cdFormHeading = "true";
    heading.textContent = formatFormHeading(selectedForm);
    root.appendChild(heading);

    // Benefit deeming toggle (only on forms with fields gated on benefit deeming)
    if (usesDeeming) {
      const deemRow = document.createElement("div");
      deemRow.className = "cd-pkt-check-row";
      const deemChk = document.createElement("input");
      deemChk.type = "checkbox";
      deemChk.id = `${uid}deem`;
      deemChk.dataset.cdBenefitDeemToggle = "true";
      deemChk.checked = activeDeeming;
      deemChk.addEventListener("change", () => {
        benefitDeemingOverride = deemChk.checked;
        mountedPanels.forEach((h) => h.refreshFromVault());
      });
      const deemLbl = document.createElement("label");
      deemLbl.htmlFor = deemChk.id;
      deemLbl.textContent =
        "Active Medicaid, SNAP, TANF, SSI, or WIC letter (hides extra income/asset fields)";
      deemRow.append(deemChk, deemLbl);
      root.appendChild(deemRow);
    }

    // Protected-facts strip (Layer 2 form workspace): ONLY withheld facts that
    // have no input box below. Included fields render once, in the form grid.
    if (preview.withheld.length > 0) {
      const previewBox = document.createElement("div");
      previewBox.className = "cd-unlock-box";
      previewBox.dataset.cdDisclosurePreview = "true";

      const incTitle = document.createElement("p");
      incTitle.className = "cd-section-label";
      incTitle.textContent = `Protected: ${preview.withheld.length} unneeded items left out, ${preview.exportable.length} lines filled below`;
      previewBox.appendChild(incTitle);

      const wList = document.createElement("ul");
      wList.className = "cd-pkt-withheld";
      wList.dataset.cdWithheldList = "true";
      for (const w of preview.withheld) {
        const li = document.createElement("li");
        const st = document.createElement("strong");
        st.textContent = `${w.field.label}: `;
        li.append(st, document.createTextNode(w.reason));
        wList.appendChild(li);
      }
      previewBox.appendChild(wList);
      root.appendChild(previewBox);
    }

    // Volatile RAM input fields (one row per disclosed field; optional fields
    // carry their include/omit checkbox on the label row)
    const formEl = document.createElement("form");
    formEl.className = "cd-pkt-grid";
    formEl.noValidate = true;
    formEl.addEventListener("submit", (ev) => ev.preventDefault());

    for (const item of preview.disclosed) {
      const group = document.createElement("div");
      group.className = "cd-pkt-field";
      group.dataset.cdPktFieldRow = item.field.field_id;
      const inputId = `${uid}f-${item.field.field_id}`;

      const labelRow = document.createElement("div");
      labelRow.className = "cd-pkt-label-row";
      const lbl = document.createElement(item.included ? "label" : "span");
      lbl.id = `${inputId}-lbl`;
      lbl.className = "cd-pkt-label";
      if (lbl instanceof HTMLLabelElement) lbl.htmlFor = inputId;
      lbl.textContent = `${item.field.label}${item.isRequired ? " *" : ""}`;
      labelRow.appendChild(lbl);

      if (!item.isRequired) {
        const incWrap = document.createElement("label");
        incWrap.className = "cd-pkt-include";
        const chk = document.createElement("input");
        chk.type = "checkbox";
        chk.id = `${uid}${item.field.field_id}-include`;
        chk.dataset.cdPktInclude = item.field.field_id;
        chk.checked = item.included;
        incWrap.htmlFor = chk.id;
        const incText = document.createElement("span");
        incText.id = `${chk.id}-txt`;
        incText.textContent = "Include";
        chk.setAttribute("aria-labelledby", `${incText.id} ${lbl.id}`);
        chk.addEventListener("change", () => {
          if (chk.checked) {
            omittedOptional.delete(item.field.field_id);
          } else {
            omittedOptional.add(item.field.field_id);
          }
          const chkId = chk.id;
          renderPanel();
          document.getElementById(chkId)?.focus();
        });
        incWrap.append(chk, incText);
        labelRow.appendChild(incWrap);
      }
      group.appendChild(labelRow);

      if (item.included) {
        const input =
          item.field.input_type === "textarea"
            ? document.createElement("textarea")
            : document.createElement("input");
        input.id = inputId;
        // No `name`: keeps PII out of browser form-history autofill.
        input.className = "cd-pkt-input";
        input.setAttribute("autocomplete", "off");
        // Enhanced cloud spellcheckers can transmit typed text off-device.
        input.spellcheck = false;
        input.setAttribute("autocorrect", "off");
        input.setAttribute("autocapitalize", "none");
        input.dataset.cdVaultField = item.field.field_id;
        if (input instanceof HTMLInputElement) {
          input.type = item.field.input_type === "date" ? "date" : "text";
        } else {
          input.rows = 2;
        }
        if (item.field.placeholder) {
          input.placeholder = item.field.placeholder;
        }
        input.value = vaultFacts.get(item.field.field_id) ?? item.field.default_value ?? "";
        input.addEventListener("input", () => {
          vaultFacts.set(item.field.field_id, input.value);
          updateDynamicPreviews();
        });
        group.appendChild(input);
      }
      formEl.appendChild(group);
    }
    root.appendChild(formEl);

    // Target-specific output blocks (Notice Preview or Per-Line Packet Preview)
    const dynamicContainer = document.createElement("div");
    root.appendChild(dynamicContainer);

    const resolveActiveDeeming = () =>
      usesDeeming &&
      (benefitDeemingOverride !== null ? benefitDeemingOverride : initialDeeming);

    const updateDynamicPreviews = () => {
      const curPreview = evaluateFormDisclosure(
        selectedForm,
        resolveActiveDeeming()
      );
      const valMap = new Map<string, string>();
      for (const item of curPreview.exportable) {
        valMap.set(item.field.field_id, item.value);
      }
      dynamicContainer.replaceChildren();

      if (selectedForm.notice_template) {
        const nt = selectedForm.notice_template;
        const jurMeta = resolveNoticeJurisdictionMeta(selectedForm.jurisdiction);
        if (nt.supports_mail_plus_days != null) {
          const mailRow = document.createElement("div");
          mailRow.className = "cd-pkt-check-row";
          const mChk = document.createElement("input");
          mChk.type = "checkbox";
          mChk.id = `${uid}mail`;
          mChk.checked = mailPlusSelected;
          mChk.addEventListener("change", () => {
            mailPlusSelected = mChk.checked;
            updateDynamicPreviews();
          });
          const mLbl = document.createElement("label");
          mLbl.htmlFor = mChk.id;
          mLbl.textContent = `Served by first-class mail (+${nt.supports_mail_plus_days} calendar days under ${jurMeta.mailCite})`;
          mailRow.append(mChk, mLbl);
          dynamicContainer.appendChild(mailRow);
        }
        const noticeBox = document.createElement("div");
        noticeBox.className = "cd-notice-print";
        noticeBox.dataset.cdNoticePreview = "true";
        const nHead = document.createElement("p");
        const nStrong = document.createElement("strong");
        nStrong.textContent = nt.heading;
        nHead.appendChild(nStrong);
        noticeBox.appendChild(nHead);
        const recP = document.createElement("p");
        recP.textContent = `To: ${nt.statutory_recipient_label}`;
        noticeBox.appendChild(recP);
        if (mailPlusSelected && nt.supports_mail_plus_days != null) {
          const mailP = document.createElement("p");
          mailP.textContent = `First-class mail service applied (+${nt.supports_mail_plus_days} days per ${jurMeta.mailCite}).`;
          noticeBox.appendChild(mailP);
        }
        for (const para of nt.body_paragraphs) {
          const p = document.createElement("p");
          p.textContent = interpolateNotice(para, valMap);
          noticeBox.appendChild(p);
        }
        const sigP = document.createElement("p");
        sigP.textContent = `${nt.signature_label}: ________________________  Date: ______________`;
        noticeBox.appendChild(sigP);
        dynamicContainer.appendChild(noticeBox);
      }

      if (
        selectedForm.target_type === "portal_transfer_sheet" ||
        selectedForm.target_type === "official_acroform_pdf"
      ) {
        const isPortal = selectedForm.target_type === "portal_transfer_sheet";
        const previewHead = document.createElement("p");
        previewHead.className = "cd-section-label";
        previewHead.textContent = isPortal
          ? "Portal transfer values"
          : "Prep sheet: copy each line onto the court form";
        dynamicContainer.appendChild(previewHead);

        const list = document.createElement("ul");
        list.className = "cd-proof-list cd-pkt-transfer";
        list.dataset.cdPacketPreview = "true";
        if (isPortal) {
          list.dataset.cdTransferList = "true";
        }
        for (const item of curPreview.exportable) {
          const li = document.createElement("li");
          li.className = "cd-pkt-row";
          li.dataset.cdPreviewField = item.field.field_id;
          const lineLabel = isPortal
            ? item.field.portal_field_label
            : item.field.label;
          const txt = document.createElement("span");
          const lblSt = document.createElement("strong");
          lblSt.textContent = `${lineLabel}: `;
          txt.append(
            lblSt,
            document.createTextNode(item.value || "(enter above)")
          );
          const cpBtn = document.createElement("button");
          cpBtn.type = "button";
          cpBtn.className = "cd-btn cd-btn-secondary";
          cpBtn.textContent = "Copy";
          cpBtn.setAttribute("aria-label", `Copy ${lineLabel}`);
          cpBtn.addEventListener("click", async () => {
            if (navigator.clipboard && item.value) {
              await navigator.clipboard.writeText(item.value);
              setStatus(`Copied ${item.field.label}.`);
            } else {
              setStatus("Enter a value first to copy.", true);
            }
          });
          li.append(txt, cpBtn);
          list.appendChild(li);
        }
        dynamicContainer.appendChild(list);
      }
    };

    updateDynamicPreviews();

    // Primary export & print buttons
    const actionsRow = document.createElement("div");
    actionsRow.className = "cd-tools-row";

    const pdfBtn = document.createElement("button");
    pdfBtn.type = "button";
    pdfBtn.className = "cd-btn";
    pdfBtn.dataset.cdDownloadPdf = "true";
    pdfBtn.textContent =
      selectedForm.target_type === "official_acroform_pdf"
        ? "Download prep sheet + blank court form"
        : selectedForm.target_type === "printable_statutory_notice"
          ? "Download fillable notice PDF"
          : "Download PDF summary";
    pdfBtn.addEventListener("click", async () => {
      try {
        setStatus("Building PDF on this device...");
        const curPreview = evaluateFormDisclosure(
          selectedForm,
          resolveActiveDeeming()
        );
        const bytes = await generatePacketPdfBytes(
          selectedForm,
          curPreview,
          mailPlusSelected
        );
        const filename = packetDownloadFilename(selectedForm);
        triggerDownload(bytes, filename, "application/pdf");
        setStatus(`Saved ${filename} to your device.`);
      } catch (err) {
        setStatus(
          err instanceof Error ? err.message : "Could not generate PDF.",
          true
        );
      }
    });
    actionsRow.appendChild(pdfBtn);

    if (selectedForm.target_type === "printable_statutory_notice") {
      const printBtn = document.createElement("button");
      printBtn.type = "button";
      printBtn.className = "cd-btn cd-btn-secondary";
      printBtn.dataset.cdPrintNotice = "true";
      printBtn.textContent = "Print notice";
      printBtn.addEventListener("click", () => {
        document.body.dataset.cdPrintingNotice = "true";
        const cleanup = () => {
          delete document.body.dataset.cdPrintingNotice;
          window.removeEventListener("afterprint", cleanup);
        };
        window.addEventListener("afterprint", cleanup);
        window.print();
        setTimeout(cleanup, 1500);
      });
      actionsRow.appendChild(printBtn);
    }

    if (
      selectedForm.target_type === "portal_transfer_sheet" ||
      selectedForm.target_type === "official_acroform_pdf"
    ) {
      const isPortal = selectedForm.target_type === "portal_transfer_sheet";
      const copyAllBtn = document.createElement("button");
      copyAllBtn.type = "button";
      copyAllBtn.className = "cd-btn cd-btn-secondary";
      copyAllBtn.dataset.cdCopyAllTransfer = "true";
      copyAllBtn.textContent = isPortal
        ? "Copy all portal lines"
        : "Copy all packet values";
      copyAllBtn.addEventListener("click", async () => {
        const curPreview = evaluateFormDisclosure(
          selectedForm,
          resolveActiveDeeming()
        );
        const lines = curPreview.exportable.map(
          (it) =>
            `${isPortal ? it.field.portal_field_label : it.field.label}: ${it.value}`
        );
        if (navigator.clipboard) {
          await navigator.clipboard.writeText(lines.join("\n"));
          setStatus(`Copied ${lines.length} packet lines.`);
        }
      });
      actionsRow.appendChild(copyAllBtn);
    }

    const wipeBtn = document.createElement("button");
    wipeBtn.type = "button";
    wipeBtn.className = "cd-btn cd-btn-secondary";
    wipeBtn.dataset.cdWipeVault = "true";
    wipeBtn.textContent = "Wipe entered facts";
    wipeBtn.addEventListener("click", () => {
      wipeVaultMemory();
      if (typeof navigator !== "undefined" && navigator.clipboard?.writeText) {
        navigator.clipboard.writeText("").catch(() => {});
      }
    });
    actionsRow.appendChild(wipeBtn);

    root.appendChild(actionsRow);

    // Optional AES-GCM .civicbundle vault export / import drawer
    const cryptoDetails = document.createElement("details");
    cryptoDetails.className = "cd-details";
    cryptoDetails.open = cryptoDrawerOpen;
    cryptoDetails.addEventListener("toggle", () => {
      cryptoDrawerOpen = cryptoDetails.open;
    });
    const cryptoSum = document.createElement("summary");
    cryptoSum.textContent =
      "Save or load encrypted .civicbundle (personal device only)";
    cryptoDetails.appendChild(cryptoSum);

    const cryptoBody = document.createElement("div");
    cryptoBody.className = "cd-details-body";

    const cryptoHelp = document.createElement("p");
    cryptoHelp.id = `${uid}bundle-help`;
    cryptoHelp.className = "cd-clock-hint";
    cryptoHelp.dataset.cdBundleHelp = "true";
    cryptoHelp.textContent =
      "A .civicbundle file holds your entered form facts, encrypted on this device with your passphrase. Save downloads a file only you can reopen with that passphrase; CivicDesk never sees or stores it.";
    cryptoBody.appendChild(cryptoHelp);

    const passWrap = document.createElement("div");
    passWrap.className = "cd-pkt-field";
    const passLbl = document.createElement("label");
    passLbl.htmlFor = `${uid}pass`;
    passLbl.textContent = "Bundle passphrase (min 8 characters)";
    const passRow = document.createElement("div");
    passRow.className = "cd-tools-row";
    const passInput = document.createElement("input");
    passInput.id = `${uid}pass`;
    passInput.type = "password";
    passInput.minLength = 8;
    passInput.className = "cd-pkt-input";
    passInput.setAttribute("autocomplete", "off");
    passInput.spellcheck = false;
    passInput.setAttribute("autocorrect", "off");
    passInput.setAttribute("autocapitalize", "none");
    passInput.setAttribute("aria-describedby", cryptoHelp.id);
    passInput.dataset.cdBundlePassphrase = "true";
    const togglePassBtn = document.createElement("button");
    togglePassBtn.type = "button";
    togglePassBtn.className = "cd-btn cd-btn-secondary";
    togglePassBtn.textContent = "Show";
    togglePassBtn.setAttribute("aria-pressed", "false");
    togglePassBtn.setAttribute("aria-label", "Show passphrase");
    togglePassBtn.addEventListener("click", () => {
      const showing = passInput.type === "text";
      passInput.type = showing ? "password" : "text";
      togglePassBtn.textContent = showing ? "Show" : "Hide";
      togglePassBtn.setAttribute("aria-pressed", showing ? "false" : "true");
    });
    passRow.append(passInput, togglePassBtn);
    passWrap.append(passLbl, passRow);
    cryptoBody.appendChild(passWrap);

    const cryptoActions = document.createElement("div");
    cryptoActions.className = "cd-tools-row";
    const exportBtn = document.createElement("button");
    exportBtn.type = "button";
    exportBtn.className = "cd-btn cd-btn-secondary";
    exportBtn.dataset.cdExportBundle = "true";
    exportBtn.textContent = "Save encrypted .civicbundle";
    exportBtn.addEventListener("click", async () => {
      try {
        const bundle = await exportCivicBundle(passInput.value, {
          benefitDeeming: benefitDeemingOverride ?? initialDeeming,
        });
        passInput.value = "";
        const bundleFilename = selectedForm.safety_sensitive
          ? "backup.civicbundle"
          : "civicdesk-vault.civicbundle";
        triggerDownload(
          JSON.stringify(bundle, null, 2),
          bundleFilename,
          "application/json"
        );
        setStatus("Saved encrypted .civicbundle file to your device.");
      } catch (err) {
        setStatus(
          err instanceof Error ? err.message : "Could not encrypt .civicbundle.",
          true
        );
      }
    });

    const fileBtn = document.createElement("button");
    fileBtn.type = "button";
    fileBtn.className = "cd-btn cd-btn-secondary";
    fileBtn.textContent = "Load encrypted .civicbundle";
    const fileInput = document.createElement("input");
    fileInput.id = `${uid}file`;
    fileInput.type = "file";
    fileInput.accept = ".civicbundle,application/json";
    fileInput.hidden = true;
    fileInput.tabIndex = -1;
    fileInput.setAttribute("aria-label", "Select .civicbundle file");
    fileInput.dataset.cdImportBundle = "true";
    fileBtn.addEventListener("click", () => fileInput.click());
    fileInput.addEventListener("change", async () => {
      const file = fileInput.files?.[0];
      if (!file) return;
      try {
        const raw = await file.text();
        const count = await importCivicBundle(raw, passInput.value);
        passInput.value = "";
        fileInput.value = "";
        setStatus(`Unlocked .civicbundle (${count} lines loaded).`);
      } catch (err) {
        passInput.value = "";
        fileInput.value = "";
        setStatus(
          err instanceof Error
            ? `Unlock failed: ${err.message}`
            : "Unlock failed: wrong passphrase or tampered bundle.",
          true
        );
      }
    });

    cryptoActions.append(exportBtn, fileBtn, fileInput);
    cryptoBody.appendChild(cryptoActions);
    cryptoDetails.appendChild(cryptoBody);
    root.appendChild(cryptoDetails);
    root.appendChild(statusEl);
  };

  mountedPanels.add({
    refreshFromVault: renderPanel,
    setStatus,
  });

  renderPanel();
  mountNode.replaceChildren();
  mountNode.appendChild(root);
  detailsEl.removeAttribute("aria-busy");
  if (fallbackNode) fallbackNode.hidden = true;
}
