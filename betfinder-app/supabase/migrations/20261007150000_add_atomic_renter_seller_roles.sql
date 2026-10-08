alter table public.profiles
  add column roles text[] not null default array['renter']::text[],
  add column active_role text not null default 'renter',
  add column role_version bigint not null default 0,
  add column seller_terms_accepted_at timestamptz;

update public.profiles
set roles = array['renter']::text[],
    active_role = 'renter',
    role = case
      when role = 'admin' then 'admin'::public.user_role
      else 'customer'::public.user_role
    end,
    seller_terms_accepted_at = null;

alter table public.profiles
  add constraint profiles_roles_allowed
    check (
      roles @> array['renter']::text[]
      and roles <@ array['renter', 'seller']::text[]
    ),
  add constraint profiles_active_role_enabled
    check (active_role = any(roles)),
  add constraint profiles_legacy_role_matches_active_role
    check (
      role = 'admin'
      or (active_role = 'seller' and role = 'owner')
      or (active_role = 'renter' and role = 'customer')
    ),
  add constraint profiles_role_version_nonnegative
    check (role_version >= 0);

create index profiles_active_role_idx on public.profiles (active_role);
revoke update (usage_intent) on public.profiles from authenticated;

create or replace function public.enable_seller_mode(
  p_expected_version bigint,
  p_terms_accepted boolean
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Authentication required.' using errcode = '42501';
  end if;

  select * into v_profile
  from public.profiles
  where id = auth.uid()
  for update;

  if not found then
    raise exception 'Profile not found.' using errcode = 'P0002';
  end if;

  if v_profile.roles @> array['seller']::text[] then
    return jsonb_build_object(
      'roles', v_profile.roles,
      'activeRole', v_profile.active_role,
      'version', v_profile.role_version,
      'updatedAt', v_profile.updated_at
    );
  end if;

  if p_expected_version is null
    or v_profile.role_version <> p_expected_version then
    raise exception 'ROLE_VERSION_CONFLICT' using errcode = '40001';
  end if;

  if p_terms_accepted is distinct from true then
    raise exception 'SELLER_TERMS_REQUIRED' using errcode = '22023';
  end if;

  if not exists (
    select 1 from auth.users u
    where u.id = auth.uid()
      and u.phone_confirmed_at is not null
  ) then
    raise exception 'VERIFIED_PHONE_REQUIRED' using errcode = '42501';
  end if;

  update public.profiles
  set roles = array['renter', 'seller']::text[],
      active_role = 'seller',
      role = case
        when role = 'admin' then 'admin'::public.user_role
        else 'owner'::public.user_role
      end,
      role_version = role_version + 1,
      seller_terms_accepted_at = now(),
      updated_at = now()
  where id = auth.uid()
  returning * into v_profile;

  return jsonb_build_object(
    'roles', v_profile.roles,
    'activeRole', v_profile.active_role,
    'version', v_profile.role_version,
    'updatedAt', v_profile.updated_at
  );
end;
$$;

create or replace function public.switch_active_role(
  p_active_role text,
  p_expected_version bigint
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Authentication required.' using errcode = '42501';
  end if;
  if p_active_role not in ('renter', 'seller') then
    raise exception 'Invalid active role.' using errcode = '22023';
  end if;

  select * into v_profile
  from public.profiles
  where id = auth.uid()
  for update;

  if not found then
    raise exception 'Profile not found.' using errcode = 'P0002';
  end if;

  if p_active_role = v_profile.active_role then
    return jsonb_build_object(
      'roles', v_profile.roles,
      'activeRole', v_profile.active_role,
      'version', v_profile.role_version,
      'updatedAt', v_profile.updated_at
    );
  end if;

  if p_expected_version is null
    or v_profile.role_version <> p_expected_version then
    raise exception 'ROLE_VERSION_CONFLICT' using errcode = '40001';
  end if;
  if not (v_profile.roles @> array[p_active_role]::text[]) then
    raise exception 'SELLER_MODE_NOT_ENABLED' using errcode = '42501';
  end if;

  update public.profiles
  set active_role = p_active_role,
      role = case
        when role = 'admin' then 'admin'::public.user_role
        when p_active_role = 'seller' then 'owner'::public.user_role
        else 'customer'::public.user_role
      end,
      role_version = role_version + 1,
      updated_at = now()
  where id = auth.uid()
  returning * into v_profile;

  return jsonb_build_object(
    'roles', v_profile.roles,
    'activeRole', v_profile.active_role,
    'version', v_profile.role_version,
    'updatedAt', v_profile.updated_at
  );
end;
$$;

create or replace function public.disable_seller_mode(p_expected_version bigint)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Authentication required.' using errcode = '42501';
  end if;

  select * into v_profile
  from public.profiles
  where id = auth.uid()
  for update;

  if not found then
    raise exception 'Profile not found.' using errcode = 'P0002';
  end if;

  if not (v_profile.roles @> array['seller']::text[]) then
    return jsonb_build_object(
      'roles', v_profile.roles,
      'activeRole', v_profile.active_role,
      'version', v_profile.role_version,
      'updatedAt', v_profile.updated_at
    );
  end if;

  if p_expected_version is null
    or v_profile.role_version <> p_expected_version then
    raise exception 'ROLE_VERSION_CONFLICT' using errcode = '40001';
  end if;

  if exists (
    select 1 from public.properties p
    where p.owner_id = auth.uid()
      and p.status not in ('archived', 'rejected')
  ) then
    raise exception 'ARCHIVE_OR_TRANSFER_LISTINGS_FIRST' using errcode = '23514';
  end if;

  update public.profiles
  set roles = array['renter']::text[],
      active_role = 'renter',
      role = case
        when role = 'admin' then 'admin'::public.user_role
        else 'customer'::public.user_role
      end,
      role_version = role_version + 1,
      seller_terms_accepted_at = null,
      updated_at = now()
  where id = auth.uid()
  returning * into v_profile;

  return jsonb_build_object(
    'roles', v_profile.roles,
    'activeRole', v_profile.active_role,
    'version', v_profile.role_version,
    'updatedAt', v_profile.updated_at
  );
end;
$$;

revoke all on function public.enable_seller_mode(bigint, boolean) from public, anon;
revoke all on function public.switch_active_role(text, bigint) from public, anon;
revoke all on function public.disable_seller_mode(bigint) from public, anon;
grant execute on function public.enable_seller_mode(bigint, boolean) to authenticated;
grant execute on function public.switch_active_role(text, bigint) to authenticated;
grant execute on function public.disable_seller_mode(bigint) to authenticated;

-- Only active sellers can create or mutate owner-side listing records.
drop policy if exists "properties_insert_owner" on public.properties;
create policy "properties_insert_owner"
  on public.properties for insert
  to authenticated
  with check (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  );

drop policy if exists "properties_update_owner" on public.properties;
create policy "properties_update_owner"
  on public.properties for update
  to authenticated
  using (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  )
  with check (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  );

drop policy if exists "properties_delete_owner" on public.properties;
create policy "properties_delete_owner"
  on public.properties for delete
  to authenticated
  using (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  );

drop policy if exists "property_amenities_insert_owner" on public.property_amenities;
create policy "property_amenities_insert_owner"
  on public.property_amenities for insert
  to authenticated
  with check (
    exists (
      select 1 from public.properties p
      join public.profiles profile on profile.id = auth.uid()
      where p.id = property_amenities.property_id
        and p.owner_id = auth.uid()
        and profile.active_role = 'seller'
        and profile.roles @> array['seller']::text[]
    )
  );

drop policy if exists "property_amenities_delete_owner" on public.property_amenities;
create policy "property_amenities_delete_owner"
  on public.property_amenities for delete
  to authenticated
  using (
    exists (
      select 1 from public.properties p
      join public.profiles profile on profile.id = auth.uid()
      where p.id = property_amenities.property_id
        and p.owner_id = auth.uid()
        and profile.active_role = 'seller'
        and profile.roles @> array['seller']::text[]
    )
  );

drop policy if exists "property_photos_insert_owner" on public.property_photos;
create policy "property_photos_insert_owner"
  on public.property_photos for insert
  to authenticated
  with check (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
    and exists (
      select 1 from public.properties p
      where p.id = property_photos.property_id
        and p.owner_id = auth.uid()
    )
  );

drop policy if exists "property_photos_delete_owner" on public.property_photos;
create policy "property_photos_delete_owner"
  on public.property_photos for delete
  to authenticated
  using (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  );

drop policy if exists "property_photos_storage_insert_own" on storage.objects;
create policy "property_photos_storage_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'property-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  );

drop policy if exists "property_photos_storage_update_own" on storage.objects;
create policy "property_photos_storage_update_own"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'property-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  )
  with check (
    bucket_id = 'property-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  );

drop policy if exists "property_photos_storage_delete_own" on storage.objects;
create policy "property_photos_storage_delete_own"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'property-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.active_role = 'seller'
        and p.roles @> array['seller']::text[]
    )
  );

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
      and p.active_role = 'seller'
      and p.roles @> array['seller']::text[]
  ) then
    raise exception 'Seller mode is required.' using errcode = '42501';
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
