-- Keep account contact identifiers unique even when clients use different
-- Ethiopian phone formats (09..., 9..., 2519..., or +251 9...). Existing
-- duplicate rows are left untouched so this migration is deployable; every
-- future insert or contact update is checked under an advisory transaction lock.

create or replace function public.yenebet_normalized_phone(value text)
returns text
language sql
immutable
strict
set search_path = public
as $$
  with digits as (
    select regexp_replace(value, '\D', '', 'g') as value
  )
  select case
    when value ~ '^2519[0-9]{8}$' then '0' || substring(value from 4)
    when value ~ '^9[0-9]{8}$' then '0' || value
    else value
  end
  from digits;
$$;

create or replace function public.enforce_profile_contact_identity_uniqueness()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.contact_email := nullif(lower(btrim(new.contact_email)), '');
  new.phone_number := nullif(public.yenebet_normalized_phone(new.phone_number), '');

  if new.contact_email is not null then
    perform pg_advisory_xact_lock(hashtext('yenebet:email:' || new.contact_email));
    if exists (
      select 1
      from public.profiles profile
      where profile.id <> new.id
        and lower(btrim(profile.contact_email)) = new.contact_email
    ) then
      raise exception using errcode = '23505', message = 'yenebet_email_taken';
    end if;
  end if;

  if new.phone_number is not null then
    perform pg_advisory_xact_lock(hashtext('yenebet:phone:' || new.phone_number));
    if exists (
      select 1
      from public.profiles profile
      where profile.id <> new.id
        and public.yenebet_normalized_phone(profile.phone_number) = new.phone_number
    ) then
      raise exception using errcode = '23505', message = 'yenebet_phone_taken';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists enforce_profile_contact_identity_uniqueness on public.profiles;
create trigger enforce_profile_contact_identity_uniqueness
before insert or update of contact_email, phone_number on public.profiles
for each row execute function public.enforce_profile_contact_identity_uniqueness();
