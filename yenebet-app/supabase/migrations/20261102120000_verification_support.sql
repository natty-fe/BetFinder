-- Owner verification with a Fayda ID, and "contact the admin" conversations.

-- Photos of IDs are private: only the server (service role) can read them, and
-- admins see them through short-lived signed links.
insert into storage.buckets (id, name, public)
values ('verification', 'verification', false)
on conflict (id) do update set public = false;

create table if not exists public.yenebet_verifications (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  fayda text not null,
  full_name text not null,
  files jsonb not null default '{}'::jsonb,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  note text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references public.profiles(id) on delete set null
);
create index if not exists yenebet_verifications_user_idx on public.yenebet_verifications (user_id, created_at desc);
create index if not exists yenebet_verifications_status_idx on public.yenebet_verifications (status, created_at);
alter table public.yenebet_verifications enable row level security;

create table if not exists public.yenebet_support_messages (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  sender text not null check (sender in ('user', 'admin')),
  admin_id uuid references public.profiles(id) on delete set null,
  body text not null,
  via text not null default 'web',
  read_by_admin boolean not null default false,
  read_by_user boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists yenebet_support_messages_user_idx on public.yenebet_support_messages (user_id, created_at);
create index if not exists yenebet_support_messages_recent_idx on public.yenebet_support_messages (created_at desc);
alter table public.yenebet_support_messages enable row level security;
