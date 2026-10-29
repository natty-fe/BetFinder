import crypto from 'node:crypto';

import { env } from '../config/env.js';
import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { areaMedian, cheapestByArea, findHomes } from './aiData.js';
import { escapeTelegramHtml as esc, telegramCall, telegramConfigured } from './telegram.js';

/*
 * Yenebet on Telegram: channel cards that stay in sync with the listing, a bot
 * that finds homes and answers questions, saved-search alerts, owner buttons
 * (mark rent paid, reply) and a weekly digest. Everything here uses public
 * listing data or the person's own linked account only.
 */
const WEB = 'https://yenebet.vercel.app';
const FALLBACK_PHOTO = `${WEB}/assets/img/e8a55e4c77.jpg`;
let deps = {};
/** The route module hands in what needs the owner workspace or the AI (avoids a circular import). */
export function configureTelegramBot(d) { deps = { ...deps, ...d }; }

const etb = (n) => `ETB ${Math.round(Number(n) || 0).toLocaleString('en-US')}`;
const listingUrl = (id) => `${WEB}/#listing/${encodeURIComponent(id)}`;
const botLink = (start) => (env.TELEGRAM_BOT_USERNAME ? `https://t.me/${env.TELEGRAM_BOT_USERNAME}${start ? `?start=${start}` : ''}` : WEB);
const hashtag = (s) => `#${String(s || '').replace(/[^\p{L}\p{N}]+/gu, '')}`;
const T = (lang, en, am) => (lang === 'am' ? am : en);
const langOf = (from) => (String(from?.language_code || '').startsWith('am') ? 'am' : 'en');
const send = (chatId, text, extra = {}) => telegramCall('sendMessage', { chat_id: chatId, text, parse_mode: 'HTML', disable_web_page_preview: true, ...extra });

/* ---------- listing cards ---------- */
const CLOSED = { rented: '✅ RENTED', sold: '✅ SOLD', paused: '⏸ PAUSED', draft: '⏸ NOT AVAILABLE', removed: '🚫 REMOVED' };
export async function listingCaption(l, { closed = null } = {}) {
  const rent = l.mode !== 'sale';
  const lines = [];
  if (closed) lines.push(`<b>${CLOSED[closed] || CLOSED.draft}</b> · no longer available`, '');
  lines.push(`🏠 <b>${esc(l.title || 'Home listing')}</b>`);
  let price = `💰 <b>${etb(l.price)}</b>${rent ? ' / month' : ''}`;
  if (!closed && l.sub && Number(l.price) > 0) {
    const m = await areaMedian(l.mode === 'sale' ? 'sale' : 'rent', l.sub).catch(() => ({ n: 0 }));
    if (m.n >= 3 && m.median > 0) {
      const below = Math.round((1 - Number(l.price) / m.median) * 100);
      if (below >= 5) price += `  ·  🔻 ${below}% below the ${esc(l.sub)} average`;
    }
  }
  lines.push(price);
  const place = [l.area, l.sub, l.region].filter(Boolean).map(esc).join(', ');
  if (place) lines.push(`📍 ${place}`);
  const facts = [];
  if (l.type !== 'Land') {
    if (Number(l.bd)) facts.push(`🛏 ${l.bd} bed`);
    if (Number(l.ba)) facts.push(`🛁 ${l.ba} bath`);
  }
  if (Number(l.size)) facts.push(`📐 ${l.size} m²`);
  if (facts.length) lines.push(facts.join('  ·  '));
  const extras = [l.furn, ...(Array.isArray(l.amen) ? l.amen : [])].filter(Boolean).slice(0, 4).map(esc);
  if (rent && l.utilities) extras.push('Utilities included');
  if (!rent && l.negotiable) extras.push('Negotiable');
  if (extras.length) lines.push(`✨ ${extras.join(' · ')}`);
  if (!closed) {
    lines.push('', `${rent ? 'ለኪራይ' : 'ለሽያጭ'} · ብር ${Math.round(Number(l.price) || 0).toLocaleString('en-US')}${rent ? ' በወር' : ''}`);
    lines.push([rent ? '#ForRent' : '#ForSale', l.sub && hashtag(l.sub), l.type && hashtag(l.type), l.type !== 'Land' && Number(l.bd) ? `#${l.bd}Bedroom` : ''].filter(Boolean).join(' '));
  }
  return lines.join('\n').slice(0, 1000);
}
function listingButtons(l) {
  const photos = Number(l.photos) || (Array.isArray(l.photoUrls) ? l.photoUrls.length : 0);
  return { inline_keyboard: [
    [{ text: photos > 1 ? `🏠 See all ${photos} photos & details` : '🏠 See details on Yenebet', url: listingUrl(l.id) }],
    [{ text: '🔎 Similar homes', url: botLink(`find_${l.mode === 'sale' ? 'sale' : 'rent'}`) }, { text: '🔔 Get alerts', url: botLink('alerts') }],
  ] };
}
const coverOf = (l) => (Array.isArray(l.photoUrls) && l.photoUrls[0]) || l.thumb || FALLBACK_PHOTO;
const hashOf = (caption, open) => crypto.createHash('sha1').update(`${caption}|${open ? 'open' : 'closed'}`).digest('hex');
async function sendPhotoCard(chatId, l, caption, replyMarkup) {
  try {
    return await telegramCall('sendPhoto', { chat_id: chatId, photo: coverOf(l), caption, parse_mode: 'HTML', reply_markup: replyMarkup });
  } catch (error) {
    // Telegram could not fetch the photo: fall back to the branded image.
    if (coverOf(l) === FALLBACK_PHOTO) throw error;
    return telegramCall('sendPhoto', { chat_id: chatId, photo: FALLBACK_PHOTO, caption, parse_mode: 'HTML', reply_markup: replyMarkup });
  }
}

/* ---------- channel ---------- */
export async function publishListing(listing) {
  if (!telegramConfigured()) return;
  const table = supabaseAdmin.from('yenebet_telegram_web_listing_posts');
  const { data: prior, error: readError } = await table.select('status').eq('listing_id', listing.id).maybeSingle();
  if (readError) { console.error('[telegram] post state unavailable', { code: readError.code }); return; }
  if (prior?.status === 'sent' || prior?.status === 'pending') return;
  const claim = prior?.status === 'failed'
    ? await supabaseAdmin.from('yenebet_telegram_web_listing_posts').update({ status: 'pending', last_error: null }).eq('listing_id', listing.id).eq('status', 'failed').select('listing_id').maybeSingle()
    : await supabaseAdmin.from('yenebet_telegram_web_listing_posts').insert({ listing_id: listing.id, status: 'pending' }).select('listing_id').single();
  if (claim.error || !claim.data) {
    if (claim.error && claim.error.code !== '23505') console.error('[telegram] post could not be queued', { code: claim.error.code });
    return;
  }
  try {
    const caption = await listingCaption(listing);
    const sent = await sendPhotoCard(env.TELEGRAM_GROUP_CHAT_ID, listing, caption, listingButtons(listing));
    const receipt = { status: 'sent', telegram_message_id: sent.message_id, sent_at: new Date().toISOString(), last_error: null };
    const saved = await supabaseAdmin.from('yenebet_telegram_web_listing_posts').update({
      ...receipt, post_kind: 'photo', caption_hash: hashOf(caption, true), chat_id: String(sent.chat?.id ?? env.TELEGRAM_GROUP_CHAT_ID),
    }).eq('listing_id', listing.id);
    // before the telegram_bot_v2 migration those columns do not exist yet: keep the receipt anyway
    if (saved.error?.code === '42703') await supabaseAdmin.from('yenebet_telegram_web_listing_posts').update(receipt).eq('listing_id', listing.id);
    await notifyAlerts(listing).catch((error) => console.error('[telegram] alerts failed', { message: error?.message }));
  } catch (error) {
    await supabaseAdmin.from('yenebet_telegram_web_listing_posts').update({ status: 'failed', last_error: `Telegram HTTP ${error.status || 'error'}` }).eq('listing_id', listing.id);
    console.error('[telegram] channel post failed', { status: error.status || null });
  }
}

/** Keeps channel posts true: rented/sold/paused/removed listings are marked, price or detail changes are applied. */
export async function syncListingPosts(rows) {
  if (!telegramConfigured() || !rows?.length) return;
  const ids = rows.map((r) => Number(r.id));
  const { data: posts, error } = await supabaseAdmin.from('yenebet_telegram_web_listing_posts').select('*').in('listing_id', ids).eq('status', 'sent');
  if (error) { console.error('[telegram] post sync unavailable', { code: error.code }); return; }
  for (const post of posts ?? []) {
    const row = rows.find((r) => Number(r.id) === Number(post.listing_id));
    if (!row || !post.telegram_message_id) continue;
    const l = { ...(row.state ?? {}), id: Number(row.id) };
    const open = Boolean(row.public_status) && !row.deleted_at;
    const closed = open ? null : row.deleted_at ? 'removed' : (CLOSED[l.status] ? l.status : 'draft');
    const caption = await listingCaption(l, { closed });
    const hash = hashOf(caption, open);
    if (hash === post.caption_hash) continue;
    const target = { chat_id: post.chat_id || env.TELEGRAM_GROUP_CHAT_ID, message_id: post.telegram_message_id, parse_mode: 'HTML', reply_markup: open ? listingButtons(l) : { inline_keyboard: [] } };
    try {
      // photo posts are edited by caption, older text posts by text; without the post_kind column, try both
      if (post.post_kind === 'photo') await telegramCall('editMessageCaption', { ...target, caption });
      else if (post.post_kind === 'text') await telegramCall('editMessageText', { ...target, text: caption, disable_web_page_preview: true });
      else await telegramCall('editMessageCaption', { ...target, caption }).catch(() => telegramCall('editMessageText', { ...target, text: caption, disable_web_page_preview: true }));
      await supabaseAdmin.from('yenebet_telegram_web_listing_posts').update({ caption_hash: hash }).eq('listing_id', post.listing_id);
    } catch (editError) {
      console.error('[telegram] post update failed', { listing: post.listing_id, status: editError.status || null });
    }
  }
}

/* ---------- saved-search alerts ---------- */
function matches(f, l) {
  if (f.mode && l.mode !== f.mode) return false;
  if (f.type && l.type !== f.type) return false;
  if (f.bd && Number(l.bd) !== Number(f.bd)) return false;
  if (f.max && Number(l.price) > Number(f.max)) return false;
  if (Array.isArray(f.places) && f.places.length && !f.places.some((p) => [l.sub, l.area, l.region].some((n) => String(n || '').toLowerCase().includes(p)))) return false;
  return Number(l.price) > 0;
}
async function notifyAlerts(listing) {
  const { data, error } = await supabaseAdmin.from('yenebet_telegram_alerts').select('*').eq('active', true).limit(2000);
  if (error) throw error;
  for (const alert of data ?? []) {
    if (!matches(alert.filters || {}, listing)) continue;
    try {
      const caption = `🔔 <b>${T(alert.lang, 'New home for your alert', 'ለማንቂያዎ አዲስ ቤት')}</b> · <i>${esc(alert.query)}</i>\n\n${await listingCaption(listing)}`;
      await sendPhotoCard(alert.chat_id, listing, caption.slice(0, 1000), { inline_keyboard: [[{ text: T(alert.lang, '🏠 See details', '🏠 ዝርዝር ይመልከቱ'), url: listingUrl(listing.id) }], [{ text: T(alert.lang, '❌ Stop this alert', '❌ ይህን ማንቂያ አቁም'), callback_data: `al:off:${alert.id}` }]] });
      await supabaseAdmin.from('yenebet_telegram_alerts').update({ last_sent_at: new Date().toISOString() }).eq('id', alert.id);
    } catch (sendError) {
      // 403: the person blocked the bot, so their alerts stop.
      if (sendError.status === 403) await supabaseAdmin.from('yenebet_telegram_alerts').update({ active: false }).eq('chat_id', alert.chat_id);
    }
  }
}
async function listAlerts(chatId, lang) {
  const { data } = await supabaseAdmin.from('yenebet_telegram_alerts').select('id,query').eq('chat_id', String(chatId)).eq('active', true).order('created_at', { ascending: false }).limit(10);
  if (!data?.length) {
    return send(chatId, T(lang, '🔔 <b>You have no alerts yet.</b>\n\nSearch for a home, for example <i>2 bedroom Bole under 20k</i>, then tap <b>Alert me</b>. I will message you the moment a matching home is listed.', '🔔 <b>እስካሁን ማንቂያ የለዎትም።</b>\n\nቤት ይፈልጉ፣ ለምሳሌ <i>ባለ 2 መኝታ ቦሌ ከ20 ሺ በታች</i>፣ ከዚያ <b>አሳውቀኝ</b>ን ይንኩ። የሚመሳሰል ቤት ሲመዘገብ ወዲያውኑ እልክልዎታለሁ።'));
  }
  return send(chatId, `${T(lang, '🔔 <b>Your alerts</b>\nTap one to stop it.', '🔔 <b>ማንቂያዎችዎ</b>\nለማቆም አንዱን ይንኩ።')}\n\n${data.map((a) => `• ${esc(a.query)}`).join('\n')}`, {
    reply_markup: { inline_keyboard: data.map((a) => [{ text: `❌ ${a.query.slice(0, 40)}`, callback_data: `al:off:${a.id}` }]) },
  });
}

/* ---------- the bot ---------- */
async function welcome(chatId, lang, from) {
  const name = esc(String(from?.first_name || '').slice(0, 40));
  const text = T(lang,
    `👋 <b>Selam${name ? ` ${name}` : ''}!</b> I'm the Yenebet assistant.\n\nTell me what you are looking for, just like you would say it:\n• <i>2 bedroom Bole under 20k</i>\n• <i>villa for sale in Adama</i>\n• <i>what does a studio cost in Kirkos?</i>\n\nI show the best prices first, and I can message you when a new match is listed. No brokers, no fees.`,
    `👋 <b>ሰላም${name ? ` ${name}` : ''}!</b> እኔ የየኔቤት ረዳት ነኝ።\n\nየሚፈልጉትን እንደሚናገሩት ይጻፉልኝ፦\n• <i>ባለ 2 መኝታ ቦሌ ከ20 ሺ በታች</i>\n• <i>ለሽያጭ ቪላ አዳማ</i>\n• <i>ቂርቆስ ውስጥ ስቱዲዮ ስንት ነው?</i>\n\nምርጥ ዋጋዎችን አስቀድሜ አሳያለሁ፤ አዲስ የሚመሳሰል ቤት ሲመዘገብም እልክልዎታለሁ። ደላላ የለም፣ ክፍያ የለም።`);
  return send(chatId, text, { reply_markup: { inline_keyboard: [
    [{ text: T(lang, '🏠 Open Yenebet', '🏠 የኔቤትን ክፈት'), web_app: { url: WEB } }],
    [{ text: T(lang, '🔔 My alerts', '🔔 ማንቂያዎቼ'), callback_data: 'al:list' }, { text: T(lang, '📝 List a property', '📝 ንብረት አስመዝግብ'), url: `${WEB}/#onew` }],
  ] } });
}
function linkify(text) {
  // [[12]] from the AI becomes a link to that listing
  return esc(text).replace(/\[\[(\d{1,12})\]\]/g, (m, id) => `<a href="${listingUrl(id)}">#${id}</a>`).replace(/\*\*([^*\n]{1,120})\*\*/g, '<b>$1</b>');
}
async function aiReply(chatId, lang, question) {
  if (!deps.aiAnswer) return false;
  try {
    const answer = await deps.aiAnswer(`tg:${chatId}`, question, lang);
    if (!answer) return false;
    await send(chatId, linkify(answer).slice(0, 3900));
    return true;
  } catch (error) {
    if (error?.code === 'rate_limited') { await send(chatId, T(lang, 'You have asked a lot in a short time. Please wait a few minutes.', 'በአጭር ጊዜ ብዙ ጠይቀዋል። እባክዎ ጥቂት ደቂቃዎች ይጠብቁ።')); return true; }
    return false;
  }
}
async function search(chatId, lang, text) {
  const query = String(text || '').trim().slice(0, 200);
  if (!query) return welcome(chatId, lang);
  await telegramCall('sendChatAction', { chat_id: chatId, action: 'typing' }).catch(() => {});
  const result = await findHomes(query, 3);
  const question = /\?\s*$/.test(query) || /^(what|how|why|when|is|are|can|should|do|does|ምን|እንዴት|ስንት)\b/i.test(query);
  if (!result.understood || question) {
    if (await aiReply(chatId, lang, query)) return;
    if (!result.understood) return send(chatId, T(lang, 'Tell me the area, budget or number of bedrooms, for example <i>2 bedroom Bole under 20k</i>.', 'አካባቢውን፣ በጀቱን ወይም የመኝታ ብዛቱን ይንገሩኝ፤ ለምሳሌ <i>ባለ 2 መኝታ ቦሌ ከ20 ሺ በታች</i>።'));
  }
  const { data: saved } = await supabaseAdmin.from('yenebet_telegram_alerts').insert({ chat_id: String(chatId), query, filters: result.want, active: false, lang }).select('id').single();
  const alertButton = saved ? [{ text: T(lang, '🔔 Alert me about new matches', '🔔 አዲስ ሲመጣ አሳውቀኝ'), callback_data: `al:on:${saved.id}` }] : null;
  if (!result.total) {
    return send(chatId, T(lang, `😕 No homes match <i>${esc(query)}</i> right now.\n\nI can message you the moment one is listed.`, `😕 አሁን <i>${esc(query)}</i> የሚመሳሰል ቤት የለም።\n\nአንዱ እንደተመዘገበ ልልክልዎ እችላለሁ።`), {
      reply_markup: { inline_keyboard: [alertButton, [{ text: T(lang, '🌐 Browse all homes', '🌐 ሁሉንም ቤቶች ይመልከቱ'), url: `${WEB}/#search` }]].filter(Boolean) },
    });
  }
  await send(chatId, T(lang, `🔎 <b>${result.total} ${result.total === 1 ? 'home matches' : 'homes match'}</b> <i>${esc(query)}</i>. Cheapest first:`, `🔎 <i>${esc(query)}</i> የሚመሳሰሉ <b>${result.total} ቤቶች</b>። ርካሹ በመጀመሪያ፦`));
  for (const l of result.items) {
    await sendPhotoCard(chatId, l, await listingCaption(l), { inline_keyboard: [[{ text: T(lang, '🏠 See details', '🏠 ዝርዝር ይመልከቱ'), url: listingUrl(l.id) }]] }).catch(() => {});
  }
  return send(chatId, T(lang, result.total > 3 ? `There are ${result.total - 3} more on Yenebet.` : 'Want to hear about new ones?', result.total > 3 ? `በየኔቤት ላይ ተጨማሪ ${result.total - 3} አሉ።` : 'ስለ አዳዲሶቹ መስማት ይፈልጋሉ?'), {
    reply_markup: { inline_keyboard: [alertButton, [{ text: T(lang, '🌐 See all on Yenebet', '🌐 ሁሉንም በየኔቤት ይመልከቱ'), url: `${WEB}/#search` }]].filter(Boolean) },
  });
}
async function onCallback(cb) {
  const chatId = cb.message?.chat?.id ?? cb.from?.id;
  const lang = langOf(cb.from);
  const data = String(cb.data || '');
  let note = '';
  try {
    let m;
    if ((m = /^al:(on|off):(\d+)$/.exec(data))) {
      const on = m[1] === 'on';
      const { data: row } = await supabaseAdmin.from('yenebet_telegram_alerts').update({ active: on }).eq('id', m[2]).eq('chat_id', String(chatId)).select('id').maybeSingle();
      note = row ? (on ? T(lang, '🔔 Alert saved. I will message you about new matches.', '🔔 ማንቂያው ተቀምጧል።') : T(lang, 'Alert stopped.', 'ማንቂያው ቆሟል።')) : T(lang, 'That alert no longer exists.', 'ያ ማንቂያ የለም።');
      if (row && on && cb.message) await telegramCall('editMessageReplyMarkup', { chat_id: chatId, message_id: cb.message.message_id, reply_markup: { inline_keyboard: [[{ text: T(lang, '✅ Alert on · tap to stop', '✅ ማንቂያ በርቷል · ለማቆም ይንኩ'), callback_data: `al:off:${m[2]}` }]] } }).catch(() => {});
    } else if (data === 'al:list') {
      await listAlerts(chatId, lang);
    } else if ((m = /^rp:(\d+)$/.exec(data)) && deps.markRentPaid) {
      // a double tap must not record two months
      const { error } = await supabaseAdmin.from('yenebet_telegram_events').insert({ key: `rp:${chatId}:${cb.message?.message_id}` });
      if (error?.code === '23505') note = T(lang, 'Already recorded.', 'አስቀድሞ ተመዝግቧል።');
      else {
        const result = await deps.markRentPaid(chatId, Number(m[1]));
        note = result.text;
        if (result.ok && cb.message) await telegramCall('editMessageReplyMarkup', { chat_id: chatId, message_id: cb.message.message_id, reply_markup: { inline_keyboard: [[{ text: '✅ ' + T(lang, 'Payment recorded', 'ክፍያው ተመዝግቧል'), url: `${WEB}/#oleads` }]] } }).catch(() => {});
        if (result.ok) await send(chatId, esc(result.text));
      }
    }
  } catch (error) {
    console.error('[telegram] button failed', { message: error?.message });
    note = T(lang, 'Something went wrong. Please try again.', 'ችግር ተፈጥሯል። እንደገና ይሞክሩ።');
  }
  await telegramCall('answerCallbackQuery', { callback_query_id: cb.id, text: note.slice(0, 190) }).catch(() => {});
}
/** Everything the webhook receives that is not a sign-up/linking code. */
export async function handleTelegramUpdate(update) {
  ensureTelegramSetup().catch(() => {});
  if (update?.callback_query) return onCallback(update.callback_query);
  const m = update?.message;
  if (!m || m.chat?.type !== 'private' || typeof m.text !== 'string') return undefined;
  const text = m.text.trim();
  const lang = langOf(m.from);
  const chatId = m.chat.id;
  const command = /^\/(\w+)(?:@\w+)?\s*([\s\S]*)$/.exec(text);
  if (command) {
    const [, name, rest] = command;
    if (name === 'start') {
      if (rest.startsWith('find_')) return send(chatId, T(lang, `Tell me what you are looking for${rest === 'find_sale' ? ' to buy' : ' to rent'}, for example <i>2 bedroom Bole under 20k</i>.`, 'የሚፈልጉትን ይንገሩኝ፤ ለምሳሌ <i>ባለ 2 መኝታ ቦሌ ከ20 ሺ በታች</i>።'));
      if (rest === 'alerts') return listAlerts(chatId, lang);
      return welcome(chatId, lang, m.from);
    }
    if (name === 'help') return welcome(chatId, lang, m.from);
    if (name === 'alerts') return listAlerts(chatId, lang);
    if (name === 'mylistings' && deps.ownerSummary) return send(chatId, await deps.ownerSummary(chatId, lang), { reply_markup: { inline_keyboard: [[{ text: T(lang, '📊 Open my dashboard', '📊 ዳሽቦርዴን ክፈት'), url: `${WEB}/#odash` }]] } });
    if (name === 'search') return search(chatId, lang, rest);
    return welcome(chatId, lang, m.from);
  }
  return search(chatId, lang, text);
}

/* ---------- messages to a linked account (owners and renters) ---------- */
export async function telegramToUser(userId, html, buttons) {
  if (!telegramConfigured()) return false;
  const { data: link } = await supabaseAdmin.from('telegram_links').select('chat_id').eq('user_id', userId).eq('active', true).maybeSingle();
  if (!link?.chat_id) return false;
  await send(link.chat_id, html, buttons ? { reply_markup: { inline_keyboard: buttons } } : {});
  return true;
}
export const telegramButtons = {
  rent: (tenantKey) => [[{ text: '✅ Mark 1 month paid', callback_data: `rp:${tenantKey}` }], [{ text: '📋 Contacts & tenants', url: `${WEB}/#oleads` }]],
  tenants: () => [[{ text: '📋 Contacts & tenants', url: `${WEB}/#oleads` }]],
  chat: () => [[{ text: '💬 Reply in Yenebet', url: `${WEB}/#chat` }]],
  dashboard: () => [[{ text: '📊 Open my dashboard', url: `${WEB}/#odash` }]],
};

/* ---------- weekly channel digest ---------- */
export async function postWeeklyDigest(weekKey) {
  if (!telegramConfigured()) return false;
  const { error } = await supabaseAdmin.from('yenebet_telegram_events').insert({ key: `digest:${weekKey}` });
  if (error) return false;
  const rent = await cheapestByArea('rent', 6);
  const sale = await cheapestByArea('sale', 3);
  if (!rent.length && !sale.length) return false;
  const line = (r) => `📍 <b>${esc(r.sub)}</b> · from <a href="${listingUrl(r.id)}">${etb(r.price)}${r.mode === 'rent' ? ' / month' : ''}</a> · ${r.areaCount} ${r.areaCount === 1 ? 'home' : 'homes'}`;
  const text = ['🗓 <b>This week’s best prices on Yenebet</b>', '<i>የሳምንቱ ምርጥ ዋጋዎች</i>', '']
    .concat(rent.length ? ['🏠 <b>To rent</b>', ...rent.map(line), ''] : [])
    .concat(sale.length ? ['🏡 <b>To buy</b>', ...sale.map(line), ''] : [])
    .concat(['No brokers, no fees. Talk to the owner directly.', '#Yenebet #AddisAbaba #ForRent']).join('\n');
  await send(env.TELEGRAM_GROUP_CHAT_ID, text, { reply_markup: { inline_keyboard: [[{ text: '🔎 Find my home', url: botLink('find_rent') }, { text: '🌐 Browse all', url: `${WEB}/#search` }]] } });
  return true;
}
export async function onceEvent(key) {
  const { error } = await supabaseAdmin.from('yenebet_telegram_events').insert({ key });
  return !error;
}

/* ---------- bot setup: menu button (Mini App), commands, description ---------- */
let setupDone = false;
export async function ensureTelegramSetup() {
  if (setupDone || !telegramConfigured()) return;
  setupDone = true;
  try {
    // keep the webhook where it is, but make sure it also receives button taps
    const info = await telegramCall('getWebhookInfo', {});
    const url = info?.url || env.TELEGRAM_WEBHOOK_URL;
    if (url && env.TELEGRAM_WEBHOOK_SECRET && !(info.allowed_updates || []).includes('callback_query')) {
      await telegramCall('setWebhook', { url, secret_token: env.TELEGRAM_WEBHOOK_SECRET, allowed_updates: ['message', 'callback_query'] });
    }
    await telegramCall('setChatMenuButton', { menu_button: { type: 'web_app', text: 'Open Yenebet', web_app: { url: WEB } } });
    await telegramCall('setMyCommands', { commands: [
      { command: 'search', description: 'Find a home, e.g. 2 bedroom Bole under 20k' },
      { command: 'alerts', description: 'Your saved-search alerts' },
      { command: 'mylistings', description: 'Owners: how your listings are doing' },
      { command: 'help', description: 'What I can do' },
    ] });
    await telegramCall('setMyCommands', { language_code: 'am', commands: [
      { command: 'search', description: 'ቤት ፈልግ፤ ለምሳሌ ባለ 2 መኝታ ቦሌ' },
      { command: 'alerts', description: 'ማንቂያዎቼ' },
      { command: 'mylistings', description: 'ባለቤቶች፦ ዝርዝሮቼ እንዴት ናቸው' },
      { command: 'help', description: 'ምን ማድረግ እችላለሁ' },
    ] });
    await telegramCall('setMyShortDescription', { short_description: 'Find homes in Ethiopia straight from the owner. Best prices first, instant alerts. No brokers.' });
    await telegramCall('setMyDescription', { description: 'Yenebet helps you rent or buy a home in Ethiopia directly from the owner.\n\nTell me what you need, like "2 bedroom Bole under 20k", and I show the best prices first. Tap Alert me and I message you when a new match is listed.\n\nOwners get rent reminders with one-tap "Mark paid" and new-message alerts.' });
    await telegramCall('setMyDescription', { language_code: 'am', description: 'የኔቤት በኢትዮጵያ ቤትን በቀጥታ ከባለቤቱ ለመከራየት ወይም ለመግዛት ይረዳዎታል።\n\nየሚፈልጉትን ይንገሩኝ፤ ለምሳሌ «ባለ 2 መኝታ ቦሌ ከ20 ሺ በታች»። ምርጥ ዋጋዎችን አስቀድሜ አሳያለሁ፤ አዲስ ሲመጣም አሳውቅዎታለሁ።' });
  } catch (error) {
    setupDone = false;
    console.error('[telegram] bot setup failed', { status: error?.status || null });
  }
}
