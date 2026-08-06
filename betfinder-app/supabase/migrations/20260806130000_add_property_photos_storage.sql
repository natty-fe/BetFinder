create table public.property_photos (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  url text not null,
  storage_path text not null,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create index property_photos_property_idx on public.property_photos (property_id, sort_order);
create index property_photos_owner_idx on public.property_photos (owner_id);

alter table public.property_photos enable row level security;

create policy "property_photos_select_public_approved"
  on public.property_photos for select
  to anon, authenticated
  using (
    exists (
      select 1 from public.properties p
      where p.id = property_photos.property_id
        and p.status = 'approved'
        and p.is_available = true
    )
  );

create policy "property_photos_select_owner"
  on public.property_photos for select
  to authenticated
  using (auth.uid() = owner_id);

create policy "property_photos_insert_owner"
  on public.property_photos for insert
  to authenticated
  with check (
    auth.uid() = owner_id
    and exists (
      select 1 from public.properties p
      where p.id = property_photos.property_id
        and p.owner_id = auth.uid()
    )
  );

create policy "property_photos_delete_owner"
  on public.property_photos for delete
  to authenticated
  using (auth.uid() = owner_id);

grant select on public.property_photos to anon, authenticated;
grant insert (
  property_id,
  owner_id,
  url,
  storage_path,
  sort_order
) on public.property_photos to authenticated;
grant delete on public.property_photos to authenticated;

insert into storage.buckets (id, name, public)
values ('property-photos', 'property-photos', true)
on conflict (id) do nothing;

create policy "property_photos_storage_select_public"
  on storage.objects for select
  to public
  using (bucket_id = 'property-photos');

create policy "property_photos_storage_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'property-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "property_photos_storage_update_own"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'property-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'property-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "property_photos_storage_delete_own"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'property-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
