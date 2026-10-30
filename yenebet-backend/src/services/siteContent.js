import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { escapeTelegramHtml as esc, telegramCall, telegramConfigured } from './telegram.js';

/*
 * Safety tips, terms of service and privacy policy: one source for the website,
 * the Telegram bot and the admin console. Admins can rewrite them (stored in
 * yenebet_site_texts); until they do, the defaults below are used.
 * Format: "# " starts a heading, "• " a bullet, a blank line a new paragraph.
 */
const WEB = 'https://yenebet.vercel.app';
export const POLICY_KEYS = ['safety', 'terms', 'privacy'];
export const POLICY_TITLES = {
  safety: { en: 'Safety tips', am: 'የደህንነት ምክሮች' },
  terms: { en: 'Terms of service', am: 'የአገልግሎት ውሎች' },
  privacy: { en: 'Privacy policy', am: 'የግላዊነት ፖሊሲ' },
};

const DEFAULTS = {
  safety: {
    en: `# Before you pay anything
• Never pay a deposit, booking fee or rent before you have seen the home in person and met the owner.
• Yenebet never asks you for money to view a home. Anyone who does is not from Yenebet.
• Get a signed receipt for every rent payment, and keep it.

# Meeting the owner
• Visit during the day and bring a friend or family member.
• Make sure the person showing the home is the owner, or has written permission from the owner.
• Keep your conversation in Yenebet chat so there is a record.

# Check the papers
• Renting: ask to see the owner's ID and sign a written lease that states the rent, the deposit and how long it lasts.
• Buying: check the title deed (ካርታ) at the land administration office, ask about bank debt, and sign at the Documents Authentication and Registration Service. Yenebet does not handle sale payments.

# Warning signs
• The price is far below similar homes nearby.
• The person says they are abroad and asks you to send money first.
• They push you to decide today, or will not show you the home.
• They ask you to leave Yenebet and pay a broker or agent fee.

# If something feels wrong
Stop, do not pay, and report the listing: tap Report listing on the home's page, or send /report to the Yenebet bot on Telegram. Our team checks every report.`,
    am: `# ማንኛውንም ገንዘብ ከመክፈልዎ በፊት
• ቤቱን በአካል ሳያዩና ባለቤቱን ሳያገኙ ቀብድ፣ የማስያዣ ክፍያ ወይም ኪራይ በፍጹም አይክፈሉ።
• የኔቤት ቤት ለማሳየት ገንዘብ አይጠይቅም። የሚጠይቅ ሰው ከየኔቤት አይደለም።
• ለእያንዳንዱ የኪራይ ክፍያ የተፈረመ ደረሰኝ ይውሰዱ፤ ያስቀምጡትም።

# ባለቤቱን ሲያገኙ
• ቀን ላይ ይጎብኙ፤ ጓደኛ ወይም የቤተሰብ አባል ይዘው ይሂዱ።
• ቤቱን የሚያሳይዎ ሰው ባለቤቱ ወይም ከባለቤቱ የጽሑፍ ፈቃድ ያለው መሆኑን ያረጋግጡ።
• ማስረጃ እንዲኖር ውይይቱን በየኔቤት ቻት ያድርጉ።

# ሰነዶችን ያረጋግጡ
• ለኪራይ፦ የባለቤቱን መታወቂያ ይመልከቱ፤ ኪራዩን፣ ቀብዱንና የውሉን ጊዜ የሚገልጽ የጽሑፍ ውል ይፈርሙ።
• ለግዢ፦ ካርታውን በመሬት አስተዳደር ጽሕፈት ቤት ያረጋግጡ፣ የባንክ ዕዳ መኖሩን ይጠይቁ፣ ውሉንም በሰነዶች ማረጋገጫና ምዝገባ አገልግሎት ይፈርሙ። የኔቤት የሽያጭ ክፍያዎችን አያስተናግድም።

# የማስጠንቀቂያ ምልክቶች
• ዋጋው በአካባቢው ካሉ ተመሳሳይ ቤቶች በጣም ያነሰ ከሆነ።
• ሰውየው ውጭ አገር ነኝ ብሎ መጀመሪያ ገንዘብ እንዲልኩ ከጠየቀ።
• ዛሬውኑ እንዲወስኑ ካስገደደ ወይም ቤቱን ለማሳየት ፈቃደኛ ካልሆነ።
• የኔቤትን ትተው የደላላ ክፍያ እንዲከፍሉ ከጠየቀ።

# የሆነ ነገር ትክክል ካልመሰለዎት
ያቁሙ፣ አይክፈሉ፣ ዝርዝሩንም ሪፖርት ያድርጉ፦ በቤቱ ገጽ ላይ ዝርዝር ሪፖርት አድርግ የሚለውን ይንኩ፣ ወይም በቴሌግራም ለየኔቤት ቦት /report ይላኩ። ቡድናችን እያንዳንዱን ሪፖርት ያያል።`,
  },
  terms: {
    en: `Last updated 29 October 2026

# 1. What Yenebet is
Yenebet is a free platform that connects people who want to rent or buy a home in Ethiopia directly with owners, sellers and real estate companies. Yenebet is not a broker, an agent or a landlord, and is not a party to any rental or sale agreement between users.

# 2. Your account
• Give true information and keep your password private.
• One person, one account. You are responsible for what happens on your account.
• You must be 18 or older to use Yenebet.

# 3. Listing a property
• Only list a property you own, or that you have written permission to rent out or sell.
• Photos, price and details must be real and current. Mark a home rented or sold as soon as it is no longer available.
• Do not put phone numbers or other contact details in the title, description or photos. Use Yenebet chat.
• Brokers may not list homes as if they were the owner, and may not charge renters a commission through Yenebet.

# 4. Things you must not do
• Post fake, misleading or repeated listings, or ask for money before a viewing.
• Harass, threaten or discriminate against anyone.
• Copy listings or data from Yenebet, or try to break or overload the service.

# 5. Payments
Yenebet does not take or hold any payments. Rent and deposits are paid directly between the renter and the owner, and Yenebet does not charge anyone a commission. Property sales are paid outside Yenebet and must follow Ethiopian law, including registration with the Documents Authentication and Registration Service.

# 6. Reviews and reports
Reviews must be honest and about a real experience. Yenebet may hide or remove listings, reviews or accounts that break these terms, and may suspend an account while a report is checked.

# 7. Responsibility
Yenebet checks reports and verifies owners, but cannot guarantee every listing or every person. Always view the home and check the documents before you pay. As far as the law allows, Yenebet is not liable for losses that come from agreements between users.

# 8. Changes and contact
We may update these terms and will tell you in the app when we do. These terms follow the laws of the Federal Democratic Republic of Ethiopia. Questions: betfinderr@gmail.com`,
    am: `መጨረሻ የተሻሻለው ጥቅምት 2019 ዓ.ም.

# 1. የኔቤት ምንድን ነው
የኔቤት በኢትዮጵያ ቤት መከራየት ወይም መግዛት የሚፈልጉ ሰዎችን በቀጥታ ከባለቤቶች፣ ከሻጮችና ከሪል እስቴት ኩባንያዎች ጋር የሚያገናኝ ነፃ መድረክ ነው። የኔቤት ደላላ፣ ወኪል ወይም አከራይ አይደለም፤ በተጠቃሚዎች መካከል በሚደረግ የኪራይ ወይም የሽያጭ ውል ውስጥም ወገን አይደለም።

# 2. መለያዎ
• እውነተኛ መረጃ ይስጡ፤ የይለፍ ቃልዎን በሚስጥር ይያዙ።
• አንድ ሰው አንድ መለያ። በመለያዎ ላይ ለሚሆነው ሁሉ እርስዎ ኃላፊ ነዎት።
• የኔቤትን ለመጠቀም 18 ዓመት ወይም ከዚያ በላይ መሆን አለብዎት።

# 3. ንብረት ማስመዝገብ
• የእርስዎ የሆነን ወይም ለማከራየት ወይም ለመሸጥ የጽሑፍ ፈቃድ ያለዎትን ንብረት ብቻ ያስመዝግቡ።
• ፎቶዎች፣ ዋጋና መረጃዎች እውነተኛና ወቅታዊ መሆን አለባቸው። ቤቱ ሲከራይ ወይም ሲሸጥ ወዲያውኑ ምልክት ያድርጉ።
• በርዕስ፣ በመግለጫ ወይም በፎቶ ውስጥ ስልክ ቁጥር አያስገቡ። የየኔቤት ቻትን ይጠቀሙ።
• ደላሎች እንደ ባለቤት ሆነው ቤት ማስመዝገብ ወይም በየኔቤት በኩል ከተከራዮች ኮሚሽን መጠየቅ አይችሉም።

# 4. የተከለከሉ ነገሮች
• ሐሰተኛ፣ አሳሳች ወይም የተደጋገሙ ዝርዝሮችን መለጠፍ፣ ወይም ቤት ከማሳየት በፊት ገንዘብ መጠየቅ።
• ማንንም ማዋከብ፣ ማስፈራራት ወይም ማግለል።
• ከየኔቤት ዝርዝሮችን ወይም መረጃን መቅዳት፣ ወይም አገልግሎቱን ለማበላሸት መሞከር።

# 5. ክፍያዎች
የኔቤት ምንም ክፍያ አይቀበልም አይይዝምም። ኪራይና ቀብድ በቀጥታ በተከራዩና በባለቤቱ መካከል ይከፈላሉ፤ የኔቤት ከማንም ኮሚሽን አይወስድም። የንብረት ሽያጭ ክፍያ ከየኔቤት ውጭ ይፈጸማል፤ የሰነዶች ማረጋገጫና ምዝገባን ጨምሮ የኢትዮጵያን ሕግ መከተል አለበት።

# 6. አስተያየቶችና ሪፖርቶች
አስተያየቶች እውነተኛና በእውነተኛ ልምድ ላይ የተመሠረቱ መሆን አለባቸው። የኔቤት እነዚህን ውሎች የሚጥሱ ዝርዝሮችን፣ አስተያየቶችን ወይም መለያዎችን ሊደብቅ ወይም ሊያስወግድ፣ ሪፖርት እስኪጣራም መለያን ሊያግድ ይችላል።

# 7. ኃላፊነት
የኔቤት ሪፖርቶችን ያጣራል፣ ባለቤቶችንም ያረጋግጣል፤ ሆኖም እያንዳንዱን ዝርዝር ወይም ሰው ዋስትና መስጠት አይችልም። ከመክፈልዎ በፊት ሁልጊዜ ቤቱን ይመልከቱ፣ ሰነዶቹንም ያረጋግጡ። ሕጉ በሚፈቅደው መጠን የኔቤት በተጠቃሚዎች መካከል ከሚደረጉ ስምምነቶች ለሚመጣ ኪሳራ ኃላፊ አይደለም።

# 8. ለውጦችና አድራሻ
እነዚህን ውሎች ልናሻሽል እንችላለን፤ ስናሻሽል በመተግበሪያው እናሳውቅዎታለን። እነዚህ ውሎች የኢትዮጵያ ፌዴራላዊ ዴሞክራሲያዊ ሪፐብሊክን ሕግ ይከተላሉ። ጥያቄ ካለዎት፦ betfinderr@gmail.com`,
  },
  privacy: {
    en: `Last updated 29 October 2026

# What we collect
• Account details: your name, phone number, email and password (the password is stored encrypted by our sign in provider).
• What you add: listings, photos, messages, viewings, saved homes, reviews and reports.
• Location: only when you tap Use my location. Your exact position is matched to an area on your device. If your device cannot tell, we use the approximate city of your internet connection. We do not store your exact location.
• Telegram: if you connect it, your Telegram chat ID, so the bot can message you.
• Owner verification: if you ask for the verified badge, your Fayda number and the photos you send (your ID and a selfie). They are kept private: only Yenebet admins can see them, to check your account.
• Messages to the Yenebet team, so we can help you.

# How we use it
• To run Yenebet: show listings, connect renters and owners, and send reminders and notifications.
• To keep people safe: check reports and stop scams and fake listings.
• To improve the service, using overall numbers rather than individual people.

# Who sees what
• Owners see the name and messages of people who contact them. Your phone number is shared only when you choose to share it.
• Listings and owner names are public.
• We use trusted providers to run the service: Supabase (database and sign in), Vercel (hosting), Brevo (email), Telegram (the bot) and AI providers (Google Gemini, Groq, OpenRouter) for the assistant. The assistant sees public listing data and your own question, never other people's private data.
• We never sell your data.

# Your choices
• Edit your profile at any time, disconnect Telegram, or turn notifications off.
• Delete your account from your profile. Your listings, messages and saved homes are removed. Records we must keep by law are kept.

# Security
Connections are encrypted and access to data is limited to what is needed. No system is perfect, so use a strong password and do not share it.

# Contact
Questions or requests: betfinderr@gmail.com`,
    am: `መጨረሻ የተሻሻለው ጥቅምት 2019 ዓ.ም.

# የምንሰበስበው
• የመለያ መረጃ፦ ስምዎ፣ ስልክ ቁጥርዎ፣ ኢሜይልዎና የይለፍ ቃልዎ (የይለፍ ቃሉ በመግቢያ አገልግሎት አቅራቢያችን ተመስጥሮ ይቀመጣል)።
• እርስዎ የሚያክሉት፦ ዝርዝሮች፣ ፎቶዎች፣ መልዕክቶች፣ የጉብኝት ቀጠሮዎች፣ የተቀመጡ ቤቶች፣ አስተያየቶችና ሪፖርቶች።
• አካባቢ፦ አካባቢዬን ተጠቀም ሲሉ ብቻ። ትክክለኛ ቦታዎ በመሣሪያዎ ላይ ከአካባቢ ጋር ይዛመዳል። መሣሪያዎ ማወቅ ካልቻለ የኢንተርኔት ግንኙነትዎን ግምታዊ ከተማ እንጠቀማለን። ትክክለኛ ቦታዎን አናስቀምጥም።
• ቴሌግራም፦ ካገናኙት፣ ቦቱ መልዕክት እንዲልክልዎ የቴሌግራም ቻት መለያዎ።
• የባለቤት ማረጋገጫ፦ የተረጋገጠ ምልክት ከጠየቁ፣ የፋይዳ ቁጥርዎና የሚልኳቸው ፎቶዎች (መታወቂያዎና ፎቶዎ)። በሚስጥር ይቀመጣሉ፤ መለያዎን ለማረጋገጥ የሚያዩት የየኔቤት አስተዳዳሪዎች ብቻ ናቸው።
• ለየኔቤት ቡድን የሚልኳቸው መልዕክቶች፣ እንድንረዳዎ።

# እንዴት እንጠቀምበታለን
• የኔቤትን ለማስኬድ፦ ዝርዝሮችን ለማሳየት፣ ተከራዮችንና ባለቤቶችን ለማገናኘት፣ ማስታወሻዎችንና ማሳወቂያዎችን ለመላክ።
• ሰዎችን ለመጠበቅ፦ ሪፖርቶችን ለማጣራትና ማጭበርበርን ለማስቆም።
• አገልግሎቱን ለማሻሻል፣ የግለሰቦችን ሳይሆን አጠቃላይ ቁጥሮችን በመጠቀም።

# ማን ምን ያያል
• ባለቤቶች የሚያገኟቸውን ሰዎች ስምና መልዕክት ያያሉ። ስልክ ቁጥርዎ የሚጋራው እርስዎ ሲፈልጉ ብቻ ነው።
• ዝርዝሮችና የባለቤቶች ስም ለሁሉም ይታያሉ።
• አገልግሎቱን ለማስኬድ የታመኑ አቅራቢዎችን እንጠቀማለን፦ Supabase፣ Vercel፣ Brevo፣ Telegram እና ለረዳቱ የAI አቅራቢዎች (Google Gemini፣ Groq፣ OpenRouter)። ረዳቱ የሕዝብ ዝርዝሮችንና የእርስዎን ጥያቄ ብቻ ያያል፤ የሌሎችን የግል መረጃ በፍጹም አያይም።
• መረጃዎን በፍጹም አንሸጥም።

# የእርስዎ ምርጫዎች
• መገለጫዎን በማንኛውም ጊዜ ያስተካክሉ፣ ቴሌግራምን ያላቅቁ ወይም ማሳወቂያዎችን ያጥፉ።
• መለያዎን ከመገለጫዎ ይሰርዙ። ዝርዝሮችዎ፣ መልዕክቶችዎና የተቀመጡ ቤቶችዎ ይወገዳሉ። በሕግ መያዝ ያለብን መዝገቦች ይቀመጣሉ።

# ደህንነት
ግንኙነቶች ተመስጥረዋል፤ የመረጃ ተደራሽነትም በሚያስፈልገው ብቻ የተገደበ ነው። ምንም ሥርዓት ፍጹም ስላልሆነ ጠንካራ የይለፍ ቃል ይጠቀሙ፤ ለማንም አያጋሩ።

# አድራሻ
ጥያቄ ወይም ማመልከቻ ካለዎት፦ betfinderr@gmail.com`,
  },
};

const missingTable = (error) => ['42703', '42P01', 'PGRST204', 'PGRST205'].includes(error?.code);
let cache = null;
let cacheAt = 0;
async function stored() {
  if (cache && Date.now() - cacheAt < 60000) return cache;
  const { data, error } = await supabaseAdmin.from('yenebet_site_texts').select('key,body_en,body_am,updated_at');
  cache = {};
  if (!error) (data ?? []).forEach((r) => { cache[r.key] = r; });
  else if (!missingTable(error)) console.error('[policies] read failed', { code: error.code });
  cacheAt = Date.now();
  return cache;
}
export function clearPolicyCache() { cache = null; }

/** { key, title, en, am, custom, updatedAt } for one of POLICY_KEYS */
export async function getPolicy(key) {
  if (!POLICY_KEYS.includes(key)) return null;
  const row = (await stored())[key];
  return {
    key,
    title: POLICY_TITLES[key],
    en: row?.body_en?.trim() || DEFAULTS[key].en,
    am: row?.body_am?.trim() || DEFAULTS[key].am,
    custom: Boolean(row?.body_en?.trim() || row?.body_am?.trim()),
    updatedAt: row?.updated_at || null,
  };
}
export function defaultPolicy(key) { return DEFAULTS[key] || null; }

export async function savePolicy(key, { en, am }, adminId) {
  const { error } = await supabaseAdmin.from('yenebet_site_texts').upsert({ key, body_en: en || null, body_am: am || null, updated_by: adminId, updated_at: new Date().toISOString() });
  if (error) {
    if (missingTable(error)) { const e = new Error('Saving edits needs the latest server update. Run "db push" in the yenebet-app folder, then try again.'); e.status = 409; throw e; }
    throw error;
  }
  clearPolicyCache();
}

/** Telegram HTML, split into messages that fit (4096 characters each). */
export function policyTelegramParts(title, body) {
  const html = String(body).split('\n').map((line) => (line.startsWith('# ') ? `\n<b>${esc(line.slice(2))}</b>` : esc(line))).join('\n').replace(/\n{3,}/g, '\n\n').trim();
  const parts = [];
  let cur = `<b>${esc(title)}</b>\n\n`;
  for (const para of html.split('\n\n')) {
    if ((cur + para).length > 3800) { parts.push(cur.trim()); cur = ''; }
    cur += `${para}\n\n`;
  }
  if (cur.trim()) parts.push(cur.trim());
  return parts;
}

/* ---------- listing reports (website and Telegram) ---------- */
export const REPORT_REASONS = {
  scam: { en: 'Scam, or asks for money before a viewing', am: 'ማጭበርበር ወይም ከጉብኝት በፊት ገንዘብ ይጠይቃል' },
  broker: { en: 'A broker, not the owner', am: 'ደላላ ነው፣ ባለቤቱ አይደለም' },
  wrong: { en: 'Wrong price, photos or details', am: 'የተሳሳተ ዋጋ፣ ፎቶ ወይም መረጃ' },
  gone: { en: 'Already rented or sold', am: 'ተከራይቷል ወይም ተሽጧል' },
  other: { en: 'Something else is wrong', am: 'ሌላ ችግር አለ' },
};

/** Saves the report and tells every admin (in the app, and on Telegram if they connected it). */
export async function createReport({ listingId, reporterId = null, reason, source = 'web', title = '' }) {
  const { error } = await supabaseAdmin.from('yenebet_listing_reports').insert({ listing_id: listingId, reporter_id: reporterId, reason });
  if (error) throw error;
  try {
    const { data: admins } = await supabaseAdmin.from('profiles').select('id').eq('role', 'admin');
    const ids = (admins ?? []).map((a) => a.id);
    if (!ids.length) return;
    const head = `Listing #${listingId} was reported`;
    const body = `${title ? `"${title}": ` : ''}${reason} (from ${source === 'telegram' ? 'Telegram' : 'the website'})`;
    await supabaseAdmin.from('notifications').insert(ids.map((id) => ({ user_id: id, type: 'admin_report', title: head, body, data: { listingId, route: 'admin' }, dedupe_key: `admin_report:${id}:${listingId}:${Date.now()}` })));
    if (!telegramConfigured()) return;
    const { data: links } = await supabaseAdmin.from('telegram_links').select('chat_id').eq('active', true).in('user_id', ids);
    for (const link of links ?? []) {
      await telegramCall('sendMessage', {
        chat_id: link.chat_id, parse_mode: 'HTML', disable_web_page_preview: true,
        text: `⚠️ <b>${esc(head)}</b>\n${esc(body)}`,
        reply_markup: { inline_keyboard: [[{ text: '🛠 Open the admin console', url: `${WEB}/#admin` }, { text: '🏠 See the listing', url: `${WEB}/#listing/${listingId}` }]] },
      }).catch(() => {});
    }
  } catch (notifyError) {
    console.error('[reports] admin alert failed', { message: notifyError?.message });
  }
}
