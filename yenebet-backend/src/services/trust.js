import crypto from 'node:crypto';
import { Buffer } from 'node:buffer';

import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { escapeTelegramHtml as esc, telegramCall, telegramConfigured } from './telegram.js';

/*
 * Trust and support:
 *  - Owner verification with a Fayda ID. Photos go to a PRIVATE bucket that only
 *    admins can open (through short-lived signed links). An admin approves or
 *    rejects; only an approval gives the verified badge.
 *  - "Contact the admin": one conversation per person with the admin team,
 *    from the website or the Telegram bot.
 */
const WEB = 'https://yenebet.vercel.app';
const BUCKET = 'verification';
const MAGIC = { 'image/jpeg': [0xff, 0xd8, 0xff], 'image/png': [0x89, 0x50, 0x4e, 0x47], 'image/webp': [0x52, 0x49, 0x46, 0x46] };
const missingTable = (error) => ['42703', '42P01', 'PGRST204', 'PGRST205'].includes(error?.code);
export function needsUpdateError() { const e = new Error('This needs the latest server update. Please try again later.'); e.status = 503; e.code = 'needs_migration'; return e; }

/* ---------- messages to people ---------- */
async function adminIds() {
  const { data } = await supabaseAdmin.from('profiles').select('id').eq('role', 'admin');
  return (data ?? []).map((a) => a.id);
}
async function telegramTo(userIds, html, buttons) {
  if (!telegramConfigured() || !userIds.length) return;
  const { data: links } = await supabaseAdmin.from('telegram_links').select('chat_id').eq('active', true).in('user_id', userIds);
  for (const link of links ?? []) {
    await telegramCall('sendMessage', { chat_id: link.chat_id, parse_mode: 'HTML', disable_web_page_preview: true, text: html, ...(buttons ? { reply_markup: { inline_keyboard: buttons } } : {}) }).catch(() => {});
  }
}
async function notifyAdmins(type, title, body, data = {}) {
  const ids = await adminIds();
  if (!ids.length) return;
  await supabaseAdmin.from('notifications').insert(ids.map((id) => ({ user_id: id, type, title, body: body.slice(0, 300), data: { route: 'admin', ...data }, dedupe_key: `${type}:${id}:${crypto.randomUUID()}` }))).then(() => {}, () => {});
  await telegramTo(ids, `<b>${esc(title)}</b>\n${esc(body.slice(0, 600))}`, [[{ text: '🛠 Open the admin console', url: `${WEB}/#admin` }]]);
}
async function notifyPerson(userId, type, title, body, route) {
  await supabaseAdmin.from('notifications').insert({ user_id: userId, type, title, body: body.slice(0, 300), data: { route }, dedupe_key: `${type}:${userId}:${crypto.randomUUID()}` }).then(() => {}, () => {});
  await telegramTo([userId], `<b>${esc(title)}</b>\n${esc(body.slice(0, 1500))}`, [[{ text: '🏠 Open Yenebet', url: `${WEB}/#${route}` }]]);
}

/* ---------- verification ---------- */
function imageFrom(dataUrl) {
  const m = /^data:(image\/(?:jpeg|png|webp));base64,([A-Za-z0-9+/=]+)$/.exec(String(dataUrl || ''));
  if (!m) return null;
  const buffer = Buffer.from(m[2], 'base64');
  if (!buffer.length || buffer.length > 3 * 1024 * 1024 || !MAGIC[m[1]].every((b, i) => buffer[i] === b)) return null;
  return { buffer, type: m[1], ext: m[1] === 'image/jpeg' ? 'jpg' : m[1].slice(6) };
}

export async function myVerification(userId) {
  const { data, error } = await supabaseAdmin.from('yenebet_verifications').select('id,status,note,created_at,reviewed_at').eq('user_id', userId).order('created_at', { ascending: false }).limit(1).maybeSingle();
  if (error) { if (missingTable(error)) return { status: 'none', available: false }; throw error; }
  const { data: owner } = await supabaseAdmin.from('yenebet_owner_states').select('idv:state->prof->idv').eq('user_id', userId).maybeSingle();
  if (owner?.idv === true) return { status: 'approved', available: true, at: data?.reviewed_at || null };
  if (!data) return { status: 'none', available: true };
  return { status: data.status === 'approved' ? 'none' : data.status, note: data.note || '', at: data.created_at, available: true };
}

/** files: { front, back?, selfie, ownership? } as data URLs */
export async function submitVerification(userId, { fayda, fullName, files }) {
  const current = await myVerification(userId);
  if (!current.available) throw needsUpdateError();
  if (current.status === 'pending') { const e = new Error('Your details are already being checked. We will tell you as soon as it is done.'); e.status = 409; throw e; }
  if (current.status === 'approved') { const e = new Error('Your account is already verified.'); e.status = 409; throw e; }
  const parts = {};
  for (const key of ['front', 'back', 'selfie', 'ownership']) {
    if (!files[key]) continue;
    const img = imageFrom(files[key]);
    if (!img) { const e = new Error('One of the photos could not be read. Use a JPEG or PNG photo under 3 MB.'); e.status = 400; throw e; }
    parts[key] = img;
  }
  if (!parts.front || !parts.selfie) { const e = new Error('Add a photo of the front of your Fayda ID and a selfie holding it.'); e.status = 400; throw e; }
  const folder = `${userId}/${Date.now()}`;
  const paths = {};
  for (const [key, img] of Object.entries(parts)) {
    const path = `${folder}/${key}.${img.ext}`;
    const { error } = await supabaseAdmin.storage.from(BUCKET).upload(path, img.buffer, { contentType: img.type, upsert: false });
    if (error) { if (/bucket/i.test(error.message || '')) throw needsUpdateError(); throw error; }
    paths[key] = path;
  }
  const { error } = await supabaseAdmin.from('yenebet_verifications').insert({ user_id: userId, fayda, full_name: fullName, files: paths, status: 'pending' });
  if (error) throw error;
  await notifyAdmins('admin_verification', 'New owner verification to check', `${fullName} sent their Fayda ID for verification.`);
  return myVerification(userId);
}

export async function listVerifications(status = 'pending') {
  const { data, error } = await supabaseAdmin.from('yenebet_verifications').select('*').eq('status', status).order('created_at', { ascending: status !== 'pending' }).limit(100);
  if (error) { if (missingTable(error)) return { items: [], needsMigration: true }; throw error; }
  const ids = [...new Set((data ?? []).map((v) => v.user_id))];
  const { data: people } = ids.length ? await supabaseAdmin.from('profiles').select('id,full_name,phone_number,contact_email,created_at').in('id', ids) : { data: [] };
  const who = new Map((people ?? []).map((p) => [p.id, p]));
  const items = [];
  for (const v of data ?? []) {
    const photos = {};
    for (const [key, path] of Object.entries(v.files || {})) {
      const { data: signed } = await supabaseAdmin.storage.from(BUCKET).createSignedUrl(path, 3600);
      if (signed?.signedUrl) photos[key] = signed.signedUrl;
    }
    const p = who.get(v.user_id) || {};
    items.push({ id: Number(v.id), userId: v.user_id, fayda: v.fayda, nameOnId: v.full_name, accountName: p.full_name || '', phone: p.phone_number || '', email: p.contact_email || '', joined: p.created_at || null, photos, status: v.status, note: v.note || '', created: v.created_at, reviewed: v.reviewed_at });
  }
  return { items };
}

export async function setOwnerVerified(userId, verified) {
  for (let attempt = 0; attempt < 4; attempt += 1) {
    const { data: record, error } = await supabaseAdmin.from('yenebet_owner_states').select('state,version').eq('user_id', userId).maybeSingle();
    if (error) throw error;
    if (!record) {
      const { error: insertError } = await supabaseAdmin.from('yenebet_owner_states').insert({ user_id: userId, state: { next: 100, listings: [], leads: [], tenants: [], notifs: [], prefs: {}, prof: { idv: verified } } });
      if (!insertError) return;
      if (insertError.code !== '23505') throw insertError;
      continue;
    }
    const state = { ...(record.state ?? {}), prof: { ...(record.state?.prof ?? {}), idv: verified } };
    const { data: written, error: writeError } = await supabaseAdmin.from('yenebet_owner_states').update({ state, version: record.version + 1 }).eq('user_id', userId).eq('version', record.version).select('user_id');
    if (writeError) throw writeError;
    if (written?.length) return;
  }
  throw new Error('The owner workspace kept changing. Please try again.');
}

export async function reviewVerification(id, adminId, { approve, note }) {
  const { data: v, error } = await supabaseAdmin.from('yenebet_verifications').select('*').eq('id', id).maybeSingle();
  if (error) throw error;
  if (!v) { const e = new Error('Verification not found.'); e.status = 404; throw e; }
  if (v.status !== 'pending') { const e = new Error('This one was already reviewed.'); e.status = 409; throw e; }
  const { error: updateError } = await supabaseAdmin.from('yenebet_verifications').update({ status: approve ? 'approved' : 'rejected', note: note || null, reviewed_at: new Date().toISOString(), reviewed_by: adminId }).eq('id', id);
  if (updateError) throw updateError;
  if (approve) {
    await setOwnerVerified(v.user_id, true);
    await notifyPerson(v.user_id, 'account_verified', 'Your account is verified ✓', 'Yenebet checked your Fayda ID. Renters and buyers now see the blue verified badge next to your name and your listings.', 'oprof');
  } else {
    await notifyPerson(v.user_id, 'verification_rejected', 'We could not verify your account yet', `${note || 'The photos or details did not match.'} You can send your details again from your profile.`, 'oprof');
  }
  return { userId: v.user_id };
}

/* ---------- contact the admin ---------- */
export async function supportThread(userId, { markRead = true } = {}) {
  const { data, error } = await supabaseAdmin.from('yenebet_support_messages').select('id,sender,body,created_at').eq('user_id', userId).order('created_at', { ascending: true }).limit(200);
  if (error) { if (missingTable(error)) return { items: [], available: false }; throw error; }
  if (markRead) await supabaseAdmin.from('yenebet_support_messages').update({ read_by_user: true }).eq('user_id', userId).eq('sender', 'admin').eq('read_by_user', false);
  return { available: true, items: (data ?? []).map((m) => ({ id: Number(m.id), from: m.sender, text: m.body, at: m.created_at })) };
}
const supportHits = new Map();
export async function supportSend(userId, text, { via = 'web' } = {}) {
  const now = Date.now();
  const hits = (supportHits.get(userId) || []).filter((t) => now - t < 600000);
  if (hits.length >= 15) { const e = new Error('You have sent a lot of messages. Please wait a few minutes; the team will read them.'); e.status = 429; throw e; }
  hits.push(now); supportHits.set(userId, hits);
  const body = String(text || '').trim().slice(0, 2000);
  if (body.length < 2) { const e = new Error('Write your message first.'); e.status = 400; throw e; }
  const { error } = await supabaseAdmin.from('yenebet_support_messages').insert({ user_id: userId, sender: 'user', body, via });
  if (error) { if (missingTable(error)) throw needsUpdateError(); throw error; }
  const { data: p } = await supabaseAdmin.from('profiles').select('full_name,role').eq('id', userId).maybeSingle();
  await notifyAdmins('admin_support', `Message from ${p?.full_name || 'a Yenebet user'}`, body, { supportUser: userId });
  return supportThread(userId, { markRead: false });
}
export async function supportInbox() {
  const { data, error } = await supabaseAdmin.from('yenebet_support_messages').select('user_id,sender,body,created_at,read_by_admin').order('created_at', { ascending: false }).limit(1000);
  if (error) { if (missingTable(error)) return { items: [], needsMigration: true }; throw error; }
  const threads = new Map();
  for (const m of data ?? []) {
    if (!threads.has(m.user_id)) threads.set(m.user_id, { userId: m.user_id, last: m.body, lastFrom: m.sender, at: m.created_at, unread: 0 });
    if (m.sender === 'user' && !m.read_by_admin) threads.get(m.user_id).unread += 1;
  }
  const ids = [...threads.keys()];
  const { data: people } = ids.length ? await supabaseAdmin.from('profiles').select('id,full_name,role,phone_number,contact_email').in('id', ids) : { data: [] };
  const who = new Map((people ?? []).map((p) => [p.id, p]));
  return { items: [...threads.values()].map((t) => ({ ...t, name: who.get(t.userId)?.full_name || 'Yenebet user', role: who.get(t.userId)?.role || '', phone: who.get(t.userId)?.phone_number || '', email: who.get(t.userId)?.contact_email || '' })) };
}
export async function supportAdminThread(userId) {
  await supabaseAdmin.from('yenebet_support_messages').update({ read_by_admin: true }).eq('user_id', userId).eq('sender', 'user').eq('read_by_admin', false);
  return supportThread(userId, { markRead: false });
}
/** Staff write to someone first. kind: 'message' or 'warning'. It lands in their "Contact the admin" conversation. */
export async function staffContact(userId, adminId, { kind, text }) {
  const clean = String(text || '').trim().slice(0, 2000);
  if (clean.length < 5) { const e = new Error('Write a little more so they know what to do.'); e.status = 400; throw e; }
  const body = kind === 'warning' ? `⚠️ Warning from the Yenebet team\n${clean}` : clean;
  const { error } = await supabaseAdmin.from('yenebet_support_messages').insert({ user_id: userId, sender: 'admin', admin_id: adminId, body, read_by_admin: true });
  if (error) { if (missingTable(error)) throw needsUpdateError(); throw error; }
  await notifyPerson(userId, kind === 'warning' ? 'staff_warning' : 'staff_message', kind === 'warning' ? '⚠️ Warning from the Yenebet team' : 'Message from the Yenebet team', clean, 'support');
  return supportThread(userId, { markRead: false });
}
export async function warningCount(userId) {
  const { count, error } = await supabaseAdmin.from('yenebet_admin_actions').select('id', { count: 'exact' }).eq('action', 'warn_user').eq('target_id', String(userId)).limit(1);
  return error ? 0 : count || 0;
}

export async function supportReply(userId, adminId, text) {
  const body = String(text || '').trim().slice(0, 2000);
  if (body.length < 1) { const e = new Error('Write a reply first.'); e.status = 400; throw e; }
  const { error } = await supabaseAdmin.from('yenebet_support_messages').insert({ user_id: userId, sender: 'admin', admin_id: adminId, body, read_by_admin: true });
  if (error) throw error;
  await notifyPerson(userId, 'support_reply', 'Reply from the Yenebet team', body, 'support');
  return supportThread(userId, { markRead: false });
}
export async function supportUnread(userId) {
  const { count, error } = await supabaseAdmin.from('yenebet_support_messages').select('id', { count: 'exact' }).eq('user_id', userId).eq('sender', 'admin').eq('read_by_user', false).limit(1);
  return error ? 0 : count || 0;
}
