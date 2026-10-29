-- Owner workspace v2
-- * Listing statistics live in their own columns/tables, so an owner saving
--   their workspace can no longer overwrite counts the server keeps.
-- * Deleted listings are soft-deleted, so "Undo" can bring them back together
--   with their contacts.
-- * Contacts (leads) are created by the server whenever a renter messages an
--   owner or books a viewing.
-- * Tenancies are mirrored out of the owner workspace so a renter can find and
--   pay their own rent; rent payments are recorded per provider transaction.
-- * Listing photos are stored in Supabase Storage instead of inside JSON.

alter table public.yenebet_listings
  add column if not exists views integer not null default 0 check (views >= 0),
  add column if not exists deleted_at timestamptz;

update public.yenebet_listings
set views = coalesce(nullif(regexp_replace(coalesce(state->>'views', ''), '\D', '', 'g'), '')::integer, 0)
where views = 0 and state ? 'views';

create index if not exists yenebet_listings_owner_live_idx
  on public.yenebet_listings (owner_id) where deleted_at is null;

create table public.yenebet_listing_daily_views (
  listing_id bigint not null references public.yenebet_listings(id) on delete cascade,
  day date not null,
  views integer not null default 0 check (views >= 0),
  primary key (listing_id, day)
);
alter table public.yenebet_listing_daily_views enable row level security;

create or replace function public.yenebet_count_view(p_listing bigint)
returns void
language sql
security definer
set search_path = public
as $$
  update public.yenebet_listings set views = views + 1 where id = p_listing;
  insert into public.yenebet_listing_daily_views (listing_id, day, views)
  values (p_listing, (now() at time zone 'Africa/Addis_Ababa')::date, 1)
  on conflict (listing_id, day) do update set views = public.yenebet_listing_daily_views.views + 1;
$$;
revoke all on function public.yenebet_count_view(bigint) from public, anon, authenticated;

-- Contacts: one row per renter per listing.
create table public.yenebet_leads (
  id bigint generated always as identity (start with 1000000) primary key,
  listing_id bigint not null references public.yenebet_listings(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  renter_id uuid not null references public.profiles(id) on delete cascade,
  thread_id uuid references public.yenebet_chat_threads(id) on delete set null,
  viewing_id uuid references public.yenebet_viewings(id) on delete set null,
  phone text not null default '',
  note text not null default '' check (char_length(note) <= 2000),
  status text not null default 'new' check (status in ('new', 'seen', 'viewing', 'done')),
  scheduled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (listing_id, renter_id),
  check (renter_id <> owner_id)
);
create index yenebet_leads_owner_idx on public.yenebet_leads (owner_id, created_at desc);
create trigger set_yenebet_leads_updated_at before update on public.yenebet_leads
  for each row execute function public.set_updated_at();
alter table public.yenebet_leads enable row level security;
create policy "yenebet_leads_owner_read" on public.yenebet_leads
  for select to authenticated using (auth.uid() = owner_id);
grant select on public.yenebet_leads to authenticated;

insert into public.yenebet_leads (listing_id, owner_id, renter_id, thread_id, note, created_at)
select t.listing_id, t.owner_id, t.renter_id, t.id, left(t.last_message, 2000), t.created_at
from public.yenebet_chat_threads t
on conflict (listing_id, renter_id) do nothing;

insert into public.yenebet_leads (listing_id, owner_id, renter_id, viewing_id, status, scheduled_at, created_at)
select distinct on (v.listing_id, v.renter_id)
  v.listing_id, v.owner_id, v.renter_id, v.id, 'viewing', v.scheduled_at, v.created_at
from public.yenebet_viewings v
where v.status in ('requested', 'confirmed')
order by v.listing_id, v.renter_id, v.scheduled_at desc
on conflict (listing_id, renter_id) do update
  set viewing_id = excluded.viewing_id, scheduled_at = excluded.scheduled_at, status = 'viewing';

-- Tenancies mirrored from the owner workspace (the workspace stays the source of truth).
create table public.yenebet_tenancies (
  owner_id uuid not null references public.profiles(id) on delete cascade,
  tenant_key bigint not null,
  listing_id bigint references public.yenebet_listings(id) on delete set null,
  tenant_name text not null default '',
  tenant_phone text not null default '',
  rent numeric(14, 2) not null default 0 check (rent >= 0),
  due_at timestamptz,
  ends_at timestamptz,
  active boolean not null default true,
  updated_at timestamptz not null default now(),
  primary key (owner_id, tenant_key)
);
create index yenebet_tenancies_phone_idx on public.yenebet_tenancies (tenant_phone) where active;
alter table public.yenebet_tenancies enable row level security;

create table public.yenebet_rent_payments (
  id uuid primary key default gen_random_uuid(),
  tx_ref text not null unique,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  tenant_key bigint not null,
  renter_id uuid references public.profiles(id) on delete set null,
  listing_id bigint references public.yenebet_listings(id) on delete set null,
  months smallint not null check (months between 1 and 12),
  amount numeric(14, 2) not null check (amount > 0),
  currency text not null default 'ETB',
  status text not null default 'pending' check (status in ('pending', 'paid', 'failed')),
  provider text not null default 'chapa',
  provider_ref text,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index yenebet_rent_payments_renter_idx on public.yenebet_rent_payments (renter_id, created_at desc);
create index yenebet_rent_payments_owner_idx on public.yenebet_rent_payments (owner_id, created_at desc);
create trigger set_yenebet_rent_payments_updated_at before update on public.yenebet_rent_payments
  for each row execute function public.set_updated_at();
alter table public.yenebet_rent_payments enable row level security;
create policy "yenebet_rent_payments_parties_read" on public.yenebet_rent_payments
  for select to authenticated using (auth.uid() in (owner_id, renter_id));
grant select on public.yenebet_rent_payments to authenticated;

-- Public listing photos. Uploads go through the backend (service role) only.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('yenebet-listing-photos', 'yenebet-listing-photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
