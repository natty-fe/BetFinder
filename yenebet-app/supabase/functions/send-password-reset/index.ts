import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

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
    const body = await req.json();
    const email = String(body.email ?? '').trim().toLowerCase();
    if (!email || !email.includes('@')) {
      return json({ error: 'Valid email is required.' }, 400);
    }

    const brevoApiKey = requiredEnv('BREVO_API_KEY');
    const supabaseUrl = requiredEnv('SUPABASE_URL');
    const serviceRoleKey = requiredEnv('SUPABASE_SERVICE_ROLE_KEY');
    const redirectTo = Deno.env.get('PASSWORD_RESET_REDIRECT_TO') ?? 'yenebet:///reset-password';
    const senderEmail = Deno.env.get('BREVO_SENDER_EMAIL') ?? 'betfinderr@gmail.com';
    const senderName = Deno.env.get('BREVO_SENDER_NAME') ?? 'ቤትFinder';

    const admin = createClient(supabaseUrl, serviceRoleKey, {
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    });

    // stop someone flooding a person's inbox; the answer is the same either way, so it reveals nothing
    const since = (ms: number) => new Date(Date.now() - ms).toISOString();
    const { data: sends, error: sendsError } = await admin.from('yenebet_email_sends').select('created_at').eq('email', email).eq('kind', 'password_reset').gt('created_at', since(86400000));
    if (!sendsError) {
      const list = sends ?? [];
      if (list.length >= 5 || list.some((s) => s.created_at > since(60000))) return json({ ok: true });
      await admin.from('yenebet_email_sends').insert({ email, kind: 'password_reset' });
    }

    const { data, error } = await admin.auth.admin.generateLink({
      type: 'recovery',
      email,
      options: { redirectTo },
    });

    if (error || !data.properties?.action_link) {
      console.error('Password reset link failed:', error?.message ?? 'missing action_link');
      return json({ ok: true });
    }

    const response = await fetch('https://api.brevo.com/v3/smtp/email', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'api-key': brevoApiKey,
      },
      body: JSON.stringify({
        sender: { name: senderName, email: senderEmail },
        to: [{ email }],
        subject: 'Reset Your Password 🔒',
        htmlContent: resetPasswordHtml(data.properties.action_link),
      }),
    });

    if (!response.ok) {
      const message = await response.text();
      return json({ error: message }, response.status);
    }

    return json({ ok: true });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : 'Password reset email failed.' }, 500);
  }
});

function resetPasswordHtml(actionLink: string) {
  return `
    <div style="font-family:Arial,sans-serif;line-height:1.6;color:#16211f">
      <h2>Reset Your Password 🔒</h2>
      <p>We received a request to reset the password for your <strong>ቤትFinder</strong> account.</p>
      <p>Your password reset link is ready. Click the button below to create a new password and securely regain access to your account.</p>
      <p style="margin:24px 0;">
        <a href="${actionLink}" style="display:inline-block;background:#f59e0b;color:#111827;text-decoration:none;font-weight:700;padding:12px 24px;border-radius:10px">
          Reset Password
        </a>
      </p>
      <p><strong>For your security, this link will expire in 5 minutes.</strong></p>
      <p>If you didn't request a password reset, you can safely ignore this email. Your account will remain secure, and no changes will be made.</p>
      <p>If you need assistance or have any questions, feel free to contact our support team at <a href="mailto:betfinderr@gmail.com">betfinderr@gmail.com</a>.</p>
      <p>Thank you for choosing <strong>ቤትFinder</strong>.</p>
      <p><strong>— The ቤትFinder Team</strong></p>
    </div>
  `;
}

function requiredEnv(name: string) {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} is not configured.`);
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
