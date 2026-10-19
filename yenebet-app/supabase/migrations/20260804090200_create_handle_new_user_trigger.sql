-- Auto-creates a `profiles` row the moment Supabase Auth creates the
-- underlying `auth.users` row (i.e. right after a successful OTP
-- verification on first login) — this is what AuthRemoteDataSource's
-- verifyOtp relies on being present when it reads `profiles.role`
-- immediately after verification.
--
-- security definer: this function runs with the privileges of its
-- owner (postgres), not the calling user — necessary because the
-- calling context here has no INSERT grant on public.profiles at all
-- (see previous migration). This is the one, deliberate bypass of that
-- restriction, and it's scoped to exactly this trigger.
--
-- set search_path = public: security definer functions should always
-- pin search_path explicitly. Without it, a role with schema-creation
-- privileges could shadow `profiles` with a same-named object earlier
-- in an unpinned search path — a well-known Postgres privilege
-- escalation pattern for SECURITY DEFINER functions.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, new.raw_user_meta_data ->> 'full_name');
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
