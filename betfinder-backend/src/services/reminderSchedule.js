const ADDIS_ABABA_UTC_OFFSET_HOURS = 3;

const CONTRACT_EARLY_OFFSETS = [
  { label: '3m', months: 3 },
  { label: '2m', months: 2 },
  { label: '1m', months: 1 },
  { label: '15d', days: 15 },
  { label: '7d', days: 7 },
];

const CONTRACT_FINAL_OFFSETS = [
  { label: '3d', days: 3, time: null },
  { label: 'last_1', days: 0, time: '08:00' },
  { label: 'last_2', days: 0, time: '12:00' },
  { label: 'last_3', days: 0, time: '17:00' },
];

const BILL_OFFSETS = [
  { label: '3d', days: 3 },
  { label: '1d', days: 1 },
  { label: 'due', days: 0 },
  { label: 'overdue_1', days: -3 },
  { label: 'overdue_2', days: -6 },
  { label: 'overdue_3', days: -9 },
  { label: 'overdue_4', days: -12 },
  { label: 'overdue_5', days: -15 },
];

const DEFAULT_EARLY_OFFSETS = CONTRACT_EARLY_OFFSETS.map((offset) => offset.label);
const DEFAULT_BILL_OFFSETS = BILL_OFFSETS.map((offset) => offset.label);
const DEFAULT_PREFERRED_TIME = '09:00';

function buildContractReminderRows(contract, preferencesByUser = new Map(), now = new Date()) {
  const rows = [];
  const recipients = [contract.tenant_id, contract.owner_id].filter(Boolean);

  for (const recipientId of recipients) {
    const preferences = preferencesByUser.get(recipientId) ?? {};
    const enabledOffsets = preferences.enabled_offsets ?? DEFAULT_EARLY_OFFSETS;
    const preferredTime = normalizeTime(preferences.preferred_time ?? DEFAULT_PREFERRED_TIME);

    for (const offset of CONTRACT_EARLY_OFFSETS) {
      if (!enabledOffsets.includes(offset.label)) continue;
      const localDate = subtractOffset(parseDateOnly(contract.end_date), offset);
      const scheduledFor = addisDateTimeToUtc(localDate, preferredTime);
      if (scheduledFor <= now) continue;
      rows.push(contractReminderRow(contract.id, recipientId, offset.label, 'early', scheduledFor));
    }

    for (const days of customDays(preferences.custom_contract_days_before)) {
      if (CONTRACT_EARLY_OFFSETS.some((offset) => offset.days === days)) continue;
      const localDate = subtractOffset(parseDateOnly(contract.end_date), { days });
      const scheduledFor = addisDateTimeToUtc(localDate, preferredTime);
      if (scheduledFor <= now) continue;
      const label = `custom_${days}d`;
      rows.push(contractReminderRow(contract.id, recipientId, label, 'early', scheduledFor));
    }

    if (preferences.contract_final_enabled !== false) {
      for (const offset of CONTRACT_FINAL_OFFSETS) {
        const localDate = subtractOffset(parseDateOnly(contract.end_date), offset);
        const time = offset.time ?? preferredTime;
        const scheduledFor = addisDateTimeToUtc(localDate, time);
        if (scheduledFor <= now) continue;
        rows.push(contractReminderRow(contract.id, recipientId, offset.label, 'final', scheduledFor));
      }
    }
  }

  return rows;
}

function buildBillReminderRows(bill, contract, preferencesByUser = new Map(), now = new Date()) {
  if (preferencesByUser instanceof Date) {
    now = preferencesByUser;
    preferencesByUser = new Map();
  }
  const rows = [];
  const recipients = [contract.tenant_id, contract.owner_id].filter(Boolean);
  const dueDate = parseDateOnly(bill.due_date);

  for (const recipientId of recipients) {
    const preferences = preferencesByUser.get(recipientId) ?? {};
    const enabledOffsets = preferences.enabled_bill_offsets ?? DEFAULT_BILL_OFFSETS;
    for (const offset of BILL_OFFSETS) {
      if (!enabledOffsets.includes(offset.label)) continue;
      const localDate = subtractOffset(dueDate, offset);
      const scheduledFor = addisDateTimeToUtc(localDate, DEFAULT_PREFERRED_TIME);
      if (scheduledFor <= now) continue;
      rows.push(billReminderRow(bill, contract, recipientId, offset.label, scheduledFor));
    }

    for (const days of customDays(preferences.custom_bill_days_before)) {
      if (BILL_OFFSETS.some((offset) => offset.days === days)) continue;
      const localDate = subtractOffset(dueDate, { days });
      const scheduledFor = addisDateTimeToUtc(localDate, DEFAULT_PREFERRED_TIME);
      if (scheduledFor <= now) continue;
      rows.push(billReminderRow(
        bill,
        contract,
        recipientId,
        `custom_${days}d`,
        scheduledFor
      ));
    }
  }

  return rows;
}

function canStopFinalReminders(contract, now = new Date()) {
  const endAtStartOfDay = addisDateTimeToUtc(parseDateOnly(contract.end_date), '00:00');
  const msUntilEndDate = endAtStartOfDay.getTime() - now.getTime();
  const daysUntilEndDate = Math.ceil(msUntilEndDate / (24 * 60 * 60 * 1000));
  return daysUntilEndDate <= 3;
}

function contractReminderRow(contractId, recipientId, offsetLabel, phase, scheduledFor) {
  return {
    contract_id: contractId,
    recipient_id: recipientId,
    kind: 'contract_end',
    offset_label: offsetLabel,
    phase,
    scheduled_for: scheduledFor.toISOString(),
    dedupe_key: ['contract_end', contractId, recipientId, offsetLabel].join(':'),
  };
}

function billReminderRow(bill, contract, recipientId, offsetLabel, scheduledFor) {
  return {
    bill_id: bill.id,
    contract_id: contract.id,
    recipient_id: recipientId,
    kind: 'bill',
    offset_label: offsetLabel,
    phase: 'bill',
    scheduled_for: scheduledFor.toISOString(),
    dedupe_key: ['bill', bill.id, recipientId, offsetLabel].join(':'),
  };
}

function customDays(value) {
  const values = Array.isArray(value) ? value : [value];
  return [...new Set(values.filter((days) =>
    Number.isInteger(days) && days > 0 && days <= 365
  ))];
}

function parseDateOnly(value) {
  const [year, month, day] = value.split('-').map(Number);
  return { year, month, day };
}

function subtractOffset(date, offset) {
  if (offset.months) return addMonthsClamped(date, -offset.months);
  if (offset.days) return addDays(date, -offset.days);
  return { ...date };
}

function addMonthsClamped(date, deltaMonths) {
  const monthIndex = date.month - 1 + deltaMonths;
  const targetYear = date.year + Math.floor(monthIndex / 12);
  const normalizedMonthIndex = ((monthIndex % 12) + 12) % 12;
  const targetMonth = normalizedMonthIndex + 1;
  const targetDay = Math.min(date.day, daysInMonth(targetYear, targetMonth));
  return { year: targetYear, month: targetMonth, day: targetDay };
}

function addDays(date, deltaDays) {
  const utc = Date.UTC(date.year, date.month - 1, date.day + deltaDays);
  const result = new Date(utc);
  return {
    year: result.getUTCFullYear(),
    month: result.getUTCMonth() + 1,
    day: result.getUTCDate(),
  };
}

function addisDateTimeToUtc(date, time) {
  const [hour, minute] = normalizeTime(time).split(':').map(Number);
  return new Date(
    Date.UTC(
      date.year,
      date.month - 1,
      date.day,
      hour - ADDIS_ABABA_UTC_OFFSET_HOURS,
      minute,
      0,
      0
    )
  );
}

function normalizeTime(value) {
  if (typeof value !== 'string') return DEFAULT_PREFERRED_TIME;
  const match = value.match(/^(\d{2}):(\d{2})/);
  return match ? `${match[1]}:${match[2]}` : DEFAULT_PREFERRED_TIME;
}

function daysInMonth(year, month) {
  return new Date(Date.UTC(year, month, 0)).getUTCDate();
}

export {
  BILL_OFFSETS,
  CONTRACT_EARLY_OFFSETS,
  CONTRACT_FINAL_OFFSETS,
  DEFAULT_BILL_OFFSETS,
  DEFAULT_EARLY_OFFSETS,
  DEFAULT_PREFERRED_TIME,
  buildBillReminderRows,
  buildContractReminderRows,
  canStopFinalReminders,
};
