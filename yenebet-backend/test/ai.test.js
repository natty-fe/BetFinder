import assert from 'node:assert/strict';
import { test } from 'node:test';

process.env.GEMINI_API_KEY = 'test-gemini';
process.env.GROQ_API_KEY = 'test-groq';
process.env.OPENROUTER_API_KEY = 'test-openrouter';
process.env.SUPABASE_URL ||= 'https://example.supabase.co';
process.env.SUPABASE_SERVICE_ROLE_KEY ||= 'test';
process.env.SUPABASE_JWT_SECRET ||= 'test';

const { aiChat } = await import('../src/services/ai.js');
const { ownerContext } = await import('../src/services/aiData.js');

const reply = (status, json, headers = {}) => new Response(JSON.stringify(json), { status, headers });
const openAi = (text) => reply(200, { choices: [{ message: { content: text } }] });
function mockFetch(handler) {
  const calls = [];
  globalThis.fetch = async (url, init) => { calls.push(new URL(url).host); return handler(String(url), init); };
  return calls;
}
const args = { system: 'sys', messages: [{ role: 'user', text: 'hi' }] };

test('a rate-limited provider hands over to the next and is skipped while cooling down', async () => {
  let calls = mockFetch((url) => (url.includes('googleapis') ? reply(429, { error: { message: 'quota' } }, { 'retry-after': '120' }) : openAi('from groq')));
  const first = await aiChat(args);
  assert.equal(first.provider, 'groq');
  assert.equal(first.text, 'from groq');
  assert.deepEqual(calls, ['generativelanguage.googleapis.com', 'api.groq.com']);
  calls = mockFetch(() => openAi('groq again'));
  const second = await aiChat(args);
  assert.equal(second.provider, 'groq');
  assert.equal(calls[0], 'api.groq.com', 'Gemini waits until its cooldown ends');
});

test('OpenRouter errors sent with HTTP 200 count as failures', async () => {
  mockFetch((url) => (url.includes('openrouter') ? reply(200, { error: { code: 502, message: 'upstream down' } }) : reply(503, {})));
  await assert.rejects(aiChat(args), (error) => error.code === 'ai_exhausted' && error.failures.length === 3);
});

test('owner context leaves out contact phone numbers and full names', () => {
  const text = ownerContext({
    listings: [{ id: 7, status: 'active', mode: 'rent', type: 'Apartment', title: 'Call 0911223344 now', area: 'Bole', price: 20000, bd: 2, size: 80 }],
    leads: [{ name: 'Dawit Bekele', phone: '0933445566', lid: 7, status: 'new' }],
    tenants: [{ name: 'Sara Tesfaye', phone: '0922334455', lid: 7, rent: 20000, due: Date.now() + 864e5, end: Date.now() + 30 * 864e5 }],
  });
  assert.ok(!text.includes('0933445566') && !text.includes('0922334455') && !text.includes('0911223344'));
  assert.ok(!text.includes('Bekele') && !text.includes('Tesfaye'));
  assert.ok(text.includes('Dawit') && text.includes('[phone]'));
});
