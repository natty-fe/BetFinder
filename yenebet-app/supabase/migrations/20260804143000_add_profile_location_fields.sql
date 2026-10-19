alter table public.profiles
  add column country text not null default 'Ethiopia',
  add column region text,
  add column city text,
  add column subcity text,
  add column woreda text,
  add column latitude double precision,
  add column longitude double precision,
  add column location_confirmed_at timestamptz;

alter table public.profiles
  add constraint profiles_country_ethiopia_chk
  check (country = 'Ethiopia');

create index profiles_location_idx
  on public.profiles (region, city, subcity, woreda);

grant update (
  full_name,
  avatar_url,
  country,
  region,
  city,
  subcity,
  woreda,
  latitude,
  longitude,
  location_confirmed_at
) on public.profiles to authenticated;
