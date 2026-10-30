import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { test } from 'node:test';

process.env.TELEGRAM_BOT_TOKEN = 'test-token';
process.env.TELEGRAM_BOT_USERNAME = 'YeneeBetbot';
process.env.TELEGRAM_WEBHOOK_SECRET = 'test-secret-1234567890';
process.env.SUPABASE_URL ||= 'https://example.supabase.co';
process.env.SUPABASE_SERVICE_ROLE_KEY ||= 'test';
process.env.SUPABASE_JWT_SECRET ||= 'test';

const { coverOf, listingCaption, handleTelegramUpdate, ensureTelegramSetup, NO_PHOTO } = await import('../src/services/telegramBot.js');
const { parseHomeQuery } = await import('../src/services/aiData.js');

/* a fake Telegram API that records every call */
function fakeTelegram(answers = {}) {
  const calls = [];
  globalThis.fetch = async (url, init) => {
    const method = String(url).split('/').pop();
    const body = JSON.parse(init.body || '{}');
    calls.push({ method, body });
    const result = answers[method] ?? { message_id: 1, chat: { id: body.chat_id } };
    return new Response(JSON.stringify({ ok: true, result }), { status: 200 });
  };
  return calls;
}

test('channel caption: price, place, rooms, bilingual line and hashtags; HTML is escaped', async () => {
  const text = await listingCaption({ id: 7, mode: 'rent', type: 'Apartment', title: 'Sunny <flat>', price: 15000, area: 'Meskel Sq', region: 'Addis Ababa', bd: 2, ba: 1, size: 80, furn: 'Furnished', amen: ['Water 24h'], utilities: true });
  assert.match(text, /🏠 <b>Sunny &lt;flat&gt;<\/b>/);
  assert.match(text, /ETB 15,000<\/b> \/ month/);
  assert.match(text, /🛏 2 bed  ·  🛁 1 bath  ·  📐 80 m²/);
  assert.match(text, /ለኪራይ · ብር 15,000 በወር/);
  assert.match(text, /#ForRent #Apartment #2Bedroom/);
});

test('channel caption for a rented listing says so and drops the hashtags', async () => {
  const text = await listingCaption({ id: 7, mode: 'rent', type: 'Apartment', title: 'Sunny flat', price: 15000, bd: 2 }, { closed: 'rented' });
  assert.match(text, /^<b>✅ RENTED<\/b> · no longer available/);
  assert.doesNotMatch(text, /#ForRent/);
});

test('search understands bedrooms, budget and place', () => {
  const want = parseHomeQuery('2 bedroom Bole under 20k', [{ sub: 'Bole', area: 'Bole Medhanialem', region: 'Addis Ababa' }, { sub: 'Kirkos' }]);
  assert.equal(want.bd, 2);
  assert.equal(want.max, 20000);
  assert.ok(want.places.includes('bole'));
  assert.equal(want.mode, undefined);
  const sale = parseHomeQuery('villa for sale in Adama max 5m', [{ sub: 'Adama', region: 'Oromia' }]);
  assert.equal(sale.mode, 'sale'); assert.equal(sale.type, 'Villa'); assert.equal(sale.max, 5e6);
});

test('setup keeps the webhook address, adds button taps, and sets the menu button and commands', async () => {
  const calls = fakeTelegram({ getWebhookInfo: { url: 'https://api.example/v1/telegram/webhook', allowed_updates: ['message'] } });
  await ensureTelegramSetup();
  const hook = calls.find((c) => c.method === 'setWebhook');
  assert.ok(hook, 'webhook updated to receive button taps');
  assert.equal(hook.body.url, 'https://api.example/v1/telegram/webhook');
  assert.deepEqual(hook.body.allowed_updates, ['message', 'callback_query']);
  assert.equal(hook.body.secret_token, 'test-secret-1234567890');
  const menu = calls.find((c) => c.method === 'setChatMenuButton');
  assert.equal(menu.body.menu_button.web_app.url, 'https://yenebet.vercel.app');
  assert.ok(calls.filter((c) => c.method === 'setMyCommands').length === 2, 'English and Amharic commands');
});

test('/start welcomes in Amharic with an Open Yenebet (Mini App) button', async () => {
  const calls = fakeTelegram({ getWebhookInfo: { url: 'https://api.example/v1/telegram/webhook', allowed_updates: ['message', 'callback_query'] } });
  await handleTelegramUpdate({ message: { chat: { id: 5, type: 'private' }, from: { language_code: 'am', first_name: '<Abebe>' }, text: '/start' } });
  const welcome = calls.find((c) => c.method === 'sendMessage');
  assert.ok(welcome, 'a welcome message was sent');
  assert.match(welcome.body.text, /ሰላም &lt;Abebe&gt;!/);
  assert.equal(welcome.body.reply_markup.inline_keyboard[0][0].web_app.url, 'https://yenebet.vercel.app');
});

test('a listing with no photo posts the site placeholder, never another home', () => {
  assert.equal(coverOf({ photoUrls: [] }), NO_PHOTO);
  assert.equal(coverOf({}), NO_PHOTO);
  assert.ok(NO_PHOTO.endsWith('/assets/img/photo-coming-soon.png'));
  assert.ok(existsSync(new URL('../../yenebet-app/yenebet-web/assets/img/photo-coming-soon.png', import.meta.url)));
});

test('a listing with photos still posts its own first photo', () => {
  assert.equal(coverOf({ photoUrls: ['https://example.test/a.jpg', 'https://example.test/b.jpg'] }), 'https://example.test/a.jpg');
  assert.equal(coverOf({ thumb: 'https://example.test/t.jpg' }), 'https://example.test/t.jpg');
});
