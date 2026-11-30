import fs from "node:fs";
import path from "node:path";
import Ajv2020 from "ajv/dist/2020.js";
import addFormats from "ajv-formats";
import { parse as parseYaml } from "yaml";
import { resolveWorkflowInheritance } from "../engine/evaluator.js";
import type {
  ConceptMap,
  ConformanceSuite,
  FactEntry,
  LegalBridge,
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

export function loadAndValidateRegistry(rootDir: string): LoadedRegistry {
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
    facts.set(data.fact_id, data);
  }

  const concepts = new Map<string, ConceptMap>();
  for (const file of walkYamlFiles(path.join(regDir, "concepts"))) {
    const data = parseYaml(fs.readFileSync(file, "utf8")) as ConceptMap;
    assertValid(validateConcept, data, file);
    concepts.set(data.concept_id, data);
  }

  const bridges = new Map<string, LegalBridge>();
  for (const file of walkYamlFiles(path.join(regDir, "bridges"))) {
    const data = parseYaml(fs.readFileSync(file, "utf8")) as LegalBridge;
    assertValid(validateBridge, data, file);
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
  for (const [id, wf] of rawWorkflows.entries()) {
    const resolved = resolveWorkflowInheritance(wf, rawWorkflows);
    for (const c of resolved.criteria) {
      if (!facts.has(c.verification.fact_ref)) {
        throw new Error(
          `Workflow "${id}" criterion "${c.id}" references unknown fact_ref "${c.verification.fact_ref}"`
        );
      }
      for (const bId of c.unlocks_bridges ?? []) {
        if (!bridges.has(bId)) {
          throw new Error(
            `Workflow "${id}" criterion "${c.id}" references unknown bridge "${bId}"`
          );
        }
      }
    }
    resolvedWorkflows.set(id, resolved);
  }

  const suites: ConformanceSuite[] = [];
  for (const file of walkYamlFiles(path.join(regDir, "tests"))) {
    const data = parseYaml(fs.readFileSync(file, "utf8")) as ConformanceSuite;
    assertValid(validateTest, data, file);
    if (!resolvedWorkflows.has(data.workflow_id)) {
      throw new Error(
        `Conformance suite "${data.suite_id}" targets missing workflow "${data.workflow_id}"`
      );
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
