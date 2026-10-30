import crypto from 'node:crypto';

import { Router } from 'express';
import { z } from 'zod';

import { env } from '../config/env.js';
import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { aiConfigured } from '../services/ai.js';
import { telegramCall, telegramConfigured } from '../services/telegram.js';
import { openIncidents, resolveIncident } from '../services/incidents.js';
import { listVerifications, reviewVerification, setOwnerVerified, supportAdminThread, supportInbox, supportReply } from '../services/trust.js';
import { getPolicy, POLICY_KEYS, savePolicy } from '../services/siteContent.js';
import { publishListing, syncListingPosts, telegramToUser } from '../services/telegramBot.js';

/*
 * Admin console API. Mounted behind authenticate + requireRole('admin') in app.js.
 * Every change an admin makes is written to yenebet_admin_actions.
 */
export const adminRouter = Router();

const DAY = 86400000;
const PUBLIC = ['active', 'reserved'];
const iso = (ms) => new Date(ms).toISOString();
const fail = (res, status, message, code) => res.status(status).json({ message, ...(code ? { code } : {}) });
function parse(schema, value, res) {
  const r = schema.safeParse(value);
  if (!r.success) { fail(res, 400, r.error.issues.map((i) => i.message).join('; '), 'validation'); return null; }
  return r.data;
}
const missingColumn = (error) => ['42703', '42P01', 'PGRST204', 'PGRST205'].includes(error?.code);
// header-only (head: true) requests come back without error details, so fetch one row instead
async function count(query) {
  const { count: n, error } = await query.limit(1);
  if (error) { if (missingColumn(error)) return null; throw error; }
  return n ?? 0;
}
async function logAction(req, action, targetType, targetId, details = {}) {
  const { error } = await supabaseAdmin.from('yenebet_admin_actions').insert({ admin_id: req.user.id, action, target_type: targetType, target_id: targetId == null ? null : String(targetId), details });
  if (error && !missingColumn(error)) console.error('[admin] action log failed', { code: error.code });
}
async function notify(userId, { type, title, body, data = {} }) {
  const { error } = await supabaseAdmin.from('notifications').insert({ user_id: userId, type, title, body, data, dedupe_key: `${type}:${userId}:${crypto.randomUUID()}` });
  if (error) console.error('[admin] notification failed', { code: error.code });
  await telegramToUser(userId, `<b>${title.replace(/[<>&]/g, '')}</b>\n${body.replace(/[<>&]/g, '')}`).catch(() => {});
}
async function names(ids) {
  const list = [...new Set(ids.filter(Boolean))];
  if (!list.length) return new Map();
  const { data, error } = await supabaseAdmin.from('profiles').select('id,full_name,contact_email,phone_number').in('id', list);
  if (error) throw error;
  return new Map((data ?? []).map((p) => [p.id, p]));
}
const titleOf = (row) => row?.state?.title || `Listing #${row?.id}`;

/* the owner's workspace is the source of truth for their listings: change it there too */
async function editOwnerListing(ownerId, listingId, change) {
  for (let attempt = 0; attempt < 4; attempt += 1) {
    const { data: record, error } = await supabaseAdmin.from('yenebet_owner_states').select('*').eq('user_id', ownerId).maybeSingle();
    if (error) throw error;
    if (!record) return;
    const state = { ...(record.state ?? {}) };
    const listings = Array.isArray(state.listings) ? state.listings.map((l) => ({ ...l })) : [];
    const i = listings.findIndex((l) => Number(l.id) === Number(listingId));
    if (i < 0) return;
    if (change === 'remove') listings.splice(i, 1); else Object.assign(listings[i], change);
    const { data: written, error: writeError } = await supabaseAdmin.from('yenebet_owner_states').update({ state: { ...state, listings }, version: record.version + 1 }).eq('user_id', ownerId).eq('version', record.version).select('user_id');
    if (writeError) throw writeError;
    if (written?.length) return;
  }
  throw new Error('The owner workspace kept changing; try again.');
}
async function listingRow(id) {
  const { data, error } = await supabaseAdmin.from('yenebet_listings').select('*').eq('id', id).maybeSingle();
  if (error) throw error;
  return data;
}
/* hide / restore / delete one listing, keeping the row, the owner workspace and the Telegram post in step */
async function moderateListing(row, action, reason) {
  const state = { ...(row.state ?? {}) };
  if (action === 'hide') {
    Object.assign(state, { adminHidden: true, adminReason: reason || 'Hidden by Yenebet' });
    const { error } = await supabaseAdmin.from('yenebet_listings').update({ state, public_status: false }).eq('id', row.id);
    if (error) throw error;
    await editOwnerListing(row.owner_id, row.id, { adminHidden: true, adminReason: state.adminReason });
  } else if (action === 'restore') {
    delete state.adminHidden; delete state.adminReason;
    const { error } = await supabaseAdmin.from('yenebet_listings').update({ state, public_status: PUBLIC.includes(state.status), deleted_at: null }).eq('id', row.id);
    if (error) throw error;
    await editOwnerListing(row.owner_id, row.id, { adminHidden: false, adminReason: '' });
  } else if (action === 'delete') {
    const { error } = await supabaseAdmin.from('yenebet_listings').update({ public_status: false, deleted_at: new Date().toISOString() }).eq('id', row.id);
    if (error) throw error;
    await editOwnerListing(row.owner_id, row.id, 'remove');
  }
  const fresh = await listingRow(row.id);
  if (fresh) await syncListingPosts([fresh]).catch(() => {});
}
async function resolveReports(listingId, adminId, resolution) {
  const { error } = await supabaseAdmin.from('yenebet_listing_reports').update({ resolved_at: new Date().toISOString(), resolved_by: adminId, resolution }).eq('listing_id', listingId).is('resolved_at', null);
  if (error && !missingColumn(error)) throw error;
}

/* ---------- overview ---------- */
adminRouter.get('/overview', async (req, res, next) => {
  try {
    const now = Date.now();
    const [users, users7, owners, listings, live, listings7, leads7, viewings, messages7, openReports] = await Promise.all([
      count(supabaseAdmin.from('profiles').select('id', { count: 'exact' })),
      count(supabaseAdmin.from('profiles').select('id', { count: 'exact' }).gte('created_at', iso(now - 7 * DAY))),
      count(supabaseAdmin.from('profiles').select('id', { count: 'exact' }).in('role', ['owner', 'admin'])),
      count(supabaseAdmin.from('yenebet_listings').select('id', { count: 'exact' }).is('deleted_at', null)),
      count(supabaseAdmin.from('yenebet_listings').select('id', { count: 'exact' }).eq('public_status', true)),
      count(supabaseAdmin.from('yenebet_listings').select('id', { count: 'exact' }).gte('created_at', iso(now - 7 * DAY))),
      count(supabaseAdmin.from('yenebet_leads').select('id', { count: 'exact' }).gte('created_at', iso(now - 7 * DAY))),
      count(supabaseAdmin.from('yenebet_viewings').select('id', { count: 'exact' }).gte('scheduled_at', iso(now)).in('status', ['requested', 'confirmed'])),
      count(supabaseAdmin.from('yenebet_chat_messages').select('id', { count: 'exact' }).gte('created_at', iso(now - 7 * DAY))),
      count(supabaseAdmin.from('yenebet_listing_reports').select('id', { count: 'exact' }).is('resolved_at', null)),
    ]);
    const recentUsers = await supabaseAdmin.from('profiles').select('id,full_name,role,created_at').order('created_at', { ascending: false }).limit(6);
    const recentListings = await supabaseAdmin.from('yenebet_listings').select('id,owner_id,state,public_status,created_at').order('created_at', { ascending: false }).limit(6);
    const owner = await names((recentListings.data ?? []).map((r) => r.owner_id));
    res.json({
      stats: {
        users, users7, owners, listings, live, listings7, leads7, viewings, messages7, openReports,
      },
      health: await health(),
      recentUsers: (recentUsers.data ?? []).map((u) => ({ id: u.id, name: u.full_name || 'No name', role: u.role, created: u.created_at })),
      recentListings: (recentListings.data ?? []).map((r) => ({ id: Number(r.id), title: titleOf(r), owner: owner.get(r.owner_id)?.full_name || 'Owner', live: r.public_status, created: r.created_at })),
    });
  } catch (error) { next(error); }
});
async function health() {
  const out = {
    ai: aiConfigured(), telegram: telegramConfigured(),
    email: Boolean(env.BREVO_API_KEY && env.BREVO_SENDER_EMAIL), dailyJob: Boolean(env.CRON_SECRET),
    googleSignIn: Boolean(env.GOOGLE_OAUTH_ENABLED && env.SUPABASE_ANON_KEY),
    migrations: true, telegramWebhook: null,
  };
  const probe = await supabaseAdmin.from('yenebet_admin_actions').select('id').limit(1);
  const probe2 = await supabaseAdmin.from('yenebet_telegram_alerts').select('id').limit(1);
  const probe3 = await supabaseAdmin.from('yenebet_incidents').select('id').limit(1);
  const probe4 = await supabaseAdmin.from('yenebet_support_messages').select('id').limit(1);
  if (missingColumn(probe.error) || missingColumn(probe2.error) || missingColumn(probe3.error) || missingColumn(probe4.error)) out.migrations = false;
  if (out.telegram) {
    try {
      const info = await telegramCall('getWebhookInfo', {});
      out.telegramWebhook = { set: Boolean(info.url), pending: info.pending_update_count || 0, lastError: info.last_error_message || null, lastErrorAt: info.last_error_date ? info.last_error_date * 1000 : null };
    } catch { out.telegramWebhook = { set: false, pending: 0, lastError: 'Could not reach Telegram', lastErrorAt: Date.now() }; }
  }
  return out;
}

/* ---------- issues: everything that needs an admin, found automatically ---------- */
const PHONE = /(\+?251|\b0)\s*[79](?:[\s-]?\d){8}\b|t\.me\/|@[a-z0-9_]{5,}|whats\s*app|telegram/i;
adminRouter.get('/issues', async (req, res, next) => {
  try {
    const issues = [];
    const push = (i) => issues.push(i);
    const now = Date.now();
    const { data: rows, error } = await supabaseAdmin.from('yenebet_listings').select('id,owner_id,state,public_status,created_at').is('deleted_at', null).limit(3000);
    if (error) throw error;
    const byId = new Map((rows ?? []).map((r) => [Number(r.id), r]));
    const ownerNames = await names((rows ?? []).map((r) => r.owner_id));
    const who = (r) => ownerNames.get(r.owner_id)?.full_name || 'Owner';
    // reports
    let reports = await supabaseAdmin.from('yenebet_listing_reports').select('id,listing_id,reason,created_at').is('resolved_at', null).order('created_at', { ascending: false }).limit(500);
    if (missingColumn(reports.error)) reports = await supabaseAdmin.from('yenebet_listing_reports').select('id,listing_id,reason,created_at').order('created_at', { ascending: false }).limit(500);
    if (reports.error) throw reports.error;
    const grouped = new Map();
    for (const r of reports.data ?? []) { const g = grouped.get(r.listing_id) || []; g.push(r); grouped.set(r.listing_id, g); }
    for (const [lid, list] of grouped) {
      const row = byId.get(Number(lid));
      push({ id: `report:${lid}`, kind: 'report', severity: list.length >= 3 ? 'high' : 'medium', title: `“${row ? titleOf(row) : `Listing #${lid}`}” was reported ${list.length} time${list.length === 1 ? '' : 's'}`,
        detail: [...new Set(list.map((r) => r.reason))].slice(0, 3).join(' · '), listingId: Number(lid), owner: row ? who(row) : '', actions: ['open', 'hide', 'dismiss'] });
    }
    // telegram channel posts that failed
    const posts = await supabaseAdmin.from('yenebet_telegram_web_listing_posts').select('listing_id,last_error,created_at').eq('status', 'failed').limit(100);
    for (const p of posts.error ? [] : posts.data ?? []) {
      const row = byId.get(Number(p.listing_id));
      push({ id: `post:${p.listing_id}`, kind: 'telegram', severity: 'low', title: `Telegram channel post failed for “${row ? titleOf(row) : `#${p.listing_id}`}”`, detail: p.last_error || 'Unknown error', listingId: Number(p.listing_id), actions: ['retry_post', 'open'] });
    }
    // listing quality and rule breaking
    const seen = new Map();
    for (const r of rows ?? []) {
      const s = r.state ?? {};
      if (!r.public_status) continue;
      const text = `${s.title || ''} ${s.desc || ''}`;
      if (PHONE.test(text)) push({ id: `contact:${r.id}`, kind: 'contact', severity: 'medium', title: `Contact details written into “${titleOf(r)}”`, detail: 'Phone numbers or usernames in the text let people bypass Yenebet chat.', listingId: Number(r.id), owner: who(r), actions: ['open', 'hide'] });
      const price = Number(s.price) || 0;
      const odd = s.mode === 'sale' ? price && (price < 50000 || price > 2e9) : price && (price < 500 || price > 2e6);
      if (odd) push({ id: `price:${r.id}`, kind: 'price', severity: 'low', title: `Unusual price on “${titleOf(r)}”`, detail: `ETB ${price.toLocaleString('en-US')}${s.mode === 'sale' ? '' : ' / month'}`, listingId: Number(r.id), owner: who(r), actions: ['open', 'hide'] });
      if (!(Number(s.photos) > 0) && !s.thumb) push({ id: `photo:${r.id}`, kind: 'quality', severity: 'low', title: `“${titleOf(r)}” is live without photos`, detail: who(r), listingId: Number(r.id), owner: who(r), actions: ['open'] });
      const key = `${r.owner_id}|${String(s.title || '').trim().toLowerCase()}`;
      if (s.title) { if (seen.has(key)) push({ id: `dup:${r.id}`, kind: 'duplicate', severity: 'low', title: `Possible duplicate: “${titleOf(r)}”`, detail: `Same owner and title as listing #${seen.get(key)}`, listingId: Number(r.id), owner: who(r), actions: ['open', 'delete'] }); else seen.set(key, r.id); }
    }
    // system
    const h = await health();
    const inc = await openIncidents(50).catch(() => ({ items: [] }));
    for (const i of inc.items) {
      push({ id: `inc:${i.id}`, kind: 'incident', severity: i.count >= 10 ? 'high' : i.count >= 3 ? 'medium' : 'low', incidentId: Number(i.id),
        title: `${i.area}: ${i.message}`.slice(0, 160),
        detail: `Happened ${i.count} ${i.count === 1 ? 'time' : 'times'}${(i.user_ids || []).length > 1 ? ` to ${i.user_ids.length} people` : ''}, last ${new Date(i.last_seen).toLocaleString('en-GB', { timeZone: 'Africa/Addis_Ababa' })}`,
        actions: ['resolve_incident'] });
    }
    if (!h.migrations) push({ id: 'sys:migrations', kind: 'system', severity: 'high', title: 'Database updates not applied', detail: 'Run "supabase db push" in yenebet-app to enable alerts, reports and the admin log.', actions: [] });
    if (!h.ai) push({ id: 'sys:ai', kind: 'system', severity: 'medium', title: 'AI assistant is off', detail: 'Add GEMINI_API_KEY, GROQ_API_KEY and OPENROUTER_API_KEY in Vercel.', actions: [] });
    if (!h.dailyJob) push({ id: 'sys:cron', kind: 'system', severity: 'medium', title: 'Daily reminders are off', detail: 'Add CRON_SECRET in Vercel so rent and contract reminders are sent.', actions: [] });
    if (h.telegramWebhook?.lastError && h.telegramWebhook.lastErrorAt > now - DAY) push({ id: 'sys:tg', kind: 'system', severity: 'medium', title: 'Telegram bot had errors today', detail: h.telegramWebhook.lastError, actions: [] });
    const rank = { high: 0, medium: 1, low: 2 };
    issues.sort((a, b) => rank[a.severity] - rank[b.severity]);
    res.json({ items: issues });
  } catch (error) { next(error); }
});

/* ---------- users ---------- */
adminRouter.get('/users', async (req, res, next) => {
  try {
    const q = String(req.query.q || '').trim().replace(/[%,()]/g, ' ').slice(0, 80);
    const filter = String(req.query.filter || 'all');
    let query = supabaseAdmin.from('profiles').select('id,full_name,role,active_role,phone_number,contact_email,created_at,avatar_url').order('created_at', { ascending: false }).limit(100);
    if (q) query = query.or(`full_name.ilike.%${q}%,contact_email.ilike.%${q}%,phone_number.ilike.%${q}%`);
    if (filter === 'owners') query = query.in('role', ['owner', 'admin']);
    if (filter === 'admins') query = query.eq('role', 'admin');
    const { data, error } = await query;
    if (error) throw error;
    const ids = (data ?? []).map((p) => p.id);
    const [auth, listingRows, states] = await Promise.all([
      supabaseAdmin.auth.admin.listUsers({ page: 1, perPage: 1000 }),
      ids.length ? supabaseAdmin.from('yenebet_listings').select('owner_id,public_status').in('owner_id', ids).is('deleted_at', null) : { data: [] },
      ids.length ? supabaseAdmin.from('yenebet_owner_states').select('user_id,state').in('user_id', ids) : { data: [] },
    ]);
    const au = new Map((auth.data?.users ?? []).map((u) => [u.id, u]));
    const counts = new Map(); for (const r of listingRows.data ?? []) { const c = counts.get(r.owner_id) || { all: 0, live: 0 }; c.all += 1; if (r.public_status) c.live += 1; counts.set(r.owner_id, c); }
    const verified = new Map((states.data ?? []).map((s) => [s.user_id, Boolean(s.state?.prof?.idv)]));
    let items = (data ?? []).map((p) => {
      const a = au.get(p.id);
      const banned = a?.banned_until && Date.parse(a.banned_until) > Date.now();
      return { id: p.id, name: p.full_name || 'No name', email: p.contact_email || a?.email || '', phone: p.phone_number || '', role: p.role, mode: p.active_role, created: p.created_at,
        lastSeen: a?.last_sign_in_at || null, providers: a?.app_metadata?.providers || [], suspended: Boolean(banned), suspendedUntil: banned && Date.parse(a.banned_until) - Date.now() < 50 * 365 * 86400000 ? a.banned_until : null, verified: verified.get(p.id) || false, listings: counts.get(p.id) || { all: 0, live: 0 }, self: p.id === req.user.id };
    });
    if (filter === 'suspended') items = items.filter((u) => u.suspended);
    res.json({ items });
  } catch (error) { next(error); }
});
adminRouter.post('/users/:id/verify', async (req, res, next) => {
  try {
    const body = parse(z.object({ verified: z.boolean() }), req.body, res); if (!body) return;
    await setOwnerVerified(req.params.id, body.verified);
    if (body.verified) await notify(req.params.id, { type: 'account_verified', title: 'You are a verified owner', body: 'Yenebet checked your details. Renters now see a verified badge next to your listings.' });
    await logAction(req, body.verified ? 'verify_owner' : 'unverify_owner', 'user', req.params.id);
    res.json({ ok: true });
  } catch (error) { next(error); }
});
adminRouter.post('/users/:id/suspend', async (req, res, next) => {
  try {
    const body = parse(z.object({ suspended: z.boolean(), reason: z.string().trim().max(300).optional(), hours: z.number().int().min(1).max(8760).nullable().optional() }), req.body, res); if (!body) return;
    if (req.params.id === req.user.id) return fail(res, 400, 'You cannot suspend your own account.', 'self');
    const { data: target, error } = await supabaseAdmin.from('profiles').select('role').eq('id', req.params.id).maybeSingle();
    if (error) throw error;
    if (!target) return fail(res, 404, 'User not found.', 'not_found');
    if (target.role === 'admin') return fail(res, 400, 'Admins cannot be suspended here.', 'admin');
    // a set time (1 day, 1 week ...) or until an admin restores it
    const { error: banError } = await supabaseAdmin.auth.admin.updateUserById(req.params.id, { ban_duration: body.suspended ? `${body.hours || 876000}h` : 'none' });
    if (banError) throw banError;
    // a suspended owner's listings go offline; they come back when the account is restored
    const { data: rows } = await supabaseAdmin.from('yenebet_listings').select('*').eq('owner_id', req.params.id).is('deleted_at', null);
    for (const row of rows ?? []) {
      if (body.suspended && !row.state?.adminHidden) await moderateListing(row, 'hide', 'Account suspended');
      if (!body.suspended && row.state?.adminReason === 'Account suspended') await moderateListing(row, 'restore');
    }
    const until = body.suspended && body.hours ? new Date(Date.now() + body.hours * 3600000) : null;
    if (body.suspended) await telegramToUser(req.params.id, `⛔ <b>Your Yenebet account is suspended</b>\n${until ? `Until ${until.toLocaleString('en-GB', { timeZone: 'Africa/Addis_Ababa', day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' })} (Addis Ababa time).` : 'Until the Yenebet team restores it.'}${body.reason ? `\nReason: ${body.reason.replace(/[<>&]/g, '')}` : ''}\nQuestions: yenebet@gmail.com`).catch(() => {});
    else await notify(req.params.id, { type: 'account_restored', title: 'Your account is active again', body: 'You can sign in and use Yenebet as usual. Your listings are back online.' }).catch(() => {});
    await logAction(req, body.suspended ? 'suspend_user' : 'restore_user', 'user', req.params.id, { reason: body.reason || '', until: until ? until.toISOString() : 'until restored' });
    res.json({ ok: true, until: until ? until.toISOString() : null });
  } catch (error) { next(error); }
});

/* ---------- listings ---------- */
/* ---------- remove an account completely ---------- */
adminRouter.post('/users/:id/delete', async (req, res, next) => {
  try {
    const body = parse(z.object({ confirm: z.literal('DELETE'), reason: z.string().trim().max(300).optional() }), req.body, res); if (!body) return;
    if (req.params.id === req.user.id) return fail(res, 400, 'You cannot remove your own account here.', 'self');
    const { data: target, error } = await supabaseAdmin.from('profiles').select('role,full_name,contact_email').eq('id', req.params.id).maybeSingle();
    if (error) throw error;
    if (!target) return fail(res, 404, 'User not found.', 'not_found');
    if (target.role === 'admin') return fail(res, 400, 'Remove their admin rights first (npm run make-admin -- email --remove).', 'admin');
    // their homes come off Yenebet and the Telegram channel first
    const { data: rows } = await supabaseAdmin.from('yenebet_listings').select('*').eq('owner_id', req.params.id).is('deleted_at', null);
    for (const row of rows ?? []) await moderateListing(row, 'delete', 'Account removed').catch(() => {});
    // private ID photos they sent for verification
    const { data: folders } = await supabaseAdmin.storage.from('verification').list(req.params.id).catch(() => ({ data: [] }));
    for (const f of folders ?? []) {
      const { data: files } = await supabaseAdmin.storage.from('verification').list(`${req.params.id}/${f.name}`);
      if (files?.length) await supabaseAdmin.storage.from('verification').remove(files.map((x) => `${req.params.id}/${f.name}/${x.name}`)).catch(() => {});
    }
    await logAction(req, 'delete_user', 'user', req.params.id, { name: target.full_name || '', email: target.contact_email || '', reason: body.reason || '', listings: (rows ?? []).length });
    const { error: delError } = await supabaseAdmin.auth.admin.deleteUser(req.params.id);
    if (delError) throw delError;
    res.json({ ok: true, listings: (rows ?? []).length });
  } catch (error) { next(error); }
});

/** Daily: accounts whose time-limited suspension has ended get their listings back. */
export async function liftExpiredSuspensions() {
  const { data: rows, error } = await supabaseAdmin.from('yenebet_listings').select('*').eq('state->>adminReason', 'Account suspended').is('deleted_at', null).limit(500);
  if (error) throw error;
  const owners = [...new Set((rows ?? []).map((r) => r.owner_id))];
  let restored = 0;
  for (const id of owners) {
    const { data } = await supabaseAdmin.auth.admin.getUserById(id);
    const until = data?.user?.banned_until ? Date.parse(data.user.banned_until) : 0;
    if (until && until > Date.now()) continue;
    for (const row of rows.filter((r) => r.owner_id === id)) { await moderateListing(row, 'restore').catch(() => {}); restored += 1; }
    await notify(id, { type: 'account_restored', title: 'Your account is active again', body: 'Your suspension has ended. Your listings are back online.' }).catch(() => {});
  }
  return restored;
}

adminRouter.get('/listings', async (req, res, next) => {
  try {
    const filter = String(req.query.filter || 'all');
    const q = String(req.query.q || '').trim().toLowerCase().slice(0, 80);
    let query = supabaseAdmin.from('yenebet_listings').select('id,owner_id,state,public_status,deleted_at,views,created_at').order('created_at', { ascending: false }).limit(500);
    if (filter === 'deleted') query = query.not('deleted_at', 'is', null); else query = query.is('deleted_at', null);
    if (filter === 'live') query = query.eq('public_status', true);
    if (req.query.owner) query = query.eq('owner_id', String(req.query.owner));
    const { data, error } = await query;
    if (error) throw error;
    const reports = await supabaseAdmin.from('yenebet_listing_reports').select('listing_id').limit(5000);
    const rc = new Map(); for (const r of reports.data ?? []) rc.set(Number(r.listing_id), (rc.get(Number(r.listing_id)) || 0) + 1);
    const owners = await names((data ?? []).map((r) => r.owner_id));
    let items = (data ?? []).map((r) => {
      const s = r.state ?? {};
      return { id: Number(r.id), title: titleOf(r), mode: s.mode, type: s.type, price: Number(s.price) || 0, place: [s.area, s.sub].filter(Boolean).join(', '), status: s.status || 'draft', live: r.public_status, deleted: Boolean(r.deleted_at),
        hidden: Boolean(s.adminHidden), hiddenReason: s.adminReason || '', photos: Number(s.photos) || 0, thumb: s.thumb || '', views: r.views || 0, reports: rc.get(Number(r.id)) || 0,
        ownerId: r.owner_id, owner: owners.get(r.owner_id)?.full_name || 'Owner', created: r.created_at };
    });
    if (filter === 'hidden') items = items.filter((l) => l.hidden);
    if (filter === 'reported') items = items.filter((l) => l.reports > 0);
    if (filter === 'nophoto') items = items.filter((l) => !l.photos && !l.thumb);
    if (q) items = items.filter((l) => `${l.title} ${l.place} ${l.owner} ${l.id}`.toLowerCase().includes(q));
    res.json({ items: items.slice(0, 300) });
  } catch (error) { next(error); }
});
adminRouter.post('/listings/:id', async (req, res, next) => {
  try {
    const body = parse(z.object({ action: z.enum(['hide', 'restore', 'delete']), reason: z.string().trim().max(300).optional() }), req.body, res); if (!body) return;
    const row = await listingRow(req.params.id);
    if (!row) return fail(res, 404, 'Listing not found.', 'not_found');
    await moderateListing(row, body.action, body.reason);
    if (body.action !== 'restore') await resolveReports(row.id, req.user.id, body.action === 'hide' ? 'listing_hidden' : 'listing_deleted');
    const title = titleOf(row);
    if (body.action === 'hide') await notify(row.owner_id, { type: 'listing_hidden', title: 'Your listing was hidden', body: `“${title}” is hidden from renters and buyers. Reason: ${body.reason || 'it does not follow the Yenebet rules'}. Edit it and contact Yenebet support to have it reviewed.`, data: { listing_id: row.id } });
    if (body.action === 'restore') await notify(row.owner_id, { type: 'listing_restored', title: 'Your listing is visible again', body: `“${title}” was reviewed and is visible to renters and buyers again.`, data: { listing_id: row.id } });
    if (body.action === 'delete') await notify(row.owner_id, { type: 'listing_removed', title: 'Your listing was removed', body: `“${title}” was removed by Yenebet${body.reason ? `: ${body.reason}` : '.'}`, data: { listing_id: row.id } });
    await logAction(req, `${body.action}_listing`, 'listing', row.id, { title, reason: body.reason || '' });
    res.json({ ok: true });
  } catch (error) { next(error); }
});

/* ---------- reports ---------- */
adminRouter.get('/reports', async (req, res, next) => {
  try {
    const open = String(req.query.status || 'open') === 'open';
    let query = supabaseAdmin.from('yenebet_listing_reports').select('*').order('created_at', { ascending: false }).limit(300);
    query = open ? query.is('resolved_at', null) : query.not('resolved_at', 'is', null);
    let { data, error } = await query;
    if (missingColumn(error)) ({ data, error } = await supabaseAdmin.from('yenebet_listing_reports').select('*').order('created_at', { ascending: false }).limit(300));
    if (error) throw error;
    const ids = [...new Set((data ?? []).map((r) => r.listing_id))];
    const lres = ids.length ? await supabaseAdmin.from('yenebet_listings').select('id,owner_id,state,public_status').in('id', ids) : { data: [] };
    const lmap = new Map((lres.data ?? []).map((r) => [Number(r.id), r]));
    const people = await names([...(data ?? []).map((r) => r.reporter_id), ...(lres.data ?? []).map((r) => r.owner_id)]);
    res.json({ items: (data ?? []).map((r) => {
      const l = lmap.get(Number(r.listing_id));
      return { id: Number(r.id), listingId: Number(r.listing_id), title: l ? titleOf(l) : `Listing #${r.listing_id}`, live: Boolean(l?.public_status), hidden: Boolean(l?.state?.adminHidden), owner: l ? people.get(l.owner_id)?.full_name || 'Owner' : '',
        reason: r.reason, reporter: r.reporter_id ? people.get(r.reporter_id)?.full_name || 'Signed-in user' : 'Visitor', created: r.created_at, resolved: r.resolved_at || null, resolution: r.resolution || null };
    }) });
  } catch (error) { next(error); }
});
adminRouter.post('/reports/:id', async (req, res, next) => {
  try {
    const body = parse(z.object({ action: z.enum(['dismiss', 'hide']), reason: z.string().trim().max(300).optional() }), req.body, res); if (!body) return;
    const { data: report, error } = await supabaseAdmin.from('yenebet_listing_reports').select('*').eq('id', req.params.id).maybeSingle();
    if (error) throw error;
    if (!report) return fail(res, 404, 'Report not found.', 'not_found');
    if (body.action === 'hide') {
      const row = await listingRow(report.listing_id);
      if (row) { await moderateListing(row, 'hide', body.reason || report.reason); await notify(row.owner_id, { type: 'listing_hidden', title: 'Your listing was hidden', body: `“${titleOf(row)}” is hidden after a report: ${body.reason || report.reason}. Edit it and contact Yenebet support to have it reviewed.`, data: { listing_id: row.id } }); }
    }
    const { error: upd } = await supabaseAdmin.from('yenebet_listing_reports').update({ resolved_at: new Date().toISOString(), resolved_by: req.user.id, resolution: body.action === 'hide' ? 'listing_hidden' : 'dismissed' }).eq(body.action === 'hide' ? 'listing_id' : 'id', body.action === 'hide' ? report.listing_id : report.id).is('resolved_at', null);
    if (upd) { if (missingColumn(upd)) return fail(res, 409, 'Run the latest database update (supabase db push) to resolve reports.', 'migration'); throw upd; }
    await logAction(req, body.action === 'hide' ? 'report_hide_listing' : 'report_dismiss', 'report', report.id, { listing: report.listing_id });
    res.json({ ok: true });
  } catch (error) { next(error); }
});

/* ---------- Telegram post retry ---------- */
adminRouter.post('/telegram/retry/:id', async (req, res, next) => {
  try {
    const row = await listingRow(req.params.id);
    if (!row || !row.public_status) return fail(res, 404, 'Only live listings can be posted.', 'not_found');
    await supabaseAdmin.from('yenebet_telegram_web_listing_posts').delete().eq('listing_id', row.id).eq('status', 'failed');
    await publishListing({ ...(row.state ?? {}), id: Number(row.id) });
    const { data } = await supabaseAdmin.from('yenebet_telegram_web_listing_posts').select('status,last_error').eq('listing_id', row.id).maybeSingle();
    await logAction(req, 'retry_telegram_post', 'listing', row.id, { result: data?.status || 'unknown' });
    res.json({ status: data?.status || 'unknown', error: data?.last_error || null });
  } catch (error) { next(error); }
});

/* ---------- announcements ---------- */
adminRouter.post('/broadcast', async (req, res, next) => {
  try {
    const body = parse(z.object({ title: z.string().trim().min(3).max(80), body: z.string().trim().min(5).max(500), audience: z.enum(['all', 'owners', 'renters']), telegram: z.boolean().default(false) }), req.body, res); if (!body) return;
    let query = supabaseAdmin.from('profiles').select('id').limit(20000);
    if (body.audience === 'owners') query = query.in('role', ['owner', 'admin']);
    if (body.audience === 'renters') query = query.eq('role', 'customer');
    const { data, error } = await query;
    if (error) throw error;
    const batch = crypto.randomUUID();
    const rows = (data ?? []).map((p) => ({ user_id: p.id, type: 'announcement', title: body.title, body: body.body, data: { batch }, dedupe_key: `announcement:${batch}:${p.id}` }));
    for (let i = 0; i < rows.length; i += 500) {
      const { error: insertError } = await supabaseAdmin.from('notifications').insert(rows.slice(i, i + 500));
      if (insertError) throw insertError;
    }
    let telegramSent = 0;
    if (body.telegram && telegramConfigured() && rows.length) {
      const { data: links } = await supabaseAdmin.from('telegram_links').select('chat_id,user_id').eq('active', true).in('user_id', rows.map((r) => r.user_id).slice(0, 2000));
      const list = (links ?? []).slice(0, 150); // keep within one request's time limit
      for (let i = 0; i < list.length; i += 25) {
        const results = await Promise.allSettled(list.slice(i, i + 25).map((l) => telegramCall('sendMessage', { chat_id: l.chat_id, text: `📣 <b>${body.title.replace(/[<>&]/g, '')}</b>\n${body.body.replace(/[<>&]/g, '')}`, parse_mode: 'HTML' })));
        telegramSent += results.filter((r) => r.status === 'fulfilled').length;
      }
    }
    await logAction(req, 'broadcast', 'audience', body.audience, { title: body.title, recipients: rows.length, telegram: telegramSent });
    res.json({ recipients: rows.length, telegram: telegramSent });
  } catch (error) { next(error); }
});

/* ---------- activity log ---------- */
/* ---------- owner verification ---------- */
const httpFail = (res, error, next) => (error?.status && error.status < 500 ? fail(res, error.status, error.message) : next(error));
adminRouter.get('/verifications', async (req, res, next) => {
  try { res.json(await listVerifications(['pending', 'approved', 'rejected'].includes(req.query.status) ? req.query.status : 'pending')); } catch (error) { next(error); }
});
adminRouter.post('/verifications/:id', async (req, res, next) => {
  try {
    const body = parse(z.object({ action: z.enum(['approve', 'reject']), note: z.string().trim().max(300).optional() }), req.body, res); if (!body) return;
    if (body.action === 'reject' && !body.note) return fail(res, 400, 'Tell the owner why, so they can fix it.', 'validation');
    const r = await reviewVerification(Number(req.params.id), req.user.id, { approve: body.action === 'approve', note: body.note });
    await logAction(req, body.action === 'approve' ? 'approve_verification' : 'reject_verification', 'user', r.userId, { note: body.note || '' });
    res.json({ ok: true });
  } catch (error) { httpFail(res, error, next); }
});
/* ---------- contact the admin (support inbox) ---------- */
adminRouter.get('/support', async (req, res, next) => {
  try { res.json(await supportInbox()); } catch (error) { next(error); }
});
adminRouter.get('/support/:userId', async (req, res, next) => {
  try { res.json(await supportAdminThread(req.params.userId)); } catch (error) { next(error); }
});
adminRouter.post('/support/:userId', async (req, res, next) => {
  try {
    const body = parse(z.object({ text: z.string().trim().min(1).max(2000) }), req.body, res); if (!body) return;
    const out = await supportReply(req.params.userId, req.user.id, body.text);
    await logAction(req, 'support_reply', 'user', req.params.userId);
    res.json(out);
  } catch (error) { httpFail(res, error, next); }
});

adminRouter.post('/incidents/:id/resolve', async (req, res, next) => {
  try {
    await resolveIncident(Number(req.params.id), req.user.id);
    await logAction(req, 'resolve_incident', 'incident', req.params.id);
    res.json({ ok: true });
  } catch (error) { next(error); }
});

/* ---------- safety tips, terms, privacy: read and rewrite ---------- */
adminRouter.get('/policies', async (req, res, next) => {
  try { res.json({ items: await Promise.all(POLICY_KEYS.map((k) => getPolicy(k))) }); } catch (error) { next(error); }
});
adminRouter.put('/policies/:key', async (req, res, next) => {
  try {
    if (!POLICY_KEYS.includes(req.params.key)) return fail(res, 404, 'Not found.', 'not_found');
    const body = parse(z.object({ en: z.string().trim().max(20000), am: z.string().trim().max(20000), reset: z.boolean().optional() }), req.body, res);
    if (!body) return;
    if (!body.reset && body.en.length < 20) return fail(res, 400, 'The English text is too short.', 'validation');
    await savePolicy(req.params.key, body.reset ? { en: '', am: '' } : body, req.user.id);
    await logAction(req, body.reset ? 'reset_policy' : 'edit_policy', 'policy', req.params.key, {});
    res.json(await getPolicy(req.params.key));
  } catch (error) {
    if (error.status === 409) return fail(res, 409, error.message, 'needs_migration');
    next(error);
  }
});

adminRouter.get('/log', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin.from('yenebet_admin_actions').select('*').order('created_at', { ascending: false }).limit(200);
    if (error) { if (missingColumn(error)) return res.json({ items: [], needsMigration: true }); throw error; }
    const people = await names((data ?? []).map((a) => a.admin_id));
    res.json({ items: (data ?? []).map((a) => ({ id: Number(a.id), admin: people.get(a.admin_id)?.full_name || 'Admin', action: a.action, targetType: a.target_type, targetId: a.target_id, details: a.details, created: a.created_at })) });
  } catch (error) { next(error); }
});
