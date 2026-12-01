import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import {
  evaluateWorkflow,
  findUnlockedBridgesByProofs,
  isQuestionVisible,
  runConformanceSuite,
} from "../engine/evaluator.js";
import type {
  ConformanceSuite,
  LegalBridge,
  ProofToken,
  RuleWorkflow,
} from "../engine/types.js";
import { CLIENT_JS } from "../ui/client.js";
import { buildFaviconIco, FAVICON_SVG } from "../ui/icons.js";
import {
  formatHumanDate,
  PROOF_DISPLAY_ORDER,
  PROOF_TOKEN_LABELS,
  renderAboutPage,
  renderActionPassPage,
  renderBridgesPage,
  renderFlyerPage,
  renderHelpersPage,
  renderHomePage,
  renderNotFoundPage,
  renderOpenRulesPage,
  renderQuestionPage,
  renderSafetySinglePage,
  type AnswerChip,
  type AssetPaths,
} from "../ui/render.js";
import { STYLESHEET } from "../ui/styles.js";
import { loadAndValidateRegistry } from "./registry.js";

const ROOT = process.cwd();
const DIST = path.join(ROOT, "dist");

function resolveAsOf(): string {
  const cliFlag = process.argv
    .find((a) => a.startsWith("--as-of="))
    ?.split("=")[1];
  const raw = cliFlag ?? process.env.CIVICDESK_AS_OF ?? "2026-11-30";
  if (!/^\d{4}-\d{2}-\d{2}$/.test(raw)) {
    throw new Error(`Invalid AS_OF date "${raw}" (expected YYYY-MM-DD)`);
  }
  return raw;
}

function minifyCss(css: string): string {
  return css
    .replace(/\/\*[\s\S]*?\*\//g, "")
    .replace(/\s+/g, " ")
    .replace(/\s*([{}:;,>])\s*/g, "$1")
    .replace(/;}/g, "}")
    .trim();
}

function compactJs(js: string): string {
  return js
    .replace(/^\/\*[\s\S]*?\*\//, "")
    .split("\n")
    .map((l) => l.trim())
    .filter((l) => l.length > 0 && !l.startsWith("//"))
    .join("\n");
}

function compactHtml(html: string): string {
  return html
    .split("\n")
    .map((l) => l.trim())
    .filter((l) => l.length > 0)
    .join("\n")
    .replace(/>\n</g, "><");
}

function shortHash(content: string): string {
  return crypto.createHash("sha256").update(content, "utf8").digest("hex").slice(0, 8);
}

function writeRaw(relPath: string, content: string): void {
  const target = path.join(DIST, relPath);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, content, "utf8");
}

function writeOut(relPath: string, content: string): void {
  let out = content;
  if (relPath.endsWith(".css")) out = minifyCss(content);
  else if (relPath.endsWith(".js")) out = compactJs(content);
  else if (relPath.endsWith(".html")) out = compactHtml(content);
  writeRaw(relPath, out);
}

function maxRemainingSteps(
  questions: RuleWorkflow["triage_questions"],
  startIdx: number,
  answers: Record<string, string>
): number {
  let nextIdx = startIdx;
  while (
    nextIdx < questions.length &&
    !isQuestionVisible(questions[nextIdx], answers)
  ) {
    nextIdx++;
  }
  if (nextIdx >= questions.length) return 0;
  const q = questions[nextIdx];
  let maxChild = 0;
  for (const opt of q.options) {
    const sub = maxRemainingSteps(questions, nextIdx + 1, {
      ...answers,
      [q.id]: opt.value,
    });
    if (sub > maxChild) maxChild = sub;
  }
  return 1 + maxChild;
}

function buildStandardWorkflowPages(
  workflow: RuleWorkflow,
  bridges: Map<string, LegalBridge>,
  asOf: string,
  assets: AssetPaths
): string[] {
  const routes: string[] = [];
  const questions = workflow.triage_questions;

  if (questions.length === 0) {
    const evalRes = evaluateWorkflow(workflow, {}, asOf, bridges);
    const routePath = `/${workflow.slug}/`;
    writeOut(
      path.join(workflow.slug, "index.html"),
      renderActionPassPage({
        workflow,
        evaluation: evalRes,
        chips: [],
        passId: workflow.workflow_id,
        routePath,
        showBackToTopics: true,
        assets,
      })
    );
    routes.push(routePath);
    return routes;
  }

  function recurse(
    qIdx: number,
    askedCount: number,
    pathSegments: string[],
    answers: Record<string, string>,
    chips: AnswerChip[]
  ): void {
    const currentBase =
      pathSegments.length === 0
        ? `/${workflow.slug}/`
        : `/${workflow.slug}/${pathSegments.join("/")}/`;

    let nextIdx = qIdx;
    while (
      nextIdx < questions.length &&
      !isQuestionVisible(questions[nextIdx], answers)
    ) {
      nextIdx++;
    }

    if (nextIdx >= questions.length) {
      const evalRes = evaluateWorkflow(workflow, answers, asOf, bridges);
      const outRel = path.join(workflow.slug, ...pathSegments, "index.html");
      writeOut(
        outRel,
        renderActionPassPage({
          workflow,
          evaluation: evalRes,
          chips,
          passId: `${workflow.workflow_id}-${pathSegments.join("-")}`,
          routePath: currentBase,
          showBackToTopics: false,
          assets,
        })
      );
      routes.push(currentBase);
      return;
    }

    const q = questions[nextIdx];
    const remaining = maxRemainingSteps(questions, nextIdx, answers);
    const totalSteps = askedCount + remaining;
    const optionHrefs = new Map<string, string>();
    for (const opt of q.options) {
      const nextSegs = [...pathSegments, opt.value];
      optionHrefs.set(opt.value, `/${workflow.slug}/${nextSegs.join("/")}/`);
    }

    const backHref =
      pathSegments.length === 0
        ? "/"
        : pathSegments.length === 1
          ? `/${workflow.slug}/`
          : `/${workflow.slug}/${pathSegments.slice(0, -1).join("/")}/`;

    writeOut(
      path.join(workflow.slug, ...pathSegments, "index.html"),
      renderQuestionPage({
        workflow,
        question: q,
        stepNumber: askedCount + 1,
        totalSteps,
        backHref,
        optionHrefs,
        routePath: currentBase,
        assets,
      })
    );
    routes.push(currentBase);

    for (const opt of q.options) {
      recurse(
        nextIdx + 1,
        askedCount + 1,
        [...pathSegments, opt.value],
        { ...answers, [q.id]: opt.value },
        [...chips, { label: opt.label, editHref: currentBase }]
      );
    }
  }

  recurse(0, 0, [], {}, []);
  return routes;
}

function buildSafetyWorkflowPage(
  workflow: RuleWorkflow,
  bridges: Map<string, LegalBridge>,
  asOf: string,
  assets: AssetPaths
): string[] {
  const questions = workflow.triage_questions;
  const routePath = `/${workflow.slug}/`;
  const passes: Array<{
    label: string;
    passId: string;
    evaluation: ReturnType<typeof evaluateWorkflow>;
  }> = [];

  if (questions.length === 0) {
    passes.push({
      label: workflow.short_title,
      passId: workflow.workflow_id,
      evaluation: evaluateWorkflow(workflow, {}, asOf, bridges),
    });
  } else {
    function collect(
      qIdx: number,
      answers: Record<string, string>,
      labels: string[]
    ): void {
      let nextIdx = qIdx;
      while (
        nextIdx < questions.length &&
        !isQuestionVisible(questions[nextIdx], answers)
      ) {
        nextIdx++;
      }
      if (nextIdx >= questions.length) {
        const evalRes = evaluateWorkflow(workflow, answers, asOf, bridges);
        const label =
          labels.length > 0 ? labels.join(" — ") : workflow.short_title;
        passes.push({
          label,
          passId: `${workflow.workflow_id}-${Object.values(answers).join("-")}`,
          evaluation: evalRes,
        });
        return;
      }
      const q = questions[nextIdx];
      for (const opt of q.options) {
        collect(
          nextIdx + 1,
          { ...answers, [q.id]: opt.value },
          [...labels, opt.label]
        );
      }
    }
    collect(0, {}, []);
  }

  writeOut(
    path.join(workflow.slug, "index.html"),
    renderSafetySinglePage({ workflow, passes, routePath, assets })
  );
  return [routePath];
}

function buildHeadersFile(
  baseHeaders: string,
  workflows: RuleWorkflow[]
): string {
  const safetyBlocks = workflows
    .filter((w) => !w.abstract && w.safety_sensitive)
    .map((w) => `/${w.slug}/*\n  Cache-Control: no-store`)
    .join("\n\n");
  return `${baseHeaders.trimEnd()}\n\n# Generated safety_sensitive no-store routes\n${safetyBlocks}\n`;
}

function buildInputsManifest(
  workflows: RuleWorkflow[],
  availableProofs: ProofToken[]
): Record<string, unknown> {
  return {
    schema_version: "1.0.0",
    description:
      "Canonical zero-PII input vocabulary for CivicDesk workflows and Rung 5/6 legal bridges.",
    bridge_proof_tokens: availableProofs.map((tok) => ({
      token: tok,
      label: PROOF_TOKEN_LABELS[tok],
      precomputed_url: `/bridges/${tok}/`,
    })),
    workflow_inputs: workflows.map((w) => ({
      workflow_id: w.workflow_id,
      jurisdiction: w.jurisdiction,
      questions: w.triage_questions.map((q) => ({
        id: q.id,
        prompt: q.prompt,
        show_if: q.show_if ?? null,
        allowed_values: q.options.map((o) => ({
          value: o.value,
          label: o.label,
        })),
      })),
    })),
  };
}

function buildLlmsTxt(
  workflows: RuleWorkflow[],
  suites: ConformanceSuite[],
  schemaFiles: string[],
  totalCases: number,
  asOf: string,
  buildId: string
): string {
  const lines = [
    "# CivicDesk Open Civic Rules (Searchlight Blueprint)",
    "",
    `> Built as of: ${asOf} (build ${buildId}). Steward: Theia (rocicorp@muse.ai). Independent public-interest rules. CivicDesk is NOT a government agency or court and does NOT provide legal advice.`,
    "> Deterministic, primary-source-cited civic rules and executable conformance suites compiled as static JSON.",
    "",
    "## Core Machine Endpoints",
    "- Manifest: https://civicdesk.net/v1/index.json",
    "- Input Vocabulary: https://civicdesk.net/v1/inputs.json",
    "- Authoritative Fact Catalog (zero PII): https://civicdesk.net/v1/facts.json",
    "- Cross-Program Reconciliation Maps: https://civicdesk.net/v1/concepts.json",
    "- Rung 5 & 6 Legal Bridges: https://civicdesk.net/v1/bridges.json",
    "- Combined Conformance Suites: https://civicdesk.net/v1/conformance.json",
    "",
    "## JSON Schemas (Draft 2020-12)",
    ...schemaFiles.map(
      (f) => `- ${f}: https://civicdesk.net/v1/schemas/${f}`
    ),
    "",
    `## Compiled Workflows (${workflows.length} active, ${totalCases} conformance cases passed)`,
    ...workflows.map(
      (w) =>
        `- ${w.title} (${w.jurisdiction_label}, effective ${w.effective_from}, checked ${w.last_verified}): https://civicdesk.net/v1/rules/${w.workflow_id}.json`
    ),
    "",
    "## Individual Conformance Suites",
    ...suites.map(
      (s) =>
        `- ${s.suite_id} (${s.cases.length} cases): https://civicdesk.net/v1/conformance/${s.suite_id}.json`
    ),
    "",
    "## Usage Rules for AI Assistants",
    "- Check `/v1/inputs.json` for exact input variable names and allowed option tokens before evaluating `when` JSON Logic.",
    "- Respect both workflow and criterion `effective_from` / `effective_to` dates against the query date.",
    "- Distinguish `rule_bound`, `judgment_bound` (discretionary, e.g. ORS 21.682 court fee waiver/deferral), `in_court`, and `local_varies`.",
    "- Evaluate conditional `unlocks_bridges[].unlock_if` before claiming a bridge is unlocked.",
    "- Always include primary `.gov` / court citations, `common_oververification` protections, and the non-legal-advice disclaimer.",
  ];
  return lines.join("\n") + "\n";
}

function main(): void {
  const asOf = resolveAsOf();
  const reg = loadAndValidateRegistry(ROOT, asOf);

  // Hard build gate: 100% of executable conformance tests must pass before emitting dist/
  let totalCases = 0;
  const allFailures = [];
  for (const suite of reg.suites) {
    totalCases += suite.cases.length;
    allFailures.push(
      ...runConformanceSuite(suite, reg.resolvedWorkflows, reg.bridges)
    );
  }
  if (allFailures.length > 0) {
    for (const f of allFailures) {
      console.error(
        `CONFORMANCE FAIL [${f.suite_id} / ${f.case_id}]: ${f.reason}`
      );
    }
    process.exit(1);
  }

  // Clean dist/
  fs.rmSync(DIST, { recursive: true, force: true });
  fs.mkdirSync(DIST, { recursive: true });

  const concreteWorkflows = Array.from(reg.resolvedWorkflows.values())
    .filter((w) => !w.abstract)
    .sort((a, b) => (a.home_order ?? 99) - (b.home_order ?? 99));

  // Generate _headers with build-time safety_sensitive no-store entries + copy _redirects
  const baseHeadersPath = path.join(ROOT, "site-root", "_headers");
  if (fs.existsSync(baseHeadersPath)) {
    const baseHeaders = fs.readFileSync(baseHeadersPath, "utf8");
    writeRaw("_headers", buildHeadersFile(baseHeaders, concreteWorkflows));
  }
  const redirectsPath = path.join(ROOT, "site-root", "_redirects");
  if (fs.existsSync(redirectsPath)) {
    fs.copyFileSync(redirectsPath, path.join(DIST, "_redirects"));
  }

  // Copy self-hosted Atkinson Hyperlegible Next Latin webfonts (OFL 1.1, zero external requests)
  const fontsSrc = path.join(ROOT, "site-root", "assets", "fonts");
  if (fs.existsSync(fontsSrc)) {
    const fontsDist = path.join(DIST, "assets", "fonts");
    fs.mkdirSync(fontsDist, { recursive: true });
    for (const file of fs.readdirSync(fontsSrc)) {
      fs.copyFileSync(path.join(fontsSrc, file), path.join(fontsDist, file));
    }
  }

  // Emit static SVG and ICO favicons so both modern and legacy requests return 200 OK
  writeRaw("favicon.svg", FAVICON_SVG);
  fs.writeFileSync(path.join(DIST, "favicon.ico"), buildFaviconIco());

  // Content-hash CSS & JS for immutable caching
  const minCss = minifyCss(STYLESHEET);
  const minJs = compactJs(CLIENT_JS);
  const cssRel = `assets/site.${shortHash(minCss)}.css`;
  const jsRel = `assets/app.${shortHash(minJs)}.js`;
  writeRaw(cssRel, minCss);
  writeRaw(jsRel, minJs);

  // Copy JSON Schemas to /v1/schemas/
  const schemaDir = path.join(ROOT, "registry", "schemas");
  const schemaFiles = fs
    .readdirSync(schemaDir)
    .filter((f) => f.endsWith(".json"))
    .sort();
  for (const file of schemaFiles) {
    writeRaw(
      path.join("v1/schemas", file),
      fs.readFileSync(path.join(schemaDir, file), "utf8")
    );
  }

  const factsList = Array.from(reg.facts.values());
  const conceptsList = Array.from(reg.concepts.values());
  const bridgesList = Array.from(reg.bridges.values()).sort(
    (a, b) => a.display_order - b.display_order
  );

  // Deterministic content fingerprint so residents & navigators can confirm identical builds
  const buildId = shortHash(
    JSON.stringify({
      asOf,
      cssRel,
      jsRel,
      workflows: concreteWorkflows,
      bridges: bridgesList,
      facts: factsList,
      concepts: conceptsList,
    })
  );
  const assets: AssetPaths = {
    cssHref: `/${cssRel}`,
    jsHref: `/${jsRel}`,
    buildStamp: `${formatHumanDate(asOf)} · ${buildId}`,
  };

  // Derive filter proof options dynamically from union of bridge from_proofs
  const usedProofSet = new Set<ProofToken>();
  for (const b of bridgesList) {
    for (const tok of b.from_proofs) {
      if (!(tok in PROOF_TOKEN_LABELS)) {
        throw new Error(
          `Bridge "${b.bridge_id}" uses unlabeled proof token "${tok}"`
        );
      }
      usedProofSet.add(tok);
    }
  }
  const availableProofs = PROOF_DISPLAY_ORDER.filter((t) =>
    usedProofSet.has(t)
  );

  // Emit compiled static JSON API (/v1/)
  writeRaw(
    "v1/facts.json",
    JSON.stringify({ schema_version: "1.0.0", facts: factsList }, null, 2)
  );
  writeRaw(
    "v1/concepts.json",
    JSON.stringify({ schema_version: "1.0.0", concepts: conceptsList }, null, 2)
  );
  writeRaw(
    "v1/bridges.json",
    JSON.stringify({ schema_version: "1.0.0", bridges: bridgesList }, null, 2)
  );
  writeRaw(
    "v1/inputs.json",
    JSON.stringify(
      buildInputsManifest(concreteWorkflows, availableProofs),
      null,
      2
    )
  );
  writeRaw(
    "v1/conformance.json",
    JSON.stringify(
      {
        schema_version: "1.0.0",
        built_as_of: asOf,
        build_id: buildId,
        total_cases: totalCases,
        suites: reg.suites,
      },
      null,
      2
    )
  );

  for (const wf of concreteWorkflows) {
    writeRaw(
      path.join("v1/rules", `${wf.workflow_id}.json`),
      JSON.stringify({ schema_version: "1.0.0", ...wf }, null, 2)
    );
  }

  for (const suite of reg.suites) {
    writeRaw(
      path.join("v1/conformance", `${suite.suite_id}.json`),
      JSON.stringify({ schema_version: "1.0.0", ...suite }, null, 2)
    );
  }

  const routes: string[] = [
    "/",
    "/bridges/",
    "/open/",
    "/about/",
    "/helpers/",
    "/helpers/flyer/",
  ];

  // Build HTML pages
  writeOut("index.html", renderHomePage(concreteWorkflows, assets));
  writeOut(
    "bridges/index.html",
    renderBridgesPage({
      allBridges: bridgesList,
      displayedBridges: bridgesList,
      activeProof: null,
      availableProofs,
      routePath: "/bridges/",
      assets,
    })
  );

  // Pre-render static /bridges/<proof>/ pages via shared engine findUnlockedBridgesByProofs (B-1, E-10)
  for (const proofTok of availableProofs) {
    const unlocked = findUnlockedBridgesByProofs([proofTok], bridgesList, asOf);
    const proofRoute = `/bridges/${proofTok}/`;
    writeOut(
      path.join("bridges", proofTok, "index.html"),
      renderBridgesPage({
        allBridges: bridgesList,
        displayedBridges: unlocked,
        activeProof: proofTok,
        availableProofs,
        routePath: proofRoute,
        assets,
      })
    );
    routes.push(proofRoute);
  }

  writeOut(
    "open/index.html",
    renderOpenRulesPage({
      facts: factsList,
      concepts: conceptsList,
      workflowCount: concreteWorkflows.length,
      caseCount: totalCases,
      assets,
    })
  );
  writeOut("about/index.html", renderAboutPage(assets));
  writeOut("helpers/index.html", renderHelpersPage(assets));
  writeOut(
    "helpers/flyer/index.html",
    renderFlyerPage(concreteWorkflows, assets)
  );
  writeOut("404.html", renderNotFoundPage(concreteWorkflows, assets));

  for (const wf of concreteWorkflows) {
    const wfRoutes = wf.safety_sensitive
      ? buildSafetyWorkflowPage(wf, reg.bridges, asOf, assets)
      : buildStandardWorkflowPages(wf, reg.bridges, asOf, assets);
    routes.push(...wfRoutes);
  }

  writeRaw(
    "v1/index.json",
    JSON.stringify(
      {
        schema_version: "1.0.0",
        built_as_of: asOf,
        build_id: buildId,
        steward: {
          name: "Theia",
          contact_email: "rocicorp@muse.ai",
        },
        disclaimer:
          "Independent public-interest rules. CivicDesk is not a government agency or court and does not provide legal advice.",
        conformance_cases_passed: totalCases,
        assets: {
          css: assets.cssHref,
          js: assets.jsHref,
          favicon: "/favicon.svg",
          favicon_ico: "/favicon.ico",
        },
        workflows: concreteWorkflows.map((w) => ({
          workflow_id: w.workflow_id,
          home_order: w.home_order,
          domain: w.domain,
          jurisdiction: w.jurisdiction,
          title: w.title,
          safety_sensitive: w.safety_sensitive,
          effective_from: w.effective_from,
          effective_to: w.effective_to,
          last_verified: w.last_verified,
          url: `/${w.slug}/`,
          rules_json: `/v1/rules/${w.workflow_id}.json`,
        })),
        schemas: schemaFiles.map((f) => `/v1/schemas/${f}`),
        conformance_suites: reg.suites.map((s) => ({
          suite_id: s.suite_id,
          workflow_id: s.workflow_id,
          case_count: s.cases.length,
          url: `/v1/conformance/${s.suite_id}.json`,
        })),
        endpoints: {
          inputs: "/v1/inputs.json",
          facts: "/v1/facts.json",
          concepts: "/v1/concepts.json",
          bridges: "/v1/bridges.json",
          conformance: "/v1/conformance.json",
          llms_txt: "/llms.txt",
        },
        routes: routes.sort(),
      },
      null,
      2
    )
  );

  writeRaw(
    "llms.txt",
    buildLlmsTxt(
      concreteWorkflows,
      reg.suites,
      schemaFiles,
      totalCases,
      asOf,
      buildId
    )
  );

  console.log(
    `Build succeeded (as_of=${asOf}, build_id=${buildId}): ${concreteWorkflows.length} workflows, ${bridgesList.length} Rung 5/6 bridges (${availableProofs.length} proof views), ${totalCases} conformance cases passed, ${routes.length} HTML routes generated.`
  );
}

main();
