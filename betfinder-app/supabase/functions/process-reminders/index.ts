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

type NotificationPreferences = {
  channels?: {
    in_app?: boolean;
    email?: boolean;
    telegram?: boolean;
    push?: boolean;
  } | null;
  language?: 'en' | 'am' | null;
};

type NotificationMessage = {
  title: string;
  body: string;
  data: Record<string, unknown>;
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
        : await deliverReminder(admin, reminder);
      processed.push(result);
    }

    return json({ ok: true, dryRun, processed });
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Reminder processing failed.';
    const status = message.includes('Unauthorized scheduler request.') ? 401
      : message.includes('REMINDER_SCHEDULER_SECRET is not configured.') ? 503
      : 500;
    return json({ error: message }, status);
  }
});

async function deliverReminder(admin: ReturnType<typeof createClient>, reminder: ReminderRow) {
  const message = buildNotification(reminder);
  const preferences = await loadPreferences(admin, reminder);
  const channels = {
    in_app: preferences?.channels?.in_app ?? true,
    email: preferences?.channels?.email ?? true,
    telegram: preferences?.channels?.telegram ?? true,
    push: preferences?.channels?.push ?? true,
  };
  const results = [];

  try {
    if (channels.in_app) {
      results.push(await sendInAppNotification(admin, reminder, message));
    } else {
      await logDelivery(admin, reminder.id, 'in_app', 'skipped', 'Disabled by notification preferences.');
    }

    if (channels.email) {
      results.push(await sendEmailNotification(admin, reminder, message));
    } else {
      await logDelivery(admin, reminder.id, 'email', 'skipped', 'Disabled by notification preferences.');
    }

    if (channels.telegram) {
      await logDelivery(admin, reminder.id, 'telegram', 'skipped', 'Telegram delivery is not configured yet.');
    }

    if (channels.push) {
      await logDelivery(admin, reminder.id, 'push', 'skipped', 'Push delivery is not configured yet.');
    }

    const sentCount = results.filter((result) => result.status === 'sent').length;
    const failed = results.filter((result) => result.status === 'failed');
    if (sentCount === 0 && failed.length > 0) throw new Error(failed.map((result) => result.error).join('; '));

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
    return { id: reminder.id, status: 'sent', channels: results };
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unknown delivery error.';
    const attempts = reminder.attempts + 1;
    const nextStatus = attempts >= 3 ? 'failed' : 'pending';
    await admin
      .from('reminder_schedule')
      .update({ status: nextStatus, attempts, last_error: message })
      .eq('id', reminder.id);
    return { id: reminder.id, status: nextStatus, error: message };
  }
}

async function sendInAppNotification(
  admin: ReturnType<typeof createClient>,
  reminder: ReminderRow,
  message: NotificationMessage
) {
  try {
    const { error } = await admin.from('notifications').upsert(
      {
        user_id: reminder.recipient_id,
        type: reminder.kind,
        title: message.title,
        body: message.body,
        data: message.data,
        dedupe_key: `in_app:${reminder.dedupe_key}`,
      },
      { onConflict: 'dedupe_key', ignoreDuplicates: true }
    );
    if (error) throw error;
    await logDelivery(admin, reminder.id, 'in_app', 'sent');
    return { channel: 'in_app', status: 'sent' };
  } catch (error) {
    const message = error instanceof Error ? error.message : 'In-app notification failed.';
    await logDelivery(admin, reminder.id, 'in_app', 'failed', message);
    return { channel: 'in_app', status: 'failed', error: message };
  }
}

async function sendEmailNotification(
  admin: ReturnType<typeof createClient>,
  reminder: ReminderRow,
  message: NotificationMessage
) {
  const apiKey = Deno.env.get('BREVO_API_KEY');
  if (!apiKey) {
    const reason = 'BREVO_API_KEY is not configured.';
    await logDelivery(admin, reminder.id, 'email', 'skipped', reason);
    return { channel: 'email', status: 'skipped', error: reason };
  }

  try {
    const { data, error } = await admin.auth.admin.getUserById(reminder.recipient_id);
    if (error) throw error;
    const email = data.user?.email;
    if (!email) {
      await logDelivery(admin, reminder.id, 'email', 'skipped', 'Recipient has no email address.');
      return { channel: 'email', status: 'skipped' };
    }

    const response = await fetch('https://api.brevo.com/v3/smtp/email', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'api-key': apiKey,
      },
      body: JSON.stringify({
        sender: {
          name: Deno.env.get('BREVO_SENDER_NAME') ?? 'የኔ ቤት',
          email: Deno.env.get('BREVO_SENDER_EMAIL') ?? 'betfinderr@gmail.com',
        },
        to: [{ email }],
        subject: message.title,
        htmlContent: reminderEmailHtml(message),
      }),
    });

    if (!response.ok) throw new Error(await response.text());
    await logDelivery(admin, reminder.id, 'email', 'sent');
    return { channel: 'email', status: 'sent' };
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Email notification failed.';
    await logDelivery(admin, reminder.id, 'email', 'failed', message);
    return { channel: 'email', status: 'failed', error: message };
  }
}

async function loadPreferences(admin: ReturnType<typeof createClient>, reminder: ReminderRow) {
  let query = admin
    .from('notification_preferences')
    .select('channels, language, contract_id')
    .eq('user_id', reminder.recipient_id);

  query = reminder.contract_id
    ? query.or(`contract_id.eq.${reminder.contract_id},contract_id.is.null`)
    : query.is('contract_id', null);

  const { data, error } = await query;
  if (error) throw error;

  const rows = (data ?? []) as (NotificationPreferences & { contract_id?: string | null })[];
  return rows.find((row) => row.contract_id === reminder.contract_id) ?? rows[0] ?? null;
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

function reminderEmailHtml(message: NotificationMessage) {
  return `
    <div style="font-family:Arial,sans-serif;line-height:1.6;color:#16211f">
      <h2>${escapeHtml(message.title)}</h2>
      <p>${escapeHtml(message.body)}</p>
      <p style="color:#52605c;font-size:13px">This reminder was sent by የኔ ቤት based on your notification settings.</p>
    </div>
  `;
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
  if (!secret) throw new Error('REMINDER_SCHEDULER_SECRET is not configured.');

  const token = req.headers.get('x-reminder-secret');
  if (!token || token.length !== secret.length) throw new Error('Unauthorized scheduler request.');
  let mismatch = 0;
  for (let index = 0; index < secret.length; index += 1) {
    mismatch |= token.charCodeAt(index) ^ secret.charCodeAt(index);
  }
  if (mismatch !== 0) throw new Error('Unauthorized scheduler request.');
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

function escapeHtml(value: string) {
  return value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#039;');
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
