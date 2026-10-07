create table public.contracts (
  id uuid primary key default gen_random_uuid(),
  property_id uuid references public.properties (id) on delete set null,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  tenant_id uuid references public.profiles (id) on delete set null,
  start_date date not null,
  end_date date not null,
  rent_amount integer not null check (rent_amount > 0),
  currency text not null default 'ETB' check (currency = 'ETB'),
  billing_cycle text not null default 'monthly' check (billing_cycle in ('monthly', 'quarterly', 'yearly')),
  billing_day integer not null check (billing_day between 1 and 31),
  status text not null default 'draft' check (status in ('draft', 'active', 'ended', 'cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint contracts_valid_dates check (end_date >= start_date)
);

create table public.bills (
  id uuid primary key default gen_random_uuid(),
  contract_id uuid not null references public.contracts (id) on delete cascade,
  due_date date not null,
  amount integer not null check (amount > 0),
  status text not null default 'pending' check (status in ('pending', 'paid', 'overdue')),
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.reminder_schedule (
  id uuid primary key default gen_random_uuid(),
  contract_id uuid references public.contracts (id) on delete cascade,
  bill_id uuid references public.bills (id) on delete cascade,
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('contract_end', 'bill')),
  offset_label text not null,
  phase text not null check (phase in ('early', 'final', 'bill')),
  scheduled_for timestamptz not null,
  status text not null default 'pending' check (status in ('pending', 'sent', 'skipped', 'cancelled', 'failed')),
  stopped_by_user boolean not null default false,
  sent_at timestamptz,
  attempts integer not null default 0 check (attempts >= 0),
  last_error text,
  dedupe_key text not null unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint reminder_schedule_contract_or_bill check (
    (kind = 'contract_end' and contract_id is not null and bill_id is null) or
    (kind = 'bill' and bill_id is not null)
  )
);

create table public.notification_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  contract_id uuid references public.contracts (id) on delete cascade,
  enabled_offsets text[] not null default array['3m', '2m', '1m', '15d', '7d'],
  preferred_time time not null default time '09:00',
  channels jsonb not null default '{"in_app": true, "email": true, "telegram": true, "push": true}'::jsonb,
  language text not null default 'en' check (language in ('en', 'am')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index notification_preferences_global_unique
  on public.notification_preferences (user_id)
  where contract_id is null;

create unique index notification_preferences_contract_unique
  on public.notification_preferences (user_id, contract_id)
  where contract_id is not null;

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  type text not null,
  title text not null,
  body text not null,
  data jsonb not null default '{}'::jsonb,
  dedupe_key text not null unique,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  token text not null,
  platform text not null check (platform in ('android', 'ios', 'web')),
  created_at timestamptz not null default now(),
  constraint device_tokens_user_token_unique unique (user_id, token)
);

create table public.telegram_links (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  chat_id text not null,
  linked_at timestamptz not null default now(),
  active boolean not null default true
);

create table public.delivery_log (
  id uuid primary key default gen_random_uuid(),
  reminder_id uuid references public.reminder_schedule (id) on delete set null,
  channel text not null check (channel in ('in_app', 'email', 'telegram', 'push')),
  status text not null check (status in ('sent', 'failed', 'skipped')),
  error text,
  sent_at timestamptz not null default now()
);

create table public.notification_action_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  contract_id uuid references public.contracts (id) on delete cascade,
  bill_id uuid references public.bills (id) on delete cascade,
  token_hash text not null unique,
  action text not null check (action in ('contract_done', 'mark_bill_paid')),
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

create trigger set_contracts_updated_at
  before update on public.contracts
  for each row execute function public.set_updated_at();

create trigger set_bills_updated_at
  before update on public.bills
  for each row execute function public.set_updated_at();

create trigger set_reminder_schedule_updated_at
  before update on public.reminder_schedule
  for each row execute function public.set_updated_at();

create trigger set_notification_preferences_updated_at
  before update on public.notification_preferences
  for each row execute function public.set_updated_at();

create index contracts_end_status_idx on public.contracts (end_date, status);
create index contracts_owner_idx on public.contracts (owner_id, status, end_date);
create index contracts_tenant_idx on public.contracts (tenant_id, status, end_date);
create index bills_due_status_idx on public.bills (due_date, status);
create index bills_contract_idx on public.bills (contract_id, due_date);
create index reminder_schedule_due_idx on public.reminder_schedule (status, scheduled_for);
create index reminder_schedule_contract_recipient_idx on public.reminder_schedule (contract_id, recipient_id, phase, status);
create index notifications_user_read_idx on public.notifications (user_id, read_at);
create index delivery_log_reminder_idx on public.delivery_log (reminder_id, channel, sent_at);

alter table public.contracts enable row level security;
alter table public.bills enable row level security;
alter table public.reminder_schedule enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.notifications enable row level security;
alter table public.device_tokens enable row level security;
alter table public.telegram_links enable row level security;
alter table public.delivery_log enable row level security;
alter table public.notification_action_tokens enable row level security;

create policy "contracts_select_participants"
  on public.contracts for select
  to authenticated
  using (auth.uid() = owner_id or auth.uid() = tenant_id);

create policy "contracts_insert_owner"
  on public.contracts for insert
  to authenticated
  with check (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.role in ('owner', 'admin')
    )
  );

create policy "contracts_update_owner"
  on public.contracts for update
  to authenticated
  using (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.role in ('owner', 'admin')
    )
  )
  with check (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.role in ('owner', 'admin')
    )
  );

create policy "contracts_delete_owner"
  on public.contracts for delete
  to authenticated
  using (
    auth.uid() = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid()
        and p.role in ('owner', 'admin')
    )
  );

create policy "bills_select_contract_participants"
  on public.bills for select
  to authenticated
  using (
    exists (
      select 1 from public.contracts c
      where c.id = bills.contract_id
        and (c.owner_id = auth.uid() or c.tenant_id = auth.uid())
    )
  );

create policy "bills_insert_contract_owner"
  on public.bills for insert
  to authenticated
  with check (
    exists (
      select 1 from public.contracts c
      where c.id = bills.contract_id
        and c.owner_id = auth.uid()
    )
  );

create policy "bills_update_contract_owner"
  on public.bills for update
  to authenticated
  using (
    exists (
      select 1 from public.contracts c
      where c.id = bills.contract_id
        and c.owner_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.contracts c
      where c.id = bills.contract_id
        and c.owner_id = auth.uid()
    )
  );

create policy "reminder_schedule_select_contract_participants"
  on public.reminder_schedule for select
  to authenticated
  using (
    recipient_id = auth.uid()
    or exists (
      select 1 from public.contracts c
      where c.id = reminder_schedule.contract_id
        and (c.owner_id = auth.uid() or c.tenant_id = auth.uid())
    )
    or exists (
      select 1 from public.bills b
      join public.contracts c on c.id = b.contract_id
      where b.id = reminder_schedule.bill_id
        and (c.owner_id = auth.uid() or c.tenant_id = auth.uid())
    )
  );

create policy "notification_preferences_owner"
  on public.notification_preferences for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "notifications_owner"
  on public.notifications for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "device_tokens_select_owner"
  on public.device_tokens for select
  to authenticated
  using (auth.uid() = user_id);

create policy "telegram_links_select_owner"
  on public.telegram_links for select
  to authenticated
  using (auth.uid() = user_id);

create policy "delivery_log_select_recipient"
  on public.delivery_log for select
  to authenticated
  using (
    exists (
      select 1 from public.reminder_schedule r
      where r.id = delivery_log.reminder_id
        and r.recipient_id = auth.uid()
    )
  );

create policy "notification_action_tokens_owner_select"
  on public.notification_action_tokens for select
  to authenticated
  using (auth.uid() = user_id);

grant select, insert, update, delete on public.contracts to authenticated;
grant select, insert, update on public.bills to authenticated;
grant select on public.reminder_schedule to authenticated;
grant select, insert, update, delete on public.notification_preferences to authenticated;
grant select, insert, update on public.notifications to authenticated;
revoke insert, update, delete on public.device_tokens from authenticated;
revoke insert, update, delete on public.telegram_links from authenticated;
grant select on public.device_tokens to authenticated;
grant select on public.telegram_links to authenticated;
grant select on public.delivery_log to authenticated;
grant select on public.notification_action_tokens to authenticated;
