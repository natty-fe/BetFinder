-- Moderators pass anything they cannot handle to an admin. Only the backend (service role) reads or writes this.
create table if not exists public.yenebet_escalations (
  id bigint generated always as identity primary key,
  created_by uuid references public.profiles(id) on delete set null,
  severity text not null default 'medium' check (severity in ('high', 'medium', 'low')),
  target_type text not null default 'other' check (target_type in ('listing', 'person', 'report', 'support', 'issue', 'other')),
  target_id text,
  title text not null,
  note text not null,
  status text not null default 'open' check (status in ('open', 'resolved')),
  reply text,
  resolved_by uuid references public.profiles(id) on delete set null,
  resolved_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists yenebet_escalations_open_idx on public.yenebet_escalations (status, created_at desc);
create index if not exists yenebet_escalations_creator_idx on public.yenebet_escalations (created_by, created_at desc);
alter table public.yenebet_escalations enable row level security;
revoke all on public.yenebet_escalations from anon, authenticated;
