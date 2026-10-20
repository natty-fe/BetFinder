import crypto from 'node:crypto';
import { Buffer } from 'node:buffer';

import { Router } from 'express';
import { z } from 'zod';
import { createClient } from '@supabase/supabase-js';

import { env } from '../config/env.js';
import { authenticate } from '../middleware/authenticate.js';
import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { escapeTelegramHtml, telegramConfigured, telegramSendMessage } from '../services/telegram.js';

export const yenebetRouter = Router();

const emptyOwnerState = () => ({
  next: 100,
  listings: [],
  leads: [],
  tenants: [],
  notifs: [],
  prefs: { lead: true, view: true, rent: true, contract: true, msg: true, tips: false },
  prof: { company: '', kind: 'Individual owner', idv: false, contact: 'Chat and phone', bio: '' },
});
const roleToDb = (role) => (role === 'Owner' ? 'owner' : 'customer');
const roleToWeb = (role) => (role === 'owner' || role === 'admin' ? 'Owner' : 'Renter');
const ms = (value) => (value ? new Date(value).getTime() : Date.now());
const etag = (version) => `"yenebet-${version}"`;

function fail(res, status, message, code) {
  return res.status(status).json({ message, ...(code ? { code } : {}) });
}
function parse(schema, value, res) {
  const result = schema.safeParse(value);
  if (!result.success) {
    fail(res, 400, result.error.issues.map((issue) => issue.message).join('; '), 'validation');
    return null;
  }
  return result.data;
}
function requireOwner(req, res) {
  if (!['owner', 'admin'].includes(req.user.role) || req.user.activeRole !== 'seller') {
    fail(res, 403, 'Owner mode is required.', 'forbidden');
    return false;
  }
  return true;
}
function sessionResponse(session, user) {
  return {
    user,
    accessToken: session.access_token,
    refreshToken: session.refresh_token,
    expiresIn: session.expires_in,
  };
}
async function webUser(id) {
  const [{ data: profile, error: profileError }, { data: authResult, error: authError }] = await Promise.all([
    supabaseAdmin.from('profiles').select('*').eq('id', id).single(),
    supabaseAdmin.auth.admin.getUserById(id),
  ]);
  if (profileError) throw profileError;
  if (authError) throw authError;
  const metadata = authResult.user?.user_metadata ?? {};
  return {
    id,
    fullName: profile.full_name || metadata.full_name || '',
    email: profile.contact_email || metadata.contact_email || authResult.user?.email || metadata.email || '',
    emailVerified: profile.contact_email_verified !== false,
    phone: profile.phone_number || authResult.user?.phone || metadata.phone || '',
    role: profile.active_role
      ? (profile.active_role === 'seller' ? 'Owner' : 'Renter')
      : roleToWeb(profile.role),
    loc: metadata.loc || null,
    avatarUrl: profile.avatar_url || null,
  };
}
function webListing(row, owner = null, includePrivate = false) {
  const source = row.state ?? {};
  const createdAt = ms(row.created_at);
  const publicListing = {
    ...source,
    id: Number(row.id),
    mode: source.mode === 'sale' ? 'sale' : 'rent',
    status: source.status || (row.public_status ? 'active' : 'draft'),
    price: Number(source.price || 0),
    bd: Number(source.bd || 0),
    ba: Number(source.ba || 0),
    size: Number(source.size ?? source.m2 ?? 0),
    createdAt,
    listedDays: Math.max(0, Math.floor((Date.now() - createdAt) / 86400000)),
    owner: owner ? { id: owner.id, name: owner.full_name || 'Owner', phone: owner.phone_number || undefined } : undefined,
  };
  if (!includePrivate) {
    delete publicListing.views;
    delete publicListing.saves;
    delete publicListing.inq;
  }
  return publicListing;
}
async function ownerState(userId) {
  const { data, error } = await supabaseAdmin
    .from('yenebet_owner_states')
    .select('*')
    .eq('user_id', userId)
    .maybeSingle();
  if (error) throw error;
  if (data) return data;
  const inserted = await supabaseAdmin
    .from('yenebet_owner_states')
    .insert({ user_id: userId, state: emptyOwnerState() })
    .select('*')
    .single();
  if (inserted.error) throw inserted.error;
  return inserted.data;
}
async function listingRow(id, publicOnly = false) {
  let query = supabaseAdmin.from('yenebet_listings').select('*').eq('id', id);
  if (publicOnly) query = query.eq('public_status', true);
  const { data, error } = await query.maybeSingle();
  if (error) throw error;
  return data;
}
async function listingOwner(id) {
  const { data, error } = await supabaseAdmin
    .from('profiles')
    .select('id, full_name, phone_number')
    .eq('id', id)
    .single();
  if (error) throw error;
  return data;
}
async function syncOwnerListings(userId, listings) {
  const output = [];
  for (const raw of listings) {
    const listing = { ...raw };
    const wantedId = Number(listing.id);
    const publicStatus = ['active', 'reserved'].includes(listing.status);
    let saved;
    if (Number.isSafeInteger(wantedId) && wantedId > 0) {
      const existing = await listingRow(wantedId);
      if (existing?.owner_id === userId) {
        const update = await supabaseAdmin
          .from('yenebet_listings')
          .update({ state: listing, public_status: publicStatus })
          .eq('id', wantedId)
          .eq('owner_id', userId)
          .select('*')
          .single();
        if (update.error) throw update.error;
        saved = update.data;
      }
    }
    if (!saved) {
      const insert = await supabaseAdmin
        .from('yenebet_listings')
        .insert({ owner_id: userId, state: listing, public_status: publicStatus })
        .select('*')
        .single();
      if (insert.error) throw insert.error;
      saved = insert.data;
    }
    output.push({ ...listing, id: Number(saved.id) });
  }
  return output;
}
async function postYenebetListing(listing) {
  if (!telegramConfigured()) return;
  const { data: prior, error: readError } = await supabaseAdmin.from('yenebet_telegram_web_listing_posts').select('status').eq('listing_id', listing.id).maybeSingle();
  if (readError) { console.error('Telegram listing delivery state unavailable', { code: readError.code }); return; }
  if (prior?.status === 'sent') return;
  if (prior?.status === 'pending') return;
  const claim = prior?.status === 'failed'
    ? await supabaseAdmin.from('yenebet_telegram_web_listing_posts').update({ status: 'pending', last_error: null }).eq('listing_id', listing.id).eq('status', 'failed').select('listing_id').maybeSingle()
    : await supabaseAdmin.from('yenebet_telegram_web_listing_posts').insert({ listing_id: listing.id, status: 'pending' }).select('listing_id').single();
  if (claim.error) {
    if (claim.error.code !== '23505') console.error('Telegram listing could not be queued', { code: claim.error.code });
    return;
  }
  if (!claim.data) return;
  const location = [listing.area, listing.sub, listing.region].filter(Boolean).join(', ');
  const price = Number(listing.price) || 0;
  const mode = listing.mode === 'sale' ? 'For sale' : 'For rent';
  const url = `${(env.YENEBET_WEB_ORIGIN || 'https://yenebet.vercel.app').replace(/\/$/, '')}/#listing/${encodeURIComponent(listing.id)}`;
  const text = [
    `<b>${escapeTelegramHtml(listing.title || 'Home listing')}</b>`,
    `${mode} · ETB ${price.toLocaleString('en-US')}${mode === 'For rent' ? ' / month' : ''}`,
    `${Number(listing.bd) || 0} bedrooms · ${Number(listing.ba) || 0} bathrooms`,
    escapeTelegramHtml(location),
    `<a href="${escapeTelegramHtml(url)}">View listing</a>`,
  ].join('\n');
  try {
    const sent = await telegramSendMessage(env.TELEGRAM_GROUP_CHAT_ID, text, { parse_mode: 'HTML', disable_web_page_preview: false });
    const { error } = await supabaseAdmin.from('yenebet_telegram_web_listing_posts').update({ status: 'sent', telegram_message_id: sent.message_id, sent_at: new Date().toISOString(), last_error: null }).eq('listing_id', listing.id);
    if (error) console.error('Telegram listing receipt could not be saved', { code: error.code });
  } catch (error) {
    await supabaseAdmin.from('yenebet_telegram_web_listing_posts').update({ status: 'failed', last_error: `Telegram HTTP ${error.status || 'error'}` }).eq('listing_id', listing.id);
    console.error('Telegram listing delivery failed', { status: error.status || null });
  }
}

// Public listings are intentionally available before sign-in.
yenebetRouter.get('/listings', async (req, res, next) => {
  try {
    const limit = Math.min(Math.max(Number(req.query.limit) || 30, 1), 100);
    const { data, error } = await supabaseAdmin
      .from('yenebet_listings')
      .select('*')
      .eq('public_status', true)
      .order('created_at', { ascending: false })
      .limit(limit);
    if (error) throw error;
    const owners = [...new Set((data ?? []).map((row) => row.owner_id))];
    const ownerResult = owners.length
      ? await supabaseAdmin.from('profiles').select('id, full_name, phone_number').in('id', owners)
      : { data: [] };
    if (ownerResult.error) throw ownerResult.error;
    const byOwner = new Map((ownerResult.data ?? []).map((row) => [row.id, row]));
    let items = (data ?? []).map((row) => webListing(row, byOwner.get(row.owner_id)));
    const q = String(req.query.q || '').trim().toLowerCase();
    if (q) items = items.filter((item) => `${item.title} ${item.loc} ${item.area} ${item.type}`.toLowerCase().includes(q));
    if (req.query.mode) items = items.filter((item) => item.mode === req.query.mode);
    if (req.query.type) items = items.filter((item) => String(item.type).toLowerCase() === String(req.query.type).toLowerCase());
    if (req.query.minPrice) items = items.filter((item) => item.price >= Number(req.query.minPrice));
    if (req.query.maxPrice) items = items.filter((item) => item.price <= Number(req.query.maxPrice));
    if (req.query.bd) items = items.filter((item) => item.bd >= Number(req.query.bd));
    res.json({ items, nextCursor: null });
  } catch (error) { next(error); }
});

yenebetRouter.get('/listings/:id', async (req, res, next) => {
  try {
    const row = await listingRow(req.params.id, true);
    if (!row) return fail(res, 404, 'Listing not found.', 'not_found');
    res.json(webListing(row, await listingOwner(row.owner_id)));
  } catch (error) { next(error); }
});

yenebetRouter.post('/listings/:id/report', optionalUser, async (req, res, next) => {
  try {
    const body = parse(z.object({ reason: z.string().trim().min(1).max(500) }), req.body, res);
    if (!body) return;
    const listing = await listingRow(req.params.id, true);
    if (!listing) return fail(res, 404, 'Listing not found.', 'not_found');
    const { error } = await supabaseAdmin.from('yenebet_listing_reports').insert({
      listing_id: listing.id, reporter_id: req.user?.id ?? null, reason: body.reason,
    });
    if (error) throw error;
    res.status(204).end();
  } catch (error) { next(error); }
});

yenebetRouter.post('/listings/:id/view', optionalUser, async (req, res, next) => {
  try {
    const row = await listingRow(req.params.id, true);
    if (!row) return fail(res, 404, 'Listing not found.', 'not_found');
    if (row.owner_id !== req.user?.id) {
      const state = { ...(row.state ?? {}) };
      state.views = Number(state.views || 0) + 1;
      const { error } = await supabaseAdmin.from('yenebet_listings').update({ state }).eq('id', row.id);
      if (error) throw error;
    }
    res.status(204).end();
  } catch (error) { next(error); }
});

yenebetRouter.use('/me', authenticate);
yenebetRouter.use('/owner', authenticate);
yenebetRouter.use('/chat', authenticate);

yenebetRouter.get('/me', async (req, res, next) => {
  try { res.json(await webUser(req.user.id)); } catch (error) { next(error); }
});
yenebetRouter.patch('/me', async (req, res, next) => {
  try {
    const body = parse(z.object({ fullName: z.string().trim().min(1).max(120).optional(), role: z.enum(['Owner', 'Renter']).optional(), loc: z.unknown().optional() }).passthrough(), req.body, res);
    if (!body) return;
    const update = {};
    if (body.fullName) update.full_name = body.fullName;
    if (body.role === 'Owner') {
      update.role = 'owner';
      update.roles = ['renter', 'seller'];
      update.active_role = 'seller';
      update.seller_terms_accepted_at = new Date().toISOString();
    } else if (body.role === 'Renter') {
      update.active_role = 'renter';
    }
    if (Object.keys(update).length) {
      const { error } = await supabaseAdmin.from('profiles').update(update).eq('id', req.user.id);
      if (error) throw error;
    }
    if (body.loc !== undefined) {
      const { data: authData, error } = await supabaseAdmin.auth.admin.getUserById(req.user.id);
      if (error) throw error;
      const { error: updateError } = await supabaseAdmin.auth.admin.updateUserById(req.user.id, { user_metadata: { ...(authData.user.user_metadata ?? {}), loc: body.loc } });
      if (updateError) throw updateError;
    }
    res.json(await webUser(req.user.id));
  } catch (error) { next(error); }
});
yenebetRouter.delete('/me/favorites/:id', async (req, res, next) => {
  try { const { error } = await supabaseAdmin.from('yenebet_favorites').delete().eq('user_id', req.user.id).eq('listing_id', req.params.id); if (error) throw error; res.status(204).end(); } catch (error) { next(error); }
});
yenebetRouter.put('/me/favorites/:id', async (req, res, next) => {
  try {
    const listing = await listingRow(req.params.id, true);
    if (!listing) return fail(res, 404, 'Listing not found.', 'not_found');
    const { error } = await supabaseAdmin.from('yenebet_favorites').upsert({ user_id: req.user.id, listing_id: listing.id });
    if (error) throw error;
    res.status(204).end();
  } catch (error) { next(error); }
});
yenebetRouter.get('/me/favorites', async (req, res, next) => {
  try { const { data, error } = await supabaseAdmin.from('yenebet_favorites').select('listing_id').eq('user_id', req.user.id); if (error) throw error; res.json({ ids: (data ?? []).map((item) => Number(item.listing_id)) }); } catch (error) { next(error); }
});

function viewingDto(row, listing) {
  return { id: row.id, listingId: Number(row.listing_id), title: listing?.state?.title || 'Property viewing', location: listing?.state?.loc || listing?.state?.area || '', scheduledAt: row.scheduled_at, status: row.status, notifyOwner: row.notify_owner, renterName: row.renter?.full_name || '' };
}
async function notifyViewingOwner(viewing, listing, kind) {
  try {
    const { data: renter, error: renterError } = await supabaseAdmin.from('profiles').select('full_name').eq('id', viewing.renter_id).maybeSingle();
    if (renterError) throw renterError;
    const when = new Date(viewing.scheduled_at);
    const date = new Intl.DateTimeFormat('en', { timeZone: 'Africa/Addis_Ababa', weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(when);
    const time = new Intl.DateTimeFormat('en', { timeZone: 'Africa/Addis_Ababa', hour: 'numeric', minute: '2-digit', hour12: true }).format(when);
    const { error } = await supabaseAdmin.from('notifications').insert({
      user_id: viewing.owner_id,
      type: 'property_viewing',
      title: kind === 'rescheduled' ? 'Viewing rescheduled' : 'New viewing request',
      body: `${renter?.full_name || 'A renter'} ${kind === 'rescheduled' ? 'rescheduled a viewing' : 'requested a viewing'} for ${listing?.state?.title || 'your property'} on ${date} at ${time} Addis Ababa time.`,
      data: { viewing_id: viewing.id, listing_id: viewing.listing_id, scheduled_at: viewing.scheduled_at },
      dedupe_key: `viewing:${viewing.id}:${kind}:${viewing.scheduled_at}`,
    });
    if (error && error.code !== '23505') throw error;
  } catch (error) { console.error('[yenebet] viewing notification failed', error); }
}
const viewingTime = z.string().datetime({ offset: true }).refine((value) => Date.parse(value) > Date.now(), 'Choose a future date and time.');
yenebetRouter.get('/me/viewings', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin.from('yenebet_viewings').select('*').eq('renter_id', req.user.id).in('status', ['requested','confirmed']).gte('scheduled_at', new Date().toISOString()).order('scheduled_at').limit(20);
    if (error) throw error;
    const ids = [...new Set((data ?? []).map((item) => item.listing_id))];
    const result = ids.length ? await supabaseAdmin.from('yenebet_listings').select('id,state').in('id', ids) : { data: [] };
    if (result.error) throw result.error;
    const listings = new Map((result.data ?? []).map((item) => [String(item.id), item]));
    res.json({ items: (data ?? []).map((item) => viewingDto(item, listings.get(String(item.listing_id)))) });
  } catch (error) { next(error); }
});
yenebetRouter.get('/owner/viewings', async (req, res, next) => {
  try {
    if (!requireOwner(req, res)) return;
    const { data, error } = await supabaseAdmin.from('yenebet_viewings').select('*').eq('owner_id', req.user.id).in('status', ['requested','confirmed']).gte('scheduled_at', new Date().toISOString()).order('scheduled_at').limit(50);
    if (error) throw error;
    const ids = [...new Set((data ?? []).map((item) => item.listing_id))];
    const renters = [...new Set((data ?? []).map((item) => item.renter_id))];
    const [result, people] = await Promise.all([
      ids.length ? supabaseAdmin.from('yenebet_listings').select('id,state').in('id', ids) : { data: [] },
      renters.length ? supabaseAdmin.from('profiles').select('id,full_name').in('id', renters) : { data: [] },
    ]);
    if (result.error) throw result.error; if (people.error) throw people.error;
    const listings = new Map((result.data ?? []).map((item) => [String(item.id), item]));
    const profiles = new Map((people.data ?? []).map((item) => [item.id, item]));
    res.json({ items: (data ?? []).map((item) => viewingDto({ ...item, renter: profiles.get(item.renter_id) }, listings.get(String(item.listing_id)))) });
  } catch (error) { next(error); }
});
yenebetRouter.post('/listings/:id/viewings', authenticate, async (req, res, next) => {
  try {
    const body = parse(z.object({ scheduledAt: viewingTime, notifyOwner: z.boolean().default(true) }), req.body, res); if (!body) return;
    const listing = await listingRow(req.params.id, true);
    if (!listing) return fail(res, 404, 'Listing not found.', 'not_found');
    if (listing.owner_id === req.user.id) return fail(res, 403, 'You cannot book a viewing for your own listing.', 'forbidden');
    const inserted = await supabaseAdmin.from('yenebet_viewings').insert({ listing_id: listing.id, renter_id: req.user.id, owner_id: listing.owner_id, scheduled_at: body.scheduledAt, notify_owner: body.notifyOwner }).select('*').single();
    if (inserted.error) throw inserted.error;
    if (body.notifyOwner) await notifyViewingOwner(inserted.data, listing, 'requested');
    res.status(201).json(viewingDto(inserted.data, listing));
  } catch (error) { next(error); }
});
yenebetRouter.patch('/me/viewings/:id', async (req, res, next) => {
  try {
    const body = parse(z.object({ scheduledAt: viewingTime, notifyOwner: z.boolean().default(true) }), req.body, res); if (!body) return;
    const current = await supabaseAdmin.from('yenebet_viewings').select('*').eq('id', req.params.id).eq('renter_id', req.user.id).in('status', ['requested','confirmed']).maybeSingle();
    if (current.error) throw current.error;
    if (!current.data) return fail(res, 404, 'Viewing not found.', 'not_found');
    const updated = await supabaseAdmin.from('yenebet_viewings').update({ scheduled_at: body.scheduledAt, notify_owner: body.notifyOwner, status: 'requested' }).eq('id', current.data.id).select('*').single();
    if (updated.error) throw updated.error;
    if (body.notifyOwner) {
      const listing = await listingRow(current.data.listing_id);
      await notifyViewingOwner(updated.data, listing, 'rescheduled');
    }
    const listing = await listingRow(current.data.listing_id);
    res.json(viewingDto(updated.data, listing));
  } catch (error) { next(error); }
});

yenebetRouter.get('/me/profile', async (req, res, next) => renterData(req, res, next, 'profile_data', 'data'));
yenebetRouter.put('/me/profile', async (req, res, next) => updateRenterData(req, res, next, 'profile_data', 'data'));
yenebetRouter.get('/me/reminders', async (req, res, next) => renterData(req, res, next, 'reminders', null));
yenebetRouter.put('/me/reminders', async (req, res, next) => updateRenterData(req, res, next, 'reminders', null));
yenebetRouter.get('/me/notification-prefs', async (req, res, next) => renterData(req, res, next, 'notification_prefs', null));
yenebetRouter.put('/me/notification-prefs', async (req, res, next) => updateRenterData(req, res, next, 'notification_prefs', null));

yenebetRouter.get('/owner/state', async (req, res, next) => {
  try {
    if (!requireOwner(req, res)) return;
    const record = await ownerState(req.user.id);
    res.set('ETag', etag(record.version)).json(record.state);
  } catch (error) { next(error); }
});
yenebetRouter.put('/owner/state', async (req, res, next) => {
  try {
    if (!requireOwner(req, res)) return;
    const body = parse(z.object({ listings: z.array(z.object({}).passthrough()).max(500), leads: z.array(z.unknown()).optional(), tenants: z.array(z.unknown()).optional(), notifs: z.array(z.unknown()).optional() }).passthrough(), req.body, res);
    if (!body) return;
    const record = await ownerState(req.user.id);
    const match = req.get('If-Match');
    if (match && match !== etag(record.version)) return fail(res, 412, 'This workspace changed on another device.', 'conflict');
    const listings = await syncOwnerListings(req.user.id, body.listings);
    const nextState = { ...emptyOwnerState(), ...body, listings };
    const version = record.version + 1;
    const { error } = await supabaseAdmin.from('yenebet_owner_states').update({ state: nextState, version }).eq('user_id', req.user.id);
    if (error) throw error;
    await Promise.all(listings.filter((listing) => ['active', 'reserved'].includes(listing.status)).map(postYenebetListing));
    res.set('ETag', etag(version)).json(nextState);
  } catch (error) { next(error); }
});

yenebetRouter.post('/listings/:id/contact', authenticate, async (req, res, next) => {
  try {
    const body = parse(z.object({ message: z.string().trim().min(1).max(2000), phone: z.string().trim().max(40).optional() }), req.body, res);
    if (!body) return;
    const listing = await listingRow(req.params.id, true);
    if (!listing) return fail(res, 404, 'Listing not found.', 'not_found');
    if (listing.owner_id === req.user.id) return fail(res, 403, 'You cannot message your own listing.', 'forbidden');
    let { data: thread, error } = await supabaseAdmin.from('yenebet_chat_threads').select('*').eq('listing_id', listing.id).eq('renter_id', req.user.id).eq('owner_id', listing.owner_id).maybeSingle();
    if (error) throw error;
    let created = false;
    if (!thread) {
      const inserted = await supabaseAdmin.from('yenebet_chat_threads').insert({ listing_id: listing.id, renter_id: req.user.id, owner_id: listing.owner_id, last_message: body.message, last_message_at: new Date().toISOString() }).select('*').single();
      if (inserted.error) throw inserted.error;
      thread = inserted.data; created = true;
    }
    if (created) await insertMessage(thread.id, req.user.id, body.message);
    res.status(created ? 201 : 200).json({ leadId: null, threadId: thread.id });
  } catch (error) { next(error); }
});

yenebetRouter.get('/chat/threads', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin.from('yenebet_chat_threads').select('*').or(`renter_id.eq.${req.user.id},owner_id.eq.${req.user.id}`).order('last_message_at', { ascending: false });
    if (error) throw error;
    const otherIds = [...new Set((data ?? []).map((thread) => thread.renter_id === req.user.id ? thread.owner_id : thread.renter_id))];
    const listingIds = [...new Set((data ?? []).map((thread) => thread.listing_id))];
    const [people, listings] = await Promise.all([
      otherIds.length ? supabaseAdmin.from('profiles').select('id,full_name').in('id', otherIds) : { data: [] },
      listingIds.length ? supabaseAdmin.from('yenebet_listings').select('id,state').in('id', listingIds) : { data: [] },
    ]);
    if (people.error) throw people.error; if (listings.error) throw listings.error;
    const person = new Map((people.data ?? []).map((row) => [row.id, row]));
    const listing = new Map((listings.data ?? []).map((row) => [String(row.id), row]));
    const items = await Promise.all((data ?? []).map(async (thread) => {
      const otherId = thread.renter_id === req.user.id ? thread.owner_id : thread.renter_id;
      const { count, error: countError } = await supabaseAdmin.from('yenebet_chat_messages').select('*', { count: 'exact', head: true }).eq('thread_id', thread.id).neq('sender_id', req.user.id).is('read_at', null);
      if (countError) throw countError;
      return { id: thread.id, listingId: Number(thread.listing_id), title: listing.get(String(thread.listing_id))?.state?.title || 'Listing', with: { id: otherId, name: person.get(otherId)?.full_name || 'Yenebet member' }, last: thread.last_message, lastTs: ms(thread.last_message_at), unread: count ?? 0 };
    }));
    res.json({ items });
  } catch (error) { next(error); }
});

yenebetRouter.get('/chat/threads/:id/messages', async (req, res, next) => {
  try {
    if (!(await threadForUser(req.params.id, req.user.id))) return fail(res, 404, 'Conversation not found.', 'not_found');
    const { data, error } = await supabaseAdmin.from('yenebet_chat_messages').select('*').eq('thread_id', req.params.id).order('created_at');
    if (error) throw error;
    res.json({ items: (data ?? []).map((message) => ({ id: message.id, from: message.sender_id, text: message.body, ts: ms(message.created_at) })), nextCursor: null });
  } catch (error) { next(error); }
});
yenebetRouter.post('/chat/threads/:id/messages', async (req, res, next) => {
  try {
    const body = parse(z.object({ text: z.string().trim().min(1).max(2000) }), req.body, res); if (!body) return;
    if (!(await threadForUser(req.params.id, req.user.id))) return fail(res, 404, 'Conversation not found.', 'not_found');
    res.status(201).json(await insertMessage(req.params.id, req.user.id, body.text));
  } catch (error) { next(error); }
});
yenebetRouter.post('/chat/threads/:id/read', async (req, res, next) => {
  try {
    if (!(await threadForUser(req.params.id, req.user.id))) return fail(res, 404, 'Conversation not found.', 'not_found');
    const { error } = await supabaseAdmin.from('yenebet_chat_messages').update({ read_at: new Date().toISOString() }).eq('thread_id', req.params.id).neq('sender_id', req.user.id).is('read_at', null);
    if (error) throw error;
    res.status(204).end();
  } catch (error) { next(error); }
});

yenebetRouter.get('/listings/:id/reviews', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin.from('yenebet_reviews').select('*, profiles(full_name)').eq('listing_id', req.params.id).order('created_at', { ascending: false });
    if (error) throw error;
    const items = (data ?? []).map((review) => ({ id: review.id, hid: Number(req.params.id), name: review.profiles?.full_name || 'Yenebet member', stars: review.stars, rented: review.rented, ts: ms(review.created_at), text: review.body, uid: review.user_id }));
    const d = [0, 0, 0, 0, 0, 0]; items.forEach((review) => { d[review.stars] += 1; });
    res.json({ stats: { n: items.length, avg: items.length ? items.reduce((sum, item) => sum + item.stars, 0) / items.length : 0, d }, items });
  } catch (error) { next(error); }
});
yenebetRouter.put('/listings/:id/reviews/me', authenticate, async (req, res, next) => {
  try { const body = parse(z.object({ stars: z.number().int().min(1).max(5), rented: z.boolean().default(false), text: z.string().trim().max(2000).default('') }), req.body, res); if (!body) return; const { data, error } = await supabaseAdmin.from('yenebet_reviews').upsert({ listing_id: req.params.id, user_id: req.user.id, stars: body.stars, rented: body.rented, body: body.text }, { onConflict: 'listing_id,user_id' }).select().single(); if (error) throw error; res.json({ id: data.id, stars: data.stars, rented: data.rented, text: data.body, ts: ms(data.updated_at) }); } catch (error) { next(error); }
});
yenebetRouter.delete('/listings/:id/reviews/me', authenticate, async (req, res, next) => { try { const { error } = await supabaseAdmin.from('yenebet_reviews').delete().eq('listing_id', req.params.id).eq('user_id', req.user.id); if (error) throw error; res.status(204).end(); } catch (error) { next(error); } });

// Auth is deliberately backed by Supabase Auth. The v128 verification UI is
// supported only when a delivery provider is configured; see SETUP.md.
yenebetRouter.post('/auth/signin', async (req, res, next) => {
  try {
    const body = parse(z.object({ id: z.string().trim().min(3), password: z.string().min(1) }), req.body, res); if (!body) return;
    const email = await authEmailForIdentifier(body.id);
    if (!email) return fail(res, 401, 'Email or password is incorrect.', 'bad_credentials');
    const { data, error } = await supabaseAdmin.auth.signInWithPassword({ email, password: body.password });
    if (error || !data.session) return fail(res, 401, 'Email or password is incorrect.', 'bad_credentials');
    res.json(sessionResponse(data.session, await webUser(data.user.id)));
  } catch (error) { next(error); }
});
yenebetRouter.get('/auth/oauth/google', async (req, res, next) => {
  try {
    if (!env.GOOGLE_OAUTH_ENABLED || !env.SUPABASE_ANON_KEY || !env.YENEBET_WEB_ORIGIN) return fail(res, 503, 'Google sign-in is temporarily unavailable.', 'google_unavailable');
    const client = createClient(env.SUPABASE_URL, env.SUPABASE_ANON_KEY, { auth: { flowType: 'implicit', autoRefreshToken: false, persistSession: false } });
    const { data, error } = await client.auth.signInWithOAuth({ provider: 'google', options: { redirectTo: `${env.YENEBET_WEB_ORIGIN.replace(/\/$/, '')}/#oauth-callback` } });
    if (error || !data.url) return fail(res, 503, 'Google sign-in is temporarily unavailable.', 'google_unavailable');
    res.json({ url: data.url });
  } catch (error) { next(error); }
});
yenebetRouter.post('/auth/oauth/session', async (req, res, next) => {
  try {
    const body = parse(z.object({ accessToken: z.string().min(20), refreshToken: z.string().trim().min(1) }), req.body, res); if (!body) return;
    const { data: validated, error: validationError } = await supabaseAdmin.auth.getUser(body.accessToken);
    if (validationError || !validated.user) return fail(res, 401, 'Google sign-in could not be verified. Please try again.', 'oauth_invalid');
    if (!env.SUPABASE_ANON_KEY) return fail(res, 503, 'Google sign-in is temporarily unavailable.', 'google_unavailable');
    const client = createClient(env.SUPABASE_URL, env.SUPABASE_ANON_KEY, { auth: { autoRefreshToken: false, persistSession: false } });
    const { data, error } = await client.auth.setSession({ access_token: body.accessToken, refresh_token: body.refreshToken });
    if (error || !data.session || data.user.id !== validated.user.id) return fail(res, 401, 'Google sign-in could not be verified. Please try again.', 'oauth_invalid');
    res.json(sessionResponse(data.session, await webUser(validated.user.id)));
  } catch (error) { next(error); }
});
yenebetRouter.post('/auth/telegram/signup', async (req, res, next) => {
  try {
    const body = parse(z.object({ email: z.string().trim().email(), phone: z.string().trim().min(6).max(40) }), req.body, res); if (!body) return;
    if (!telegramConfigured() || !env.TELEGRAM_BOT_USERNAME) return fail(res, 503, 'Telegram verification is temporarily unavailable. Please try again later.', 'telegram_unavailable');
    const email = body.email.toLowerCase();
    const phone = normalizedPhone(body.phone);
    if (!/^09\d{8}$/.test(phone)) return fail(res, 400, 'Enter a valid Ethiopian mobile number.', 'invalid_phone');
    const conflict = await signupIdentifierConflict(email, phone);
    if (conflict) return signupConflict(res, conflict);
    const challenge = await createTelegramChallenge({ purpose: 'signup', email, phone });
    res.status(201).json({ id: challenge.id, url: `https://t.me/${env.TELEGRAM_BOT_USERNAME}?start=${challenge.code}`, expiresInSec: 600 });
  } catch (error) { next(error); }
});
yenebetRouter.get('/auth/telegram/signup/:id', async (req, res, next) => {
  try {
    const id = z.string().uuid().safeParse(req.params.id); if (!id.success) return fail(res, 404, 'Verification request not found.', 'not_found');
    const { data, error } = await supabaseAdmin.from('yenebet_telegram_challenges').select('verified_at,expires_at,consumed_at').eq('id', id.data).eq('purpose', 'signup').maybeSingle();
    if (error) throw error;
    if (!data || data.consumed_at || new Date(data.expires_at).getTime() <= Date.now()) return fail(res, 410, 'This Telegram verification link has expired. Start again to get a new one.', 'telegram_challenge_expired');
    res.json({ verified: Boolean(data.verified_at) });
  } catch (error) { next(error); }
});
yenebetRouter.post('/me/telegram/link', authenticate, async (req, res, next) => {
  try {
    if (!telegramConfigured() || !env.TELEGRAM_BOT_USERNAME) return fail(res, 503, 'Telegram linking is temporarily unavailable. Please try again later.', 'telegram_unavailable');
    const challenge = await createTelegramChallenge({ purpose: 'link', userId: req.user.id });
    res.status(201).json({ id: challenge.id, url: `https://t.me/${env.TELEGRAM_BOT_USERNAME}?start=${challenge.code}`, expiresInSec: 600 });
  } catch (error) { next(error); }
});
yenebetRouter.get('/me/telegram/link/:id', authenticate, async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin.from('yenebet_telegram_challenges').select('verified_at,expires_at').eq('id', req.params.id).eq('user_id', req.user.id).eq('purpose', 'link').maybeSingle();
    if (error) throw error;
    if (!data || new Date(data.expires_at).getTime() <= Date.now()) return fail(res, 410, 'This Telegram link has expired. Start again to get a new one.', 'telegram_challenge_expired');
    res.json({ verified: Boolean(data.verified_at) });
  } catch (error) { next(error); }
});
yenebetRouter.get('/me/telegram', authenticate, async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin.from('telegram_links').select('chat_id,linked_at,active').eq('user_id', req.user.id).maybeSingle();
    if (error) throw error;
    res.json({ connected: Boolean(data?.active), linkedAt: data?.linked_at || null });
  } catch (error) { next(error); }
});
yenebetRouter.delete('/me/telegram', authenticate, async (req, res, next) => {
  try {
    const { error } = await supabaseAdmin.from('telegram_links').update({ active: false }).eq('user_id', req.user.id);
    if (error) throw error;
    res.status(204).end();
  } catch (error) { next(error); }
});
yenebetRouter.post('/me/email/verification/send', authenticate, async (req, res, next) => {
  try {
    const { data: profile, error } = await supabaseAdmin.from('profiles').select('contact_email,contact_email_verified').eq('id', req.user.id).single();
    if (error) throw error;
    if (!profile.contact_email) return fail(res, 400, 'Add an email address to your profile first.', 'email_missing');
    if (profile.contact_email_verified) return res.json({ sent: false, verified: true });
    const email = profile.contact_email.toLowerCase();
    const recentSince = new Date(Date.now() - 60_000).toISOString();
    const { data: recent, error: recentError } = await supabaseAdmin.from('yenebet_verification_codes').select('id').eq('channel', 'email').eq('destination', email).gt('created_at', recentSince).limit(1).maybeSingle();
    if (recentError) throw recentError;
    if (recent) return fail(res, 429, 'Please wait a minute before requesting another code.', 'rate_limited');
    if (!env.BREVO_API_KEY || !env.BREVO_SENDER_EMAIL) return fail(res, 503, "We can't send a verification code right now. Please try again later.", 'verification_unavailable');
    const code = String(crypto.randomInt(100000, 1000000));
    const { error: insertError } = await supabaseAdmin.from('yenebet_verification_codes').insert({ channel: 'email', destination: email, code_hash: codeHash('email', email, code), expires_at: new Date(Date.now() + 600_000).toISOString() });
    if (insertError) throw insertError;
    try { await sendBrevoEmail(email, 'Your Yene Bet verification code', verificationHtml(code)); }
    catch (deliveryError) {
      console.error('Email verification delivery failed', { status: deliveryError?.status ?? null });
      return fail(res, 502, "We can't send a verification code right now. Please try again later.", 'email_delivery_failed');
    }
    res.json({ sent: true, expiresInSec: 600, resendAfterSec: 60 });
  } catch (error) { next(error); }
});
yenebetRouter.post('/me/email/verification/check', authenticate, async (req, res, next) => {
  try {
    const body = parse(z.object({ code: z.string().regex(/^\d{6}$/) }), req.body, res); if (!body) return;
    const { data: profile, error: profileError } = await supabaseAdmin.from('profiles').select('contact_email,contact_email_verified').eq('id', req.user.id).single();
    if (profileError) throw profileError;
    if (!profile.contact_email) return fail(res, 400, 'Add an email address to your profile first.', 'email_missing');
    if (profile.contact_email_verified) return res.json({ verified: true });
    const email = profile.contact_email.toLowerCase();
    const { data, error } = await supabaseAdmin.from('yenebet_verification_codes').select('*').eq('channel', 'email').eq('destination', email).is('verified_at', null).gt('expires_at', new Date().toISOString()).order('created_at', { ascending: false }).limit(1).maybeSingle();
    if (error) throw error;
    const hash = codeHash('email', email, body.code);
    const valid = !!data && data.attempts < 5 && crypto.timingSafeEqual(Buffer.from(data.code_hash), Buffer.from(hash));
    if (data) await supabaseAdmin.from('yenebet_verification_codes').update(valid ? { verified_at: new Date().toISOString() } : { attempts: data.attempts + 1 }).eq('id', data.id);
    if (!valid) return fail(res, 422, 'That code is invalid or expired. Request a new one and try again.', 'invalid_code');
    const { data: authResult, error: authError } = await supabaseAdmin.auth.admin.getUserById(req.user.id);
    if (authError) throw authError;
    if (authResult.user?.email?.endsWith('@accounts.yenebet.invalid')) {
      const { error: emailError } = await supabaseAdmin.auth.admin.updateUserById(req.user.id, { email, email_confirm: true });
      if (emailError) return fail(res, 409, 'This email address is already connected to another account. Keep Telegram connected or use a different email.', 'email_taken');
    }
    const { error: updateError } = await supabaseAdmin.from('profiles').update({ contact_email_verified: true }).eq('id', req.user.id);
    if (updateError) throw updateError;
    res.json({ verified: true });
  } catch (error) { next(error); }
});
yenebetRouter.post('/telegram/webhook', async (req, res, next) => {
  try {
    const supplied = String(req.get('x-telegram-bot-api-secret-token') || '');
    const expected = env.TELEGRAM_WEBHOOK_SECRET || '';
    if (!expected || supplied.length !== expected.length || !crypto.timingSafeEqual(Buffer.from(supplied), Buffer.from(expected))) return fail(res, 401, 'Unauthorized.', 'unauthorized');
    const message = req.body?.message;
    const command = typeof message?.text === 'string' && /^\/start(?:@[A-Za-z0-9_]+)?\s+([A-Za-z0-9_-]{20,64})$/.exec(message.text.trim());
    if (!command || message.chat?.type !== 'private') return res.status(200).json({ ok: true });
    const codeHash = crypto.createHash('sha256').update(command[1]).digest('hex');
    const { data: challenge, error } = await supabaseAdmin.from('yenebet_telegram_challenges').select('*').eq('code_hash', codeHash).is('consumed_at', null).gt('expires_at', new Date().toISOString()).maybeSingle();
    if (error) throw error;
    if (!challenge) {
      await telegramSendMessage(message.chat.id, 'This Yenebet verification link has expired. Return to Yenebet and request a new one.');
      return res.status(200).json({ ok: true });
    }
    const chatId = String(message.chat.id);
    const { error: updateError } = await supabaseAdmin.from('yenebet_telegram_challenges').update({ chat_id: chatId, verified_at: new Date().toISOString() }).eq('id', challenge.id).is('consumed_at', null);
    if (updateError) throw updateError;
    if (challenge.purpose === 'link') {
      const { data: existingLink, error: existingLinkError } = await supabaseAdmin.from('telegram_links').select('user_id').eq('chat_id', chatId).eq('active', true).maybeSingle();
      if (existingLinkError) throw existingLinkError;
      if (existingLink && existingLink.user_id !== challenge.user_id) {
        await telegramSendMessage(chatId, 'This Telegram account is already connected to another Yenebet account. Disconnect it there first.');
        return res.status(200).json({ ok: true });
      }
      const { error: linkError } = await supabaseAdmin.from('telegram_links').upsert({ user_id: challenge.user_id, chat_id: chatId, active: true }, { onConflict: 'user_id' });
      if (linkError) throw linkError;
    }
    await telegramSendMessage(chatId, 'Telegram is connected to your Yenebet account. You can return to the app now.');
    res.status(200).json({ ok: true });
  } catch (error) { next(error); }
});
yenebetRouter.post('/auth/signup', async (req, res, next) => {
  try {
    const body = parse(z.object({
      fullName: z.string().trim().min(2).max(120),
      email: z.string().trim().email(),
      phone: z.string().trim().min(6).max(40),
      password: z.string().min(6).max(64),
      role: z.enum(['Owner', 'Renter']).default('Renter'),
      verificationMethod: z.enum(['email', 'telegram']).default('email'),
      telegramChallengeId: z.string().uuid().optional(),
      loc: z.unknown().optional(),
    }), req.body, res);
    if (!body) return;
    const email = body.email.toLowerCase();
    const phone = normalizedPhone(body.phone);
    if (!/^09\d{8}$/.test(phone)) return fail(res, 400, 'Enter a valid Ethiopian mobile number.', 'invalid_phone');
    const conflict = await signupIdentifierConflict(email, phone);
    if (conflict) return signupConflict(res, conflict);
    let verifiedTelegram = null;
    if (body.verificationMethod === 'email') {
      const { data: verified, error: verificationError } = await supabaseAdmin.from('yenebet_verification_codes').select('verified_at').eq('channel', 'email').eq('destination', email).not('verified_at', 'is', null).gt('expires_at', new Date().toISOString()).order('created_at', { ascending: false }).limit(1).maybeSingle();
      if (verificationError) throw verificationError;
      if (!verified) return fail(res, 422, 'Verify your email before creating an account.', 'code_not_verified');
    } else {
      if (!body.telegramChallengeId) return fail(res, 422, 'Connect Telegram to verify your account.', 'telegram_not_verified');
      const { data, error } = await supabaseAdmin.from('yenebet_telegram_challenges').select('*').eq('id', body.telegramChallengeId).eq('purpose', 'signup').eq('email', email).eq('phone', phone).not('verified_at', 'is', null).is('consumed_at', null).gt('expires_at', new Date().toISOString()).maybeSingle();
      if (error) throw error;
      if (!data?.chat_id) return fail(res, 422, 'Connect Telegram to verify your account.', 'telegram_not_verified');
      verifiedTelegram = data;
      const { data: existingTelegram, error: existingTelegramError } = await supabaseAdmin.from('telegram_links').select('user_id').eq('chat_id', data.chat_id).eq('active', true).maybeSingle();
      if (existingTelegramError) throw existingTelegramError;
      if (existingTelegram && existingTelegram.user_id !== data.user_id) return fail(res, 409, 'This Telegram account is already linked to another Yenebet account.', 'telegram_taken');
    }
    const authEmail = body.verificationMethod === 'email' ? email : `yb-${crypto.randomBytes(18).toString('hex')}@accounts.yenebet.invalid`;
    const { data: created, error: createError } = await supabaseAdmin.auth.admin.createUser({
      email: authEmail, password: body.password, email_confirm: true,
      user_metadata: {
        full_name: body.fullName,
        phone,
        phone_number: phone,
        contact_email: email,
        contact_email_verified: body.verificationMethod === 'email',
        loc: body.loc ?? null,
      },
    });
    if (createError || !created.user) {
      const conflictAfterCreate = await signupIdentifierConflict(email, phone);
      if (conflictAfterCreate) return signupConflict(res, conflictAfterCreate);
      if (createError?.message?.toLowerCase().includes('already')) return signupConflict(res, 'email');
      if (/yenebet_phone_taken/i.test(createError?.message ?? '')) return signupConflict(res, 'phone');
      throw createError;
    }
    const { error: profileError } = await supabaseAdmin.from('profiles').upsert({
      id: created.user.id,
      full_name: body.fullName,
      role: roleToDb(body.role),
      phone_number: phone,
      contact_email: email,
      contact_email_verified: body.verificationMethod === 'email',
    });
    if (profileError) {
      if (/yenebet_phone_taken/i.test(profileError.message ?? '')) return signupConflict(res, 'phone');
      if (/yenebet_email_taken/i.test(profileError.message ?? '')) return signupConflict(res, 'email');
      throw profileError;
    }
    if (verifiedTelegram) {
      const { error } = await supabaseAdmin.from('telegram_links').upsert({ user_id: created.user.id, chat_id: verifiedTelegram.chat_id, active: true }, { onConflict: 'user_id' });
      if (error) throw error;
      await supabaseAdmin.from('yenebet_telegram_challenges').update({ consumed_at: new Date().toISOString() }).eq('id', verifiedTelegram.id);
    }
    const { data: sessionData, error: sessionError } = await supabaseAdmin.auth.signInWithPassword({ email: authEmail, password: body.password });
    if (sessionError || !sessionData.session) throw sessionError ?? new Error('Account was created but could not sign in.');
    res.status(201).json(sessionResponse(sessionData.session, await webUser(created.user.id)));
  } catch (error) { next(error); }
});
yenebetRouter.post('/auth/refresh', async (req, res, next) => {
  try { const body = parse(z.object({ refreshToken: z.string().min(1) }), req.body, res); if (!body) return; const { data, error } = await supabaseAdmin.auth.refreshSession({ refresh_token: body.refreshToken }); if (error || !data.session) return fail(res, 401, 'Your session has ended. Please sign in again.', 'invalid_token'); res.json(sessionResponse(data.session, await webUser(data.user.id))); } catch (error) { next(error); }
});
yenebetRouter.post('/auth/signout', async (req, res) => { res.status(204).end(); });
yenebetRouter.post('/auth/password/forgot', async (req, res, next) => {
  try {
    const body = parse(z.object({ email: z.string().trim().email(), method: z.enum(['email', 'telegram']).default('email') }), req.body, res); if (!body) return;
    const origin = env.YENEBET_WEB_ORIGIN;
    try {
      if (!origin) return res.status(204).end();
      const email = body.email.toLowerCase();
      const { data: profile, error: profileError } = await supabaseAdmin.from('profiles').select('id,contact_email_verified').ilike('contact_email', email).maybeSingle();
      if (profileError) throw profileError;
      if (!profile) return res.status(204).end();
      const { data: userResult, error: userError } = await supabaseAdmin.auth.admin.getUserById(profile.id);
      if (userError || !userResult.user?.email) return res.status(204).end();
      const { data, error } = await supabaseAdmin.auth.admin.generateLink({ type: 'recovery', email: userResult.user.email, options: { redirectTo: `${origin.replace(/\/$/, '')}/#reset` } });
      const actionLink = data?.properties?.action_link;
      if (error || !actionLink) return res.status(204).end();
      if (body.method === 'email') {
        if (profile.contact_email_verified && env.BREVO_API_KEY && env.BREVO_SENDER_EMAIL) await sendBrevoEmail(email, 'Reset your password', passwordResetHtml(actionLink));
      } else {
        const { data: linked, error: linkError } = await supabaseAdmin.from('telegram_links').select('chat_id').eq('user_id', profile.id).eq('active', true).maybeSingle();
        if (linkError) throw linkError;
        if (linked?.chat_id && telegramConfigured()) {
          await telegramSendMessage(linked.chat_id, `Yenebet password reset\n\nIf you requested this, open this secure, one-time link to choose a new password:\n${actionLink}\n\nIf you did not request this, ignore this message.`, { disable_web_page_preview: true });
        }
      }
    } catch (deliveryError) {
      console.error('Password recovery delivery failed', { status: deliveryError?.status || null, code: deliveryError?.code || null });
    }
    // Always return success so email addresses cannot be enumerated.
    res.status(204).end();
  } catch (error) { next(error); }
});
yenebetRouter.post('/auth/password', authenticate, async (req, res, next) => {
  try {
    const body = parse(z.object({ current: z.string().min(1), next: z.string().min(6).max(64) }), req.body, res); if (!body) return;
    if (!(await passwordMatches(req.user.id, body.current))) return fail(res, 403, 'Current password is incorrect.', 'bad_credentials');
    const { error } = await supabaseAdmin.auth.admin.updateUserById(req.user.id, { password: body.next });
    if (error) throw error;
    res.status(204).end();
  } catch (error) { next(error); }
});
yenebetRouter.delete('/me', async (req, res, next) => {
  try {
    const body = parse(z.object({ password: z.string().min(1) }), req.body, res); if (!body) return;
    if (!(await passwordMatches(req.user.id, body.password))) return fail(res, 403, 'Password is incorrect.', 'bad_credentials');
    const { error } = await supabaseAdmin.auth.admin.deleteUser(req.user.id);
    if (error) throw error;
    res.status(204).end();
  } catch (error) { next(error); }
});
yenebetRouter.post('/auth/code/send', async (req, res, next) => {
  try {
  const body = parse(z.object({ channel: z.literal('email'), to: z.string().trim().email().max(180), phone: z.string().trim().min(6).max(40).optional() }), req.body, res); if (!body) return;
  const email = body.to.toLowerCase();
  if (body.phone) {
    const phone = normalizedPhone(body.phone);
    if (!/^09\d{8}$/.test(phone)) return fail(res, 400, 'Enter a valid Ethiopian mobile number.', 'invalid_phone');
    const conflict = await signupIdentifierConflict(email, phone);
    if (conflict) return signupConflict(res, conflict);
  }
  const code = env.YENEBET_DEV_VERIFICATION_CODE ?? String(crypto.randomInt(100000, 1000000));
  if (!env.YENEBET_DEV_VERIFICATION_CODE && (!env.BREVO_API_KEY || !env.BREVO_SENDER_EMAIL)) return fail(res, 503, "We can't send a verification code right now. Please try again later.", 'verification_unavailable');
  const hash = codeHash(body.channel, email, code);
  const { error } = await supabaseAdmin.from('yenebet_verification_codes').insert({ channel: body.channel, destination: email, code_hash: hash, expires_at: new Date(Date.now() + 600000).toISOString() });
  if (error) {
    console.error('Verification code storage failed', {
      code: error.code ?? null,
      detail: String(error.message ?? 'unknown error').slice(0, 500),
    });
    return fail(res, 500, "We can't send a verification code right now. Please try again later.", 'verification_unavailable');
  }
  if (!env.YENEBET_DEV_VERIFICATION_CODE) {
    try { await sendBrevoEmail(email, 'Your Yene Bet verification code', verificationHtml(code)); }
    catch (error) {
      // Keep recipient addresses and API credentials out of logs, but retain Brevo's
      // response code/message so a deployment can be configured correctly.
      console.error('Brevo verification email failed', {
        status: error?.status ?? null,
        detail: String(error?.detail ?? error?.message ?? 'unknown error').slice(0, 500),
      });
      return fail(res, 502, "We can't send a verification code right now. Please try again later.", 'email_delivery_failed');
    }
  }
    res.json({ sent: true, expiresInSec: 600, resendAfterSec: 60 });
  } catch (error) { next(error); }
});
yenebetRouter.post('/auth/code/check', async (req, res, next) => {
  try { const body = parse(z.object({ channel: z.literal('email'), to: z.string().trim().email(), code: z.string().regex(/^\d{6}$/) }), req.body, res); if (!body) return; const { data, error } = await supabaseAdmin.from('yenebet_verification_codes').select('*').eq('channel', body.channel).eq('destination', body.to.toLowerCase()).is('verified_at', null).gt('expires_at', new Date().toISOString()).order('created_at', { ascending: false }).limit(1).maybeSingle(); if (error) throw error; const hash = codeHash(body.channel, body.to, body.code); const valid = !!data && data.attempts < 5 && crypto.timingSafeEqual(Buffer.from(data.code_hash), Buffer.from(hash)); if (data) await supabaseAdmin.from('yenebet_verification_codes').update(valid ? { verified_at: new Date().toISOString() } : { attempts: data.attempts + 1 }).eq('id', data.id); res.json({ valid }); } catch (error) { next(error); }
});

yenebetRouter.post('/ai/chat', authenticate, async (req, res) => {
  if (!env.GEMINI_API_KEY) return fail(res, 503, 'The AI assistant is unavailable right now. Please try again later.', 'ai_unavailable');
  return fail(res, 501, 'The AI assistant is unavailable right now. Please try again later.', 'ai_not_deployed');
});

async function renterRecord(userId) {
  const { data, error } = await supabaseAdmin.from('yenebet_renter_data').select('*').eq('user_id', userId).maybeSingle();
  if (error) throw error;
  if (data) return data;
  const inserted = await supabaseAdmin.from('yenebet_renter_data').insert({ user_id: userId }).select('*').single();
  if (inserted.error) throw inserted.error;
  return inserted.data;
}
async function renterData(req, res, next, column, wrapper) { try { const data = await renterRecord(req.user.id); res.json(wrapper ? { [wrapper]: data[column] } : data[column]); } catch (error) { next(error); } }
async function updateRenterData(req, res, next, column, wrapper) { try { const value = wrapper ? req.body?.[wrapper] : req.body; if (!value || typeof value !== 'object' || Array.isArray(value)) return fail(res, 400, 'Invalid data.', 'validation'); await renterRecord(req.user.id); const { data, error } = await supabaseAdmin.from('yenebet_renter_data').update({ [column]: value }).eq('user_id', req.user.id).select().single(); if (error) throw error; res.json(wrapper ? { [wrapper]: data[column] } : data[column]); } catch (error) { next(error); } }
async function threadForUser(id, userId) { const { data, error } = await supabaseAdmin.from('yenebet_chat_threads').select('*').eq('id', id).or(`renter_id.eq.${userId},owner_id.eq.${userId}`).maybeSingle(); if (error) throw error; return data; }
async function insertMessage(threadId, senderId, text) { const now = new Date().toISOString(); const { data, error } = await supabaseAdmin.from('yenebet_chat_messages').insert({ thread_id: threadId, sender_id: senderId, body: text }).select().single(); if (error) throw error; const update = await supabaseAdmin.from('yenebet_chat_threads').update({ last_message: text, last_message_at: now }).eq('id', threadId); if (update.error) throw update.error; await createChatNotification(threadId, senderId, data.id); return { id: data.id, from: senderId, text: data.body, ts: ms(data.created_at) }; }
async function createChatNotification(threadId, senderId, messageId) {
  try {
    const { data: thread, error: threadError } = await supabaseAdmin
      .from('yenebet_chat_threads')
      .select('renter_id, owner_id, listing_id')
      .eq('id', threadId)
      .single();
    if (threadError) throw threadError;
    const recipientId = thread.renter_id === senderId ? thread.owner_id : thread.renter_id;
    if (!recipientId || recipientId === senderId) return;
    const { data: listing, error: listingError } = await supabaseAdmin
      .from('yenebet_listings')
      .select('state')
      .eq('id', thread.listing_id)
      .maybeSingle();
    if (listingError) throw listingError;
    const title = listing?.state?.title;
    const { error } = await supabaseAdmin.from('notifications').insert({
      user_id: recipientId,
      type: 'chat_message',
      title: 'New chat message',
      body: title ? `You received a message about ${title}.` : 'You received a new chat message.',
      data: { thread_id: threadId, message_id: messageId, listing_id: thread.listing_id },
      dedupe_key: `chat_message:${messageId}`,
    });
    if (error && error.code !== '23505') throw error;
  } catch (error) {
    // Notification delivery must not prevent a chat message from being sent.
    console.error('[yenebet] chat notification creation failed', error);
  }
}
async function passwordMatches(userId, password) { const { data, error } = await supabaseAdmin.auth.admin.getUserById(userId); if (error || !data.user?.email) return false; const login = await supabaseAdmin.auth.signInWithPassword({ email: data.user.email, password }); return !login.error && !!login.data.session; }
function normalizedPhone(phone) {
  const digits = String(phone ?? '').replace(/\D/g, '');
  if (digits.startsWith('251') && digits.length === 12) return `0${digits.slice(3)}`;
  if (digits.length === 9 && digits.startsWith('9')) return `0${digits}`;
  return digits;
}
function phoneCandidates(phone) {
  const normalized = normalizedPhone(phone);
  return [...new Set([
    String(phone ?? '').trim(),
    normalized,
    normalized ? `+251${normalized.slice(1)}` : '',
    normalized ? `251${normalized.slice(1)}` : '',
    normalized ? normalized.slice(1) : '',
  ].filter(Boolean))];
}
async function signupIdentifierConflict(email, phone) {
  const { data, error } = await supabaseAdmin.rpc('yenebet_signup_identifier_conflict', {
    candidate_email: email,
    candidate_phone: normalizedPhone(phone),
  });
  if (!error) return data === 'email' || data === 'phone' ? data : null;

  // Keep signup operational before the identifier lookup migration is applied.
  if (!['PGRST202', '42883'].includes(error.code)) throw error;
  const [emailResult, phoneResult] = await Promise.all([
    supabaseAdmin.from('profiles').select('id').ilike('contact_email', email).limit(1).maybeSingle(),
    supabaseAdmin.from('profiles').select('id').in('phone_number', phoneCandidates(phone)).limit(1).maybeSingle(),
  ]);
  if (emailResult.error) throw emailResult.error;
  if (phoneResult.error) throw phoneResult.error;
  if (emailResult.data) return 'email';
  if (phoneResult.data) return 'phone';
  return null;
}
function signupConflict(res, identifier) {
  const isEmail = identifier === 'email';
  return fail(
    res,
    409,
    isEmail
      ? 'An account with this email address already exists. Sign in instead.'
      : 'An account with this phone number already exists. Sign in instead.',
    `${identifier}_taken`,
  );
}
async function authEmailForIdentifier(identifier) {
  const email = identifier.includes('@') ? identifier.toLowerCase() : null;
  let query = supabaseAdmin.from('profiles').select('id');
  query = email
    ? query.ilike('contact_email', email)
    : query.in('phone_number', phoneCandidates(identifier));
  const { data: profile, error } = await query.limit(1).maybeSingle();
  if (error) throw error;
  if (profile) {
    const { data, error: authError } = await supabaseAdmin.auth.admin.getUserById(profile.id);
    if (authError) throw authError;
    if (data.user?.email) return data.user.email.toLowerCase();
  }
  return email;
}
function codeHash(channel, destination, code) { return crypto.createHash('sha256').update(`${channel}:${destination}:${code}`).digest('hex'); }
async function createTelegramChallenge({ purpose, userId, email, phone }) {
  const code = crypto.randomBytes(24).toString('base64url');
  const payload = {
    purpose,
    user_id: userId || null,
    email: email || null,
    phone: phone || null,
    code_hash: crypto.createHash('sha256').update(code).digest('hex'),
    expires_at: new Date(Date.now() + 10 * 60 * 1000).toISOString(),
  };
  const { data, error } = await supabaseAdmin.from('yenebet_telegram_challenges').insert(payload).select('id').single();
  if (error) throw error;
  return { id: data.id, code };
}
async function sendBrevoEmail(email, subject, htmlContent) {
  const response = await fetch('https://api.brevo.com/v3/smtp/email', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'api-key': env.BREVO_API_KEY },
    body: JSON.stringify({ sender: { name: env.BREVO_SENDER_NAME, email: env.BREVO_SENDER_EMAIL }, to: [{ email }], subject, htmlContent }),
  });
  if (response.ok) return;

  const error = new Error(`Brevo delivery failed (${response.status}).`);
  error.status = response.status;
  error.detail = (await response.text()).slice(0, 500);
  throw error;
}
function verificationHtml(code) { return `<div style="font-family:Arial,sans-serif;color:#16211f"><h2>Verify your email</h2><p>Your Yene Bet verification code is:</p><p style="font-size:28px;font-weight:700;letter-spacing:5px">${code}</p><p>This code expires in 10 minutes.</p></div>`; }
function passwordResetHtml(link) { return `<div style="font-family:Arial,sans-serif;color:#16211f"><h2>Reset your password</h2><p>Use the secure link below to reset your Yene Bet password.</p><p><a href="${link}">Reset password</a></p><p>If you did not request this, you can ignore this email.</p></div>`; }
function optionalUser(req, res, next) { const header = req.headers.authorization ?? ''; if (!header) return next(); return authenticate(req, res, (error) => { if (error) return next(); return next(); }); }
