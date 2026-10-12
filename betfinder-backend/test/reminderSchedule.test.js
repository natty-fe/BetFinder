import assert from 'node:assert/strict';
import test from 'node:test';

import {
  DEFAULT_BILL_OFFSETS,
  buildBillReminderRows,
  buildContractReminderRows,
} from '../src/services/reminderSchedule.js';

const now = new Date('2026-01-01T00:00:00.000Z');
const contract = {
  id: 'contract-1',
  end_date: '2027-01-31',
  owner_id: 'owner-1',
  tenant_id: 'tenant-1',
};
const bill = {
  id: 'bill-1',
  due_date: '2027-02-10',
};

test('bill schedules retain all existing reminder offsets by default', () => {
  const rows = buildBillReminderRows(bill, contract, new Map(), now);

  assert.equal(rows.length, DEFAULT_BILL_OFFSETS.length * 2);
  assert.deepEqual(
    [...new Set(rows.map((row) => row.offset_label))],
    DEFAULT_BILL_OFFSETS
  );
});

test('bill schedules apply each recipient bill preference and custom day', () => {
  const preferences = new Map([
    ['owner-1', {
      enabled_bill_offsets: ['3d'],
      custom_bill_days_before: 10,
    }],
    ['tenant-1', {
      enabled_bill_offsets: ['due', 'overdue_1'],
      custom_bill_days_before: 3,
    }],
  ]);
  const rows = buildBillReminderRows(bill, contract, preferences, now);

  assert.deepEqual(
    rows.map(({ recipient_id, offset_label }) => [recipient_id, offset_label]),
    [
      ['tenant-1', 'due'],
      ['tenant-1', 'overdue_1'],
      ['owner-1', '3d'],
      ['owner-1', 'custom_10d'],
    ]
  );
});

test('contract schedules honor early offsets, custom days, and final warning switch', () => {
  const preferences = new Map([
    ['owner-1', {
      enabled_offsets: ['7d'],
      custom_contract_days_before: 30,
      contract_final_enabled: false,
    }],
    ['tenant-1', {
      enabled_offsets: [],
      custom_contract_days_before: null,
      contract_final_enabled: true,
    }],
  ]);
  const rows = buildContractReminderRows(contract, preferences, now);

  assert.deepEqual(
    rows.filter((row) => row.recipient_id === 'owner-1')
      .map(({ offset_label, phase }) => [offset_label, phase]),
    [['7d', 'early'], ['custom_30d', 'early']]
  );
  assert.equal(
    rows.filter((row) => row.recipient_id === 'tenant-1' && row.phase === 'final').length,
    4
  );
});

test('custom reminder dates do not duplicate existing offsets', () => {
  const preferences = new Map([
    ['owner-1', {
      enabled_offsets: [],
      custom_contract_days_before: 15,
      contract_final_enabled: false,
    }],
    ['tenant-1', {
      enabled_offsets: [],
      contract_final_enabled: false,
    }],
  ]);
  const contractRows = buildContractReminderRows(contract, preferences, now);
  assert.equal(contractRows.some((row) => row.offset_label === 'custom_15d'), false);

  const billRows = buildBillReminderRows(
    bill,
    contract,
    new Map([['owner-1', { enabled_bill_offsets: [], custom_bill_days_before: 3 }]]),
    now
  );
  assert.equal(billRows.some((row) => row.offset_label === 'custom_3d'), false);
});
