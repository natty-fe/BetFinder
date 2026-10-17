-- Add a durable link to the older UUID-based Flutter properties and expose
-- the approved records through the numeric-id Yenebet v128 web listing API.
alter table public.yenebet_listings
  add column legacy_property_id uuid unique references public.properties(id) on delete cascade;

insert into public.yenebet_listings (owner_id, legacy_property_id, state, public_status, created_at, updated_at)
select
  p.owner_id,
  p.id,
  jsonb_strip_nulls(jsonb_build_object(
    'legacyPropertyId', p.id,
    'mode', p.purpose,
    'type', initcap(replace(p.type::text, '_', ' ')),
    'status', 'active',
    'title', p.title,
    'desc', coalesce(p.description_en, p.description, p.description_am, ''),
    'price', p.price_etb,
    'bd', p.bedrooms,
    'ba', p.bathrooms,
    'size', p.area_square_meters,
    'region', p.region,
    'sub', p.subcity,
    'area', coalesce(nullif(p.woreda, ''), p.subcity, p.city),
    'loc', concat_ws(', ', nullif(p.woreda, ''), nullif(p.subcity, ''), nullif(p.city, ''), nullif(p.region, '')),
    'furn', initcap(replace(p.furnishing_status, '_', '-')),
    'floor', concat('Floor ', p.floor_level),
    'contactPref', case when p.contact_phone is not null then 'Chat and phone' else 'Chat' end,
    'phone', coalesce(p.contact_phone, pr.phone_number),
    'createdAt', floor(extract(epoch from p.created_at) * 1000)
  )),
  true,
  p.created_at,
  p.updated_at
from public.properties p
left join public.profiles pr on pr.id = p.owner_id
where p.status = 'approved' and p.is_available
on conflict (legacy_property_id) do nothing;
