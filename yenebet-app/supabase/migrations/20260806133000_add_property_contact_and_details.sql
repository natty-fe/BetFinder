alter table public.properties
  add column furnishing_status text not null default 'unfurnished'
    check (furnishing_status in ('furnished', 'semi_furnished', 'unfurnished')),
  add column floor_level integer not null default 1 check (floor_level >= 0),
  add column description_en text,
  add column description_am text,
  add column contact_name text,
  add column contact_phone text,
  add column contact_email text,
  add column contact_telegram text,
  add column contact_instagram text;

grant insert (
  furnishing_status,
  floor_level,
  description_en,
  description_am,
  contact_name,
  contact_phone,
  contact_email,
  contact_telegram,
  contact_instagram
) on public.properties to authenticated;

grant update (
  furnishing_status,
  floor_level,
  description_en,
  description_am,
  contact_name,
  contact_phone,
  contact_email,
  contact_telegram,
  contact_instagram
) on public.properties to authenticated;
