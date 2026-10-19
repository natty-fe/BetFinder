create table public.yenebet_viewings (
  id uuid primary key default gen_random_uuid(),
  listing_id bigint not null references public.yenebet_listings(id) on delete cascade,
  renter_id uuid not null references public.profiles(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  scheduled_at timestamptz not null,
  notify_owner boolean not null default true,
  status text not null default 'requested' check (status in ('requested','confirmed','cancelled','completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (renter_id <> owner_id)
);

create index yenebet_viewings_renter_schedule_idx on public.yenebet_viewings (renter_id, scheduled_at) where status in ('requested','confirmed');
create index yenebet_viewings_owner_schedule_idx on public.yenebet_viewings (owner_id, scheduled_at) where status in ('requested','confirmed');

create trigger set_yenebet_viewings_updated_at before update on public.yenebet_viewings for each row execute function public.set_updated_at();
alter table public.yenebet_viewings enable row level security;
create policy "yenebet_viewings_participants_read" on public.yenebet_viewings for select to authenticated using (auth.uid() in (renter_id, owner_id));
grant select on public.yenebet_viewings to authenticated;
