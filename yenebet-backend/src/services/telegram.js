import { env } from '../config/env.js';

export function telegramConfigured() {
  return Boolean(env.TELEGRAM_BOT_TOKEN);
}

export async function telegramCall(method, payload) {
  if (!env.TELEGRAM_BOT_TOKEN) throw new Error('Telegram is not configured.');
  const response = await fetch(`https://api.telegram.org/bot${env.TELEGRAM_BOT_TOKEN}/${method}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(payload),
    signal: globalThis.AbortSignal.timeout(10000),
  });
  const body = await response.json().catch(() => null);
  if (!response.ok || !body?.ok) {
    const error = new Error('Telegram delivery failed.');
    error.status = response.status;
    throw error;
  }
  return body.result;
}

export async function telegramSendMessage(chatId, text, options = {}) {
  return telegramCall('sendMessage', { chat_id: chatId, text, ...options });
}

export function escapeTelegramHtml(value) {
  return String(value ?? '').replace(/[&<>]/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' })[char]);
}
