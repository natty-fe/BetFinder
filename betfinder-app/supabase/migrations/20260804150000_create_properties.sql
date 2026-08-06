create type public.property_purpose as enum ('rent', 'sale');
create type public.property_type as enum (
  'apartment',
  'villa',
  'house',
  'condominium',
  'shared_house',
  'commercial',
  'office',
  'land'
);
create type public.property_status as enum (
  'draft',
  'pending_review',
  'approved',
  'rejected',
  'archived'
);

create table public.properties (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  purpose public.property_purpose not null,
  type public.property_type not null,
  status public.property_status not null default 'draft',
  title text not null,
  description text,
  price_etb integer not null check (price_etb > 0),
  bedrooms integer not null default 0 check (bedrooms >= 0),
  bathrooms integer not null default 0 check (bathrooms >= 0),
  area_square_meters integer check (area_square_meters is null or area_square_meters > 0),
  country text not null default 'Ethiopia' check (country = 'Ethiopia'),
  region text not null,
  city text not null,
  subcity text not null,
  woreda text not null,
  latitude double precision,
  longitude double precision,
  is_available boolean not null default true,
  submitted_at timestamptz,
  approved_at timestamptz,
  approved_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger set_properties_updated_at
  before update on public.properties
  for each row execute function public.set_updated_at();

create index properties_owner_idx on public.properties (owner_id);
create index properties_status_idx on public.properties (status);
create index properties_location_idx on public.properties (region, city, subcity, woreda);
create index properties_filter_idx on public.properties (
  purpose,
  type,
  status,
  is_available,
  price_etb,
  bedrooms,
  bathrooms
);

create table public.amenities (
  id text primary key,
  label_en text not null,
  label_am text not null
);

insert into public.amenities (id, label_en, label_am) values
  ('furnished', 'Furnished', 'የተዘጋጀ'),
  ('parking', 'Parking', 'መኪና ማቆሚያ'),
  ('water', 'Water', 'ውሃ'),
  ('electricity', 'Electricity', 'መብራት'),
  ('internet', 'Internet', 'ኢንተርኔት'),
  ('security', 'Security', 'ደህንነት'),
  ('garden', 'Garden', 'ግቢ'),
  ('balcony', 'Balcony', 'በረንዳ');

create table public.property_amenities (
  property_id uuid not null references public.properties (id) on delete cascade,
  amenity_id text not null references public.amenities (id) on delete restrict,
  primary key (property_id, amenity_id)
);

create index property_amenities_amenity_idx on public.property_amenities (amenity_id);

alter table public.properties enable row level security;
alter table public.amenities enable row level security;
alter table public.property_amenities enable row level security;

create policy "properties_select_public_approved"
  on public.properties for select
  to anon, authenticated
  using (status = 'approved' and is_available = true);

create policy "properties_select_owner"
  on public.properties for select
  to authenticated
  using (auth.uid() = owner_id);

create policy "properties_insert_owner"
  on public.properties for insert
  to authenticated
  with check (auth.uid() = owner_id);

create policy "properties_update_owner"
  on public.properties for update
  to authenticated
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

create policy "properties_delete_owner"
  on public.properties for delete
  to authenticated
  using (auth.uid() = owner_id);

create policy "amenities_select_all"
  on public.amenities for select
  to anon, authenticated
  using (true);

create policy "property_amenities_select_public_approved"
  on public.property_amenities for select
  to anon, authenticated
  using (
    exists (
      select 1 from public.properties p
      where p.id = property_amenities.property_id
        and p.status = 'approved'
        and p.is_available = true
    )
  );

create policy "property_amenities_select_owner"
  on public.property_amenities for select
  to authenticated
  using (
    exists (
      select 1 from public.properties p
      where p.id = property_amenities.property_id
        and p.owner_id = auth.uid()
    )
  );

create policy "property_amenities_insert_owner"
  on public.property_amenities for insert
  to authenticated
  with check (
    exists (
      select 1 from public.properties p
      where p.id = property_amenities.property_id
        and p.owner_id = auth.uid()
    )
  );

create policy "property_amenities_delete_owner"
  on public.property_amenities for delete
  to authenticated
  using (
    exists (
      select 1 from public.properties p
      where p.id = property_amenities.property_id
        and p.owner_id = auth.uid()
    )
  );

grant select on public.properties to anon, authenticated;
grant insert (
  owner_id,
  purpose,
  type,
  title,
  description,
  price_etb,
  bedrooms,
  bathrooms,
  area_square_meters,
  country,
  region,
  city,
  subcity,
  woreda,
  latitude,
  longitude,
  is_available
) on public.properties to authenticated;
grant update (
  purpose,
  type,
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
  is_available
) on public.properties to authenticated;
grant delete on public.properties to authenticated;
grant select on public.amenities to anon, authenticated;
grant select, insert, delete on public.property_amenities to authenticated;
grant select on public.property_amenities to anon;
