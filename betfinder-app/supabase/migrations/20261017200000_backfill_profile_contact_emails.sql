-- Existing accounts were created before the web sign-in adapter stored the
-- email address on profiles. Phone-and-password sign-in resolves a phone to
-- this safe account-local lookup, so keep it in sync with Supabase Auth.
update public.profiles as profile
set contact_email = auth_user.email
from auth.users as auth_user
where auth_user.id = profile.id
  and auth_user.email is not null
  and (
    profile.contact_email is null
    or lower(profile.contact_email) <> lower(auth_user.email)
  );
