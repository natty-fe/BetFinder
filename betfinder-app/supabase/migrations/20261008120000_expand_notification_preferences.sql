alter table public.notification_preferences
  add column enabled_bill_offsets text[] not null default array[
    '3d', '1d', 'due', 'overdue_1', 'overdue_2', 'overdue_3', 'overdue_4', 'overdue_5'
  ],
  add column custom_bill_days_before integer,
  add column custom_contract_days_before integer,
  add column contract_final_enabled boolean not null default true;

alter table public.notification_preferences
  add constraint notification_preferences_enabled_offsets_valid
    check (enabled_offsets <@ array['3m', '2m', '1m', '15d', '7d']::text[]),
  add constraint notification_preferences_enabled_bill_offsets_valid
    check (enabled_bill_offsets <@ array[
      '3d', '1d', 'due', 'overdue_1', 'overdue_2', 'overdue_3', 'overdue_4', 'overdue_5'
    ]::text[]),
  add constraint notification_preferences_custom_bill_days_valid
    check (custom_bill_days_before is null or custom_bill_days_before between 1 and 365),
  add constraint notification_preferences_custom_contract_days_valid
    check (custom_contract_days_before is null or custom_contract_days_before between 1 and 365);
