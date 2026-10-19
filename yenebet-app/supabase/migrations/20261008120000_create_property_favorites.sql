create table public.property_favorites (
  user_id uuid not null references public.profiles (id) on delete cascade,
  property_id uuid not null references public.properties (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, property_id)
);

alter table public.property_favorites enable row level security;

create policy "property_favorites_select_owner"
  on public.property_favorites for select
  to authenticated
  using (auth.uid() = user_id);

create policy "property_favorites_insert_owner"
  on public.property_favorites for insert
  to authenticated
  with check (auth.uid() = user_id);

create policy "property_favorites_delete_owner"
  on public.property_favorites for delete
  to authenticated
  using (auth.uid() = user_id);

grant select, insert, delete on public.property_favorites to authenticated;
