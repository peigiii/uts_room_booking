import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createHandler, validRequest } from './handler.ts';

const current = { date: null, start_minute: null, end_minute: null, attendees: null, facilities: [], building: null, purpose: null };
const complete = { ...current, date: '2026-12-01', start_minute: 840, end_minute: 960, attendees: 8, facilities: ['Projector'] };
const settings = { SUPABASE_URL: 'https://project.example.test', SUPABASE_ANON_KEY: 'test-anon', GEMINI_API_KEY: 'test-provider-key', GEMINI_FREE_TIER_CONFIRMED: 'true' };
const userId = '11111111-1111-4111-8111-111111111111';
const response = (data, status = 200) => new Response(JSON.stringify(data), { status, headers: { 'content-type': 'application/json' } });
const request = (overrides = {}) => new Request('https://edge.example.test/room-assistant', {
  method: 'POST', headers: { authorization: 'Bearer test-user-token', 'content-type': 'application/json' },
  body: JSON.stringify({ message: 'Tomorrow 14:00-16:00, 8 people, projector', current }), ...overrides,
});

function fixture(options = {}) {
  const calls = [];
  const handler = createHandler({
    env: (name) => ({ ...settings, ...options.settings })[name],
    now: () => new Date('2026-11-30T04:00:00Z'),
    fetch: async (url, init) => {
      calls.push({ url, init });
      if (url.endsWith('/auth/v1/user')) return response({ id: userId }, options.authStatus ?? 200);
      if (url.includes('/profiles?')) return response([{ is_active: options.active !== false }]);
      if (url.includes('/facilities?')) return response([{ name: 'Projector' }, { name: 'Whiteboard' }]);
      if (options.providerThrow) throw new Error('secret upstream details');
      if (options.providerStatus) return response({ error: 'secret upstream details' }, options.providerStatus);
      return response({ candidates: [{ finishReason: options.finishReason ?? 'STOP', content: { parts: [{ text: options.output ?? JSON.stringify({ request: complete, question: null }) }] } }] });
    },
  });
  return { handler, calls };
}

test('preflight works and wrong methods cannot invoke AI', async () => {
  const { handler, calls } = fixture();
  assert.equal((await handler(new Request('https://edge.test', { method: 'OPTIONS' }))).status, 204);
  assert.equal((await handler(new Request('https://edge.test'))).status, 405);
  assert.equal(calls.length, 0);
});

test('missing bearer token is rejected without upstream calls', async () => {
  const { handler, calls } = fixture();
  assert.equal((await handler(request({ headers: { 'content-type': 'application/json' } }))).status, 401);
  assert.equal(calls.length, 0);
});

test('disabled cloud configuration fails closed, without model access', async () => {
  for (const settings of [{ GEMINI_FREE_TIER_CONFIRMED: 'false' }, { GEMINI_API_KEY: '' }]) {
    const { handler, calls } = fixture({ settings });
    assert.equal((await handler(request())).status, 503);
    assert.equal(calls.length, 0);
  }
});

test('expired sessions and inactive accounts cannot use model', async () => {
  for (const options of [{ authStatus: 401 }, { active: false }]) {
    const { handler, calls } = fixture(options);
    assert.ok([401, 403].includes((await handler(request())).status));
    assert.equal(calls.filter((call) => call.url.includes('googleapis')).length, 0);
  }
});

test('input schema validates real dates, integers and bounded equipment', async () => {
  assert.equal(validRequest(complete), true);
  for (const change of [{ date: '2026-02-30' }, { attendees: 1.5 }, { start_minute: -1 }, { facilities: [42] }, { purpose: 'a'.repeat(501) }, { arbitrary: 'instruction' }]) {
    assert.equal(validRequest({ ...complete, ...change }), false);
    const { handler, calls } = fixture();
    const result = await handler(request({ body: JSON.stringify({ message: 'find rooms', current: { ...complete, ...change } }) }));
    assert.equal(result.status, 400);
    assert.equal(calls.length, 0);
  }
});

test('malformed JSON and oversized requests are rejected', async () => {
  for (const [body, expected] of [['{', 400], ['x'.repeat(16001), 413]]) {
    const { handler, calls } = fixture();
    assert.equal((await handler(request({ body }))).status, expected);
    assert.equal(calls.length, 0);
  }
});

test('valid extraction returns structured fields with no personal data sent to provider', async () => {
  const { handler, calls } = fixture();
  const result = await handler(request());
  assert.equal(result.status, 200);
  assert.deepEqual(await result.json(), { request: complete, question: null, mode: 'ai' });
  const provider = calls.at(-1);
  assert.ok(provider.url.endsWith('/gemini-3.5-flash-lite:generateContent'));
  assert.equal(provider.init.headers['x-goog-api-key'], settings.GEMINI_API_KEY);
  assert.equal(provider.url.includes(settings.GEMINI_API_KEY), false);
  const body = JSON.parse(provider.init.body);
  assert.equal(body.tools, undefined);
  assert.equal(body.generationConfig.responseMimeType, 'application/json');
  assert.match(body.systemInstruction.parts[0].text, /2026-11-30T12:00:00/);
  assert.equal(provider.init.body.includes(userId), false);
  assert.equal(provider.init.body.includes('test-user-token'), false);
  assert.equal(result.headers.get('cache-control'), 'no-store');
});

test('provider quota, errors and timeouts never retry another model or expose errors', async () => {
  for (const options of [{ providerStatus: 429 }, { providerStatus: 500 }, { providerThrow: true }]) {
    const { handler, calls } = fixture(options);
    const result = await handler(request());
    assert.equal(result.status, options.providerStatus === 429 ? 429 : 503);
    assert.equal((await result.text()).includes('secret'), false);
    assert.equal(calls.filter((call) => call.url.includes('googleapis')).length, 1);
  }
});

test('malformed, truncated and invented model responses cannot become results', async () => {
  for (const options of [
    { output: 'not json' }, { finishReason: 'MAX_TOKENS' },
    { output: JSON.stringify({ request: { ...complete, facilities: ['Invented equipment'] }, question: null }) },
    { output: JSON.stringify({ request: { ...complete, attendees: 0 }, question: null }) },
    { output: JSON.stringify({ request: complete, question: 'x'.repeat(501) }) },
  ]) {
    const { handler } = fixture(options);
    assert.equal((await handler(request())).status, 502);
  }
});

test('clarification is returned without fabricated availability', async () => {
  const { handler } = fixture({ output: JSON.stringify({ request: current, question: '几点开始？' }) });
  const result = await handler(request());
  assert.equal(result.status, 200);
  assert.equal((await result.json()).question, '几点开始？');
});

test('bounded recent messages support clarification without unbounded transcripts', async () => {
  const { handler, calls } = fixture();
  const result = await handler(request({ body: JSON.stringify({ message: 'afternoon', current, recent_messages: ['tomorrow 2 to 4 for 8 people'] }) }));
  assert.equal(result.status, 200);
  const body = JSON.parse(calls.at(-1).init.body);
  assert.deepEqual(JSON.parse(body.contents[0].parts[0].text).recent_messages, ['tomorrow 2 to 4 for 8 people']);
  for (const recent_messages of [Array(5).fill('hello'), ['x'.repeat(601)], [42]]) {
    const isolated = fixture();
    assert.equal((await isolated.handler(request({ body: JSON.stringify({ message: 'afternoon', current, recent_messages }) }))).status, 400);
    assert.equal(isolated.calls.length, 0);
  }
});

test('per-user throttle rejects the seventh request before provider access', async () => {
  const { handler, calls } = fixture();
  for (let i = 0; i < 6; i++) assert.equal((await handler(request())).status, 200);
  assert.equal((await handler(request())).status, 429);
  assert.equal(calls.filter((call) => call.url.includes('googleapis')).length, 6);
});
