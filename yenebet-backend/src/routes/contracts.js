import { Router } from 'express';
import { z } from 'zod';

import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { authenticate } from '../middleware/authenticate.js';
import {
  buildBillReminderRows,
  buildContractReminderRows,
  canStopFinalReminders,
  DEFAULT_BILL_OFFSETS,
  DEFAULT_EARLY_OFFSETS,
  DEFAULT_PREFERRED_TIME,
} from '../services/reminderSchedule.js';
import { ForbiddenError, NotFoundError, ValidationError } from '../utils/AppError.js';
import { validationMessage } from '../middleware/errorHandler.js';

const router = Router();

const uuidSchema = z.string().uuid();
const dateOnlySchema = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Expected YYYY-MM-DD.');
const billingCycleSchema = z.enum(['monthly', 'quarterly', 'yearly']);
const contractStatusSchema = z.enum(['draft', 'active', 'ended', 'cancelled']);
const billStatusSchema = z.enum(['pending', 'paid', 'overdue']);
const offsetSchema = z.enum(['3m', '2m', '1m', '15d', '7d']);
const billOffsetSchema = z.enum([
  '3d',
  '1d',
  'due',
  'overdue_1',
  'overdue_2',
  'overdue_3',
  'overdue_4',
  'overdue_5',
]);
const customDaysSchema = z.number().int().min(1).max(365).nullable().default(null);

const channelsSchema = z
  .object({
    in_app: z.boolean().default(true),
    email: z.boolean().default(true),
    telegram: z.boolean().default(true),
    push: z.boolean().default(true),
  })
  .default({});

const contractBaseSchema = z.object({
  propertyId: uuidSchema.optional().nullable(),
  tenantId: uuidSchema.optional().nullable(),
  startDate: dateOnlySchema,
  endDate: dateOnlySchema,
  rentAmount: z.number().int().positive(),
  currency: z.literal('ETB').default('ETB'),
  billingCycle: billingCycleSchema.default('monthly'),
  billingDay: z.number().int().min(1).max(31),
  status: contractStatusSchema.default('draft'),
});

const contractSchema = contractBaseSchema.refine((value) => value.endDate >= value.startDate, {
  message: 'Contract end date must be on or after start date.',
  path: ['endDate'],
});

const contractUpdateSchema = contractBaseSchema.partial().refine(
  (value) => {
    if (!value.startDate || !value.endDate) return true;
    return value.endDate >= value.startDate;
  },
  {
    message: 'Contract end date must be on or after start date.',
    path: ['endDate'],
  }
);

const billSchema = z.object({
  dueDate: dateOnlySchema,
  amount: z.number().int().positive(),
  status: billStatusSchema.default('pending'),
});

const preferencesSchema = z.object({
  contractId: uuidSchema.optional().nullable(),
  enabledOffsets: z.array(offsetSchema).default(DEFAULT_EARLY_OFFSETS),
  enabledBillOffsets: z.array(billOffsetSchema).default(DEFAULT_BILL_OFFSETS),
  customBillDaysBefore: customDaysSchema,
  customContractDaysBefore: customDaysSchema,
  contractFinalEnabled: z.boolean().default(true),
  preferredTime: z.string().regex(/^\d{2}:\d{2}$/, 'Expected HH:mm.').default(DEFAULT_PREFERRED_TIME),
  channels: channelsSchema,
  language: z.enum(['en', 'am']).default('en'),
});

const tokenSchema = z.object({
  token: z.string().trim().min(10).max(4096),
  platform: z.enum(['android', 'ios', 'web']),
});

router.use(authenticate);

router.get('/', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('contracts')
      .select(contractSelect())
      .or(`owner_id.eq.${req.user.id},tenant_id.eq.${req.user.id}`)
      .order('end_date', { ascending: true });

    if (error) throw error;
    res.json({ data: data ?? [] });
  } catch (err) {
    next(err);
  }
});

router.post('/', async (req, res, next) => {
  try {
    requireOwnerOrAdmin(req.user);
    const body = parse(contractSchema, req.body);
    await assertOwnedProperty(body.propertyId, req.user.id);

    const { data, error } = await supabaseAdmin
      .from('contracts')
      .insert(toContractPayload(body, req.user.id))
      .select(contractSelect())
      .single();

    if (error) throw error;
    if (data.status === 'active') await regenerateContractSchedule(data);

    res.status(201).json({ data });
  } catch (err) {
    next(err);
  }
});

router.get('/preferences', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('notification_preferences')
      .select('*')
      .eq('user_id', req.user.id)
      .order('created_at', { ascending: true });

    if (error) throw error;
    res.json({ data: data ?? [] });
  } catch (err) {
    next(err);
  }
});

router.put('/preferences', async (req, res, next) => {
  try {
    const body = parse(preferencesSchema, req.body);
    if (body.contractId) await loadParticipantContract(body.contractId, req.user.id);

    const data = await savePreferences(req.user.id, body);
    const contracts = body.contractId
      ? [await loadParticipantContract(body.contractId, req.user.id)]
      : await loadActiveParticipantContracts(req.user.id);
    for (const contract of contracts) {
      if (contract.status === 'active') await regenerateContractSchedule(contract);
    }

    res.json({ data });
  } catch (err) {
    next(err);
  }
});

router.get('/bills', async (req, res, next) => {
  try {
    const { data: contracts, error: contractsError } = await supabaseAdmin
      .from('contracts')
      .select('id')
      .or(`owner_id.eq.${req.user.id},tenant_id.eq.${req.user.id}`)
      .order('end_date', { ascending: true });

    if (contractsError) throw contractsError;
    const contractIds = (contracts ?? []).map((contract) => contract.id);
    if (contractIds.length === 0) {
      res.json({ data: [] });
      return;
    }

    const { data, error } = await supabaseAdmin
      .from('bills')
      .select('*, contracts (id, owner_id, tenant_id, property_id, properties (id, title))')
      .in('contract_id', contractIds)
      .order('due_date', { ascending: true });

    if (error) throw error;
    res.json({ data: data ?? [] });
  } catch (err) {
    next(err);
  }
});

router.get('/reminders', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('reminder_schedule')
      .select('*')
      .eq('recipient_id', req.user.id)
      .order('scheduled_for', { ascending: true });

    if (error) throw error;
    res.json({ data: data ?? [] });
  } catch (err) {
    next(err);
  }
});

router.get('/notifications', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('notifications')
      .select('*')
      .eq('user_id', req.user.id)
      .order('created_at', { ascending: false })
      .limit(100);

    if (error) throw error;
    res.json({ data: data ?? [] });
  } catch (err) {
    next(err);
  }
});

router.patch('/notifications/read-all', async (req, res, next) => {
  try {
    const { error } = await supabaseAdmin
      .from('notifications')
      .update({ read_at: new Date().toISOString() })
      .eq('user_id', req.user.id)
      .is('read_at', null);

    if (error) throw error;
    res.status(204).send();
  } catch (err) {
    next(err);
  }
});

router.patch('/notifications/:id/read', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('notifications')
      .update({ read_at: new Date().toISOString() })
      .eq('id', req.params.id)
      .eq('user_id', req.user.id)
      .select('*')
      .single();

    if (error || !data) throw new NotFoundError('Notification not found.');
    res.json({ data });
  } catch (err) {
    next(err);
  }
});

router.post('/device-tokens', async (req, res, next) => {
  try {
    const body = parse(tokenSchema, req.body);
    const { data, error } = await supabaseAdmin
      .from('device_tokens')
      .upsert(
        {
          user_id: req.user.id,
          token: body.token,
          platform: body.platform,
        },
        { onConflict: 'user_id,token' }
      )
      .select('*')
      .single();

    if (error) throw error;
    res.status(201).json({ data });
  } catch (err) {
    next(err);
  }
});

router.delete('/device-tokens', async (req, res, next) => {
  try {
    const body = parse(z.object({ token: z.string().trim().min(1) }), req.body);
    const { error } = await supabaseAdmin
      .from('device_tokens')
      .delete()
      .eq('user_id', req.user.id)
      .eq('token', body.token);

    if (error) throw error;
    res.status(204).send();
  } catch (err) {
    next(err);
  }
});

router.get('/telegram', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('telegram_links')
      .select('*')
      .eq('user_id', req.user.id)
      .maybeSingle();

    if (error) throw error;
    res.json({ data });
  } catch (err) {
    next(err);
  }
});

router.post('/telegram/disconnect', async (req, res, next) => {
  try {
    const { data, error } = await supabaseAdmin
      .from('telegram_links')
      .update({ active: false })
      .eq('user_id', req.user.id)
      .select('*')
      .maybeSingle();

    if (error) throw error;
    res.json({ data });
  } catch (err) {
    next(err);
  }
});

router.get('/:id', async (req, res, next) => {
  try {
    const data = await loadParticipantContract(req.params.id, req.user.id);
    res.json({ data });
  } catch (err) {
    next(err);
  }
});

router.patch('/:id', async (req, res, next) => {
  try {
    requireOwnerOrAdmin(req.user);
    await loadOwnedContract(req.params.id, req.user.id);
    const body = parse(contractUpdateSchema, req.body);
    await assertOwnedProperty(body.propertyId, req.user.id);

    const { data, error } = await supabaseAdmin
      .from('contracts')
      .update(toContractUpdate(body))
      .eq('id', req.params.id)
      .eq('owner_id', req.user.id)
      .select(contractSelect())
      .single();

    if (error || !data) throw new NotFoundError('Contract not found.');
    if (data.status === 'active') await regenerateContractSchedule(data);

    res.json({ data });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/done', async (req, res, next) => {
  try {
    const contract = await loadParticipantContract(req.params.id, req.user.id);
    if (!canStopFinalReminders(contract)) {
      throw new ValidationError('Done is only available when the contract ends in 3 days or less.');
    }

    const { data, error } = await supabaseAdmin
      .from('reminder_schedule')
      .update({
        status: 'cancelled',
        stopped_by_user: true,
      })
      .eq('contract_id', contract.id)
      .eq('recipient_id', req.user.id)
      .eq('phase', 'final')
      .eq('status', 'pending')
      .select('*');

    if (error) throw error;
    res.json({ data: { cancelled: data?.length ?? 0 } });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/bills', async (req, res, next) => {
  try {
    requireOwnerOrAdmin(req.user);
    const contract = await loadOwnedContract(req.params.id, req.user.id);
    const body = parse(billSchema, req.body);

    const { data, error } = await supabaseAdmin
      .from('bills')
      .insert({
        contract_id: contract.id,
        due_date: body.dueDate,
        amount: body.amount,
        status: body.status,
      })
      .select('*')
      .single();

    if (error) throw error;
    if (data.status !== 'paid') {
      const preferencesByUser = await loadPreferencesForContract(contract);
      await insertReminderRows(
        buildBillReminderRows(data, contract, preferencesByUser)
      );
    }

    res.status(201).json({ data });
  } catch (err) {
    next(err);
  }
});

router.patch('/:contractId/bills/:billId/paid', async (req, res, next) => {
  try {
    requireOwnerOrAdmin(req.user);
    await loadOwnedContract(req.params.contractId, req.user.id);

    const { data, error } = await supabaseAdmin
      .from('bills')
      .update({ status: 'paid', paid_at: new Date().toISOString() })
      .eq('id', req.params.billId)
      .eq('contract_id', req.params.contractId)
      .select('*')
      .single();

    if (error || !data) throw new NotFoundError('Bill not found.');
    await skipPendingBillReminders(data.id);
    res.json({ data });
  } catch (err) {
    next(err);
  }
});

async function regenerateContractSchedule(contract) {
  const preferencesByUser = await loadPreferencesForContract(contract);
  const rows = buildContractReminderRows(contract, preferencesByUser);

  const { error: cancelError } = await supabaseAdmin
    .from('reminder_schedule')
    .update({ status: 'skipped' })
    .eq('contract_id', contract.id)
    .eq('kind', 'contract_end')
    .eq('status', 'pending');

  if (cancelError) throw cancelError;
  const { error: deleteError } = await supabaseAdmin
    .from('reminder_schedule')
    .delete()
    .eq('contract_id', contract.id)
    .eq('kind', 'contract_end')
    .eq('status', 'skipped');
  if (deleteError) throw deleteError;
  await insertReminderRows(rows);

  const { data: bills, error: billsError } = await supabaseAdmin
    .from('bills')
    .select('*')
    .eq('contract_id', contract.id)
    .in('status', ['pending', 'overdue']);
  if (billsError) throw billsError;

  for (const bill of bills ?? []) {
    const { error: cancelBillError } = await supabaseAdmin
      .from('reminder_schedule')
      .update({ status: 'skipped' })
      .eq('bill_id', bill.id)
      .eq('kind', 'bill')
      .eq('status', 'pending');
    if (cancelBillError) throw cancelBillError;

    const { error: deleteBillError } = await supabaseAdmin
      .from('reminder_schedule')
      .delete()
      .eq('bill_id', bill.id)
      .eq('kind', 'bill')
      .eq('status', 'skipped');
    if (deleteBillError) throw deleteBillError;

    await insertReminderRows(
      buildBillReminderRows(bill, contract, preferencesByUser)
    );
  }
}

async function insertReminderRows(rows) {
  if (rows.length === 0) return;
  const { error } = await supabaseAdmin
    .from('reminder_schedule')
    .upsert(rows, { onConflict: 'dedupe_key', ignoreDuplicates: true });
  if (error) throw error;
}

async function savePreferences(userId, body) {
  let existingQuery = supabaseAdmin
    .from('notification_preferences')
    .select('id')
    .eq('user_id', userId);

  existingQuery = body.contractId
    ? existingQuery.eq('contract_id', body.contractId)
    : existingQuery.is('contract_id', null);

  const { data: existing, error: existingError } = await existingQuery.maybeSingle();
  if (existingError) throw existingError;

  const payload = {
    user_id: userId,
    contract_id: body.contractId ?? null,
    enabled_offsets: body.enabledOffsets,
    enabled_bill_offsets: body.enabledBillOffsets,
    custom_bill_days_before: body.customBillDaysBefore,
    custom_contract_days_before: body.customContractDaysBefore,
    contract_final_enabled: body.contractFinalEnabled,
    preferred_time: body.preferredTime,
    channels: body.channels,
    language: body.language,
  };

  if (existing) {
    const { data, error } = await supabaseAdmin
      .from('notification_preferences')
      .update(payload)
      .eq('id', existing.id)
      .select('*')
      .single();

    if (error) throw error;
    return data;
  }

  const { data, error } = await supabaseAdmin
    .from('notification_preferences')
    .insert(payload)
    .select('*')
    .single();

  if (error) throw error;
  return data;
}

async function skipPendingBillReminders(billId) {
  const { error } = await supabaseAdmin
    .from('reminder_schedule')
    .update({ status: 'skipped' })
    .eq('bill_id', billId)
    .eq('kind', 'bill')
    .eq('status', 'pending');

  if (error) throw error;
}

async function loadPreferencesForContract(contract) {
  const recipients = [contract.tenant_id, contract.owner_id].filter(Boolean);
  if (recipients.length === 0) return new Map();

  const { data, error } = await supabaseAdmin
    .from('notification_preferences')
    .select('*')
    .in('user_id', recipients)
    .or(`contract_id.eq.${contract.id},contract_id.is.null`);

  if (error) throw error;

  const byUser = new Map();
  for (const row of data ?? []) {
    const existing = byUser.get(row.user_id);
    if (!existing || row.contract_id === contract.id) byUser.set(row.user_id, row);
  }
  return byUser;
}

async function loadActiveParticipantContracts(userId) {
  const { data, error } = await supabaseAdmin
    .from('contracts')
    .select(contractSelect())
    .or(`owner_id.eq.${userId},tenant_id.eq.${userId}`)
    .eq('status', 'active')
    .order('end_date', { ascending: true });
  if (error) throw error;
  return data ?? [];
}

async function loadParticipantContract(contractId, userId) {
  const { data, error } = await supabaseAdmin
    .from('contracts')
    .select(contractSelect())
    .eq('id', contractId)
    .or(`owner_id.eq.${userId},tenant_id.eq.${userId}`)
    .single();

  if (error || !data) throw new NotFoundError('Contract not found.');
  return data;
}

async function loadOwnedContract(contractId, ownerId) {
  const { data, error } = await supabaseAdmin
    .from('contracts')
    .select(contractSelect())
    .eq('id', contractId)
    .eq('owner_id', ownerId)
    .single();

  if (error || !data) throw new NotFoundError('Contract not found.');
  return data;
}

async function assertOwnedProperty(propertyId, ownerId) {
  if (!propertyId) return;
  const { data, error } = await supabaseAdmin
    .from('properties')
    .select('id')
    .eq('id', propertyId)
    .eq('owner_id', ownerId)
    .single();

  if (error || !data) throw new ValidationError('Property does not belong to this owner.');
}

function contractSelect() {
  return '*, bills (*), properties (id, title, region, city, subcity, woreda)';
}

function toContractPayload(body, ownerId) {
  return {
    owner_id: ownerId,
    property_id: body.propertyId ?? null,
    tenant_id: body.tenantId ?? null,
    start_date: body.startDate,
    end_date: body.endDate,
    rent_amount: body.rentAmount,
    currency: body.currency,
    billing_cycle: body.billingCycle,
    billing_day: body.billingDay,
    status: body.status,
  };
}

function toContractUpdate(body) {
  const fieldMap = {
    propertyId: 'property_id',
    tenantId: 'tenant_id',
    startDate: 'start_date',
    endDate: 'end_date',
    rentAmount: 'rent_amount',
    currency: 'currency',
    billingCycle: 'billing_cycle',
    billingDay: 'billing_day',
    status: 'status',
  };
  const update = {};
  for (const [inputKey, dbKey] of Object.entries(fieldMap)) {
    if (body[inputKey] !== undefined) update[dbKey] = body[inputKey];
  }
  return update;
}

function parse(schema, value) {
  const result = schema.safeParse(value);
  if (!result.success) {
    throw new ValidationError(validationMessage(result.error));
  }
  return result.data;
}

function requireOwnerOrAdmin(user) {
  if (!['owner', 'admin'].includes(user.role)) {
    throw new ForbiddenError('Only owners can manage contracts and bills.');
  }
}

export { router as contractsRouter };
