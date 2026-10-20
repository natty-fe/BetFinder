import 'dotenv/config';

const { TELEGRAM_BOT_TOKEN, TELEGRAM_WEBHOOK_SECRET, TELEGRAM_WEBHOOK_URL } = process.env;
if (!TELEGRAM_BOT_TOKEN || !TELEGRAM_WEBHOOK_SECRET || !TELEGRAM_WEBHOOK_URL) {
  throw new Error('Set TELEGRAM_BOT_TOKEN, TELEGRAM_WEBHOOK_SECRET, and TELEGRAM_WEBHOOK_URL before configuring the webhook.');
}

const response = await fetch(`https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/setWebhook`, {
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ url: TELEGRAM_WEBHOOK_URL, secret_token: TELEGRAM_WEBHOOK_SECRET, allowed_updates: ['message'] }),
  signal: AbortSignal.timeout(15000),
});
const result = await response.json().catch(() => null);
if (!response.ok || !result?.ok) throw new Error(`Telegram webhook setup failed (HTTP ${response.status}).`);
process.stdout.write('Telegram webhook configured.\n');
