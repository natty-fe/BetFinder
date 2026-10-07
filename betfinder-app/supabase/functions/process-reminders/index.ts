import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

type ReminderRow = {
  id: string;
  contract_id: string | null;
  bill_id: string | null;
  recipient_id: string;
  kind: 'contract_end' | 'bill';
  offset_label: string;
  phase: 'early' | 'final' | 'bill';
  scheduled_for: string;
  attempts: number;
  dedupe_key: string;
  contracts?: {
    id: string;
    end_date: string;
    properties?: { title?: string | null } | null;
  } | null;
  bills?: {
    id: string;
    due_date: string;
    amount: number;
    contracts?: {
      id: string;
      properties?: { title?: string | null } | null;
    } | null;
  } | null;
};

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return json({ error: 'Method not allowed' }, 405);
  }

  try {
    authorizeScheduler(req);

    const body = await readJson(req);
    const dryRun = Boolean(body.dryRun ?? body.dry_run ?? false);
    const limit = clampNumber(Number(body.limit ?? 50), 1, 100);
    const admin = createClient(requiredEnv('SUPABASE_URL'), requiredEnv('SUPABASE_SERVICE_ROLE_KEY'), {
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    });

    const now = new Date().toISOString();
    const { data: reminders, error } = await admin
      .from('reminder_schedule')
      .select(
        `
        *,
        contracts (id, end_date, properties (title)),
        bills (id, due_date, amount, contracts (id, properties (title)))
      `
      )
      .eq('status', 'pending')
      .lte('scheduled_for', now)
      .order('scheduled_for', { ascending: true })
      .limit(limit);

    if (error) throw error;

    const processed = [];
    for (const reminder of (reminders ?? []) as ReminderRow[]) {
      const result = dryRun
        ? { id: reminder.id, action: 'dry_run', message: buildNotification(reminder) }
        : await sendInAppNotification(admin, reminder);
      processed.push(result);
    }

    return json({ ok: true, dryRun, processed });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : 'Reminder processing failed.' }, 500);
  }
});

async function sendInAppNotification(admin: ReturnType<typeof createClient>, reminder: ReminderRow) {
  const message = buildNotification(reminder);
  const notificationKey = `in_app:${reminder.dedupe_key}`;

  try {
    const { error: notificationError } = await admin.from('notifications').upsert(
      {
        user_id: reminder.recipient_id,
        type: reminder.kind,
        title: message.title,
        body: message.body,
        data: message.data,
        dedupe_key: notificationKey,
      },
      { onConflict: 'dedupe_key', ignoreDuplicates: true }
    );
    if (notificationError) throw notificationError;

    await logDelivery(admin, reminder.id, 'in_app', 'sent');

    const { error: updateError } = await admin
      .from('reminder_schedule')
      .update({
        status: 'sent',
        sent_at: new Date().toISOString(),
        attempts: reminder.attempts + 1,
        last_error: null,
      })
      .eq('id', reminder.id)
      .eq('status', 'pending');

    if (updateError) throw updateError;
    return { id: reminder.id, status: 'sent', channel: 'in_app' };
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unknown delivery error.';
    const attempts = reminder.attempts + 1;
    const nextStatus = attempts >= 3 ? 'failed' : 'pending';
    await admin
      .from('reminder_schedule')
      .update({ status: nextStatus, attempts, last_error: message })
      .eq('id', reminder.id);
    await logDelivery(admin, reminder.id, 'in_app', 'failed', message);
    return { id: reminder.id, status: nextStatus, error: message };
  }
}

function buildNotification(reminder: ReminderRow) {
  if (reminder.kind === 'bill') {
    const propertyTitle =
      reminder.bills?.contracts?.properties?.title ?? reminder.contracts?.properties?.title ?? 'your property';
    return {
      title: 'Bill reminder',
      body: `Your bill for ${propertyTitle} is due on ${formatDate(reminder.bills?.due_date)}.`,
      data: {
        bill_id: reminder.bill_id,
        contract_id: reminder.contract_id,
        offset_label: reminder.offset_label,
      },
    };
  }

  const propertyTitle = reminder.contracts?.properties?.title ?? 'your property';
  return {
    title: 'Contract ending reminder',
    body: `Your contract for ${propertyTitle} ends on ${formatDate(reminder.contracts?.end_date)}.`,
    data: {
      contract_id: reminder.contract_id,
      offset_label: reminder.offset_label,
      phase: reminder.phase,
      can_done: reminder.phase === 'final',
    },
  };
}

async function logDelivery(
  admin: ReturnType<typeof createClient>,
  reminderId: string,
  channel: string,
  status: string,
  error?: string
) {
  await admin.from('delivery_log').insert({
    reminder_id: reminderId,
    channel,
    status,
    error: error ?? null,
  });
}

function authorizeScheduler(req: Request) {
  const secret = Deno.env.get('REMINDER_SCHEDULER_SECRET');
  if (!secret) return;

  const token = req.headers.get('authorization')?.replace(/^Bearer\s+/i, '');
  if (token !== secret) throw new Error('Unauthorized scheduler request.');
}

async function readJson(req: Request) {
  try {
    return await req.json();
  } catch (_) {
    return {};
  }
}

function requiredEnv(name: string) {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} is not configured.`);
  return value;
}

function clampNumber(value: number, min: number, max: number) {
  if (!Number.isFinite(value)) return min;
  return Math.min(max, Math.max(min, Math.trunc(value)));
}

function formatDate(value?: string) {
  if (!value) return 'the scheduled date';
  return value;
}

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
    },
  });
}
