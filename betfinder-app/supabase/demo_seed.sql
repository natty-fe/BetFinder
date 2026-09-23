-- Demo data for ቤትFinder.
--
-- SQL Editor cannot create Supabase Auth users in this project.
-- Run scripts/seed-demo-auth.ps1 first, then run this file in Supabase SQL Editor.
--
-- Demo login accounts:
--   rent@gmail.com    / rent1234
--   owner@gmail.com   / owner1234
--   owner2@gmail.com  / owner1234
--   ...
--   owner20@gmail.com / owner1234

create extension if not exists pgcrypto with schema extensions;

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

delete from public.chat_messages
where conversation_id in (
  'ccccccc1-1000-4000-9000-000000000001',
  'ccccccc1-1000-4000-9000-000000000002'
);

delete from public.chat_conversations
where id in (
  'ccccccc1-1000-4000-9000-000000000001',
  'ccccccc1-1000-4000-9000-000000000002'
);

delete from public.property_photos
where property_id in (
  'aaaaaaa1-1000-4000-9000-000000000001',
  'aaaaaaa1-1000-4000-9000-000000000002',
  'aaaaaaa1-1000-4000-9000-000000000003'
);

with demo_profiles as (
  select
    u.id,
    'customer'::public.user_role as role,
    'Demo Renter'::text as full_name,
    'Customer'::text as father_name,
    '+251911000001'::text as phone_number,
    u.email as contact_email
  from auth.users u
  where u.email = 'rent@gmail.com'
  union all
  select
    u.id,
    'owner'::public.user_role as role,
    case
      when u.email = 'owner@gmail.com' then 'Kidus Sintayehu'
      when u.email = 'owner2@gmail.com' then 'Helen Tadesse'
      when u.email = 'owner3@gmail.com' then 'Dawit Alemayehu'
      else 'Demo Owner ' || regexp_replace(u.email, '\D', '', 'g')
    end as full_name,
    'Demo'::text as father_name,
    '+251922000' || lpad(coalesce(nullif(regexp_replace(u.email, '\D', '', 'g'), ''), '1'), 3, '0') as phone_number,
    u.email as contact_email
  from auth.users u
  where u.email = 'owner@gmail.com'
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
select id, role, full_name, father_name, phone_number, contact_email, null
from demo_profiles
on conflict (id) do update set
  role = excluded.role,
  full_name = excluded.full_name,
  father_name = excluded.father_name,
  phone_number = excluded.phone_number,
  contact_email = excluded.contact_email,
  avatar_url = excluded.avatar_url;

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
values
  (
    'aaaaaaa1-1000-4000-9000-000000000001',
    (select id from auth.users where email = 'owner@gmail.com'),
    'rent',
    'apartment',
    'approved',
    'Modern 2BR Apartment, Bole',
    'Bright apartment close to Bole Medhanialem with secure compound access, balcony, backup water, and easy road access.',
    28500,
    2,
    2,
    120,
    'Addis Ababa',
    'Addis Ababa',
    'Bole',
    'Bole Medhanialem',
    8.9976,
    38.7890,
    true,
    now(),
    now(),
    'semi_furnished',
    3,
    'Bright apartment close to Bole Medhanialem with secure compound access, balcony, backup water, and easy road access.',
    'በቦሌ መድኃኔዓለም አካባቢ የሚገኝ ብሩህ አፓርታማ፣ የተጠበቀ ግቢ፣ በረንዳ፣ የውሃ ባክአፕ እና ቀላል የመንገድ መዳረሻ ያለው።',
    'Kidus Sintayehu',
    '+251922000001',
    'owner@gmail.com'
  ),
  (
    'aaaaaaa1-1000-4000-9000-000000000002',
    (select id from auth.users where email = 'owner2@gmail.com'),
    'rent',
    'villa',
    'approved',
    'Family Villa with Garden, Ayat',
    'Private villa in Ayat with a garden, tiled compound, parking, modern kitchen, and rooms suitable for a family.',
    65000,
    4,
    3,
    260,
    'Addis Ababa',
    'Addis Ababa',
    'Yeka',
    'Ayat Zone 6',
    9.0358,
    38.8919,
    true,
    now(),
    now(),
    'furnished',
    0,
    'Private villa in Ayat with a garden, tiled compound, parking, modern kitchen, and rooms suitable for a family.',
    'በአያት የሚገኝ የግል ቪላ፣ ግቢ አትክልት፣ የተጠረበ ግቢ፣ መኪና ማቆሚያ፣ ዘመናዊ ኩሽና እና ለቤተሰብ የሚስማማ ክፍሎች ያሉት።',
    'Helen Tadesse',
    '+251922000002',
    'owner2@gmail.com'
  ),
  (
    'aaaaaaa1-1000-4000-9000-000000000003',
    (select id from auth.users where email = 'owner3@gmail.com'),
    'rent',
    'condominium',
    'approved',
    'Cozy Studio, Sarbet',
    'Compact studio near Sarbet with good transport access, reliable electricity, and a clean compound.',
    12000,
    1,
    1,
    45,
    'Addis Ababa',
    'Addis Ababa',
    'Nifas Silk-Lafto',
    'Sarbet',
    9.0004,
    38.7357,
    true,
    now(),
    now(),
    'unfurnished',
    2,
    'Compact studio near Sarbet with good transport access, reliable electricity, and a clean compound.',
    'በሳርቤት አካባቢ የሚገኝ ትንሽ ስቱዲዮ፣ ጥሩ የትራንስፖርት መዳረሻ፣ የተረጋጋ መብራት እና ንጹህ ግቢ ያለው።',
    'Dawit Alemayehu',
    '+251922000003',
    'owner3@gmail.com'
  )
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

insert into public.property_photos (property_id, owner_id, url, storage_path, sort_order)
values
  (
    'aaaaaaa1-1000-4000-9000-000000000001',
    (select id from auth.users where email = 'owner@gmail.com'),
    'https://d2r4axsrvib8z2.cloudfront.net/1749902913166_m0uyvutxzo_1749902818877_6czhkb3nfkg_photo_20250614_150158.webp',
    'demo/bole-modern-apartment.webp',
    0
  ),
  (
    'aaaaaaa1-1000-4000-9000-000000000002',
    (select id from auth.users where email = 'owner2@gmail.com'),
    'https://a0.muscache.com/im/pictures/hosting/Hosting-1435229331070802750/original/13555514-706b-44d0-87d8-a1754437ea17.jpeg?im_w=720',
    'demo/ayat-family-villa.jpeg',
    0
  ),
  (
    'aaaaaaa1-1000-4000-9000-000000000003',
    (select id from auth.users where email = 'owner3@gmail.com'),
    'https://q-xx.bstatic.com/xdata/images/hotel/max1280x900/604923293.jpg?a=2237691&k=527d1ea049edb9e1cac89c680f7864d0c744b1c76655252f9c2acbfce9854600&o=',
    'demo/sarbet-cozy-studio.jpg',
    0
  );

insert into public.chat_conversations (id, property_id, buyer_id, owner_id, last_message, last_message_at)
values
  (
    'ccccccc1-1000-4000-9000-000000000001',
    'aaaaaaa1-1000-4000-9000-000000000001',
    (select id from auth.users where email = 'rent@gmail.com'),
    (select id from auth.users where email = 'owner@gmail.com'),
    'Yes, you can visit tomorrow afternoon.',
    now() - interval '10 minutes'
  ),
  (
    'ccccccc1-1000-4000-9000-000000000002',
    'aaaaaaa1-1000-4000-9000-000000000002',
    (select id from auth.users where email = 'rent@gmail.com'),
    (select id from auth.users where email = 'owner2@gmail.com'),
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
    (select id from auth.users where email = 'owner@gmail.com'),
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
    (select id from auth.users where email = 'owner2@gmail.com'),
    'The villa is still available.',
    now() - interval '35 minutes'
  );
