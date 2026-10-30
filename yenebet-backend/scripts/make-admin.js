// Staff accounts:
//   npm run make-admin -- someone@example.com              full admin (everything)
//   npm run make-admin -- someone@example.com --moderator  limited admin: system health, issues, reports and
//                                                          support between owners and renters (no people management)
//   npm run make-admin -- someone@example.com --remove     back to a normal account
import 'dotenv/config';
import { createClient } from '@supabase/supabase-js';

const [email, flag] = process.argv.slice(2);
if (!email) throw new Error('Usage: npm run make-admin -- someone@example.com [--moderator | --remove]');
const admin = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY, { auth: { persistSession: false, autoRefreshToken: false } });
const { data: profile, error } = await admin.from('profiles').select('id,full_name,role').ilike('contact_email', email.trim()).maybeSingle();
if (error) throw error;
if (!profile) throw new Error(`No account with the email ${email}.`);
const { data: auth, error: authError } = await admin.auth.admin.getUserById(profile.id);
if (authError) throw authError;
const meta = { ...(auth.user.app_metadata || {}) };
let message;
if (flag === '--remove') {
  delete meta.yb_staff;
  const { error: e1 } = await admin.from('profiles').update({ role: profile.role === 'admin' ? 'owner' : profile.role, roles: ['renter', 'seller'] }).eq('id', profile.id); if (e1) throw e1;
  message = 'is no longer staff';
} else if (flag === '--moderator') {
  meta.yb_staff = 'moderator';
  // staff never use owner mode: they browse as renters
  const { error: e1 } = await admin.from('profiles').update({ role: profile.role === 'admin' ? 'customer' : profile.role, active_role: 'renter' }).eq('id', profile.id); if (e1) throw e1;
  message = 'is now a moderator (limited admin)';
} else {
  delete meta.yb_staff;
  // admins are admin only: no owner mode (they browse as renters)
  const { error: e1 } = await admin.from('profiles').update({ role: 'admin', roles: ['renter'], active_role: 'renter' }).eq('id', profile.id); if (e1) throw e1;
  message = 'is now an admin';
}
const { error: e2 } = await admin.auth.admin.updateUserById(profile.id, { app_metadata: meta }); if (e2) throw e2;
process.stdout.write(`${profile.full_name || email} ${message}. Sign out and in again to see the change.\n`);
