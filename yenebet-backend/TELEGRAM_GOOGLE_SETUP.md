# Telegram and Google Sign-In Setup

## Deploy prerequisites

Apply the Supabase migrations in `yenebet-app/supabase/migrations` through `20261019160000_telegram_auth_and_listing_posts.sql` before deploying the backend. Keep all bot tokens and service-role credentials only in the backend's Vercel environment variables.

Set these backend variables:

- `TELEGRAM_BOT_TOKEN`: token from BotFather.
- `TELEGRAM_BOT_USERNAME`: `YeneeBetbot` without the `@`.
- `TELEGRAM_WEBHOOK_SECRET`: random secret, at least 16 characters.
- `TELEGRAM_WEBHOOK_URL`: `https://yenebet-backend.vercel.app/v1/telegram/webhook` (adjust if the deployed API prefix differs).
- `TELEGRAM_GROUP_CHAT_ID`: `@yeneebet` unless Telegram requires the numeric group ID.
- `YENEBET_WEB_ORIGIN`: `https://yenebet.vercel.app`.
- `SUPABASE_ANON_KEY`: the project's public anon key, used server-side only for OAuth handoff.
- `GOOGLE_OAUTH_ENABLED`: `true` after Google is configured.

Add `TELEGRAM_BOT_TOKEN`, `TELEGRAM_WEBHOOK_SECRET`, and `TELEGRAM_WEBHOOK_URL` to a local ignored backend `.env`, then from `yenebet-backend` run `npm run setup:telegram`. The command does not print the token or secret. Ensure `.env` is excluded by `.gitignore`.

Add the bot to the `@yeneebet` group and grant it permission to post messages. A listing is posted when it is created as approved or submitted for publication. Telegram failures are logged without rolling back the listing.

## Google provider

In Supabase Authentication, enable Google and configure the Google OAuth client ID and secret from Google Cloud Console. Set the deployed web origin in Supabase's allowed redirect URLs, including `https://yenebet.vercel.app/**` (and any custom production domain). Set `SUPABASE_ANON_KEY` and `GOOGLE_OAUTH_ENABLED=true` in both backend Production and Preview environments as appropriate, then redeploy the backend and frontend.

Google can sign in existing Supabase accounts when Supabase can safely link the verified provider email. Telegram-created accounts keep their entered email explicitly unverified; after the user verifies it in Profile, the backend confirms that address on the existing Supabase Auth account so Google can link to that same account.

## Telegram recovery policy

Telegram signup verifies the Telegram account only. The profile email remains unverified, and account recovery for that account is delivered only to the linked Telegram chat until the email is verified separately. Telegram links are single-use, expire after ten minutes, and are tied to the current authenticated user for profile linking.
