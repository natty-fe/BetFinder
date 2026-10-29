import { clearTimeout, setTimeout } from 'node:timers';

import { env } from '../config/env.js';

// One chat interface over three providers. The first available provider in
// AI_PROVIDER_ORDER answers; when it is rate limited, out of quota, down or
// misconfigured, the next one is tried. A rate-limited provider is skipped
// until its cooldown ends (per server instance).

const TIMEOUT_MS = 25000;
const cooldownUntil = new Map();

const PROVIDERS = {
  gemini: {
    key: () => env.GEMINI_API_KEY,
    model: () => env.GEMINI_MODEL,
    async call({ system, messages, maxTokens }) {
      const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(env.GEMINI_MODEL)}:generateContent`;
      const body = {
        systemInstruction: { parts: [{ text: system }] },
        contents: messages.map((m) => ({ role: m.role === 'user' ? 'user' : 'model', parts: [{ text: m.text }] })),
        generationConfig: { temperature: 0.5, maxOutputTokens: maxTokens },
      };
      const json = await post(url, { 'x-goog-api-key': env.GEMINI_API_KEY }, body);
      const parts = json?.candidates?.[0]?.content?.parts ?? [];
      return parts.map((p) => p.text || '').join('').trim();
    },
  },
  groq: {
    key: () => env.GROQ_API_KEY,
    model: () => env.GROQ_MODEL,
    call: (args) => openAiCompatible('https://api.groq.com/openai/v1/chat/completions', env.GROQ_API_KEY, env.GROQ_MODEL, {}, args),
  },
  openrouter: {
    key: () => env.OPENROUTER_API_KEY,
    model: () => env.OPENROUTER_MODEL,
    call: (args) => openAiCompatible('https://openrouter.ai/api/v1/chat/completions', env.OPENROUTER_API_KEY, env.OPENROUTER_MODEL, {
      'HTTP-Referer': env.YENEBET_WEB_ORIGIN || 'https://yenebet.vercel.app',
      'X-Title': 'Yenebet',
    }, args),
  },
};

async function openAiCompatible(url, key, model, headers, { system, messages, maxTokens }) {
  const body = {
    model,
    temperature: 0.5,
    max_tokens: maxTokens,
    messages: [{ role: 'system', content: system }, ...messages.map((m) => ({ role: m.role === 'user' ? 'user' : 'assistant', content: m.text }))],
  };
  const json = await post(url, { Authorization: `Bearer ${key}`, ...headers }, body);
  return String(json?.choices?.[0]?.message?.content ?? '').trim();
}

async function post(url, headers, body) {
  const controller = new globalThis.AbortController();
  const timer = setTimeout(() => controller.abort(), TIMEOUT_MS);
  try {
    const response = await fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json', ...headers }, body: JSON.stringify(body), signal: controller.signal });
    const json = await response.json().catch(() => null);
    if (!response.ok) {
      const error = new Error(`AI provider HTTP ${response.status}`);
      error.status = response.status;
      error.retryAfter = Number(response.headers.get('retry-after')) || 0;
      // Error bodies can echo the request; keep only a short provider message.
      error.detail = String(json?.error?.message ?? '').slice(0, 200);
      throw error;
    }
    // OpenRouter can answer 200 with an error object when its upstream fails.
    if (json?.error) {
      const error = new Error('AI provider error');
      error.status = Number(json.error.code) || 502;
      error.detail = String(json.error.message ?? '').slice(0, 200);
      throw error;
    }
    return json;
  } finally {
    clearTimeout(timer);
  }
}

export function aiConfigured() {
  return providerOrder().length > 0;
}

function providerOrder() {
  return env.AI_PROVIDER_ORDER.split(',').map((name) => name.trim().toLowerCase())
    .filter((name, index, all) => PROVIDERS[name] && PROVIDERS[name].key() && all.indexOf(name) === index);
}

/** Returns { text, provider, model }. Throws an error with code 'ai_exhausted' when every provider failed. */
export async function aiChat({ system, messages, maxTokens = 900 }) {
  const failures = [];
  const now = Date.now();
  const order = providerOrder();
  // Providers in cooldown go last instead of being dropped, so a stale cooldown never blocks everything.
  const ready = order.filter((name) => (cooldownUntil.get(name) || 0) <= now);
  const cooling = order.filter((name) => (cooldownUntil.get(name) || 0) > now);
  for (const name of [...ready, ...cooling]) {
    const provider = PROVIDERS[name];
    try {
      const text = await provider.call({ system, messages, maxTokens });
      if (!text) throw Object.assign(new Error('Empty answer'), { status: 502 });
      cooldownUntil.delete(name);
      return { text, provider: name, model: provider.model() };
    } catch (error) {
      const status = error.status || (error.name === 'AbortError' ? 504 : 0);
      // 429 = rate limit / quota. 401/403 = bad or exhausted key. Both wait longer before the next try.
      const pause = status === 429 ? Math.max(60, error.retryAfter || 0) : [401, 402, 403].includes(status) ? 600 : status >= 500 || !status ? 30 : 0;
      if (pause) cooldownUntil.set(name, Date.now() + pause * 1000);
      failures.push({ provider: name, status, detail: error.detail || error.message });
    }
  }
  console.error('[yenebet] every AI provider failed', failures);
  const error = new Error('The AI assistant is busy right now. Please try again in a minute.');
  error.code = 'ai_exhausted';
  error.failures = failures;
  throw error;
}
