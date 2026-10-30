// Give (or take away) admin rights: npm run make-admin -- someone@example.com [--remove]
import 'dotenv/config';
import { createClient } from '@supabase/supabase-js';

const [email, flag] = process.argv.slice(2);
if (!email) throw new Error('Usage: npm run make-admin -- someone@example.com [--remove]');
const admin = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY, { auth: { persistSession: false, autoRefreshToken: false } });
const { data: profile, error } = await admin.from('profiles').select('id,full_name,role').ilike('contact_email', email.trim()).maybeSingle();
if (error) throw error;
if (!profile) throw new Error(`No account with the email ${email}.`);
const role = flag === '--remove' ? 'owner' : 'admin';
// admins are admin only: no owner mode (they browse as renters)
const { error: updateError } = await admin.from('profiles').update(role === 'admin' ? { role, roles: ['renter'], active_role: 'renter' } : { role, roles: ['renter', 'seller'] }).eq('id', profile.id);
if (updateError) throw updateError;
process.stdout.write(`${profile.full_name || email} is now ${role === 'admin' ? 'an admin' : 'no longer an admin'}. Sign out and in again to see the change.\n`);
