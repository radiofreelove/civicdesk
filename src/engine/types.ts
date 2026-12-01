export type DecisionMode =
  | "rule_bound"
  | "judgment_bound"
  | "in_court"
  | "local_varies";

export type AuthorityLayer =
  | "statute"
  | "regulation"
  | "guidance"
  | "state_option"
  | "local_memo"
  | "court_order"
  | "practice_observed";

export type DomainId =
  | "benefits"
  | "renters_housing"
  | "courts_and_records"
  | "public_records"
  | "disaster";

export type IconName =
  | "health"
  | "home"
  | "id_card"
  | "scale"
  | "document"
  | "calendar"
  | "shield"
  | "key"
  | "check"
  | "alert"
  | "pin"
  | "mail"
  | "phone"
  | "globe"
  | "building"
  | "spark"
  | "book"
  | "badge"
  | "gavel"
  | "compass"
  | "clock"
  | "printer"
  | "help"
  | "external";

export const ICON_NAMES: readonly IconName[] = [
  "health",
  "home",
  "id_card",
  "scale",
  "document",
  "calendar",
  "shield",
  "key",
  "check",
  "alert",
  "pin",
  "mail",
  "phone",
  "globe",
  "building",
  "spark",
  "book",
  "badge",
  "gavel",
  "compass",
  "clock",
  "printer",
  "help",
  "external",
] as const;

export type ChannelId = "online" | "phone_711" | "mail" | "in_person";

export type ProofToken =
  | "medicaid"
  | "snap"
  | "tanf"
  | "ssi"
  | "wic"
  | "liheap"
  | "msp";

export type ClockTrigger =
  | "notice_date"
  | "key_return"
  | "effective_date"
  | "renewal_cycle";

export type ClockUnit = "calendar" | "business" | "judicial";

export interface DiscretionSpec {
  authority_holder: string;
  bounds: string;
  required_record: string;
}

export interface FactEntry {
  fact_id: string;
  label: string;
  plain_description: string;
  authoritative_source: {
    agency: string;
    system: string;
    url: string;
  };
  verification_mechanism: string;
  volatility: "permanent" | "point_in_time";
  typical_validity_days: number | null;
  correction_process: {
    summary: string;
    url: string;
  };
  last_verified: string;
}

export interface ConceptProgramEntry {
  program_id: string;
  jurisdiction: string;
  program_name: string;
  definition: string;
  household_boundary?: string | null;
  window: string;
  cite: string;
  source_url: string;
}

export interface ConceptMap {
  concept_id: string;
  label: string;
  summary: string;
  reconciliation_axes: string[];
  divergence_type: string;
  implications_of_change: string;
  programs: ConceptProgramEntry[];
  last_verified: string;
}

export interface LegalBridge {
  bridge_id: string;
  display_order: number;
  rung: 5 | 6;
  jurisdiction: string;
  from_proofs: ProofToken[];
  from_label: string;
  to_program: string;
  to_label: string;
  unlock_chip: string;
  decision_mode: DecisionMode;
  discretion?: DiscretionSpec | null;
  cite: string;
  source_url: string;
  also_requires: string;
  official_url: string;
  official_label: string;
  friction_bypassed: string;
  cover_slip_text: string;
  oververification_warning?: string | null;
  status_note?: string | null;
  effective_from: string;
  effective_to: string | null;
  last_verified: string;
}

export interface ProofChip {
  id: string;
  label: string;
  icon: IconName;
}

export interface RuleClock {
  trigger: ClockTrigger;
  start_label: string;
  deadline_label: string;
  after_label: string;
  consequence: string;
  days: number;
  unit: ClockUnit;
  mail_extra_days?: number;
  alternate_days?: {
    days: number;
    label: string;
  } | null;
  ics_title: string;
}

export type BridgeUnlockEntry =
  | string
  | {
      bridge_id: string;
      unlock_if?: Record<string, unknown>;
    };

export interface StructuredFee {
  amount_usd: number;
  max_amount_usd?: number | null;
  waiver_eligible?: boolean;
  cite: string;
  effective_from: string;
}

export interface FollowUpUpdateItem {
  label: string;
  detail: string;
  url: string;
}

export interface RuleCriterion {
  id: string;
  replaces?: string | null;
  effective_from?: string | null;
  effective_to?: string | null;
  authority_layer: AuthorityLayer;
  cite: string;
  source_url: string;
  source_retrieved: string;
  decision_mode: DecisionMode;
  discretion: DiscretionSpec | null;
  verification: {
    fact_ref: string;
    legally_sufficient: string;
    proof_required: ProofChip[];
    proof_any_of?: ProofChip[];
    common_oververification: string | null;
    rule_guardrail?: string | null;
  };
  when: Record<string, unknown>;
  clocks?: RuleClock[];
  unlocks_bridges?: BridgeUnlockEntry[];
  action_step: {
    order: number;
    label: string;
    fee_label: string;
    fee?: StructuredFee | null;
    channels: ChannelId[];
    official_url: string;
    official_label?: string | null;
    cover_slip_note?: string | null;
    also_update?: FollowUpUpdateItem[];
  };
}

export interface TriageOption {
  value: string;
  label: string;
  cue?: string | null;
  icon: IconName;
}

export interface TriageQuestion {
  id: string;
  prompt: string;
  show_if?: Record<string, unknown> | null;
  options: TriageOption[];
}

export interface NoticeMatcher {
  title: string;
  highlight_label: string;
  hint: string;
}

export interface SupportLine {
  label: string;
  phone_display: string;
  phone_href: string;
  text_note?: string | null;
}

export interface RuleWorkflow {
  workflow_id: string;
  extends?: string | null;
  abstract?: boolean;
  home_order?: number;
  domain: DomainId;
  jurisdiction: string;
  jurisdiction_label: string;
  slug: string;
  title: string;
  short_title: string;
  home_cue?: string | null;
  summary_line: string;
  icon: IconName;
  safety_sensitive: boolean;
  support_line?: SupportLine | null;
  effective_from: string;
  effective_to: string | null;
  last_verified: string;
  notice_matcher?: NoticeMatcher | null;
  triage_questions: TriageQuestion[];
  criteria: RuleCriterion[];
}

export interface ConformanceCase {
  id: string;
  description: string;
  origin: "baseline" | "algedonic_report";
  as_of: string;
  inputs: Record<string, unknown>;
  expect: {
    matched_criteria_ids: string[];
    decision_modes?: DecisionMode[];
    step_decision_modes?: DecisionMode[];
    unlocked_bridge_ids?: string[];
    must_not_unlock_bridge_ids?: string[];
    clock_days?: number[];
    required_proof_ids?: string[];
    any_of_proof_groups?: string[][];
    fee_amounts_usd?: number[];
    has_oververification_warning?: boolean;
    safety_sensitive?: boolean;
  };
}

export interface ConformanceSuite {
  suite_id: string;
  workflow_id: string;
  cases: ConformanceCase[];
}

export interface EvaluationResult {
  workflow_id: string;
  as_of: string;
  safety_sensitive: boolean;
  matched_criteria: RuleCriterion[];
  matched_criteria_ids: string[];
  decision_modes: DecisionMode[];
  step_decision_modes: DecisionMode[];
  primary_decision_mode: DecisionMode;
  clocks: RuleClock[];
  proof_required: ProofChip[];
  proof_choice_groups: ProofChip[][];
  oververification_warnings: string[];
  rule_guardrails: string[];
  fees: StructuredFee[];
  unlocked_bridges: LegalBridge[];
  unlocked_bridge_ids: string[];
  potential_bridges: LegalBridge[];
  potential_bridge_ids: string[];
}
