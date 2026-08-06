import { createClient } from '@supabase/supabase-js';
import { env } from './env.js';

// Server-side client using the service_role key: bypasses RLS entirely.
// This is what lets handlers do things a normal user's client-side
// Supabase client never could, like updating another user's `role`.
//
// Import this only in handlers that genuinely need elevated privilege.
// Anything that could instead be done as the calling user, respecting
// their own RLS policies, should be — see the architecture note on why
// this backend exists at all (most operations skip it entirely).
export const supabaseAdmin = createClient(env.SUPABASE_URL, env.SUPABASE_SERVICE_ROLE_KEY, {
  auth: {
    autoRefreshToken: false,
    persistSession: false,
  },
});
