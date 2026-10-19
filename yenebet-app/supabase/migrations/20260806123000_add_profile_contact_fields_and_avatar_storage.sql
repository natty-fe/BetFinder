alter table public.profiles
  add column father_name text,
  add column phone_number text,
  add column contact_email text;

grant update (
  full_name,
  father_name,
  phone_number,
  contact_email,
  avatar_url
) on public.profiles to authenticated;

insert into storage.buckets (id, name, public)
values ('profile-photos', 'profile-photos', true)
on conflict (id) do nothing;

create policy "profile_photos_select_public"
  on storage.objects for select
  to public
  using (bucket_id = 'profile-photos');

create policy "profile_photos_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "profile_photos_update_own"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
