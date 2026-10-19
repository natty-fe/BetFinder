create type public.profile_usage_intent as enum ('buyer', 'seller');

alter table public.profiles
  add column usage_intent public.profile_usage_intent;

create index profiles_usage_intent_idx
  on public.profiles (usage_intent);

grant update (usage_intent) on public.profiles to authenticated;
