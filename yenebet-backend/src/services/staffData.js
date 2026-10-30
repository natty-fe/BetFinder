import { supabaseAdmin } from '../config/supabaseAdmin.js';

/*
 * Read-only database access for the staff AI assistant.
 * The assistant first picks which tables to read (a small JSON plan), the server checks every part of
 * that plan against this catalog, runs the reads, and the answer is written from the rows it got back.
 *
 * Admins: every table, except login codes, tokens and ID photo files, which are useless to read and
 *         dangerous to leak.
 * Moderators: owners, renters, listings and what happens between them. No system tables (errors,
 *         Telegram internals, reminder jobs, the staff log, settings), no ID verification data, no private
 *         chats or payments, and contact details are masked.
 */

// never read by anyone: one-time codes, tokens and push tokens
const NEVER = new Set(['yenebet_verification_codes', 'notification_action_tokens', 'yenebet_telegram_challenges', 'device_tokens', 'yenebet_telegram_events']);
const NEVER_COLS = new Set(['code_hash', 'token_hash', 'token', 'caption_hash', 'files', 'storage_path']);

// m: moderators may read it. hideMod: columns moderators never get. maskMod: shown masked to moderators.
export const CATALOG = {
  profiles: { m: true, about: 'every account: name, role (customer = renter, owner, admin), active_role (seller or buyer), location, contact', cols: 'id,role,full_name,avatar_url,created_at,updated_at,country,region,city,subcity,woreda,latitude,longitude,location_confirmed_at,usage_intent,father_name,phone_number,contact_email,roles,active_role,seller_terms_accepted_at,contact_email_verified', hideMod: ['latitude', 'longitude', 'father_name', 'woreda'], maskMod: ['phone_number', 'contact_email'] },
  yenebet_listings: { m: true, about: 'every listing on the website. state is JSON with title, price, mode (rent or sale), type, region, sub, status, adminHidden, adminReason. public_status = live', cols: 'id,owner_id,state,public_status,created_at,updated_at,views,deleted_at' },
  yenebet_listing_reports: { m: true, about: 'listings people reported, with reason and how staff resolved it', cols: 'id,listing_id,reporter_id,reason,created_at,resolved_at,resolved_by,resolution' },
  yenebet_support_messages: { m: true, about: 'messages between people and the Yenebet team (sender user or admin)', cols: 'id,user_id,sender,admin_id,body,via,read_by_admin,read_by_user,created_at' },
  yenebet_chat_threads: { m: true, about: 'conversations between a renter and an owner about a listing (who and when)', cols: 'id,listing_id,renter_id,owner_id,last_message,last_message_at,created_at,updated_at', hideMod: ['last_message'] },
  yenebet_leads: { m: true, about: 'renters contacting owners about a listing', cols: 'id,listing_id,owner_id,renter_id,thread_id,viewing_id,phone,note,status,scheduled_at,created_at,updated_at', maskMod: ['phone'] },
  yenebet_viewings: { m: true, about: 'booked home viewings', cols: 'id,listing_id,renter_id,owner_id,scheduled_at,notify_owner,status,created_at,updated_at' },
  yenebet_reviews: { m: true, about: 'star reviews of listings', cols: 'id,listing_id,user_id,stars,rented,body,created_at,updated_at' },
  yenebet_favorites: { m: true, about: 'saved listings', cols: 'user_id,listing_id,created_at' },
  yenebet_listing_daily_views: { m: true, about: 'views per listing per day', cols: 'listing_id,day,views' },
  yenebet_tenancies: { m: true, about: 'tenants an owner recorded, with rent and dates', cols: 'owner_id,tenant_key,listing_id,tenant_name,tenant_phone,rent,due_at,ends_at,active,updated_at', maskMod: ['tenant_phone'] },
  yenebet_escalations: { m: true, about: 'problems moderators passed to an admin, and the admin reply', cols: 'id,created_by,severity,target_type,target_id,title,note,status,reply,resolved_by,resolved_at,created_at' },
  properties: { m: true, about: 'older app listings (mobile app)', cols: 'id,owner_id,purpose,type,status,title,description,price_etb,bedrooms,bathrooms,area_square_meters,region,city,subcity,is_available,submitted_at,approved_at,created_at,updated_at,furnishing_status,contact_name,contact_phone,contact_email,contact_telegram', maskMod: ['contact_phone', 'contact_email'] },
  property_favorites: { m: true, about: 'saved older app listings', cols: 'user_id,property_id,created_at' },
  contracts: { m: true, about: 'rent contracts from the mobile app', cols: 'id,property_id,owner_id,tenant_id,start_date,end_date,rent_amount,currency,billing_cycle,billing_day,status,created_at,updated_at' },
  bills: { m: true, about: 'rent bills of contracts', cols: 'id,contract_id,due_date,amount,status,paid_at,created_at,updated_at' },
  // admins only
  yenebet_chat_messages: { about: 'private chat messages between renters and owners', cols: 'id,thread_id,sender_id,body,read_at,created_at' },
  chat_conversations: { about: 'older app conversations', cols: 'id,property_id,buyer_id,owner_id,last_message,last_message_at,created_at,updated_at' },
  chat_messages: { about: 'older app chat messages', cols: 'id,conversation_id,sender_id,body,read_at,created_at' },
  yenebet_verifications: { about: 'Fayda ID verification requests (fayda = ID number)', cols: 'id,user_id,fayda,full_name,status,note,created_at,reviewed_at,reviewed_by' },
  yenebet_admin_actions: { about: 'log of every staff action', cols: 'id,admin_id,action,target_type,target_id,details,created_at' },
  yenebet_incidents: { about: 'technical errors the system recorded', cols: 'id,area,message,detail,count,user_ids,first_seen,last_seen,resolved_at,resolved_by' },
  yenebet_rent_payments: { about: 'rent payments', cols: 'id,tx_ref,owner_id,tenant_key,renter_id,listing_id,months,amount,currency,status,provider,provider_ref,paid_at,created_at,updated_at' },
  yenebet_owner_states: { about: 'each owner workspace as JSON (listings, leads, tenants, profile)', cols: 'user_id,version,state,created_at,updated_at' },
  yenebet_renter_data: { about: 'each renter profile data and reminders as JSON', cols: 'user_id,profile_data,reminders,photo_url,notification_prefs,updated_at' },
  yenebet_site_texts: { about: 'policies and texts edited in the console', cols: 'key,body_en,body_am,updated_by,updated_at' },
  yenebet_telegram_alerts: { about: 'home alerts people set up in the Telegram bot', cols: 'id,chat_id,query,filters,active,lang,last_sent_at,created_at' },
  yenebet_telegram_web_listing_posts: { about: 'listings posted to the Telegram channel', cols: 'listing_id,status,telegram_message_id,last_error,created_at,sent_at,post_kind,chat_id' },
  yenebet_telegram_listing_posts: { about: 'older app listings posted to Telegram', cols: 'property_id,status,telegram_message_id,last_error,created_at,sent_at' },
  telegram_links: { about: 'accounts linked to Telegram', cols: 'user_id,chat_id,linked_at,active' },
  notifications: { about: 'notifications sent to people', cols: 'id,user_id,type,title,body,data,read_at,created_at' },
  notification_preferences: { about: 'reminder settings', cols: 'id,user_id,contract_id,enabled_offsets,preferred_time,channels,language,created_at,updated_at' },
  reminder_schedule: { about: 'scheduled rent and contract reminders', cols: 'id,contract_id,bill_id,recipient_id,kind,offset_label,phase,scheduled_for,status,sent_at,attempts,last_error,created_at' },
  delivery_log: { about: 'reminder deliveries', cols: 'id,reminder_id,channel,status,error,sent_at' },
  property_photos: { about: 'older app listing photos', cols: 'id,property_id,owner_id,url,sort_order,created_at' },
  amenities: { m: true, about: 'amenity names', cols: 'id,label_en,label_am' },
  property_amenities: { m: true, about: 'amenities of older app listings', cols: 'property_id,amenity_id' },
};

const allowed = (table, full) => !NEVER.has(table) && CATALOG[table] && (full || CATALOG[table].m);
function columns(table, full) {
  const t = CATALOG[table];
  return t.cols.split(',').filter((c) => !NEVER_COLS.has(c) && (full || !(t.hideMod || []).includes(c)));
}

/** The list of readable tables, written for the planning prompt. */
export function catalogText(full) {
  return Object.keys(CATALOG).filter((t) => allowed(t, full)).map((t) => `${t}: ${CATALOG[t].about}. Columns: ${columns(t, full).join(', ')}`).join('\n');
}

const OPS = new Set(['eq', 'neq', 'gt', 'gte', 'lt', 'lte', 'ilike', 'is', 'in']);
const maskEmail = (e) => (e ? String(e).replace(/^(.).*(@.*)$/, '$1***$2') : e);
const maskPhone = (p) => (p ? String(p).replace(/\d(?=\d{2})/g, '*') : p);
const clean = (v) => String(v ?? '').replace(/[%,()*\\]/g, ' ').trim().slice(0, 100);

/** Pull the JSON plan out of the model's reply. Anything malformed gives an empty plan. */
export function parsePlan(text) {
  const m = String(text || '').match(/\{[\s\S]*\}/);
  if (!m) return [];
  try { const p = JSON.parse(m[0]); return Array.isArray(p.queries) ? p.queries.slice(0, 6) : []; } catch { return []; }
}

/** Check one planned read against the catalog. Returns null when any part is not allowed. */
export function checkQuery(q, full) {
  if (!q || typeof q !== 'object' || !allowed(q.table, full)) return null;
  const cols = columns(q.table, full);
  const select = Array.isArray(q.select) && q.select.length ? q.select.filter((c) => cols.includes(c)) : cols;
  if (!select.length) return null;
  const where = [];
  for (const w of Array.isArray(q.where) ? q.where.slice(0, 4) : []) {
    if (!Array.isArray(w) || w.length !== 3) return null;
    const [col, op, value] = w;
    // filtering on a column you may not see would still leak it
    if (!cols.includes(col) || !OPS.has(op)) return null;
    if (op === 'is' && ![null, true, false].includes(value)) return null;
    if (op === 'in' && (!Array.isArray(value) || value.length > 50)) return null;
    where.push([col, op, value]);
  }
  const order = cols.includes(q.order) ? q.order : null;
  return { table: q.table, select, where, order, desc: q.desc !== false, limit: Math.min(Math.max(Number(q.limit) || 20, 1), 50), count: q.count === true };
}

function cell(v) {
  if (v == null) return v;
  if (typeof v === 'object') { const s = JSON.stringify(v); return s.length > 700 ? `${s.slice(0, 700)}…` : s; }
  const s = String(v); return s.length > 300 ? `${s.slice(0, 300)}…` : s;
}

/** Run checked reads and write the rows as text for the answer prompt. */
export async function runPlan(plan, full) {
  const out = [];
  for (const raw of plan) {
    const q = checkQuery(raw, full);
    if (!q) { if (raw?.table) out.push(`${raw.table}: not available${allowed(raw.table, true) && !full ? ' to moderators' : ''}.`); continue; }
    let query = supabaseAdmin.from(q.table).select(q.select.join(','), q.count ? { count: 'exact' } : undefined);
    for (const [col, op, value] of q.where) {
      if (op === 'ilike') query = query.ilike(col, `%${clean(value)}%`);
      else if (op === 'is') query = query.is(col, value);
      else if (op === 'in') query = query.in(col, value.map(clean));
      else query = query[op](col, typeof value === 'number' || typeof value === 'boolean' ? value : clean(value));
    }
    if (q.order) query = query.order(q.order, { ascending: !q.desc });
    const { data, error, count } = await query.limit(q.limit);
    const what = `${q.table}${q.where.length ? ` where ${q.where.map(([c, o, v]) => `${c} ${o} ${JSON.stringify(v)}`).join(' and ')}` : ''}`;
    if (error) { out.push(`${what}: could not read (${cut(error.message, 120)}).`); continue; }
    const t = CATALOG[q.table];
    const rows = (data ?? []).map((r) => {
      const o = {};
      for (const [k, v] of Object.entries(r)) {
        if (!full && (t.maskMod || []).includes(k)) o[k] = /mail/.test(k) ? maskEmail(v) : maskPhone(v);
        else o[k] = cell(v);
      }
      return JSON.stringify(o);
    });
    out.push(`${what}${q.count ? ` (total matching: ${count ?? '?'})` : ''}, ${rows.length} row${rows.length === 1 ? '' : 's'} shown:`, ...(rows.length ? rows : ['none']));
  }
  return out;
}
const cut = (v, n) => String(v ?? '').slice(0, n);

export const PLAN_RULES = [
  'You plan database reads for the Yenebet staff assistant. Reply with JSON only, no other text:',
  '{"queries":[{"table":"name","select":["col"],"where":[["col","op",value]],"order":"col","desc":true,"limit":20,"count":false}]}',
  'Ops: eq, neq, gt, gte, lt, lte, ilike (text contains), is (null, true or false), in (list). Dates are ISO strings. At most 6 queries, limit at most 50.',
  'Use "count":true to count rows. Only use tables and columns from the list. Ids of people are uuids; listing ids are numbers.',
  'If the question needs no database data (a greeting, a how-to question), reply {"queries":[]}.',
];
