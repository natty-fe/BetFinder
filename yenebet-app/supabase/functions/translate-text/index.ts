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
    const text = String(body.text ?? '').trim();
    const targetLanguage = String(body.targetLanguage ?? '').trim().toLowerCase();
    const sourceLanguage = String(body.sourceLanguage ?? 'auto').trim().toLowerCase();

    if (!text) return json({ error: 'Missing text.' }, 400);
    if (!['en', 'am'].includes(targetLanguage)) {
      return json({ error: 'targetLanguage must be en or am.' }, 400);
    }

    const translatedText = await translateWithProvider({
      text,
      sourceLanguage,
      targetLanguage,
    });

    return json({ translatedText });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : 'Translation failed.' }, 500);
  }
});

async function translateWithProvider({
  text,
  sourceLanguage,
  targetLanguage,
}: {
  text: string;
  sourceLanguage: string;
  targetLanguage: string;
}) {
  const libreTranslateUrl = Deno.env.get('LIBRETRANSLATE_URL');
  if (libreTranslateUrl) {
    const response = await fetch(`${libreTranslateUrl.replace(/\/$/, '')}/translate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        q: text,
        source: sourceLanguage === 'auto' ? 'auto' : sourceLanguage,
        target: targetLanguage,
        format: 'text',
        api_key: Deno.env.get('LIBRETRANSLATE_API_KEY') ?? undefined,
      }),
    });
    if (!response.ok) throw new Error('LibreTranslate request failed.');
    const data = await response.json();
    return String(data.translatedText ?? text);
  }

  const langpair = `${sourceLanguage === 'auto' ? (targetLanguage === 'en' ? 'am' : 'en') : sourceLanguage}|${targetLanguage}`;
  const url = new URL('https://api.mymemory.translated.net/get');
  url.searchParams.set('q', text);
  url.searchParams.set('langpair', langpair);

  const response = await fetch(url);
  if (!response.ok) throw new Error('Translation provider request failed.');
  const data = await response.json();
  return String(data.responseData?.translatedText ?? text);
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
