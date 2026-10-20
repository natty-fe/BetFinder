alter table public.profiles
  add column if not exists contact_email_verified boolean not null default true;

create table if not exists public.yenebet_telegram_challenges (
  id uuid primary key default gen_random_uuid(),
  purpose text not null check (purpose in ('signup', 'link')),
  user_id uuid references public.profiles(id) on delete cascade,
  email text,
  phone text,
  code_hash text not null unique,
  chat_id text,
  expires_at timestamptz not null,
  verified_at timestamptz,
  consumed_at timestamptz,
  created_at timestamptz not null default now(),
  check ((purpose = 'signup' and user_id is null and email is not null and phone is not null)
      or (purpose = 'link' and user_id is not null))
);

create index if not exists yenebet_telegram_challenges_expiry_idx
  on public.yenebet_telegram_challenges(expires_at);
alter table public.yenebet_telegram_challenges enable row level security;

create unique index if not exists telegram_links_one_active_user_per_chat
  on public.telegram_links(chat_id) where active;

create table if not exists public.yenebet_telegram_listing_posts (
  property_id uuid primary key references public.properties(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'sent', 'failed')),
  telegram_message_id bigint,
  last_error text,
  created_at timestamptz not null default now(),
  sent_at timestamptz
);
alter table public.yenebet_telegram_listing_posts enable row level security;

create table if not exists public.yenebet_telegram_web_listing_posts (
  listing_id bigint primary key references public.yenebet_listings(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'sent', 'failed')),
  telegram_message_id bigint,
  last_error text,
  created_at timestamptz not null default now(),
  sent_at timestamptz
);
alter table public.yenebet_telegram_web_listing_posts enable row level security;
