import assert from 'node:assert/strict';
import test from 'node:test';

process.env.SUPABASE_URL ||= 'https://example.supabase.co';
process.env.SUPABASE_SERVICE_ROLE_KEY ||= 'test-service-role-key';
const { catalogText, checkQuery, parsePlan } = await import('../src/services/staffData.js');

test('admins can read private chats and Fayda numbers, moderators cannot', () => {
  assert.ok(checkQuery({ table: 'yenebet_chat_messages' }, true));
  assert.ok(checkQuery({ table: 'yenebet_verifications', select: ['fayda'] }, true));
  assert.equal(checkQuery({ table: 'yenebet_chat_messages' }, false), null);
  assert.equal(checkQuery({ table: 'yenebet_verifications' }, false), null);
  assert.equal(checkQuery({ table: 'yenebet_incidents' }, false), null);
  assert.equal(checkQuery({ table: 'yenebet_admin_actions' }, false), null);
});

test('login codes and tokens are never readable, not even by admins', () => {
  for (const table of ['yenebet_verification_codes', 'notification_action_tokens', 'yenebet_telegram_challenges', 'device_tokens']) {
    assert.equal(checkQuery({ table }, true), null, table);
  }
  assert.ok(!checkQuery({ table: 'yenebet_verifications' }, true).select.includes('files'));
  assert.ok(!catalogText(true).includes('code_hash'));
});

test('moderators do not get hidden columns and cannot filter on them', () => {
  const q = checkQuery({ table: 'profiles' }, false);
  assert.ok(!q.select.includes('latitude') && !q.select.includes('father_name'));
  assert.ok(q.select.includes('phone_number')); // shown masked
  assert.equal(checkQuery({ table: 'profiles', where: [['father_name', 'ilike', 'a']] }, false), null);
  assert.ok(!checkQuery({ table: 'yenebet_chat_threads' }, false).select.includes('last_message'));
});

test('unknown tables, columns and operators are refused; limits are capped', () => {
  assert.equal(checkQuery({ table: 'auth.users' }, true), null);
  assert.equal(checkQuery({ table: 'profiles', where: [['id', 'or', 'x']] }, true), null);
  assert.equal(checkQuery({ table: 'profiles', where: [['nope', 'eq', 'x']] }, true), null);
  assert.equal(checkQuery({ table: 'profiles', where: [['role', 'is', 'admin']] }, true), null);
  assert.equal(checkQuery({ table: 'profiles', limit: 5000 }, true).limit, 50);
  assert.deepEqual(checkQuery({ table: 'profiles', select: ['full_name', 'password'] }, true).select, ['full_name']);
});

test('the plan is read from the model reply, junk gives no reads', () => {
  assert.equal(parsePlan('Sure! {"queries":[{"table":"profiles"}]}').length, 1);
  assert.deepEqual(parsePlan('no json here'), []);
  assert.deepEqual(parsePlan('{"queries": "all"}'), []);
  assert.equal(parsePlan(JSON.stringify({ queries: Array(10).fill({ table: 'profiles' }) })).length, 6);
});
