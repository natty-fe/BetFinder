-- Admin console: every admin action is logged, and listing reports can be resolved.

create table public.yenebet_admin_actions (
  id bigint generated always as identity primary key,
  admin_id uuid references public.profiles(id) on delete set null,
  action text not null,
  target_type text not null,
  target_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index yenebet_admin_actions_created_idx on public.yenebet_admin_actions (created_at desc);
alter table public.yenebet_admin_actions enable row level security;

alter table public.yenebet_listing_reports
  add column if not exists resolved_at timestamptz,
  add column if not exists resolved_by uuid references public.profiles(id) on delete set null,
  add column if not exists resolution text check (resolution in ('dismissed', 'listing_hidden', 'listing_deleted'));
create index if not exists yenebet_listing_reports_open_idx on public.yenebet_listing_reports (created_at desc) where resolved_at is null;
