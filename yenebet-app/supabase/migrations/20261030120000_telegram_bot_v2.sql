-- Telegram bot v2: richer channel posts that stay in sync with the listing,
-- saved-search alerts, and a small table that keeps scheduled posts from repeating.

alter table public.yenebet_telegram_web_listing_posts
  add column if not exists post_kind text not null default 'text' check (post_kind in ('text', 'photo')),
  add column if not exists caption_hash text,
  add column if not exists chat_id text;

-- Saved searches people create in the bot ("tell me when a 2-bedroom in Bole under 20k is listed").
create table public.yenebet_telegram_alerts (
  id bigint generated always as identity primary key,
  chat_id text not null,
  query text not null check (char_length(query) <= 200),
  filters jsonb not null default '{}'::jsonb,
  active boolean not null default false,
  lang text not null default 'en',
  last_sent_at timestamptz,
  created_at timestamptz not null default now()
);
create index yenebet_telegram_alerts_active_idx on public.yenebet_telegram_alerts (active) where active;
create index yenebet_telegram_alerts_chat_idx on public.yenebet_telegram_alerts (chat_id);
alter table public.yenebet_telegram_alerts enable row level security;

-- One row per scheduled post (weekly digest, weekly owner summary) so each is sent once.
create table public.yenebet_telegram_events (
  key text primary key,
  created_at timestamptz not null default now()
);
alter table public.yenebet_telegram_events enable row level security;
