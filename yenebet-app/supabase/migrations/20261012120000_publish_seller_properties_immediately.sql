update public.properties
set status = 'approved',
    submitted_at = coalesce(submitted_at, now()),
    approved_at = coalesce(approved_at, now()),
    approved_by = coalesce(approved_by, owner_id)
where status in ('draft', 'pending_review')
  and is_available = true;

create or replace function public.submit_property_for_review(p_property_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.profiles p
    where p.id = auth.uid()
      and (
        p.role in ('owner', 'admin')
        or (
          p.active_role = 'seller'
          and p.roles @> array['seller']::text[]
        )
      )
  ) then
    raise exception 'Seller mode is required.' using errcode = '42501';
  end if;

  update public.properties
  set status = 'approved',
      submitted_at = coalesce(submitted_at, now()),
      approved_at = now(),
      approved_by = auth.uid()
  where id = p_property_id
    and owner_id = auth.uid()
    and status in ('draft', 'pending_review', 'rejected');

  if not found then
    raise exception 'Property not found or cannot be published.' using errcode = '42501';
  end if;
end;
$$;

revoke all on function public.submit_property_for_review(uuid) from public, anon;
grant execute on function public.submit_property_for_review(uuid) to authenticated;
