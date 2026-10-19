-- Application-level user data, one row per auth.users row. Supabase
-- Auth itself has no concept of "role" — that's ours to define.
create type public.user_role as enum ('customer', 'owner', 'admin');

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role public.user_role not null default 'customer',
  full_name text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Supports the admin dashboard milestone's "verify owners" / role-based
-- listing queries later. Cheap to add now, expensive to notice missing
-- once the table has real rows.
create index profiles_role_idx on public.profiles (role);

create trigger set_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

alter table public.profiles enable row level security;

-- A user can see their own profile. (Reading OTHER users' profiles —
-- e.g. viewing a property owner's name/avatar on a listing — will be
-- added as its own narrower policy in the property milestone, once we
-- know exactly what public profile fields a listing needs to expose.)
create policy "profiles_select_own"
  on public.profiles for select
  to authenticated
  using (auth.uid() = id);

create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Deliberately no INSERT policy for `authenticated` — rows are created
-- exclusively by the handle_new_user trigger (next migration), which
-- runs as security definer and bypasses RLS. A client-side INSERT path
-- would mean trusting the client to set its own `role` correctly.

grant select on public.profiles to authenticated;

-- The row-level UPDATE policy above says "you may update your own row"
-- but doesn't say which columns. RLS alone can't express "you can
-- change full_name but never role" — that's not a row-level concern,
-- it's a column-level one. So: revoke blanket UPDATE, then grant it
-- back for only the columns a user should ever touch themselves.
-- `role` is conspicuously absent — changing it requires the
-- service_role key, i.e. only our backend (admin verification flow,
-- Phase 3) can do it.
revoke update on public.profiles from authenticated;
grant update (full_name, avatar_url) on public.profiles to authenticated;
