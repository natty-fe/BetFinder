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
    const apiKey = Deno.env.get('BREVO_API_KEY');
    const senderEmail = Deno.env.get('BREVO_SENDER_EMAIL') ?? 'betfinderr@gmail.com';
    const senderName = Deno.env.get('BREVO_SENDER_NAME') ?? 'ቤትFinder';
    if (!apiKey) return json({ error: 'BREVO_API_KEY is not configured.' }, 500);

    // only a signed-in person, and only to their own address: this is not an open mail relay
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
    const authHeader = req.headers.get('Authorization') ?? '';
    const userClient = createClient(supabaseUrl, anonKey, { global: { headers: { Authorization: authHeader } }, auth: { autoRefreshToken: false, persistSession: false } });
    const { data: auth, error: authError } = await userClient.auth.getUser();
    if (authError || !auth.user?.email) return json({ error: 'Sign in first.' }, 401);

    const body = await req.json();
    const email = String(body.email ?? auth.user.email).trim().toLowerCase();
    const type = String(body.type ?? 'welcome').trim();
    if (email !== auth.user.email.toLowerCase()) return json({ error: 'You can only send this to your own email.' }, 403);
    if (type !== 'welcome') return json({ error: 'Unknown email type.' }, 400);

    const content = emailContent(type);
    const response = await fetch('https://api.brevo.com/v3/smtp/email', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'api-key': apiKey,
      },
      body: JSON.stringify({
        sender: { name: senderName, email: senderEmail },
        to: [{ email }],
        subject: content.subject,
        htmlContent: content.html,
      }),
    });

    if (!response.ok) {
      console.error('Brevo send failed', response.status, (await response.text()).slice(0, 300));
      return json({ error: 'Email failed.' }, 502);
    }

    return json({ ok: true });
  } catch (error) {
    console.error('send-auth-email failed', error instanceof Error ? error.message : error);
    return json({ error: 'Email failed.' }, 500);
  }
});

function emailContent(type: string) {
  if (type === 'welcome') {
    return {
      subject: 'Welcome to ቤትFinder! 🏡',
      html: `
        <div style="font-family:Arial,sans-serif;line-height:1.6;color:#16211f">
          <h2>Welcome to ቤትFinder! 🏡</h2>
          <p>Thank you for joining <strong>ቤትFinder</strong>, your trusted platform for renting, buying, and selling properties.</p>
          <p>Your account is now active, and you're ready to explore a wide range of homes, apartments, and commercial properties. Save your favorite listings, chat securely with property owners or interested buyers, and stay updated with opportunities that match your needs.</p>
          <p>Looking for a new place? Browse verified listings and connect directly with property owners to find your next home with confidence.</p>
          <p>Planning to rent out or sell a property? You can create listings, manage your properties, and connect with potential renters and buyers—all in one place.</p>
          <p>We're excited to be part of your property journey and are committed to making your experience simple, secure, and reliable.</p>
          <p>If you have any questions or need assistance, feel free to contact our support team at <a href="mailto:betfinderr@gmail.com">betfinderr@gmail.com</a>.</p>
          <p>Welcome to the ቤትFinder family, and thank you for choosing us.</p>
          <p><strong>— The ቤትFinder Team</strong></p>
        </div>
      `,
    };
  }

  return {
    subject: 'ቤትFinder notification',
    html: '<p>ቤትFinder notification.</p>',
  };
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
