import crypto from 'node:crypto';
import { Buffer } from 'node:buffer';

import { env } from '../config/env.js';

const CHAPA_API = 'https://api.chapa.co/v1';

export function chapaConfigured() {
  return Boolean(env.CHAPA_SECRET_KEY && env.YENEBET_API_ORIGIN);
}

async function chapaRequest(method, path, body) {
  const response = await fetch(`${CHAPA_API}${path}`, {
    method,
    headers: { Authorization: `Bearer ${env.CHAPA_SECRET_KEY}`, 'Content-Type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined,
  });
  const json = await response.json().catch(() => null);
  if (!response.ok) {
    const error = new Error(`Chapa request failed (${response.status}).`);
    error.status = response.status;
    error.detail = typeof json?.message === 'string' ? json.message : JSON.stringify(json?.message ?? '').slice(0, 300);
    throw error;
  }
  return json;
}

/** Starts a hosted checkout and returns the URL the renter is sent to. */
export async function chapaInitialize({ amount, txRef, email, firstName, lastName, phone, title, description, returnUrl }) {
  const payload = {
    amount: amount.toFixed(2),
    currency: 'ETB',
    tx_ref: txRef,
    callback_url: `${env.YENEBET_API_ORIGIN.replace(/\/$/, '')}/v1/payments/chapa/callback`,
    return_url: returnUrl,
    customization: { title: title.slice(0, 16), description: description.replace(/[^A-Za-z0-9 ._-]/g, ' ').slice(0, 50) },
  };
  if (email) payload.email = email;
  if (firstName) payload.first_name = firstName;
  if (lastName) payload.last_name = lastName;
  if (phone) payload.phone_number = phone;
  const json = await chapaRequest('POST', '/transaction/initialize', payload);
  const url = json?.data?.checkout_url;
  if (!url) throw new Error('Chapa did not return a checkout URL.');
  return url;
}

/** Asks Chapa directly whether a transaction succeeded. Never trust a callback alone. */
export async function chapaVerify(txRef) {
  const json = await chapaRequest('GET', `/transaction/verify/${encodeURIComponent(txRef)}`);
  const data = json?.data ?? {};
  return {
    paid: json?.status === 'success' && data.status === 'success',
    amount: Number(data.amount),
    currency: data.currency,
    reference: data.reference || null,
  };
}

/** Chapa signs webhooks with HMAC-SHA256 of the body using the dashboard secret hash. */
export function chapaSignatureValid(rawBody, signatures) {
  if (!env.CHAPA_WEBHOOK_SECRET) return false;
  const expected = crypto.createHmac('sha256', env.CHAPA_WEBHOOK_SECRET).update(rawBody).digest('hex');
  return signatures.filter(Boolean).some((value) => {
    const supplied = String(value);
    return supplied.length === expected.length && crypto.timingSafeEqual(Buffer.from(supplied), Buffer.from(expected));
  });
}
