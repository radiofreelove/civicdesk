import fs from "node:fs";
import path from "node:path";
import Ajv2020 from "ajv/dist/2020.js";
import addFormats from "ajv-formats";
import { parse as parseYaml } from "yaml";
import {
  evaluateWorkflow,
  isQuestionVisible,
  resolveWorkflowInheritance,
} from "../engine/evaluator.js";
import type {
  ConceptMap,
  ConformanceSuite,
  FactEntry,
  LegalBridge,
  ProofToken,
  RuleWorkflow,
} from "../engine/types.js";

export interface LoadedRegistry {
  facts: Map<string, FactEntry>;
  concepts: Map<string, ConceptMap>;
  bridges: Map<string, LegalBridge>;
  rawWorkflows: Map<string, RuleWorkflow>;
  resolvedWorkflows: Map<string, RuleWorkflow>;
  suites: ConformanceSuite[];
}

export const OVERVERIFICATION_DEMAND_RE =
  /\b(stub|stubs|statement|statements|letter|letters|paper|papers|paperwork|form|forms|record|records|proof|doctor|medical|lawyer|attorney|bank|publish|publication|newspaper|extra|require|requires|required|ask|asks|demand|demands|order|fee|fees|penalty|deposit|diagnosis|diagnoses|history)\b/i;

const PROOF_TOKEN_PATTERNS: Record<ProofToken, RegExp> = {
  medicaid: /\b(medicaid|ohp)\b/i,
  snap: /\bsnap\b/i,
  tanf: /\btanf\b/i,
  ssi: /\bssi\b/i,
  wic: /\bwic\b/i,
  liheap: /\bliheap\b/i,
  msp: /\b(msp|medicare savings)\b/i,
};

function walkYamlFiles(dir: string): string[] {
  if (!fs.existsSync(dir)) return [];
  const results: string[] = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...walkYamlFiles(full));
    } else if (entry.name.endsWith(".yaml") || entry.name.endsWith(".yml")) {
      results.push(full);
    }
  }
  return results.sort();
}

export function assertQuestionProtocol(
  workflow: RuleWorkflow,
  bridges: Map<string, LegalBridge>,
  asOf: string
): void {
  const questions = workflow.triage_questions;
  if (questions.length === 0) return;

  function leafSignature(answers: Record<string, string>): string {
    const res = evaluateWorkflow(workflow, answers, asOf, bridges);
    return JSON.stringify({
      criteria: res.matched_criteria_ids,
      unlocked: res.unlocked_bridge_ids,
    });
  }

  function collectSubtreeSignatures(
    qIdx: number,
    answers: Record<string, string>
  ): string {
    let nextIdx = qIdx;
    while (
      nextIdx < questions.length &&
      !isQuestionVisible(questions[nextIdx], answers)
    ) {
      nextIdx++;
    }
    if (nextIdx >= questions.length) {
      return leafSignature(answers);
    }
    const q = questions[nextIdx];
    const optionSigs = q.options.map((opt) =>
      collectSubtreeSignatures(nextIdx + 1, { ...answers, [q.id]: opt.value })
    );
    const uniqueSigs = new Set(optionSigs);
    if (uniqueSigs.size < 2) {
      throw new Error(
        `Question Protocol violation in "${workflow.workflow_id}" at question "${q.id}" (context ${JSON.stringify(answers)}): all options produce identical outcomes`
      );
    }
    if (uniqueSigs.size < q.options.length) {
      throw new Error(
        `Sibling leaf duplication in "${workflow.workflow_id}" at question "${q.id}" (context ${JSON.stringify(answers)}): two or more options produce identical passes`
      );
    }
    return optionSigs.join("||");
  }

  collectSubtreeSignatures(0, {});
}

export function loadAndValidateRegistry(
  rootDir: string,
  asOf = "2026-11-30"
): LoadedRegistry {
  const regDir = path.join(rootDir, "registry");
  const schemaDir = path.join(regDir, "schemas");

  const ajv = new Ajv2020({ allErrors: true, strict: true });
  addFormats(ajv);

  const loadSchema = (name: string) => {
    const raw = fs.readFileSync(path.join(schemaDir, name), "utf8");
    return ajv.compile(JSON.parse(raw));
  };

  const validateFact = loadSchema("fact.schema.json");
  const validateConcept = loadSchema("concept.schema.json");
  const validateBridge = loadSchema("bridge.schema.json");
  const validateRule = loadSchema("rule.schema.json");
  const validateTest = loadSchema("test.schema.json");

  const assertValid = (
    validator: ReturnType<typeof ajv.compile>,
    data: unknown,
    filePath: string
  ) => {
    if (!validator(data)) {
      const msg = ajv.errorsText(validator.errors, { separator: "; " });
      throw new Error(`Schema validation failed for ${filePath}: ${msg}`);
    }
  };

  const facts = new Map<string, FactEntry>();
  for (const file of walkYamlFiles(path.join(regDir, "facts"))) {
    const data = parseYaml(fs.readFileSync(file, "utf8")) as FactEntry;
    assertValid(validateFact, data, file);
    if (facts.has(data.fact_id)) {
      throw new Error(`Duplicate fact_id "${data.fact_id}" in ${file}`);
    }
    facts.set(data.fact_id, data);
  }

  const concepts = new Map<string, ConceptMap>();
  for (const file of walkYamlFiles(path.join(regDir, "concepts"))) {
    const data = parseYaml(fs.readFileSync(file, "utf8")) as ConceptMap;
    assertValid(validateConcept, data, file);
    if (concepts.has(data.concept_id)) {
      throw new Error(`Duplicate concept_id "${data.concept_id}" in ${file}`);
    }
    concepts.set(data.concept_id, data);
  }

  const bridges = new Map<string, LegalBridge>();
  const bridgeOrders = new Set<number>();
  for (const file of walkYamlFiles(path.join(regDir, "bridges"))) {
    const data = parseYaml(fs.readFileSync(file, "utf8")) as LegalBridge;
    assertValid(validateBridge, data, file);
    if (bridges.has(data.bridge_id)) {
      throw new Error(`Duplicate bridge_id "${data.bridge_id}" in ${file}`);
    }
    if (bridgeOrders.has(data.display_order)) {
      throw new Error(
        `Duplicate bridge display_order ${data.display_order} in ${file}`
      );
    }
    bridgeOrders.add(data.display_order);

    if (
      (data.decision_mode === "judgment_bound" ||
        data.decision_mode === "local_varies") &&
      !data.discretion
    ) {
      throw new Error(
        `Bridge "${data.bridge_id}" has decision_mode "${data.decision_mode}" and must declare discretion bounds`
      );
    }

    if (
      data.oververification_warning &&
      !OVERVERIFICATION_DEMAND_RE.test(data.oververification_warning)
    ) {
      throw new Error(
        `Bridge "${data.bridge_id}" oververification_warning must name a specific document, fee, or agency demand`
      );
    }

    // Ensure from_label and from_proofs agree on every known proof token
    const allTokens = Object.keys(PROOF_TOKEN_PATTERNS) as ProofToken[];
    for (const tok of allTokens) {
      const inList = data.from_proofs.includes(tok);
      const inLabel = PROOF_TOKEN_PATTERNS[tok].test(data.from_label);
      if (inList && !inLabel) {
        throw new Error(
          `Bridge "${data.bridge_id}" lists "${tok}" in from_proofs but omits it from from_label "${data.from_label}"`
        );
      }
      if (!inList && inLabel) {
        throw new Error(
          `Bridge "${data.bridge_id}" mentions "${tok}" in from_label "${data.from_label}" without listing it in from_proofs`
        );
      }
    }

    bridges.set(data.bridge_id, data);
  }

  const rawWorkflows = new Map<string, RuleWorkflow>();
  for (const file of walkYamlFiles(path.join(regDir, "rules"))) {
    const data = parseYaml(fs.readFileSync(file, "utf8")) as RuleWorkflow;
    assertValid(validateRule, data, file);
    if (rawWorkflows.has(data.workflow_id)) {
      throw new Error(`Duplicate workflow_id "${data.workflow_id}" in ${file}`);
    }
    rawWorkflows.set(data.workflow_id, data);
  }

  const resolvedWorkflows = new Map<string, RuleWorkflow>();
  const homeOrders = new Set<number>();
  for (const [id, wf] of rawWorkflows.entries()) {
    const resolved = resolveWorkflowInheritance(wf, rawWorkflows);
    if (!resolved.abstract) {
      if (typeof resolved.home_order !== "number") {
        throw new Error(
          `Concrete workflow "${id}" must specify a numeric home_order`
        );
      }
      if (homeOrders.has(resolved.home_order)) {
        throw new Error(
          `Duplicate home_order ${resolved.home_order} on workflow "${id}"`
        );
      }
      homeOrders.add(resolved.home_order);
    }

    for (const c of resolved.criteria) {
      if (!facts.has(c.verification.fact_ref)) {
        throw new Error(
          `Workflow "${id}" criterion "${c.id}" references unknown fact_ref "${c.verification.fact_ref}"`
        );
      }
      if (
        (c.decision_mode === "judgment_bound" ||
          c.decision_mode === "local_varies") &&
        !c.discretion
      ) {
        throw new Error(
          `Workflow "${id}" criterion "${c.id}" has decision_mode "${c.decision_mode}" and must declare discretion bounds`
        );
      }
      if (
        c.verification.common_oververification &&
        !OVERVERIFICATION_DEMAND_RE.test(c.verification.common_oververification)
      ) {
        throw new Error(
          `Workflow "${id}" criterion "${c.id}" common_oververification must describe a specific document, fee, or agency demand (move general tips to rule_guardrail)`
        );
      }
      for (const entry of c.unlocks_bridges ?? []) {
        const bId = typeof entry === "string" ? entry : entry.bridge_id;
        if (!bridges.has(bId)) {
          throw new Error(
            `Workflow "${id}" criterion "${c.id}" references unknown bridge "${bId}"`
          );
        }
      }
    }

    if (!resolved.abstract) {
      assertQuestionProtocol(resolved, bridges, asOf);
    }

    resolvedWorkflows.set(id, resolved);
  }

  const suites: ConformanceSuite[] = [];
  const suiteIds = new Set<string>();
  const caseIds = new Set<string>();
  for (const file of walkYamlFiles(path.join(regDir, "tests"))) {
    const data = parseYaml(fs.readFileSync(file, "utf8")) as ConformanceSuite;
    assertValid(validateTest, data, file);
    if (suiteIds.has(data.suite_id)) {
      throw new Error(`Duplicate suite_id "${data.suite_id}" in ${file}`);
    }
    suiteIds.add(data.suite_id);
    if (!resolvedWorkflows.has(data.workflow_id)) {
      throw new Error(
        `Conformance suite "${data.suite_id}" targets missing workflow "${data.workflow_id}"`
      );
    }
    for (const tc of data.cases) {
      if (caseIds.has(tc.id)) {
        throw new Error(`Duplicate conformance case id "${tc.id}" in ${file}`);
      }
      caseIds.add(tc.id);
    }
    suites.push(data);
  }

  // Every non-abstract workflow must have at least one conformance suite
  const coveredWorkflows = new Set(suites.map((s) => s.workflow_id));
  for (const [id, wf] of resolvedWorkflows.entries()) {
    if (!wf.abstract && !coveredWorkflows.has(id)) {
      throw new Error(
        `Concrete workflow "${id}" has zero conformance tests in registry/tests/`
      );
    }
  }

  return {
    facts,
    concepts,
    bridges,
    rawWorkflows,
    resolvedWorkflows,
    suites,
  };
}
