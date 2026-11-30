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
  | "spark";

export type ChannelId = "online" | "phone_711" | "mail" | "in_person";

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
  rung: 5 | 6;
  jurisdiction: string;
  from_proofs: string[];
  from_label: string;
  to_program: string;
  to_label: string;
  unlock_chip: string;
  decision_mode: DecisionMode;
  cite: string;
  source_url: string;
  friction_bypassed: string;
  cover_slip_text: string;
  oververification_warning?: string | null;
  status_note?: string | null;
  effective_from: string;
  effective_to: string | null;
  last_verified: string;
}

export interface ProofChip {
  label: string;
  icon: string;
}

export interface RuleClock {
  start_label: string;
  deadline_label: string;
  after_label: string;
  consequence: string;
  days: number;
  unit: "calendar" | "business";
  ics_title: string;
}

export interface RuleCriterion {
  id: string;
  authority_layer: AuthorityLayer;
  cite: string;
  source_url: string;
  decision_mode: DecisionMode;
  discretion: {
    authority_holder: string;
    bounds: string;
    required_record: string;
  } | null;
  verification: {
    fact_ref: string;
    legally_sufficient: string;
    proof_chips: ProofChip[];
    proof_or_chips?: ProofChip[];
    common_oververification: string | null;
  };
  when: Record<string, unknown>;
  clocks?: RuleClock[];
  unlocks_bridges?: string[];
  action_step: {
    order: number;
    label: string;
    fee_label: string;
    channels: ChannelId[];
    official_url: string;
    official_label?: string | null;
    cover_slip_note?: string | null;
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
  options: TriageOption[];
}

export interface NoticeMatcher {
  title: string;
  highlight_label: string;
  hint: string;
}

export interface RuleWorkflow {
  workflow_id: string;
  extends?: string | null;
  abstract?: boolean;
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
    unlocked_bridge_ids?: string[];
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
  primary_decision_mode: DecisionMode;
  clocks: RuleClock[];
  proof_chips: ProofChip[];
  proof_or_chips: ProofChip[];
  proof_required: ProofChip[];
  proof_choice_groups: ProofChip[][];
  oververification_warnings: string[];
  unlocked_bridges: LegalBridge[];
  unlocked_bridge_ids: string[];
}
