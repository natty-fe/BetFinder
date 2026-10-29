# Yenebet - Project Setup

Covers linking Supabase, applying the database schema, and running both
the Flutter app and the Node backend locally.

## 1. Create the Supabase project

Via the Supabase dashboard, create a new project. Choose the closest
region to Ethiopia with acceptable latency, then test real response
times before committing to production infrastructure.

From Project Settings > API, note down:
- Project URL: used as `SUPABASE_URL` by both app and backend
- anon public key: used as `SUPABASE_ANON_KEY` by the Flutter app
- service_role key: used as `SUPABASE_SERVICE_ROLE_KEY` by the backend only

From Project Settings > API > JWT Settings, note down:
- JWT Secret: used as `SUPABASE_JWT_SECRET` by the backend only

Never put the service role key or JWT secret in the Flutter app.

## 2. Link the CLI and apply migrations

Requires the Supabase CLI.

```bash
cd yenebet-app
supabase init
supabase link --project-ref <your-project-ref>
supabase db push
```

Verify in the dashboard's Table Editor that `profiles` exists, including:
- `role`
- `roles`
- `active_role`
- `role_version`
- `country`
- `region`
- `city`
- `subcity`
- `woreda`
- `latitude`
- `longitude`
- `location_confirmed_at`

Also verify in Database > Functions that `handle_new_user` and
`set_updated_at` are listed.

## 3. Enable phone auth

Authentication > Providers > Phone: enable phone auth and configure an
SMS provider such as Twilio or MessageBird. Supabase does not send SMS
by itself. Ethiopian carrier deliverability varies, so test with real
local numbers before relying on a provider.

## 3.1 Configure Brevo for auth emails

Use Brevo as Supabase Auth's custom SMTP provider for email verification,
password reset, magic links, and future account emails.

Create a free Brevo account, then go to:

```text
Brevo > Settings > SMTP & API > SMTP
```

Copy or generate:

```text
SMTP login
SMTP key
```

Important:

- Use the SMTP login shown by Brevo. It may look like
  `xxx@smtp-brevo.com`.
- Use an SMTP key as the password.
- Do not use your Brevo account password.
- Do not use a Brevo API key for SMTP.

In Supabase, go to:

```text
Authentication > Settings > SMTP Settings
```

Set:

```text
Enable custom SMTP: ON
Sender email: no-reply@your-domain.com
Sender name: Yenebet
SMTP host: smtp-relay.brevo.com
SMTP port: 587
SMTP username: your Brevo SMTP login
SMTP password: your Brevo SMTP key
```

If port `587` fails on your network, try port `2525`.

For early testing before you own a domain, you can use a verified Brevo
sender address. Before real users, configure SPF, DKIM, and DMARC on
your sending domain to improve deliverability.

## 4. Run the Flutter app

```bash
cd yenebet-app
flutter pub get
flutter gen-l10n
flutter run \
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key \
  --dart-define=BACKEND_URL=https://your-backend.vercel.app
```

## 5. Run the backend

```bash
cd yenebet-backend
cp .env.example .env
npm install
npm run dev
```

Verify with:

```bash
curl http://localhost:4000/health
# {"status":"ok"}
```

`/api/me` requires a real Supabase access token copied from a signed-in
debug session. It proves the auth middleware chain; it is not a product
feature endpoint yet.

## 5.1 Free deployment stack

Recommended free MVP stack:

- GitHub: source control and Vercel deployment source
- Supabase Free: Postgres database, Auth, Storage
- Vercel Hobby: Node/Express API as serverless functions
- Physical Android/iOS device: Flutter app installed with `flutter run`

Current free-tier notes as of August 2026:

- Supabase Free includes 500 MB database, 1 GB storage, 5 GB egress,
  50,000 monthly active users, and two active projects. Free projects
  may pause after inactivity.
- Vercel Hobby is free for personal/non-commercial projects and includes
  serverless function usage limits. It is enough for MVP testing, not a
  serious production marketplace.

## 5.2 Deploy backend to Vercel

Push this repository to GitHub, then import `yenebet-backend` as a
Vercel project. Set the Vercel root directory to:

```text
yenebet-backend
```

Add these environment variables in Vercel Project Settings:

```text
NODE_ENV=production
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
SUPABASE_JWT_SECRET=your-jwt-secret
```

Do not expose `SUPABASE_SERVICE_ROLE_KEY` in Flutter.

After deploy, verify:

```text
https://your-vercel-project.vercel.app/health
```

Set `BACKEND_URL` in the Flutter app's `env/dev.json` (or as a
`--dart-define`) to the deployed backend origin. The app sends the signed-in
Supabase access token to this API; never put the backend service-role key in
the Flutter configuration. For Flutter web builds on Vercel, also set
`BACKEND_URL` in the frontend Vercel project's build environment.

Expected response:

```json
{"status":"ok"}
```

## 5.3 Rent payments, reminders and listing photos

Apply the migration `20261029120000_owner_workspace_v2.sql` (`supabase db push`).
It adds the `yenebet-listing-photos` storage bucket, server-side contacts,
listing statistics, tenancies and rent payment records.

Add these backend environment variables in Vercel:

```text
YENEBET_API_ORIGIN=https://your-backend.vercel.app   # Chapa calls back to this URL
CHAPA_SECRET_KEY=CHASECK_TEST-...                     # from the Chapa dashboard; use the test key first
CHAPA_WEBHOOK_SECRET=...                              # the "Secret hash" you set in Chapa > Webhooks
CRON_SECRET=a-long-random-string                      # Vercel Cron sends it to the reminder job
```

- In the Chapa dashboard, set the webhook URL to
  `https://your-backend.vercel.app/v1/payments/chapa/webhook`.
- `vercel.json` runs `/v1/cron/owner-reminders` every day at 04:00 UTC
  (07:00 in Addis Ababa). It creates rent, contract and viewing reminders in
  Notifications (and on Telegram when linked), and permanently removes
  listings that were deleted more than 30 days ago.
- A renter can pay rent only when their landlord recorded their phone number
  on the tenant, and that number matches the renter's Yenebet account.
- Sales are never paid through Yenebet.
- Without `CHAPA_SECRET_KEY` the pay button stays hidden; everything else works.

## 6. Property API milestone

Apply migrations before using property endpoints:

```bash
cd yenebet-app
supabase db push
```

The property schema creates:
- `properties`
- `amenities`
- `property_amenities`

Core backend endpoints:

```text
GET    /api/properties
GET    /api/properties/:id
GET    /api/properties/mine        Authorization: Bearer <token>
POST   /api/properties             Authorization: Bearer <token>, owner/admin only
PATCH  /api/properties/:id         Authorization: Bearer <token>, owner/admin only
POST   /api/properties/:id/submit  Authorization: Bearer <token>, owner/admin only
DELETE /api/properties/:id         Authorization: Bearer <token>, owner/admin only
```

Create payload shape:

```json
{
  "purpose": "rent",
  "type": "apartment",
  "title": "Modern 2BR Apartment, Bole",
  "description": "Bright, newly renovated apartment.",
  "priceEtb": 28500,
  "bedrooms": 2,
  "bathrooms": 2,
  "areaSquareMeters": 120,
  "region": "Addis Ababa",
  "city": "Addis Ababa",
  "subcity": "Bole",
  "woreda": "03",
  "latitude": 8.9806,
  "longitude": 38.7578,
  "isAvailable": true,
  "amenityIds": ["furnished", "parking", "water"]
}
```

Owners create drafts. `POST /api/properties/:id/submit` moves a listing
to `pending_review`. Public list/detail endpoints only return approved
and available listings.

## 7. Ethiopia location data

The Flutter app ships an asset-backed hierarchy for manual location
selection:

```text
Country -> Region / Chartered City -> City / Administration -> Woreda / Subcity
```

The app loads `assets/data/ethiopia_admin_hierarchy.json`, currently
based on the Open Admin Data Ethiopia hierarchy. The hand-written Dart
list remains only as a fallback if the asset fails to load. For
production, keep this JSON updateable from an approved administrative
boundary source so region, zone, woreda, and future kebele changes do
not require hand-editing Dart code.
