-- Demo data for BetFinder.
--
-- Run scripts/seed-demo-auth.ps1 first with your Supabase service_role key,
-- then run this file in the Supabase SQL Editor.
--
-- Demo login accounts:
--   rent@gmail.com    / rent1234
--   owner@gmail.com   / owner1234
--   owner2@gmail.com  / owner1234
--   ...
--   owner20@gmail.com / owner1234

do $$
begin
  if not exists (select 1 from auth.users where email = 'rent@gmail.com') then
    raise exception 'Missing auth user rent@gmail.com. Run scripts/seed-demo-auth.ps1 first.';
  end if;

  if not exists (select 1 from auth.users where email = 'owner@gmail.com') then
    raise exception 'Missing auth user owner@gmail.com. Run scripts/seed-demo-auth.ps1 first.';
  end if;

  if not exists (select 1 from auth.users where email = 'owner20@gmail.com') then
    raise exception 'Missing auth user owner20@gmail.com. Run scripts/seed-demo-auth.ps1 first.';
  end if;
end $$;

with demo_property_ids as (
  select ('aaaaaaa1-1000-4000-9000-' || lpad(owner_number::text, 12, '0'))::uuid as id
  from generate_series(1, 20) as owner_number
),
demo_conversation_ids as (
  select 'ccccccc1-1000-4000-9000-000000000001'::uuid as id
  union all
  select 'ccccccc1-1000-4000-9000-000000000002'::uuid as id
)
delete from public.chat_messages
where conversation_id in (select id from demo_conversation_ids);

with demo_conversation_ids as (
  select 'ccccccc1-1000-4000-9000-000000000001'::uuid as id
  union all
  select 'ccccccc1-1000-4000-9000-000000000002'::uuid as id
)
delete from public.chat_conversations
where id in (select id from demo_conversation_ids);

with demo_property_ids as (
  select ('aaaaaaa1-1000-4000-9000-' || lpad(owner_number::text, 12, '0'))::uuid as id
  from generate_series(1, 20) as owner_number
)
delete from public.property_photos
where property_id in (select id from demo_property_ids);

with demo_accounts as (
  select
    u.id,
    u.email,
    case when u.email = 'rent@gmail.com' then 'customer' else 'owner' end::public.user_role as role,
    case
      when u.email = 'rent@gmail.com' then 'Demo Renter'
      when u.email = 'owner@gmail.com' then 'Kidus Sintayehu'
      when u.email = 'owner2@gmail.com' then 'Helen Tadesse'
      when u.email = 'owner3@gmail.com' then 'Dawit Alemayehu'
      else 'Demo Owner ' || regexp_replace(u.email, '\D', '', 'g')
    end as full_name,
    case
      when u.email = 'rent@gmail.com' then '+251911000001'
      else '+251922000' || lpad(coalesce(nullif(regexp_replace(u.email, '\D', '', 'g'), ''), '1'), 3, '0')
    end as phone_number
  from auth.users u
  where u.email = 'rent@gmail.com'
     or u.email = 'owner@gmail.com'
     or u.email ~ '^owner[0-9]+@gmail\.com$'
)
insert into public.profiles (
  id,
  role,
  full_name,
  father_name,
  phone_number,
  contact_email,
  avatar_url
)
select
  id,
  role,
  full_name,
  'Demo',
  phone_number,
  email,
  null
from demo_accounts
on conflict (id) do update set
  role = excluded.role,
  full_name = excluded.full_name,
  father_name = excluded.father_name,
  phone_number = excluded.phone_number,
  contact_email = excluded.contact_email,
  avatar_url = excluded.avatar_url;

with owner_rows as (
  select
    owner_number,
    case
      when owner_number = 1 then 'owner@gmail.com'
      else 'owner' || owner_number::text || '@gmail.com'
    end as email
  from generate_series(1, 20) as owner_number
),
demo_properties as (
  select
    owner_rows.owner_number,
    ('aaaaaaa1-1000-4000-9000-' || lpad(owner_rows.owner_number::text, 12, '0'))::uuid as id,
    u.id as owner_id,
    owner_rows.email,
    p.full_name as contact_name,
    p.phone_number as contact_phone,
    case owner_rows.owner_number
      when 1 then 'Modern 2BR Apartment, Bole'
      when 2 then 'Family Villa with Garden, Ayat'
      when 3 then 'Cozy Studio, Sarbet'
      when 4 then '3BR Residential Building, Wesen'
      when 5 then 'Classic Villa, CMC'
      when 6 then 'Office Floor, Kazanchis'
      when 7 then 'Sunny Apartment, Summit'
      when 8 then 'New Condominium, Jemo'
      when 9 then 'Family House, Megenagna'
      when 10 then 'Quiet Villa, Lebu'
      when 11 then 'Apartment Near AU, Mexico'
      when 12 then 'Modern House, CMC Michael'
      when 13 then 'Studio Apartment, Piassa'
      when 14 then 'Large Villa, Old Airport'
      when 15 then 'Office Suite, Bole Road'
      when 16 then 'Condo Unit, Goro'
      when 17 then 'Family Home, Gerji'
      when 18 then 'Townhouse, Cazanchis'
      when 19 then 'Apartment, Hayahulet'
      else 'Villa Compound, Ayat'
    end as title,
    case owner_rows.owner_number
      when 2 then 'villa'
      when 3 then 'condominium'
      when 4 then 'house'
      when 5 then 'villa'
      when 6 then 'office'
      when 8 then 'condominium'
      when 15 then 'office'
      else 'apartment'
    end::public.property_type as property_type,
    case when owner_rows.owner_number in (4, 5, 12, 14) then 'sale' else 'rent' end::public.property_purpose as purpose,
    case (owner_rows.owner_number % 8)
      when 1 then 'Bole'
      when 2 then 'Yeka'
      when 3 then 'Nifas Silk-Lafto'
      when 4 then 'Lemi Kura'
      when 5 then 'Kirkos'
      when 6 then 'Kolfe Keranio'
      when 7 then 'Akaky Kaliti'
      else 'Arada'
    end as subcity,
    case owner_rows.owner_number
      when 1 then 'Bole Medhanialem'
      when 2 then 'Ayat Zone 6'
      when 3 then 'Sarbet'
      when 6 then 'Kazanchis'
      else 'Demo area ' || owner_rows.owner_number::text
    end as woreda,
    8.90 + (owner_rows.owner_number::numeric * 0.006) as latitude,
    38.68 + (owner_rows.owner_number::numeric * 0.008) as longitude
  from owner_rows
  join auth.users u on u.email = owner_rows.email
  join public.profiles p on p.id = u.id
)
insert into public.properties (
  id,
  owner_id,
  purpose,
  type,
  status,
  title,
  description,
  price_etb,
  bedrooms,
  bathrooms,
  area_square_meters,
  region,
  city,
  subcity,
  woreda,
  latitude,
  longitude,
  is_available,
  submitted_at,
  approved_at,
  furnishing_status,
  floor_level,
  description_en,
  description_am,
  contact_name,
  contact_phone,
  contact_email
)
select
  id,
  owner_id,
  purpose,
  property_type,
  'approved'::public.property_status,
  title,
  'Verified demo listing with real photos, owner contact details, location, and chat enabled for testing.',
  case when purpose = 'sale' then 4200000 + (owner_number * 185000) else 11000 + (owner_number * 3400) end,
  case when property_type = 'office' then 0 else 1 + (owner_number % 5) end,
  case when property_type = 'office' then 2 else 1 + (owner_number % 3) end,
  case when property_type = 'office' then 150 + (owner_number * 8) else 45 + (owner_number * 15) end,
  'Addis Ababa',
  'Addis Ababa',
  subcity,
  woreda,
  latitude,
  longitude,
  true,
  now(),
  now(),
  case (owner_number % 3)
    when 0 then 'semi_furnished'
    when 1 then 'furnished'
    else 'unfurnished'
  end,
  case when property_type = 'office' then 4 else owner_number % 6 end,
  'Verified demo listing with real photos, owner contact details, location, and chat enabled for testing.',
  'Verified demo listing with photos, contact details, location, and chat enabled for testing.',
  contact_name,
  contact_phone,
  email
from demo_properties
on conflict (id) do update set
  owner_id = excluded.owner_id,
  purpose = excluded.purpose,
  type = excluded.type,
  status = excluded.status,
  title = excluded.title,
  description = excluded.description,
  price_etb = excluded.price_etb,
  bedrooms = excluded.bedrooms,
  bathrooms = excluded.bathrooms,
  area_square_meters = excluded.area_square_meters,
  region = excluded.region,
  city = excluded.city,
  subcity = excluded.subcity,
  woreda = excluded.woreda,
  latitude = excluded.latitude,
  longitude = excluded.longitude,
  is_available = excluded.is_available,
  approved_at = excluded.approved_at,
  furnishing_status = excluded.furnishing_status,
  floor_level = excluded.floor_level,
  description_en = excluded.description_en,
  description_am = excluded.description_am,
  contact_name = excluded.contact_name,
  contact_phone = excluded.contact_phone,
  contact_email = excluded.contact_email;

with image_rows as (
  select *
  from (
    values
      (1, 'https://d2r4axsrvib8z2.cloudfront.net/1749902913166_m0uyvutxzo_1749902818877_6czhkb3nfkg_photo_20250614_150158.webp'),
      (2, 'https://a0.muscache.com/im/pictures/hosting/Hosting-1435229331070802750/original/13555514-706b-44d0-87d8-a1754437ea17.jpeg?im_w=720'),
      (3, 'https://q-xx.bstatic.com/xdata/images/hotel/max1280x900/604923293.jpg?a=2237691&k=527d1ea049edb9e1cac89c680f7864d0c744b1c76655252f9c2acbfce9854600&o='),
      (4, 'https://d2r4axsrvib8z2.cloudfront.net/small_1762330698115_5eqpbjt1nzx_1762330617566_6fqxtkjshj_photo_20251105_104529.webp'),
      (5, 'https://d2r4axsrvib8z2.cloudfront.net/small_1753343606151_852svr1wubp_1753343416261_t6yzrc1zpy_photo_20250722_111648.webp'),
      (6, 'https://images.luxuryhotel.guru/hotelimage.php?code=8becd9fcf6ee948a693b2f49ba13a1b9&link=https%3A%2F%2Fsubdomain.cloudimg.io%2Fcrop%2F1536x1152%2Fq70.fcontrast10.fbright0.fsharp5%2Fhttps%3A%2F%2Fq-xx.bstatic.com%2Fxdata%2Fimages%2Fhotel%2Fmax1536%2F636513811.jpg%3Fk%3Dfb6710c67fd9fa50bc6a05874c284d97ca6effda2ca1938569c620763e87fcfd%26o%3D%26a%3D2428782&p_id=13421774&webpage=luxuryhotel.guru')
  ) as image_rows(slot, url)
),
demo_photos as (
  select
    ('aaaaaaa1-1000-4000-9000-' || lpad(owner_number::text, 12, '0'))::uuid as property_id,
    p.owner_id,
    image_rows.url,
    'demo/property-' || owner_number::text || '.jpg' as storage_path
  from generate_series(1, 20) as owner_number
  join public.properties p on p.id = ('aaaaaaa1-1000-4000-9000-' || lpad(owner_number::text, 12, '0'))::uuid
  join image_rows on image_rows.slot = ((owner_number - 1) % 6) + 1
)
insert into public.property_photos (property_id, owner_id, url, storage_path, sort_order)
select property_id, owner_id, url, storage_path, 0
from demo_photos;

insert into public.chat_conversations (id, property_id, buyer_id, owner_id, last_message, last_message_at)
values
  (
    'ccccccc1-1000-4000-9000-000000000001',
    'aaaaaaa1-1000-4000-9000-000000000001',
    (select id from auth.users where email = 'rent@gmail.com'),
    (select owner_id from public.properties where id = 'aaaaaaa1-1000-4000-9000-000000000001'),
    'Yes, you can visit tomorrow afternoon.',
    now() - interval '10 minutes'
  ),
  (
    'ccccccc1-1000-4000-9000-000000000002',
    'aaaaaaa1-1000-4000-9000-000000000002',
    (select id from auth.users where email = 'rent@gmail.com'),
    (select owner_id from public.properties where id = 'aaaaaaa1-1000-4000-9000-000000000002'),
    'The villa is still available.',
    now() - interval '35 minutes'
  )
on conflict (property_id, buyer_id, owner_id) do update set
  last_message = excluded.last_message,
  last_message_at = excluded.last_message_at;

insert into public.chat_messages (conversation_id, sender_id, body, created_at)
values
  (
    'ccccccc1-1000-4000-9000-000000000001',
    (select id from auth.users where email = 'rent@gmail.com'),
    'Hi, is the Bole apartment available for a visit?',
    now() - interval '16 minutes'
  ),
  (
    'ccccccc1-1000-4000-9000-000000000001',
    (select owner_id from public.properties where id = 'aaaaaaa1-1000-4000-9000-000000000001'),
    'Yes, you can visit tomorrow afternoon.',
    now() - interval '10 minutes'
  ),
  (
    'ccccccc1-1000-4000-9000-000000000002',
    (select id from auth.users where email = 'rent@gmail.com'),
    'Is the Ayat villa still available?',
    now() - interval '42 minutes'
  ),
  (
    'ccccccc1-1000-4000-9000-000000000002',
    (select owner_id from public.properties where id = 'aaaaaaa1-1000-4000-9000-000000000002'),
    'The villa is still available.',
    now() - interval '35 minutes'
  );
