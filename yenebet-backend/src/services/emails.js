// Every email Yenebet sends, in one design. Email apps ignore stylesheets and
// modern layout, so this is tables and inline styles on purpose.
const WEB = 'https://yenebet.vercel.app';
export const SUPPORT_EMAIL = 'betfinderr@gmail.com';
const TELEGRAM = 'https://t.me/yeneebet';
const PHONES = ['0921990808', '0710187922'];
// an Ethiopian home with the coffee ceremony set out
export const WELCOME_IMAGE = `${WEB}/assets/img/8198f3cdc9.jpg`;
const LOGO = `${WEB}/assets/img/5c427db2bb.png`;

const INK = '#16211f';
const MUTED = '#5b6b66';
const GREEN = '#0f6b3c';
const PALE = '#f1f6f3';
const FONT = 'Arial,Helvetica,sans-serif';

const esc = (value) => String(value ?? '').replace(/[&<>"]/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[char]);
const firstName = (name) => String(name ?? '').trim().split(/\s+/)[0] || 'there';

function button(label, href) {
  return `<table role="presentation" cellpadding="0" cellspacing="0" style="margin:24px 0"><tr><td style="border-radius:999px;background:${GREEN}"><a href="${esc(href)}" style="display:inline-block;padding:14px 30px;font:bold 16px ${FONT};color:#ffffff;text-decoration:none">${esc(label)}</a></td></tr></table>`;
}
function heading(text) { return `<h2 style="margin:28px 0 12px;font:bold 18px ${FONT};color:${INK}">${esc(text)}</h2>`; }
function para(html) { return `<p style="margin:0 0 14px;font:16px/1.6 ${FONT};color:${INK}">${html}</p>`; }
function point(icon, title, text) {
  return `<tr><td width="38" valign="top" style="padding:0 0 14px;font-size:22px;line-height:1.2">${icon}</td><td valign="top" style="padding:0 0 14px;font:15px/1.55 ${FONT};color:${INK}"><b>${esc(title)}</b><br><span style="color:${MUTED}">${esc(text)}</span></td></tr>`;
}
function points(rows) { return `<table role="presentation" width="100%" cellpadding="0" cellspacing="0">${rows.join('')}</table>`; }
function helpBox() {
  return `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:24px 0 0"><tr><td style="padding:16px 18px;border-radius:12px;background:${PALE};font:14px/1.6 ${FONT};color:${INK}"><b>Need a person?</b> Our admins and moderators answer fast.<br>Email <a href="mailto:${SUPPORT_EMAIL}" style="color:${GREEN}">${SUPPORT_EMAIL}</a> · Telegram <a href="${TELEGRAM}" style="color:${GREEN}">@yeneebet</a><br>Call ${PHONES.join(' or ')}</td></tr></table>`;
}
function shell({ preview, image, body }) {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head>
<body style="margin:0;padding:0;background:#e9efec">
<div style="display:none;max-height:0;overflow:hidden;opacity:0">${esc(preview)}</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#e9efec"><tr><td align="center" style="padding:24px 12px">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:600px;background:#ffffff;border-radius:18px;overflow:hidden">
<tr><td style="padding:18px 28px;border-bottom:1px solid #e3ebe7"><a href="${WEB}" style="text-decoration:none"><img src="${LOGO}" width="46" height="46" alt="" style="vertical-align:middle;border:0"> <span style="font:bold 20px ${FONT};color:${GREEN};vertical-align:middle">Yenebet</span></a></td></tr>
${image ? `<tr><td><img src="${image}" width="600" alt="An Ethiopian home with coffee ready for the ceremony" style="display:block;width:100%;height:auto;border:0"></td></tr>` : ''}
<tr><td style="padding:28px">${body}</td></tr>
<tr><td style="padding:18px 28px;background:${PALE};font:12px/1.6 ${FONT};color:${MUTED}">Yenebet connects people with home owners directly. We never take or hold your money, and we will never ask for your password or code.<br><a href="${WEB}" style="color:${MUTED}">yenebet.vercel.app</a></td></tr>
</table></td></tr></table></body></html>`;
}

export function welcomeEmail(name, { viaGoogle = false } = {}) {
  const body = `<h1 style="margin:0 0 12px;font:bold 26px/1.25 ${FONT};color:${INK}">Welcome to Yenebet, ${esc(firstName(name))}!</h1>
${para('Your account is ready. Yenebet is the home search for Ethiopia with no brokers and no fees: you deal with the owner directly and keep every birr.')}
${viaGoogle ? `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:18px 0 0"><tr><td style="padding:16px 18px;border-radius:12px;background:${PALE};font:15px/1.6 ${FONT};color:${INK}"><b>Signing in next time</b><br>Just tap Continue with Google. Please also remember the phone number and password you chose: you will need them if you ever cannot use Google.</td></tr></table>` : ''}
${button('Start finding homes', WEB)}
${heading('What you can do')}
${points([
    point('🔎', 'Find a home', 'Search homes to rent or buy by area, price and type.'),
    point('💬', 'Talk to the owner', 'Chat directly with the owner or seller and book a viewing.'),
    point('🏷️', 'List your property', 'Owners list for free and reach renters and buyers directly.'),
    point('⏰', 'Stay on top of rent', 'Get rent and contract reminders before the date arrives.'),
    point('🛡️', 'Know who you are dealing with', 'Our admins and moderators check everything. Owners verified with a Fayda ID carry a blue badge.'),
  ])}
${heading('If something goes wrong')}
${points([
    point('⚠️', 'A listing looks wrong or fake', 'Open it and tap Report listing. Our team looks at every report.'),
    point('💸', 'Someone asks for money before a viewing', 'Do not pay. See the home and check the documents first, then report it to us.'),
    point('🔑', 'You cannot sign in', 'Tap Forgot password on the sign-in page and we will send you a secure link.'),
    point('🙋', 'Anything else', 'Tap Contact the admin in the app, or use the details below.'),
  ])}
${helpBox()}`;
  return { subject: 'Welcome to Yenebet: here is how it works', html: shell({ preview: 'Your account is ready. Here is what you can do, and what to do if anything goes wrong.', image: WELCOME_IMAGE, body }) };
}

export function verificationEmail(code) {
  const body = `<h1 style="margin:0 0 12px;font:bold 24px/1.25 ${FONT};color:${INK}">Verify your email</h1>
${para('Enter this code on the Yenebet sign-up page to finish creating your account.')}
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin:20px 0"><tr><td align="center" style="padding:22px;border-radius:14px;background:${PALE};font:bold 34px ${FONT};letter-spacing:8px;color:${GREEN}">${esc(code)}</td></tr></table>
${para('This code expires in <b>10 minutes</b>. Never share it with anyone, including anyone who says they work for Yenebet.')}
${para(`<span style="color:${MUTED}">Did not try to sign up? You can ignore this email. No account will be created.</span>`)}
${helpBox()}`;
  return { subject: `${code} is your Yenebet verification code`, html: shell({ preview: 'Your code expires in 10 minutes.', body }) };
}

export function passwordResetEmail(link) {
  const body = `<h1 style="margin:0 0 12px;font:bold 24px/1.25 ${FONT};color:${INK}">Reset your password</h1>
${para('We received a request to reset the password on your Yenebet account. Press the button to choose a new one. The link works once.')}
${button('Choose a new password', link)}
${para(`<span style="color:${MUTED}">Button not working? Copy this link into your browser:</span><br><a href="${esc(link)}" style="color:${GREEN};word-break:break-all;font-size:13px">${esc(link)}</a>`)}
${heading('Did not ask for this?')}
${para('Ignore this email and your password stays the same. If you keep getting these emails, or you think someone else is using your account, contact us straight away.')}
${helpBox()}`;
  return { subject: 'Reset your Yenebet password', html: shell({ preview: 'Use this secure link to choose a new password.', body }) };
}

// Telegram photo captions are limited to 1024 characters.
export function telegramWelcomeCaption(name) {
  return [
    `👋 Welcome to Yenebet, ${firstName(name)}!`,
    '',
    'Homes in Ethiopia straight from the owner. No brokers, no fees.',
    '',
    '🔎 Search homes to rent or buy',
    '💬 Chat with the owner and book a viewing',
    '🏷️ Owners list for free',
    '⏰ Get rent and contract reminders here',
    '',
    'If something goes wrong:',
    '⚠️ Listing looks wrong? Open it and tap Report listing',
    '💸 Asked to pay before a viewing? Do not pay, tell us',
    '🔑 Cannot sign in? Tap Forgot password',
    `🙋 Need a person? Use /support, or email ${SUPPORT_EMAIL}`,
    '',
    'You can return to the app now.',
  ].join('\n');
}
