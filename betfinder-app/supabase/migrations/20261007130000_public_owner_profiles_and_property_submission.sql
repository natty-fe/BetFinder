create or replace function public.submit_property_for_review(p_property_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Authentication required.' using errcode = '42501';
  end if;

  update public.properties
  set status = 'pending_review',
      submitted_at = now()
  where id = p_property_id
    and owner_id = auth.uid()
    and status in ('draft', 'rejected');

  if not found then
    raise exception 'Property not found or cannot be submitted.' using errcode = '42501';
  end if;
end;
$$;

revoke all on function public.submit_property_for_review(uuid) from public, anon;
grant execute on function public.submit_property_for_review(uuid) to authenticated;

create view public.public_owner_profiles
with (security_barrier = true)
as
select
  p.id as owner_id,
  coalesce(
    nullif(btrim(p.full_name), ''),
    max(nullif(btrim(property.contact_name), '')),
    'Property owner'
  ) as display_name,
  p.avatar_url,
  count(distinct property.id)::integer as active_listing_count
from public.profiles p
join public.properties property on property.owner_id = p.id
where property.status = 'approved'
  and property.is_available = true
group by p.id, p.full_name, p.avatar_url;

grant select on public.public_owner_profiles to anon, authenticated;
