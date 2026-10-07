create table public.contracts (
  id uuid primary key default gen_random_uuid(),
  property_id uuid references public.properties (id) on delete set null,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  tenant_id uuid references public.profiles (id) on delete set null,
  title text not null,
  starts_on date not null,
  ends_on date not null,
  monthly_amount_etb integer check (monthly_amount_etb is null or monthly_amount_etb > 0),
  status text not null default 'active' check (status in ('draft', 'active', 'ended', 'cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint contracts_valid_dates check (ends_on >= starts_on)
);

create table public.bills (
  id uuid primary key default gen_random_uuid(),
  contract_id uuid not null references public.contracts (id) on delete cascade,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  tenant_id uuid references public.profiles (id) on delete set null,
  title text not null,
  amount_etb integer not null check (amount_etb > 0),
  due_on date not null,
  status text not null default 'pending' check (status in ('pending', 'paid', 'waived', 'overdue')),
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.notification_preferences (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  in_app_enabled boolean not null default true,
  email_enabled boolean not null default true,
  telegram_enabled boolean not null default false,
  push_enabled boolean not null default true,
  bill_days_before integer[] not null default array[7, 3, 1],
  contract_end_days_before integer[] not null default array[30, 14, 7, 1],
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.telegram_links (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  telegram_chat_id text not null,
  telegram_username text,
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios', 'web')),
  token text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint device_tokens_token_unique unique (token)
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  contract_id uuid references public.contracts (id) on delete cascade,
  bill_id uuid references public.bills (id) on delete cascade,
  type text not null check (type in ('bill_due', 'bill_overdue', 'contract_ending', 'contract_ended')),
  title text not null,
  body text not null,
  action_url text,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.reminder_schedule (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  contract_id uuid references public.contracts (id) on delete cascade,
  bill_id uuid references public.bills (id) on delete cascade,
  type text not null check (type in ('bill_due', 'bill_overdue', 'contract_ending', 'contract_ended')),
  scheduled_for timestamptz not null,
  status text not null default 'pending' check (status in ('pending', 'processing', 'sent', 'failed', 'cancelled')),
  attempts integer not null default 0 check (attempts >= 0),
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.notification_delivery_log (
  id uuid primary key default gen_random_uuid(),
  reminder_id uuid references public.reminder_schedule (id) on delete set null,
  notification_id uuid references public.notifications (id) on delete set null,
  profile_id uuid not null references public.profiles (id) on delete cascade,
  channel text not null check (channel in ('in_app', 'email', 'telegram', 'push')),
  status text not null check (status in ('sent', 'failed', 'skipped')),
  provider_message_id text,
  error_message text,
  created_at timestamptz not null default now()
);

create table public.notification_action_tokens (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  bill_id uuid references public.bills (id) on delete cascade,
  contract_id uuid references public.contracts (id) on delete cascade,
  token_hash text not null unique,
  action text not null check (action in ('mark_bill_paid', 'confirm_contract_ended')),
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

create trigger set_notification_preferences_updated_at
  before update on public.notification_preferences
  for each row execute function public.set_updated_at();

create trigger set_telegram_links_updated_at
  before update on public.telegram_links
  for each row execute function public.set_updated_at();

create trigger set_device_tokens_updated_at
  before update on public.device_tokens
  for each row execute function public.set_updated_at();

create trigger set_reminder_schedule_updated_at
  before update on public.reminder_schedule
  for each row execute function public.set_updated_at();

create index contracts_owner_idx on public.contracts (owner_id, status, ends_on);
create index contracts_tenant_idx on public.contracts (tenant_id, status, ends_on);
create index bills_contract_idx on public.bills (contract_id, due_on);
create index bills_owner_idx on public.bills (owner_id, status, due_on);
create index bills_tenant_idx on public.bills (tenant_id, status, due_on);
create index notifications_profile_idx on public.notifications (profile_id, created_at desc);
create index reminder_schedule_due_idx on public.reminder_schedule (status, scheduled_for);
create index delivery_log_profile_idx on public.notification_delivery_log (profile_id, created_at desc);

alter table public.contracts enable row level security;
alter table public.bills enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.telegram_links enable row level security;
alter table public.device_tokens enable row level security;
alter table public.notifications enable row level security;
alter table public.reminder_schedule enable row level security;
alter table public.notification_delivery_log enable row level security;
alter table public.notification_action_tokens enable row level security;

create policy "contracts_select_participants"
  on public.contracts for select
  to authenticated
  using (auth.uid() = owner_id or auth.uid() = tenant_id);

create policy "contracts_insert_owner"
  on public.contracts for insert
  to authenticated
  with check (auth.uid() = owner_id);

create policy "contracts_update_owner"
  on public.contracts for update
  to authenticated
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

create policy "contracts_delete_owner"
  on public.contracts for delete
  to authenticated
  using (auth.uid() = owner_id);

create policy "bills_select_participants"
  on public.bills for select
  to authenticated
  using (auth.uid() = owner_id or auth.uid() = tenant_id);

create policy "bills_insert_owner"
  on public.bills for insert
  to authenticated
  with check (
    auth.uid() = owner_id
    and exists (
      select 1 from public.contracts c
      where c.id = bills.contract_id
        and c.owner_id = auth.uid()
    )
  );

create policy "bills_update_owner"
  on public.bills for update
  to authenticated
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

create policy "notification_preferences_owner"
  on public.notification_preferences for all
  to authenticated
  using (auth.uid() = profile_id)
  with check (auth.uid() = profile_id);

create policy "telegram_links_owner"
  on public.telegram_links for all
  to authenticated
  using (auth.uid() = profile_id)
  with check (auth.uid() = profile_id);

create policy "device_tokens_owner"
  on public.device_tokens for all
  to authenticated
  using (auth.uid() = profile_id)
  with check (auth.uid() = profile_id);

create policy "notifications_owner"
  on public.notifications for all
  to authenticated
  using (auth.uid() = profile_id)
  with check (auth.uid() = profile_id);

create policy "reminder_schedule_owner_select"
  on public.reminder_schedule for select
  to authenticated
  using (auth.uid() = profile_id);

create policy "delivery_log_owner_select"
  on public.notification_delivery_log for select
  to authenticated
  using (auth.uid() = profile_id);

create policy "notification_action_tokens_owner_select"
  on public.notification_action_tokens for select
  to authenticated
  using (auth.uid() = profile_id);

grant select, insert, update, delete on public.contracts to authenticated;
grant select, insert, update on public.bills to authenticated;
grant select, insert, update, delete on public.notification_preferences to authenticated;
grant select, insert, update, delete on public.telegram_links to authenticated;
grant select, insert, update, delete on public.device_tokens to authenticated;
grant select, insert, update on public.notifications to authenticated;
grant select on public.reminder_schedule to authenticated;
grant select on public.notification_delivery_log to authenticated;
grant select on public.notification_action_tokens to authenticated;
