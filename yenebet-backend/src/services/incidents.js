import crypto from 'node:crypto';

import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { escapeTelegramHtml as esc, telegramCall, telegramConfigured } from './telegram.js';

/*
 * Something broke (a server error, a Telegram post that failed, an error a
 * person saw in the app). The same problem is grouped under one fingerprint so
 * it is counted, not repeated. Admins are told the first time, and again only
 * when it keeps happening (3, 10, 50 times) or comes back after 6 quiet hours.
 * Works without the table too (alerts only, at most once an hour per problem).
 */
const WEB = 'https://yenebet.vercel.app';
const HOUR = 3600000;
const ALERT_AT = new Set([1, 3, 10, 50, 200]);
const memory = new Map();
const missingTable = (error) => ['42703', '42P01', 'PGRST204', 'PGRST205'].includes(error?.code);

/** "Could not save listing 125" and "Could not save listing 126" are the same problem. */
export function fingerprintOf(area, text) {
  const norm = String(text || '').toLowerCase().replace(/[0-9a-f]{8}-[0-9a-f-]{27,}/g, '#').replace(/\d+/g, '#').replace(/\s+/g, ' ').trim().slice(0, 160);
  return crypto.createHash('sha1').update(`${area}|${norm}`).digest('hex').slice(0, 24);
}

async function alertAdmins(row) {
  const { data: admins } = await supabaseAdmin.from('profiles').select('id').eq('role', 'admin');
  const ids = (admins ?? []).map((a) => a.id);
  if (!ids.length) return;
  const head = row.count > 1 ? `Problem keeps happening (${row.count} times)` : 'Something is not working';
  const body = `${row.area}: ${row.message}`;
  await supabaseAdmin.from('notifications').insert(ids.map((id) => ({ user_id: id, type: 'admin_incident', title: head, body: body.slice(0, 300), data: { route: 'admin', incident: row.fingerprint }, dedupe_key: `incident:${id}:${row.fingerprint}:${row.count}` }))).then(() => {}, () => {});
  if (!telegramConfigured()) return;
  const { data: links } = await supabaseAdmin.from('telegram_links').select('chat_id').eq('active', true).in('user_id', ids);
  for (const link of links ?? []) {
    await telegramCall('sendMessage', {
      chat_id: link.chat_id, parse_mode: 'HTML', disable_web_page_preview: true,
      text: `🚨 <b>${esc(head)}</b>\n<b>${esc(row.area)}</b>: ${esc(row.message)}${row.users > 1 ? `\nSeen by ${row.users} people` : ''}`,
      reply_markup: { inline_keyboard: [[{ text: '🛠 Open the admin console', url: `${WEB}/#admin` }]] },
    }).catch(() => {});
  }
}

/**
 * area: where it happened ("api", "telegram", "web: onew" ...); message: short, no secrets.
 * Never throws: reporting a problem must not cause another one.
 */
export async function recordIncident({ area, message, userId = null, detail = {}, alert = true }) {
  try {
    const msg = String(message || 'Unknown error').replace(/\s+/g, ' ').trim().slice(0, 300);
    const fp = fingerprintOf(area, msg);
    const now = Date.now();
    const { data: existing, error: readError } = await supabaseAdmin.from('yenebet_incidents').select('*').eq('fingerprint', fp).maybeSingle();
    if (readError) {
      if (!missingTable(readError)) throw readError;
      // no table yet: alert at most once an hour per problem
      const last = memory.get(fp) || 0;
      if (alert && now - last > HOUR) { memory.set(fp, now); await alertAdmins({ fingerprint: fp, area, message: msg, count: 1, users: 1 }); }
      return;
    }
    let row;
    if (!existing) {
      const { data, error } = await supabaseAdmin.from('yenebet_incidents').insert({ fingerprint: fp, area, message: msg, detail, count: 1, user_ids: userId ? [userId] : [], last_user_id: userId }).select('*').single();
      if (error) { if (error.code === '23505') return recordIncident({ area, message, userId, detail, alert }); throw error; }
      row = data;
    } else {
      const reopened = Boolean(existing.resolved_at);
      const users = new Set(existing.user_ids || []); if (userId) users.add(userId);
      const { data, error } = await supabaseAdmin.from('yenebet_incidents').update({
        count: reopened ? 1 : existing.count + 1, last_seen: new Date(now).toISOString(), message: msg, detail,
        user_ids: [...users].slice(-50), last_user_id: userId || existing.last_user_id,
        ...(reopened ? { resolved_at: null, resolved_by: null, first_seen: new Date(now).toISOString() } : {}),
      }).eq('id', existing.id).select('*').single();
      if (error) throw error;
      row = data;
    }
    const quietFor = row.last_alert_at ? now - Date.parse(row.last_alert_at) : Infinity;
    if (alert && (ALERT_AT.has(row.count) || quietFor > 6 * HOUR)) {
      await supabaseAdmin.from('yenebet_incidents').update({ last_alert_at: new Date(now).toISOString() }).eq('id', row.id);
      await alertAdmins({ ...row, users: (row.user_ids || []).length });
    }
  } catch (error) {
    console.error('[incidents] could not record', { message: error?.message });
  }
}

export async function openIncidents(limit = 100) {
  const { data, error } = await supabaseAdmin.from('yenebet_incidents').select('*').is('resolved_at', null).order('last_seen', { ascending: false }).limit(limit);
  if (error) { if (missingTable(error)) return { items: [], needsMigration: true }; throw error; }
  return { items: data ?? [] };
}
export async function resolveIncident(id, adminId) {
  const { error } = await supabaseAdmin.from('yenebet_incidents').update({ resolved_at: new Date().toISOString(), resolved_by: adminId }).eq('id', id);
  if (error) throw error;
}
