import { supabaseAdmin } from '../config/supabaseAdmin.js';

/*
 * What the AI assistant is allowed to know.
 *
 * The assistant never queries the database itself. It only receives the text
 * this module builds, and this module reads ONLY:
 *   - yenebet_listings        public, not deleted; the listing fields in LISTING_FIELDS
 *                             (no owner id, phone, exact coordinates or free-text description)
 *   - yenebet_listing_daily_views / yenebet_favorites
 *                             as totals per listing (never who viewed or saved)
 *   - the asking person's own data, passed in by the route
 *
 * Profiles, chats, payments, tenancies, notifications, reviews and every auth
 * table are deliberately not read here.
 */
// thumb is the public cover photo link (used for Telegram cards, never put in AI text)
const LISTING_FIELDS = ['thumb', 'title', 'mode', 'type', 'region', 'sub', 'area', 'price', 'bd', 'ba', 'size', 'furn', 'cond', 'amen', 'built', 'floor', 'parking', 'deposit', 'advance', 'utilities', 'negotiable', 'docs', 'photos'];
const CACHE_MS = 5 * 60 * 1000;
let cache = { at: 0, rows: [], stats: '' };

const etb = (n) => `ETB ${Math.round(Number(n) || 0).toLocaleString('en-US')}`;
const clean = (value, max = 80) => String(value ?? '').replace(/[\r\n\t]+/g, ' ').replace(/\b0?9\d{8}\b|\+?251\d{9}/g, '[phone]').slice(0, max).trim();

function safeListing(row, views, saves) {
  const state = row.state ?? {};
  const out = { id: Number(row.id), listedDays: Math.max(0, Math.floor((Date.now() - new Date(row.created_at).getTime()) / 86400000)), views: views || 0, saves: saves || 0 };
  for (const key of LISTING_FIELDS) if (state[key] !== undefined && state[key] !== '') out[key] = state[key];
  out.mode = out.mode === 'sale' ? 'sale' : 'rent';
  if (Number.isFinite(Number(state.lat)) && Number.isFinite(Number(state.lng)) && state.lat !== null && state.lng !== null) { out.lat = Number(state.lat); out.lng = Number(state.lng); }
  out.price = Number(out.price) || 0;
  out.size = Number(out.size) || 0;
  out.bd = Number(out.bd) || 0;
  return out;
}

function quantile(sorted, q) {
  if (!sorted.length) return 0;
  const pos = (sorted.length - 1) * q;
  const lo = Math.floor(pos);
  return sorted[lo] + (sorted[Math.min(lo + 1, sorted.length - 1)] - sorted[lo]) * (pos - lo);
}
function summarize(rows) {
  const prices = rows.map((r) => r.price).filter((p) => p > 0).sort((a, b) => a - b);
  const perM2 = rows.filter((r) => r.price > 0 && r.size > 0).map((r) => r.price / r.size).sort((a, b) => a - b);
  return `n=${prices.length} | median ${etb(quantile(prices, 0.5))} | typical ${etb(quantile(prices, 0.25))}–${etb(quantile(prices, 0.75))}${perM2.length ? ` | median ${etb(quantile(perM2, 0.5))}/m²` : ''}`;
}
/* Prices grouped the way people ask about them: area, then type, then bedrooms. */
function marketStats(rows) {
  const groups = new Map();
  const add = (key, row) => { if (!groups.has(key)) groups.set(key, []); groups.get(key).push(row); };
  for (const row of rows) {
    if (!(row.price > 0)) continue;
    const place = [row.region, row.sub].filter(Boolean).join(' > ') || 'Unknown area';
    add(`${row.mode} | ${place}`, row);
    add(`${row.mode} | ${place} | ${row.type || 'Any type'}`, row);
    if (row.type !== 'Land' && row.bd) add(`${row.mode} | ${place} | ${row.bd} bedroom${row.bd === 1 ? '' : 's'}`, row);
    add(`${row.mode} | ALL AREAS | ${row.type || 'Any type'}`, row);
  }
  return [...groups.entries()].sort((a, b) => a[0].localeCompare(b[0])).map(([key, list]) => `${key} | ${summarize(list)}`).join('\n');
}

async function loadMarket() {
  if (Date.now() - cache.at < CACHE_MS) return cache;
  let { data, error } = await supabaseAdmin.from('yenebet_listings').select('id,state,created_at,views')
    .eq('public_status', true).is('deleted_at', null).order('created_at', { ascending: false }).limit(1500);
  // Before the owner_workspace_v2 migration there is no views / deleted_at column.
  if (error?.code === '42703') {
    ({ data, error } = await supabaseAdmin.from('yenebet_listings').select('id,state,created_at')
      .eq('public_status', true).order('created_at', { ascending: false }).limit(1500));
    data = (data ?? []).map((row) => ({ ...row, views: Number(row.state?.views) || 0 }));
  }
  if (error) throw error;
  const ids = (data ?? []).map((row) => row.id);
  const saves = new Map();
  if (ids.length) {
    const fav = await supabaseAdmin.from('yenebet_favorites').select('listing_id').in('listing_id', ids);
    if (fav.error) throw fav.error;
    for (const row of fav.data ?? []) saves.set(Number(row.listing_id), (saves.get(Number(row.listing_id)) || 0) + 1);
  }
  const rows = (data ?? []).map((row) => safeListing(row, row.views, saves.get(Number(row.id))));
  cache = { at: Date.now(), rows, stats: marketStats(rows) };
  return cache;
}

/* The listings most relevant to the question, so the model sees real examples without the whole catalogue. */
function relevant(rows, question, focusIds) {
  const q = String(question || '').toLowerCase();
  const want = {};
  if (/\b(buy|buying|sale|purchase|sell)\b|ግዢ|ሽያጭ/.test(q)) want.mode = 'sale';
  else if (/\b(rent|renting|rental|lease)\b|ኪራይ/.test(q)) want.mode = 'rent';
  const bd = q.match(/(\d)\s*[- ]?\s*(?:bed|bedroom|br|bd)|(\d)\s*መኝታ/); if (bd) want.bd = Number(bd[1] || bd[2]);
  const budget = q.match(/(?:under|below|less than|max|up to|budget)\D{0,10}([\d][\d,.]*)\s*(k|m|million|thousand)?/);
  if (budget) { let n = parseFloat(budget[1].replace(/,/g, '')); if (/^(m|million)/.test(budget[2] || '')) n *= 1e6; else if (/^(k|thousand)/.test(budget[2] || '')) n *= 1e3; want.max = n; }
  const score = (r) => {
    let s = 0;
    if (want.mode) s += r.mode === want.mode ? 3 : -5;
    if (want.bd) s += r.bd === want.bd ? 2 : 0;
    if (want.max) s += r.price <= want.max ? 2 : -3;
    for (const name of [r.sub, r.area, r.region, r.type]) if (name && name.length > 2 && q.includes(String(name).toLowerCase())) s += 3;
    return s;
  };
  const focus = rows.filter((r) => focusIds.includes(r.id));
  const ranked = rows.filter((r) => !focusIds.includes(r.id)).map((r) => ({ r, s: score(r) })).sort((a, b) => b.s - a.s || b.r.listedDays - a.r.listedDays).slice(0, 30).map((x) => x.r);
  return [...focus, ...ranked];
}
function listingLine(r) {
  const parts = [`[[${r.id}]]`, r.mode, r.type, clean(r.title), [r.area, r.sub, r.region].filter(Boolean).map((p) => clean(p, 40)).join(', '),
    `${etb(r.price)}${r.mode === 'rent' ? '/month' : ''}`];
  if (r.type !== 'Land') parts.push(`${r.bd} bd ${Number(r.ba) || 0} ba`);
  if (r.size) parts.push(`${r.size} m²`);
  if (r.furn) parts.push(clean(r.furn, 20));
  if (r.cond) parts.push(clean(r.cond, 20));
  if (r.mode === 'rent' && r.deposit) parts.push(`deposit ${r.deposit} months`);
  if (r.mode === 'rent' && r.advance > 1) parts.push(`${r.advance} months in advance`);
  if (r.utilities) parts.push('utilities included');
  if (r.negotiable) parts.push('negotiable');
  if (Array.isArray(r.amen) && r.amen.length) parts.push(r.amen.slice(0, 6).map((a) => clean(a, 20)).join('/'));
  parts.push(`listed ${r.listedDays}d ago`, `${r.views} views`, `${r.saves} saves`);
  return parts.join(' | ');
}

/** Market data every user may see: price statistics plus the listings that fit the question. */
export async function marketContext({ question, focusIds = [] }) {
  const market = await loadMarket();
  const picked = relevant(market.rows, question, focusIds);
  return `MARKET PRICES (${market.rows.length} public listings on Yenebet; asking prices, not completed deals)\nmode | area | group | statistics\n${market.stats || '(no listings yet)'}\n\nLISTINGS THAT FIT THE QUESTION\n${picked.map(listingLine).join('\n') || '(none)'}`;
}

/** An owner's own workspace: their listings, contacts (first name and status only) and tenants' rent dates. */
export function ownerContext(state) {
  const day = (ts) => Math.round((Number(ts) - Date.now()) / 86400000);
  const listings = (state.listings ?? []).map((l) => `#${l.id} | ${l.status} | ${l.mode} | ${l.type} | ${clean(l.title)} | ${clean([l.area, l.sub].filter(Boolean).join(', '), 60)} | ${etb(l.price)} | ${Number(l.bd) || 0} bd | ${Number(l.size) || 0} m² | ${l.photos || 0} photos | views 7d ${l.views7 ?? '?'} (total ${l.views || 0}) | saves ${l.saves || 0} | inquiries ${l.inq || 0}`);
  const title = (id) => clean((state.listings ?? []).find((l) => Number(l.id) === Number(id))?.title || `#${id}`, 50);
  const contacts = (state.leads ?? []).slice(0, 40).map((x) => `${clean(String(x.name || '').split(' ')[0], 20)} | ${title(x.lid)} | ${x.status}${x.status === 'viewing' ? ` | viewing in ${day(x.when)} days` : ''}`);
  const tenants = (state.tenants ?? []).map((t) => `${clean(String(t.name || '').split(' ')[0], 20)} | ${title(t.lid)} | rent ${etb(t.rent)} | ${day(t.due) < 0 ? `${-day(t.due)} days overdue` : `due in ${day(t.due)} days`} | contract ends in ${day(t.end)} days | ${(t.payments ?? []).length} payments recorded`);
  return `MY LISTINGS\n${listings.join('\n') || '(none)'}\n\nMY CONTACTS\n${contacts.join('\n') || '(none)'}\n\nMY TENANTS\n${tenants.join('\n') || '(none)'}`;
}

/** A renter's own saved homes (ids only; details come from the public listings). */
export async function renterFocus(userId) {
  const { data, error } = await supabaseAdmin.from('yenebet_favorites').select('listing_id').eq('user_id', userId).limit(20);
  if (error) throw error;
  return (data ?? []).map((row) => Number(row.listing_id));
}

/* ---------- shared with the Telegram bot (same restricted, public data) ---------- */
function median(list) { const s = list.slice().sort((a, b) => a - b); if (!s.length) return 0; const m = Math.floor(s.length / 2); return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2; }

/** Understands "2 bedroom Bole under 20k", "villa for sale in Adama", "ባለ 3 መኝታ ቦሌ". */
export function parseHomeQuery(text, rows) {
  const q = ` ${String(text || '').toLowerCase()} `;
  const want = {};
  if (/\b(buy|buying|sale|purchase|sell)\b|ግዢ|ሽያጭ|ለሽያጭ/.test(q)) want.mode = 'sale';
  else if (/\b(rent|renting|rental|lease)\b|ኪራይ|ለኪራይ/.test(q)) want.mode = 'rent';
  const bd = q.match(/(\d)\s*[- ]?\s*(?:bed|bedroom|bedrooms|br|bd)\b|(\d)\s*መኝታ|ባለ\s*(\d)/);
  if (bd) want.bd = Number(bd[1] || bd[2] || bd[3]);
  if (/\bstudio\b|ስቱዲዮ/.test(q)) want.type = 'Studio';
  else if (/\bvilla\b|ቪላ/.test(q)) want.type = 'Villa';
  else if (/\bcondo(minium)?\b|ኮንዶ/.test(q)) want.type = 'Condominium';
  else if (/\bland\b|plot|መሬት|ቦታ ለ/.test(q)) want.type = 'Land';
  else if (/\b(office|shop|commercial)\b/.test(q)) want.type = 'Commercial space';
  const money = q.match(/(?:under|below|less than|max|up to|budget|within|<)\s*(?:etb|birr)?\s*([\d][\d,.]*)\s*(k|m|million|thousand)?|([\d][\d,.]*)\s*(k|m|million|thousand)?\s*(?:etb|birr|ብር)?\s*(?:max|or less|በታች)/);
  if (money) {
    let n = parseFloat(String(money[1] || money[3]).replace(/,/g, ''));
    const unit = money[2] || money[4] || '';
    if (/^(m|million)/.test(unit)) n *= 1e6; else if (/^(k|thousand)/.test(unit)) n *= 1e3;
    if (n > 0) want.max = n;
  }
  const places = new Set();
  for (const r of rows) for (const name of [r.sub, r.area, r.region]) {
    const k = String(name || '').toLowerCase().trim();
    if (k.length >= 3 && q.includes(k)) places.add(k);
  }
  want.places = [...places];
  return want;
}

/** Homes that match a free-text search, cheapest first. */
export async function findHomes(text, limit = 3) {
  const { rows } = await loadMarket();
  const want = parseHomeQuery(text, rows);
  const hits = rows.filter((r) => {
    if (want.mode && r.mode !== want.mode) return false;
    if (want.type && r.type !== want.type) return false;
    if (want.bd && r.bd !== want.bd) return false;
    if (want.max && r.price > want.max) return false;
    if (want.places.length && !want.places.some((p) => [r.sub, r.area, r.region].some((n) => String(n || '').toLowerCase().includes(p)))) return false;
    return r.price > 0;
  }).sort((a, b) => a.price - b.price);
  const understood = Boolean(want.mode || want.type || want.bd || want.max || want.places.length);
  return { want, understood, total: hits.length, items: hits.slice(0, limit) };
}

/** Typical asking price for the same kind of home in the same area. */
export async function areaMedian(mode, sub) {
  const { rows } = await loadMarket();
  const same = rows.filter((r) => r.mode === mode && r.price > 0 && String(r.sub || '').toLowerCase() === String(sub || '').toLowerCase());
  return { n: same.length, median: median(same.map((r) => r.price)) };
}

/** Public listings with the fields a Telegram card needs (still no owner data). */
export async function publicListing(id) {
  const { rows } = await loadMarket();
  return rows.find((r) => r.id === Number(id)) || null;
}

/** Cheapest home per area, for the weekly channel digest. */
export async function cheapestByArea(mode, areas = 6) {
  const { rows } = await loadMarket();
  const by = new Map();
  for (const r of rows) if (r.mode === mode && r.price > 0 && r.sub) { const cur = by.get(r.sub); if (!cur || r.price < cur.price) by.set(r.sub, r); }
  const counts = new Map(); for (const r of rows) if (r.mode === mode && r.sub) counts.set(r.sub, (counts.get(r.sub) || 0) + 1);
  return [...by.values()].sort((a, b) => (counts.get(b.sub) || 0) - (counts.get(a.sub) || 0)).slice(0, areas).map((r) => ({ ...r, areaCount: counts.get(r.sub) || 0 }));
}

/** Live homes closest to a point (only those whose owner pinned the exact place), nearest first. */
export async function homesNear(lat, lng, { limit = 6, mode = null } = {}) {
  const { rows } = await loadMarket();
  const R = 6371, p = Math.PI / 180;
  const km = (a, b) => { const x = (a.lat - lat) * p, y = (a.lng - lng) * p; const q = Math.sin(x / 2) ** 2 + Math.cos(lat * p) * Math.cos(a.lat * p) * Math.sin(y / 2) ** 2; return 2 * R * Math.asin(Math.sqrt(q)); };
  return rows.filter((r) => r.lat != null && r.lng != null && (!mode || r.mode === mode))
    .map((r) => ({ r, km: km(r) })).filter((x) => x.km <= 25).sort((a, b) => a.km - b.km).slice(0, limit)
    .map(({ r, km: dist }) => `[[${r.id}]] ${clean(r.title, 60)} | ${r.mode === 'sale' ? 'for sale' : 'for rent'} | ${[r.sub, r.region].filter(Boolean).join(', ')} | ${etb(r.price)}${r.mode === 'rent' ? '/month' : ''} | ${dist < 1 ? `${Math.round(dist * 1000)} m` : `${dist.toFixed(1)} km`} away`);
}
