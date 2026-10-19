-- Reusable trigger function for maintaining `updated_at`.
--
-- Created once here rather than redefined per table. Every future
-- table with an `updated_at` column (properties, appointments, etc.)
-- attaches a `BEFORE UPDATE` trigger calling this same function instead
-- of each carrying its own copy — one definition to fix if the
-- behavior ever needs to change.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
