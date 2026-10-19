-- Compatibility storage for the supplied Yenebet v128 web client.
-- These tables deliberately use bigint listing identifiers because that client
-- uses numeric ids in links, favorites and its owner workspace.

create table public.yenebet_owner_states (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  version integer not null default 1 check (version > 0),
  state jsonb not null default '{"next":100,"listings":[],"leads":[],"tenants":[],"notifs":[],"prefs":{"lead":true,"view":true,"rent":true,"contract":true,"msg":true,"tips":false},"prof":{"company":"","kind":"Individual owner","idv":false,"contact":"Chat and phone","bio":""}}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.yenebet_listings (
  id bigint generated always as identity primary key,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  state jsonb not null,
  public_status boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index yenebet_listings_public_idx on public.yenebet_listings (public_status, created_at desc);
create index yenebet_listings_owner_idx on public.yenebet_listings (owner_id, updated_at desc);

create table public.yenebet_favorites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  listing_id bigint not null references public.yenebet_listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

create table public.yenebet_listing_reports (
  id bigint generated always as identity primary key,
  listing_id bigint not null references public.yenebet_listings(id) on delete cascade,
  reporter_id uuid references public.profiles(id) on delete set null,
  reason text not null check (char_length(reason) between 1 and 500),
  created_at timestamptz not null default now()
);

create table public.yenebet_reviews (
  id bigint generated always as identity primary key,
  listing_id bigint not null references public.yenebet_listings(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  stars smallint not null check (stars between 1 and 5),
  rented boolean not null default false,
  body text not null default '' check (char_length(body) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (listing_id, user_id)
);

create table public.yenebet_renter_data (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  profile_data jsonb not null default '{}'::jsonb,
  reminders jsonb not null default '{"pay":[{"d":3,"on":true},{"d":1,"on":true},{"d":0,"on":true}],"con":[{"d":90,"on":true},{"d":60,"on":true},{"d":30,"on":true},{"d":15,"on":true},{"d":7,"on":true},{"d":3,"on":true}]}'::jsonb,
  photo_url text,
  notification_prefs jsonb not null default '{"lead":true,"view":true,"rent":true,"contract":true,"msg":true,"tips":false}'::jsonb,
  updated_at timestamptz not null default now()
);

create table public.yenebet_chat_threads (
  id uuid primary key default gen_random_uuid(),
  listing_id bigint not null references public.yenebet_listings(id) on delete cascade,
  renter_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  last_message text not null default '',
  last_message_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (listing_id, renter_id, owner_id),
  check (renter_id <> owner_id)
);
create index yenebet_chat_threads_renter_idx on public.yenebet_chat_threads (renter_id, last_message_at desc);
create index yenebet_chat_threads_owner_idx on public.yenebet_chat_threads (owner_id, last_message_at desc);

create table public.yenebet_chat_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.yenebet_chat_threads(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(trim(body)) between 1 and 2000),
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index yenebet_chat_messages_thread_idx on public.yenebet_chat_messages (thread_id, created_at);

create table public.yenebet_verification_codes (
  id uuid primary key default gen_random_uuid(),
  channel text not null check (channel in ('email', 'phone')),
  destination text not null,
  code_hash text not null,
  attempts smallint not null default 0 check (attempts between 0 and 5),
  verified_at timestamptz,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);
create index yenebet_verification_codes_lookup_idx on public.yenebet_verification_codes (channel, destination, created_at desc);

create trigger set_yenebet_owner_states_updated_at before update on public.yenebet_owner_states for each row execute function public.set_updated_at();
create trigger set_yenebet_listings_updated_at before update on public.yenebet_listings for each row execute function public.set_updated_at();
create trigger set_yenebet_reviews_updated_at before update on public.yenebet_reviews for each row execute function public.set_updated_at();
create trigger set_yenebet_renter_data_updated_at before update on public.yenebet_renter_data for each row execute function public.set_updated_at();
create trigger set_yenebet_chat_threads_updated_at before update on public.yenebet_chat_threads for each row execute function public.set_updated_at();

alter table public.yenebet_owner_states enable row level security;
alter table public.yenebet_listings enable row level security;
alter table public.yenebet_favorites enable row level security;
alter table public.yenebet_listing_reports enable row level security;
alter table public.yenebet_reviews enable row level security;
alter table public.yenebet_renter_data enable row level security;
alter table public.yenebet_chat_threads enable row level security;
alter table public.yenebet_chat_messages enable row level security;
alter table public.yenebet_verification_codes enable row level security;

create policy "yenebet_owner_states_owner" on public.yenebet_owner_states for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "yenebet_listings_public" on public.yenebet_listings for select to anon, authenticated using (public_status or auth.uid() = owner_id);
create policy "yenebet_listings_owner" on public.yenebet_listings for all to authenticated using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
create policy "yenebet_favorites_owner" on public.yenebet_favorites for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "yenebet_reviews_public" on public.yenebet_reviews for select to anon, authenticated using (true);
create policy "yenebet_reviews_owner" on public.yenebet_reviews for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "yenebet_renter_data_owner" on public.yenebet_renter_data for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "yenebet_threads_participants" on public.yenebet_chat_threads for select to authenticated using (auth.uid() in (renter_id, owner_id));
create policy "yenebet_messages_participants" on public.yenebet_chat_messages for select to authenticated using (exists (select 1 from public.yenebet_chat_threads t where t.id = thread_id and auth.uid() in (t.renter_id, t.owner_id)));

grant select on public.yenebet_listings, public.yenebet_reviews to anon, authenticated;
grant all on public.yenebet_owner_states, public.yenebet_listings, public.yenebet_favorites, public.yenebet_reviews, public.yenebet_renter_data, public.yenebet_chat_threads, public.yenebet_chat_messages to authenticated;
