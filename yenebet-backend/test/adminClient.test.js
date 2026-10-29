import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { test } from 'node:test';

// Signing someone in on the service-role client makes it act as that user for
// later queries (permission errors, or worse). Session calls use sessionClient().
test('no route signs a person in on the admin client', () => {
  for (const dir of ['src/routes', 'src/services', 'src/middleware']) {
    for (const file of readdirSync(dir).filter((f) => f.endsWith('.js'))) {
      const source = readFileSync(`${dir}/${file}`, 'utf8');
      assert.doesNotMatch(source, /supabaseAdmin\.auth\.(signInWithPassword|signInWithOtp|refreshSession|verifyOtp|setSession|exchangeCodeForSession)\(/, `${dir}/${file}`);
    }
  }
});
