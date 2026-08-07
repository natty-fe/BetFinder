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
    const senderName = Deno.env.get('BREVO_SENDER_NAME') ?? 'BetFinder';
    if (!apiKey) return json({ error: 'BREVO_API_KEY is not configured.' }, 500);

    const body = await req.json();
    const email = String(body.email ?? '').trim();
    const type = String(body.type ?? 'welcome').trim();
    if (!email || !email.includes('@')) return json({ error: 'Valid email is required.' }, 400);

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
      const message = await response.text();
      return json({ error: message }, response.status);
    }

    return json({ ok: true });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : 'Email failed.' }, 500);
  }
});

function emailContent(type: string) {
  if (type === 'welcome') {
    return {
      subject: 'Welcome to BetFinder! 🏡',
      html: `
        <div style="font-family:Arial,sans-serif;line-height:1.6;color:#16211f">
          <h2>Welcome to BetFinder! 🏡</h2>
          <p>Thank you for joining <strong>BetFinder</strong>, your trusted platform for renting, buying, and selling properties.</p>
          <p>Your account is now active, and you're ready to explore a wide range of homes, apartments, and commercial properties. Save your favorite listings, chat securely with property owners or interested buyers, and stay updated with opportunities that match your needs.</p>
          <p>Looking for a new place? Browse verified listings and connect directly with property owners to find your next home with confidence.</p>
          <p>Planning to rent out or sell a property? You can create listings, manage your properties, and connect with potential renters and buyers—all in one place.</p>
          <p>We're excited to be part of your property journey and are committed to making your experience simple, secure, and reliable.</p>
          <p>If you have any questions or need assistance, feel free to contact our support team at <a href="mailto:betfinderr@gmail.com">betfinderr@gmail.com</a>.</p>
          <p>Welcome to the BetFinder family, and thank you for choosing us.</p>
          <p><strong>— The BetFinder Team</strong></p>
        </div>
      `,
    };
  }

  return {
    subject: 'BetFinder notification',
    html: '<p>BetFinder notification.</p>',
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
