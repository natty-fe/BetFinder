-- Check auth accounts as well as profiles before sending signup verification.
-- This also catches legacy Ethiopian phone numbers stored with punctuation or
-- a country code, without exposing auth.users to client roles.
create or replace function public.yenebet_signup_identifier_conflict(
  candidate_email text,
  candidate_phone text
)
returns text
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  normalized_email text := lower(btrim(candidate_email));
  normalized_phone text := public.yenebet_normalized_phone(candidate_phone);
begin
  if normalized_email is not null and (
    exists (
      select 1 from auth.users user_account
      where lower(btrim(user_account.email)) = normalized_email
    )
    or exists (
      select 1 from public.profiles profile
      where lower(btrim(profile.contact_email)) = normalized_email
    )
  ) then
    return 'email';
  end if;

  if normalized_phone is not null and (
    exists (
      select 1 from public.profiles profile
      where public.yenebet_normalized_phone(profile.phone_number) = normalized_phone
    )
    or exists (
      select 1 from auth.users user_account
      where public.yenebet_normalized_phone(
        coalesce(
          nullif(user_account.phone, ''),
          nullif(user_account.raw_user_meta_data ->> 'phone_number', ''),
          user_account.raw_user_meta_data ->> 'phone'
        )
      ) = normalized_phone
    )
  ) then
    return 'phone';
  end if;

  return null;
end;
$$;

revoke all on function public.yenebet_signup_identifier_conflict(text, text)
  from public, anon, authenticated;
grant execute on function public.yenebet_signup_identifier_conflict(text, text)
  to service_role;
