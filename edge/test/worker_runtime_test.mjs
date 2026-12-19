import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { fileURLToPath } from 'node:url';
import worker from '../build/worker.mjs';

const __dirname = dirname(fileURLToPath(import.meta.url));
const ledgerSchemaSql = readFileSync(
  resolve(__dirname, '../migrations/0001_spend_ledger.sql'),
  'utf8',
);
const headersFileText = readFileSync(
  resolve(__dirname, '../_headers'),
  'utf8',
);

function parseGlobalSecurityHeaders(text) {
  const headers = {};
  let inGlobal = false;
  for (const rawLine of text.split('\n')) {
    const trimmed = rawLine.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    if (!rawLine.startsWith(' ') && !rawLine.startsWith('\t')) {
      inGlobal = trimmed === '/*';
      continue;
    }
    if (!inGlobal) continue;
    const colon = trimmed.indexOf(':');
    if (colon === -1) continue;
    headers[trimmed.slice(0, colon).trim()] = trimmed.slice(colon + 1).trim();
  }
  return headers;
}

const expectedHeaders = parseGlobalSecurityHeaders(headersFileText);
assert.ok(
  expectedHeaders['Content-Security-Policy'],
  'Expected CSP header in edge/_headers',
);

function assertMatchesEdgeHeaders(res, label) {
  for (const [name, value] of Object.entries(expectedHeaders)) {
    assert.equal(
      res.headers.get(name),
      value,
      `${label}: header "${name}" drifted from edge/_headers`,
    );
  }
}

function makeMockD1(
  initialMonthMicros = 0,
  initialDayMicros = 0,
  { failReads = false, failWrites = false } = {},
) {
  const sqlite = new DatabaseSync(':memory:');
  sqlite.exec(ledgerSchemaSql);
  const now = new Date().toISOString();
  const monthKey = `month:${now.slice(0, 7)}`;
  const dayKey = `day:${now.slice(0, 10)}`;
  if (initialMonthMicros > 0) {
    sqlite
      .prepare(
        'INSERT INTO spend_periods (period_key, spent_micros, call_count, fallback_count, updated_at) VALUES (?1, ?2, 1, 0, ?3)',
      )
      .run(monthKey, initialMonthMicros, now);
  }
  if (initialDayMicros > 0) {
    sqlite
      .prepare(
        'INSERT INTO spend_periods (period_key, spent_micros, call_count, fallback_count, updated_at) VALUES (?1, ?2, 1, 0, ?3)',
      )
      .run(dayKey, initialDayMicros, now);
  }

  return {
    monthKey,
    dayKey,
    getRow(key) {
      const row = sqlite
        .prepare(
          'SELECT period_key, spent_micros, call_count, fallback_count, updated_at FROM spend_periods WHERE period_key = ?',
        )
        .get(key);
      return row ? { ...row } : null;
    },
    prepare(sql) {
      return {
        bind(...args) {
          return {
            async first() {
              if (failReads) {
                throw new Error('d1 read failure');
              }
              const row = sqlite.prepare(sql).get(...args);
              return row ? { ...row } : null;
            },
            async run() {
              if (failWrites) {
                throw new Error('d1 write failure');
              }
              sqlite.prepare(sql).run(...args);
              return { success: true };
            },
          };
        },
      };
    },
  };
}

// 1. /healthz omits spend totals and fails closed if D1 is unbound or throwing
{
  const db = makeMockD1();
  const res = await worker.fetch(
    new Request('https://preview.civicdesk.net/healthz'),
    { DB: db },
    {},
  );
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.ok, true);
  assert.equal(body.mode, 'fallback_matcher');
  assert.equal('month_spent_micros' in body, false);
  assert.equal('day_spent_micros' in body, false);
  assert.equal(res.headers.get('X-Robots-Tag'), 'noindex, nofollow');
  assert.match(res.headers.get('Content-Security-Policy'), /script-src 'none'/);

  const unboundRes = await worker.fetch(
    new Request('https://civicdesk.net/healthz'),
    { GEMINI_API_KEY: 'mock-key-only' },
    {},
  );
  assert.equal((await unboundRes.json()).mode, 'fallback_matcher');

  const failingRes = await worker.fetch(
    new Request('https://civicdesk.net/healthz'),
    { DB: makeMockD1(0, 0, { failReads: true }), GEMINI_API_KEY: 'mock-key-only' },
    {},
  );
  assert.equal((await failingRes.json()).mode, 'fallback_matcher');
  assert.equal(failingRes.headers.get('X-Robots-Tag'), null);
}

// 2. POST /ask multi-step Utah + Idaho birth cert + fee waiver via fallback matcher
{
  const db = makeMockD1();
  const res = await worker.fetch(
    new Request('https://preview.civicdesk.net/ask', {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        theme: 'night',
        question:
          'I live in Salt Lake City, was born in Boise, and I am overwhelmed trying to fix my birth certificate with no money for court fees.',
      }).toString(),
    }),
    { DB: db },
    {},
  );
  assert.equal(res.status, 200);
  const html = await res.text();
  assert.match(html, /Ask the Utah district court for a name change order/);
  assert.match(html, /Parked for later, in exact order/);
  assert.match(html, /Amend your Idaho birth certificate by mail/);
  assert.match(html, /Decision 2 could not be reached right now/);
  assert.match(html, /id="theme-night" type="radio" name="theme" value="night" checked/);
  assert.ok(!html.includes('<script'), 'Worker HTML must have zero script tags');
}

// 3. POST /ask safety gate on Ogden emergency renders national + Utah secondary + tappable links
{
  const db = makeMockD1();
  const res = await worker.fetch(
    new Request('https://preview.civicdesk.net/ask', {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        question: 'My partner locked me out in Ogden and threatened to hurt me.',
      }).toString(),
    }),
    { DB: db },
    {},
  );
  assert.equal(res.status, 200);
  const html = await res.text();
  assert.match(html, /Your safety comes first/);
  assert.match(html, /1-800-799-7233/);
  assert.match(html, /Get safe support and a free protective order right now/);
  assert.match(html, /href="tel:911"/);
  assert.match(html, /href="sms:88788\?&amp;body=START"/);
}

// 4. POST /ask self-harm crisis triggers 988 Lifeline first
{
  const db = makeMockD1();
  const res = await worker.fetch(
    new Request('https://civicdesk.net/ask', {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        question: 'I want to die tonight and need someone to talk to.',
      }).toString(),
    }),
    { DB: db },
    {},
  );
  assert.equal(res.status, 200);
  const html = await res.text();
  assert.match(html, /988 Suicide and Crisis Lifeline/);
  assert.match(html, /href="tel:988"/);
  assert.match(html, /href="tel:911"/);
}

// 5. Out-of-scope Oregon question shows honest out-of-scope page (never Utah defaults)
{
  const db = makeMockD1();
  const res = await worker.fetch(
    new Request('https://civicdesk.net/ask', {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        question: 'I live in Portland, Oregon and need to change my legal name.',
      }).toString(),
    }),
    { DB: db },
    {},
  );
  assert.equal(res.status, 200);
  const html = await res.text();
  assert.match(html, /State rules outside Utah and Idaho/);
  assert.ok(!html.includes('Ask the Utah district court for a name change order'));
}

// 6. Rate limiting, oversized payload, D1 write resilience, budget-cap notice, and Gemini timeout
{
  const allowLimiter = { limit: async () => ({ success: true }) };
  const denyLimiter = { limit: async () => ({ success: false }) };

  const limited = await worker.fetch(
    new Request('https://civicdesk.net/ask', {
      method: 'POST',
      headers: {
        'content-type': 'application/x-www-form-urlencoded',
        'cf-connecting-ip': '203.0.113.5',
      },
      body: 'question=utah+name+change',
    }),
    {
      DB: makeMockD1(),
      ASK_RATE_LIMITER: denyLimiter,
    },
    {},
  );
  assert.equal(limited.status, 429);
  assert.equal(limited.headers.get('Retry-After'), '60');
  assert.match(limited.headers.get('Content-Security-Policy'), /script-src 'none'/);
  const limitedHtml = await limited.text();
  assert.match(limitedHtml, /Wait one minute and try again/);

  const limitedResolve = await worker.fetch(
    new Request('https://civicdesk.net/resolve', {
      method: 'POST',
      headers: {
        'content-type': 'application/x-www-form-urlencoded',
        'cf-connecting-ip': '203.0.113.5',
      },
      body: 'vec=ignored',
    }),
    {
      DB: makeMockD1(),
      ASK_RATE_LIMITER: denyLimiter,
    },
    {},
  );
  assert.equal(limitedResolve.status, 429);
  assert.equal(limitedResolve.headers.get('Retry-After'), '60');

  const tooBig = await worker.fetch(
    new Request('https://civicdesk.net/ask', {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: 'question=' + 'a'.repeat(5000),
    }),
    { DB: makeMockD1(), ASK_RATE_LIMITER: allowLimiter },
    {},
  );
  assert.equal(tooBig.status, 413);

  const budgetDb = makeMockD1(3000000, 0);
  const budgetRes = await worker.fetch(
    new Request('https://civicdesk.net/ask', {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: 'question=utah+adult+name+change',
    }),
    { DB: budgetDb, GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
    {},
  );
  assert.equal(budgetRes.status, 200);
  assert.match(await budgetRes.text(), /Monthly AI budget limit was reached/);

  const writeFailRes = await worker.fetch(
    new Request('https://civicdesk.net/ask', {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: 'question=utah+adult+name+change',
    }),
    { DB: makeMockD1(0, 0, { failWrites: true }), ASK_RATE_LIMITER: allowLimiter },
    {},
  );
  assert.equal(writeFailRes.status, 200);

  // Missing ASK_RATE_LIMITER on production hostname fails closed to offline matcher (never calls Gemini fetch).
  const origFetch = globalThis.fetch;
  let fetchCalledWithoutLimiter = false;
  globalThis.fetch = async () => {
    fetchCalledWithoutLimiter = true;
    throw new Error('should not call Gemini without rate limiter');
  };
  try {
    const noLimiterRes = await worker.fetch(
      new Request('https://civicdesk.net/ask', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: 'question=live+in+utah+name+change',
      }),
      { DB: makeMockD1(), GEMINI_API_KEY: 'mock-key-only' },
      {},
    );
    assert.equal(noLimiterRes.status, 200);
    assert.equal(fetchCalledWithoutLimiter, false);
    assert.match(await noLimiterRes.text(), /Built-in rule matcher used/);
  } finally {
    globalThis.fetch = origFetch;
  }

  globalThis.__civicdeskFetchTimeoutMs = 50;
  let aborted = false;
  globalThis.fetch = (_url, init) =>
    new Promise((_, reject) => {
      init.signal.addEventListener('abort', () => {
        aborted = true;
        reject(new Error('timeout'));
      });
    });
  try {
    const timedOut = await worker.fetch(
      new Request('https://civicdesk.net/ask', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: 'question=live+in+utah+name+change',
      }),
      { DB: makeMockD1(), GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(timedOut.status, 200);
    assert.equal(aborted, true);
    assert.match(await timedOut.text(), /Decision 2 could not be reached right now/);
  } finally {
    delete globalThis.__civicdeskFetchTimeoutMs;
    globalThis.fetch = origFetch;
  }
}

// 7. POST /ask live Gemini Decision 2 call with mocked fetch(), GET /ask & /resolve, malformed POSTs, tiebreak validation, and error boundary
{
  const db = makeMockD1();
  const allowLimiter = { limit: async () => ({ success: true }) };
  const origFetch = globalThis.fetch;
  let capturedPrompt = '';
  globalThis.fetch = async (url, init) => {
    const payload = JSON.parse(init.body);
    capturedPrompt = payload.input;
    return new Response(
      JSON.stringify({
        answers: {
          residence_state: {
            type: 'choice',
            choice: 'utah',
            confidence: 0.99,
            probabilities: { utah: 0.99, idaho: 0.01, unclear: 0.0 },
          },
          birth_state: {
            type: 'choice',
            choice: 'utah',
            confidence: 0.1,
            probabilities: { utah: 0.1, unclear: 0.9 },
          },
          language: { type: 'choice', choice: 'english', confidence: 0.99 },
          immediate_danger: {
            type: 'choice',
            choice: 'none',
            confidence: 0.99,
            probabilities: { none: 0.99, physical_danger: 0.005, self_harm: 0.005 },
          },
          about_child: { type: 'noul', noul: 0.0 },
          goal_legal_name: { type: 'noul', noul: 0.45 },
          goal_license_id: { type: 'noul', noul: 0.93 },
          goal_birth_cert: { type: 'noul', noul: 0.04 },
          goal_ssn: { type: 'noul', noul: 0.40 },
          goal_passport: { type: 'noul', noul: 0.02 },
          goal_protective_order: { type: 'noul', noul: 0.0 },
          done_court_order: { type: 'noul', noul: 0.35 },
          done_divorce_decree: { type: 'noul', noul: 0.02 },
          done_marriage_cert: { type: 'noul', noul: 0.01 },
          done_ssn_update: { type: 'noul', noul: 0.01 },
          fee_barrier: { type: 'noul', noul: 0.02 },
          privacy_pub_fear: { type: 'noul', noul: 0.02 },
          missing_docs_barrier: { type: 'noul', noul: 0.01 },
          overwhelm_signal: { type: 'score', score: 0.3, confidence: 0.85 },
        },
        usage: { total_input_tokens: 1580 },
      }),
      { status: 200 },
    );
  };

  try {
    const res = await worker.fetch(
      new Request('https://preview.civicdesk.net/ask', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          question: 'My email jane@example.com in Salt Lake City need driver license updated.',
        }).toString(),
      }),
      { DB: db, GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(res.status, 200);
    assert.ok(!capturedPrompt.includes('jane@example.com'), 'Email must be scrubbed before Gemini');
    const tieHtml = await res.text();
    assert.match(tieHtml, /One quick question/);
    assert.match(tieHtml, /name="step" value="tiebreak"/);

    const vecMatch = tieHtml.match(/name="vec" value="([^"]+)"/);
    assert.ok(vecMatch, 'Expected hidden vec field in tiebreaker form');

    // Missing court_done on tiebreak submit returns 400 with buildTiebreakDocument (not buildStateChoiceDocument).
    const badTie = await worker.fetch(
      new Request('https://preview.civicdesk.net/resolve', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          vec: vecMatch[1],
          state: 'ut',
          step: 'tiebreak',
        }).toString(),
      }),
      { DB: db, GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(badTie.status, 400);
    const badTieHtml = await badTie.text();
    assert.match(badTieHtml, /One quick question/);
    assert.match(badTieHtml, /Pick one option below before continuing/);

    const resolved = await worker.fetch(
      new Request('https://preview.civicdesk.net/resolve', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          vec: vecMatch[1],
          state: 'ut',
          step: 'tiebreak',
          court_done: 'yes',
        }).toString(),
      }),
      { DB: db, GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(resolved.status, 200);
    const resolvedHtml = await resolved.text();
    assert.match(resolvedHtml, /Update your name with Social Security first/);
    assert.match(resolvedHtml, /Update your Utah driver license or state ID/);
    assert.match(resolvedHtml, /Direct link to save or share this guide/);

    // GET /ask and GET /resolve return calm front door instead of 404.
    for (const path of ['/ask', '/resolve']) {
      const getRes = await worker.fetch(
        new Request(`https://civicdesk.net${path}`, { method: 'GET' }),
        { DB: db },
        {},
      );
      assert.equal(getRes.status, 200);
      const getHtml = await getRes.text();
      assert.match(getHtml, /Previous answers are not saved in the link/);
      assert.match(getHtml, /href="\/directory\/"/);
    }

    // Malformed percent-encoding returns clean 400 instead of unhandled 500.
    for (const path of ['/ask', '/resolve']) {
      const badFormRes = await worker.fetch(
        new Request(`https://civicdesk.net${path}`, {
          method: 'POST',
          headers: { 'content-type': 'application/x-www-form-urlencoded' },
          body: 'question=%E0%A4%A',
        }),
        { DB: db, ASK_RATE_LIMITER: allowLimiter },
        {},
      );
      assert.equal(badFormRes.status, 400);
      assert.match(await badFormRes.text(), /could not be read cleanly/);
    }

    // Unexpected stream error inside fetch() returns zero-JS 500 with SECURITY_HEADERS.
    const explodingStream = new ReadableStream({
      start(controller) {
        controller.error(new Error('stream failure'));
      },
    });
    const errorBoundaryRes = await worker.fetch(
      new Request('https://preview.civicdesk.net/ask', {
        method: 'POST',
        body: explodingStream,
        duplex: 'half',
      }),
      { DB: db, ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(errorBoundaryRes.status, 500);
    assert.match(
      errorBoundaryRes.headers.get('Content-Security-Policy'),
      /script-src 'none'/,
    );
    assert.equal(
      errorBoundaryRes.headers.get('X-Robots-Tag'),
      'noindex, nofollow',
    );
    assert.ok(!(await errorBoundaryRes.text()).includes('<script'));

    // Dynamic safety screen includes one-tap skip_safety bypass that clears danger flags cleanly.
    const safetyAskRes = await worker.fetch(
      new Request('https://civicdesk.net/ask', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          question: 'I need a name change in Salt Lake and my husband scares me',
        }).toString(),
      }),
      { DB: db, ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(safetyAskRes.status, 200);
    const safetyHtml = await safetyAskRes.text();
    assert.match(safetyHtml, /Your safety comes first/);
    assert.match(safetyHtml, /name="step" value="skip_safety"/);
    const safetyVecMatch = safetyHtml.match(/name="vec" value="([^"]+)"/);
    assert.ok(safetyVecMatch, 'Expected vec token on dynamic safety screen');

    const skipRes = await worker.fetch(
      new Request('https://civicdesk.net/resolve', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          vec: safetyVecMatch[1],
          step: 'skip_safety',
          theme: 'auto',
        }).toString(),
      }),
      { DB: db, ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(skipRes.status, 200);
    const skipHtml = await skipRes.text();
    assert.match(skipHtml, /Ask the Utah district court for a name change order/);
    assert.ok(!skipHtml.includes('Your safety comes first'));
  } finally {
    globalThis.fetch = origFetch;
  }
}

// 8. Header parity with edge/_headers, live safety backstop, partial reply fallback, and unknown-outcome spend accounting
{
  const allowLimiter = { limit: async () => ({ success: true }) };
  const denyLimiter = { limit: async () => ({ success: false }) };
  const origFetch = globalThis.fetch;

  const okRes = await worker.fetch(
    new Request('https://civicdesk.net/ask', { method: 'GET' }),
    { DB: makeMockD1() },
    {},
  );
  assert.equal(okRes.status, 200);
  assertMatchesEdgeHeaders(okRes, 'GET /ask 200');

  const rateRes = await worker.fetch(
    new Request('https://civicdesk.net/ask', {
      method: 'POST',
      headers: { 'cf-connecting-ip': '203.0.113.9' },
      body: 'question=utah',
    }),
    { DB: makeMockD1(), ASK_RATE_LIMITER: denyLimiter },
    {},
  );
  assert.equal(rateRes.status, 429);
  assertMatchesEdgeHeaders(rateRes, 'POST /ask 429');

  const boomStream = new ReadableStream({
    start(controller) {
      controller.error(new Error('boom'));
    },
  });
  const errRes = await worker.fetch(
    new Request('https://civicdesk.net/ask', {
      method: 'POST',
      body: boomStream,
      duplex: 'half',
    }),
    { DB: makeMockD1(), ASK_RATE_LIMITER: allowLimiter },
    {},
  );
  assert.equal(errRes.status, 500);
  assertMatchesEdgeHeaders(errRes, 'POST /ask 500');

  // 8a. Live Decision 2 misses danger -> deterministic safety backstop still forces safety screen
  try {
    const db = makeMockD1();
    globalThis.fetch = async () =>
      new Response(
        JSON.stringify({
          answers: {
            residence_state: {
              type: 'choice',
              choice: 'utah',
              confidence: 0.99,
              probabilities: { utah: 0.99, unclear: 0.01 },
            },
            birth_state: {
              type: 'choice',
              choice: 'unclear',
              probabilities: { unclear: 1.0 },
            },
            language: { type: 'choice', choice: 'english', confidence: 0.99 },
            immediate_danger: {
              type: 'choice',
              choice: 'none',
              confidence: 0.99,
              probabilities: { none: 0.99, physical_danger: 0.01, self_harm: 0.0 },
            },
            goal_legal_name: { type: 'noul', noul: 0.85 },
            goal_protective_order: { type: 'noul', noul: 0.0 },
          },
          usage: { total_input_tokens: 1580 },
        }),
        { status: 200 },
      );
    const res = await worker.fetch(
      new Request('https://civicdesk.net/ask', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          question: 'My partner locked me out in Ogden and threatened to hurt me.',
        }).toString(),
      }),
      { DB: db, GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(res.status, 200);
    const html = await res.text();
    assert.match(html, /Your safety comes first/);
    assert.match(html, /1-800-799-7233/);
    const monthRow = db.getRow(db.monthKey);
    assert.equal(monthRow.spent_micros, 158);
    assert.equal(monthRow.call_count, 1);
    assert.equal(monthRow.fallback_count, 0);
  } finally {
    globalThis.fetch = origFetch;
  }

  // 8b. Partial reply missing immediate_danger fails closed to fallback matcher and records estimated cost
  try {
    const db = makeMockD1();
    globalThis.fetch = async () =>
      new Response(
        JSON.stringify({
          answers: {
            residence_state: {
              type: 'choice',
              choice: 'utah',
              probabilities: { utah: 0.99, unclear: 0.01 },
            },
          },
          usage: { total_input_tokens: 1500 },
        }),
        { status: 200 },
      );
    const res = await worker.fetch(
      new Request('https://civicdesk.net/ask', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: 'question=live+in+utah+name+change',
      }),
      { DB: db, GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(res.status, 200);
    const html = await res.text();
    assert.match(html, /Decision 2 could not be reached right now/);
    const monthRow = db.getRow(db.monthKey);
    assert.ok(monthRow.spent_micros > 0, 'Partial reply must record estimated spend');
    assert.equal(monthRow.fallback_count, 1);
  } finally {
    globalThis.fetch = origFetch;
  }

  // 8c. Timeout records estimated spend; definitive HTTP 403 records 0 spend
  try {
    const timeoutDb = makeMockD1();
    globalThis.__civicdeskFetchTimeoutMs = 50;
    globalThis.fetch = (_url, init) =>
      new Promise((_, reject) => {
        init.signal.addEventListener('abort', () => reject(new Error('timeout')));
      });
    const tRes = await worker.fetch(
      new Request('https://civicdesk.net/ask', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: 'question=live+in+utah+name+change',
      }),
      { DB: timeoutDb, GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(tRes.status, 200);
    const tRow = timeoutDb.getRow(timeoutDb.monthKey);
    assert.ok(tRow.spent_micros > 0, 'Timed-out call must record estimated spend');
    assert.equal(tRow.fallback_count, 1);
  } finally {
    delete globalThis.__civicdeskFetchTimeoutMs;
    globalThis.fetch = origFetch;
  }

  try {
    const authDb = makeMockD1();
    globalThis.fetch = async () => new Response('Forbidden', { status: 403 });
    const aRes = await worker.fetch(
      new Request('https://civicdesk.net/ask', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: 'question=live+in+utah+name+change',
      }),
      { DB: authDb, GEMINI_API_KEY: 'mock-key-only', ASK_RATE_LIMITER: allowLimiter },
      {},
    );
    assert.equal(aRes.status, 200);
    const aRow = authDb.getRow(authDb.monthKey);
    assert.equal(aRow.spent_micros, 0);
    assert.equal(aRow.fallback_count, 1);
  } finally {
    globalThis.fetch = origFetch;
  }
}

console.log('worker_runtime_test: all assertions passed');
