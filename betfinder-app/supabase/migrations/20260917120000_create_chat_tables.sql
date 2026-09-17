create table public.chat_conversations (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  buyer_id uuid not null references public.profiles (id) on delete cascade,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  last_message text not null default '',
  last_message_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chat_conversations_distinct_users check (buyer_id <> owner_id),
  constraint chat_conversations_unique_pair unique (property_id, buyer_id, owner_id)
);

create table public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.chat_conversations (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (length(trim(body)) > 0),
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create trigger set_chat_conversations_updated_at
  before update on public.chat_conversations
  for each row execute function public.set_updated_at();

create index chat_conversations_buyer_idx on public.chat_conversations (buyer_id, last_message_at desc);
create index chat_conversations_owner_idx on public.chat_conversations (owner_id, last_message_at desc);
create index chat_messages_conversation_idx on public.chat_messages (conversation_id, created_at);

alter table public.chat_conversations enable row level security;
alter table public.chat_messages enable row level security;

create policy "chat_conversations_select_participants"
  on public.chat_conversations for select
  to authenticated
  using (auth.uid() = buyer_id or auth.uid() = owner_id);

create policy "chat_conversations_insert_buyer"
  on public.chat_conversations for insert
  to authenticated
  with check (
    auth.uid() = buyer_id
    and exists (
      select 1 from public.properties p
      where p.id = chat_conversations.property_id
        and p.owner_id = chat_conversations.owner_id
    )
  );

create policy "chat_conversations_update_participants"
  on public.chat_conversations for update
  to authenticated
  using (auth.uid() = buyer_id or auth.uid() = owner_id)
  with check (auth.uid() = buyer_id or auth.uid() = owner_id);

create policy "chat_messages_select_participants"
  on public.chat_messages for select
  to authenticated
  using (
    exists (
      select 1 from public.chat_conversations c
      where c.id = chat_messages.conversation_id
        and (c.buyer_id = auth.uid() or c.owner_id = auth.uid())
    )
  );

create policy "chat_messages_insert_participants"
  on public.chat_messages for insert
  to authenticated
  with check (
    auth.uid() = sender_id
    and exists (
      select 1 from public.chat_conversations c
      where c.id = chat_messages.conversation_id
        and (c.buyer_id = auth.uid() or c.owner_id = auth.uid())
    )
  );

create policy "profiles_select_chat_participants"
  on public.profiles for select
  to authenticated
  using (
    exists (
      select 1 from public.chat_conversations c
      where (c.buyer_id = auth.uid() or c.owner_id = auth.uid())
        and (profiles.id = c.buyer_id or profiles.id = c.owner_id)
    )
  );

grant select, insert on public.chat_conversations to authenticated;
grant update (last_message, last_message_at) on public.chat_conversations to authenticated;
grant select, insert on public.chat_messages to authenticated;
