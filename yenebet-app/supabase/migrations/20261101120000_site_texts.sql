-- Safety tips, terms of service and privacy policy, as rewritten by admins.
-- Empty or missing rows mean "use the built in default text".

create table if not exists public.yenebet_site_texts (
  key text primary key check (key in ('safety', 'terms', 'privacy')),
  body_en text,
  body_am text,
  updated_by uuid references public.profiles(id) on delete set null,
  updated_at timestamptz not null default now()
);
alter table public.yenebet_site_texts enable row level security;

-- Problems seen by the server, the bot or people in the app, grouped by fingerprint.
create table if not exists public.yenebet_incidents (
  id bigint generated always as identity primary key,
  fingerprint text not null unique,
  area text not null,
  message text not null,
  detail jsonb not null default '{}'::jsonb,
  count integer not null default 1,
  user_ids uuid[] not null default '{}',
  last_user_id uuid references public.profiles(id) on delete set null,
  first_seen timestamptz not null default now(),
  last_seen timestamptz not null default now(),
  last_alert_at timestamptz,
  resolved_at timestamptz,
  resolved_by uuid references public.profiles(id) on delete set null
);
create index if not exists yenebet_incidents_open_idx on public.yenebet_incidents (last_seen desc) where resolved_at is null;
alter table public.yenebet_incidents enable row level security;
