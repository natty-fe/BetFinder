-- The Yenebet backend updates these role fields only after authenticating the
-- caller. Keep role mutation server-side; ordinary authenticated clients must
-- not receive these column privileges.
grant select on public.profiles to service_role;
grant update (role, roles, active_role, seller_terms_accepted_at)
  on public.profiles to service_role;
