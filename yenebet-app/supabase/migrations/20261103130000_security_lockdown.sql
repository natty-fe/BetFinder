-- Security checkup fixes. The website and bot write these tables only through the backend (service role),
-- so signed-in users lose direct write access. Reads stay as they were.

-- Owners could mark themselves ID-verified (state.prof.idv), bring back hidden or deleted listings,
-- fake view counts, and post 5-star reviews on any listing.
revoke insert, update, delete, truncate, references, trigger on public.yenebet_owner_states from authenticated;
revoke insert, update, delete, truncate, references, trigger on public.yenebet_listings from authenticated;
revoke insert, update, delete, truncate, references, trigger on public.yenebet_reviews from authenticated;
revoke insert, update, delete, truncate, references, trigger on public.yenebet_chat_threads from authenticated;
revoke insert, update, delete, truncate, references, trigger on public.yenebet_chat_messages from authenticated;

-- Older app chats: the column grant did not limit anything because the table-wide default UPDATE grant was
-- still there, so a buyer could point a conversation at anyone and read that person's whole profile.
revoke update on public.chat_conversations from authenticated;
grant update (last_message, last_message_at) on public.chat_conversations to authenticated;

-- People you chat with used to see your whole profile row (home coordinates, father's name, email).
-- Now they see only your name and phone, through this view.
drop policy if exists "profiles_select_chat_participants" on public.profiles;
create or replace view public.chat_participant_profiles
with (security_barrier = true)
as
select p.id, p.full_name, p.phone_number
from public.profiles p
where p.id = auth.uid()
   or exists (
     select 1 from public.chat_conversations c
     where (c.buyer_id = auth.uid() or c.owner_id = auth.uid())
       and p.id in (c.buyer_id, c.owner_id)
   );
revoke all on public.chat_participant_profiles from anon, authenticated;
grant select on public.chat_participant_profiles to authenticated;

-- Notifications are created by the server. People can read theirs and mark them read.
revoke insert, update, delete, truncate, references, trigger on public.notifications from authenticated;
grant update (read_at) on public.notifications to authenticated;

-- Password reset emails sent per address, so nobody can flood someone's inbox. Server only.
create table if not exists public.yenebet_email_sends (
  id bigint generated always as identity primary key,
  email text not null,
  kind text not null,
  created_at timestamptz not null default now()
);
create index if not exists yenebet_email_sends_lookup_idx on public.yenebet_email_sends (email, kind, created_at desc);
alter table public.yenebet_email_sends enable row level security;
revoke all on public.yenebet_email_sends from anon, authenticated;
