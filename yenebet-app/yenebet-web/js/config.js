/* Yenebet runtime settings. Edit this file, not the app code. */
window.YB_CONFIG = {
  apiBase: '',            /* backend URL, e.g. 'https://api.yenebet.com/v1'. Empty = demo mode (browser storage + sample data). */
  timeoutMs: 15000,
  saveDebounceMs: 600,
  demoMode: false,        /* true = show the sign-up code on screen and fake ID checks. For local testing only, never in production. */
  requireVerification: true, /* sign-up must verify the email address with a code. Always enforced when apiBase is set (the server answers 422 code_not_verified otherwise). In demo mode it only applies when demoMode is true. */
  aiViaBackend: true,     /* live mode: the AI assistant calls POST /ai/chat on your backend. No Gemini key in the browser. */
  pollMs: 15000           /* live mode: how often chat checks for new messages */
};
