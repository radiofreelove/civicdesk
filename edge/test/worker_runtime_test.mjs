import assert from 'node:assert/strict';
import worker from '../build/worker.mjs';

function makeMockD1(initialMonthMicros = 0, initialDayMicros = 0) {
  const rows = new Map();
  const now = new Date().toISOString();
  const monthKey = `month:${now.slice(0, 7)}`;
  const dayKey = `day:${now.slice(0, 10)}`;
  if (initialMonthMicros > 0) {
    rows.set(monthKey, { spent_micros: initialMonthMicros, call_count: 1, fallback_count: 0 });
  }
  if (initialDayMicros > 0) {
    rows.set(dayKey, { spent_micros: initialDayMicros, call_count: 1, fallback_count: 0 });
  }

  return {
    rows,
    prepare(sql) {
      return {
        bind(...args) {
          return {
            async first() {
              const row = rows.get(args[0]);
              return row ? { ...row } : null;
            },
            async run() {
              if (sql.includes('INSERT INTO spend_periods')) {
                const [key, micros, incCall, incFb] = args;
                const prev = rows.get(key) || { spent_micros: 0, call_count: 0, fallback_count: 0 };
                rows.set(key, {
                  spent_micros: prev.spent_micros + micros,
                  call_count: prev.call_count + incCall,
                  fallback_count: prev.fallback_count + incFb,
                });
              }
              return { success: true };
            },
          };
        },
      };
    },
  };
}

// 1. /healthz in fallback mode when GEMINI_API_KEY is unset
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
  assert.equal(res.headers.get('X-Robots-Tag'), 'noindex, nofollow');
  assert.match(res.headers.get('Content-Security-Policy'), /script-src 'none'/);

  const apexRes = await worker.fetch(
    new Request('https://civicdesk.net/healthz'),
    { DB: db },
    {},
  );
  assert.equal(apexRes.status, 200);
  assert.equal(apexRes.headers.get('X-Robots-Tag'), null);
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
  assert.match(html, /id="theme-night" type="radio" name="theme" value="night" checked/);
  assert.ok(!html.includes('<script'), 'Worker HTML must have zero script tags');
}

// 3. POST /ask safety gate on Ogden emergency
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
  assert.match(html, /Get safe support and a free protective order right now/);
  assert.match(html, /Your safety comes first/);
}

// 4. POST /ask live Gemini Decision 2 call with mocked fetch() and spend ledger accounting
{
  const db = makeMockD1();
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
          immediate_danger: { type: 'noul', noul: 0.001 },
          about_child: { type: 'noul', noul: 0.0 },
          goal_legal_name: { type: 'noul', noul: 0.45 },
          goal_license_id: { type: 'noul', noul: 0.93 },
          goal_birth_cert: { type: 'noul', noul: 0.04 },
          goal_ssn: { type: 'noul', noul: 0.40 },
          goal_passport: { type: 'noul', noul: 0.02 },
          goal_protective_order: { type: 'noul', noul: 0.0 },
          done_court_order: { type: 'noul', noul: 0.35 },
          done_divorce_decree: { type: 'noul', noul: 0.02 },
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
      { DB: db, GEMINI_API_KEY: 'mock-key-only' },
      {},
    );
    assert.equal(res.status, 200);
    assert.ok(!capturedPrompt.includes('jane@example.com'), 'Email must be scrubbed before Gemini');
    const tieHtml = await res.text();
    assert.match(tieHtml, /One quick question/);

    // Extract stateless vec token and submit POST /resolve with court_done=yes (0 Gemini calls)
    const vecMatch = tieHtml.match(/name="vec" value="([^"]+)"/);
    assert.ok(vecMatch, 'Expected hidden vec field in tiebreaker form');

    const resolved = await worker.fetch(
      new Request('https://preview.civicdesk.net/resolve', {
        method: 'POST',
        headers: { 'content-type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          vec: vecMatch[1],
          state: 'ut',
          court_done: 'yes',
        }).toString(),
      }),
      { DB: db, GEMINI_API_KEY: 'mock-key-only' },
      {},
    );
    assert.equal(resolved.status, 200);
    const resolvedHtml = await resolved.text();
    assert.match(resolvedHtml, /Update your name with Social Security first/);
    assert.match(resolvedHtml, /Update your Utah driver license or state ID/);
  } finally {
    globalThis.fetch = origFetch;
  }
}

console.log('worker_runtime_test: all assertions passed');
