import assert from 'node:assert/strict';
import worker from '../build/worker.mjs';

function makeMockD1(
  initialMonthMicros = 0,
  initialDayMicros = 0,
  { failReads = false, failWrites = false } = {},
) {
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
              if (failReads) {
                throw new Error('d1 read failure');
              }
              const row = rows.get(args[0]);
              return row ? { ...row } : null;
            },
            async run() {
              if (failWrites) {
                throw new Error('d1 write failure');
              }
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

console.log('worker_runtime_test: all assertions passed');
