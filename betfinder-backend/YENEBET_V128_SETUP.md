# Yenebet v128 Backend Setup

The supplied frontend is unchanged in `betfinder-app/yenebet-web`. It becomes
live only after its Vercel environment has `YENEBET_API_BASE` set to this
backend URL with `/v1` appended.

## 1. Apply the database migration

From the Flutter project directory, after linking the correct Supabase project:

```powershell
cd C:\Users\natha\Desktop\BetFinder\betfinder-app
supabase db push
```

This applies `supabase/migrations/20261017120000_create_yenebet_web_tables.sql`
and `20261017120100_backfill_existing_properties_for_yenebet_web.sql`.
It adds isolated `yenebet_*` tables for the supplied web client and does not
alter or delete the existing Flutter properties, favorites, chat, contracts, or
notification data.

## 2. Deploy the API as its own Vercel project

Import `betfinder-backend` in Vercel. The included `api/index.js` exports the
Express application for Vercel.

Set these backend environment variables in Vercel:

```text
NODE_ENV=production
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_SERVICE_ROLE_KEY=<service-role-key>
SUPABASE_JWT_SECRET=<jwt-secret>
```

Do not expose `SUPABASE_SERVICE_ROLE_KEY` or `SUPABASE_JWT_SECRET` in the
frontend Vercel project, Flutter `--dart-define` files, or Git.

## 3. Connect the exact web bundle

In the Vercel project whose root is `betfinder-app`, add:

```text
YENEBET_API_BASE=https://<your-backend-domain>/v1
```

Redeploy the frontend. `scripts/vercel-build.sh` injects only that endpoint into
the built copy of `js/config.js`; the source UI files are not edited.

## 4. Brevo email verification and AI integrations

The API never returns verification codes in production. Signup verifies the
email address only; the phone number is stored as contact information and does
not use SMS. Configure these backend Vercel environment variables:

```text
BREVO_API_KEY=<Brevo API key>
BREVO_SENDER_EMAIL=<Brevo verified sender address>
BREVO_SENDER_NAME=Yene Bet
YENEBET_WEB_ORIGIN=https://<your-frontend-domain>
```

Until Brevo is configured, `/v1/auth/code/send` correctly returns a
configuration error instead of pretending an email was delivered.

For local-only UI testing, set this value in `betfinder-backend/.env`:

```text
YENEBET_DEV_VERIFICATION_CODE=123456
```

Never set it in Vercel production.

The AI endpoint is server-only. It currently returns a clear unavailable status
until the Gemini provider is enabled with `GEMINI_API_KEY`; no client-side key
is used or committed.

## 5. Smoke checks

```powershell
curl https://<your-backend-domain>/health
curl https://<your-backend-domain>/v1/listings
```

After sign-in, create an owner listing in the supplied web UI, publish it, then
open the site in another browser session. The listing should appear through
`GET /v1/listings`; favorites and chat use the same backend records.
