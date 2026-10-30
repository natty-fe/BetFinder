import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { test } from 'node:test';

import { passwordResetEmail, SUPPORT_EMAIL, telegramWelcomeCaption, verificationEmail, WELCOME_IMAGE, welcomeEmail } from '../src/services/emails.js';

test('the welcome email has a photo, explains the service and says what to do when something goes wrong', () => {
  const { subject, html } = welcomeEmail('Abebe Kebede');
  assert.match(subject, /Welcome/);
  assert.ok(html.includes(`src="${WELCOME_IMAGE}"`));
  assert.match(html, /Welcome to Yenebet, Abebe!/);
  assert.match(html, /What you can do/);
  assert.match(html, /If something goes wrong/);
  assert.ok(html.includes(SUPPORT_EMAIL));
});

test('only Google sign-ups are told to remember their phone number and password', () => {
  assert.match(welcomeEmail('Abebe', { viaGoogle: true }).html, /Just tap Continue with Google/);
  assert.doesNotMatch(welcomeEmail('Abebe').html, /Continue with Google/);
});

test('the welcome photo is the coffee ceremony image and exists on the site', () => {
  assert.ok(WELCOME_IMAGE.endsWith('/assets/img/8198f3cdc9.jpg'));
  assert.ok(existsSync(new URL('../../yenebet-app/yenebet-web/assets/img/8198f3cdc9.jpg', import.meta.url)));
});

test('a name cannot inject markup into an email', () => {
  const { html } = welcomeEmail('<img/src=x>');
  assert.ok(!html.includes('<img/src=x>'));
  assert.ok(html.includes('&lt;img/src=x&gt;'));
});

test('a missing name still reads naturally', () => {
  assert.match(welcomeEmail('').html, /Welcome to Yenebet, there!/);
});

test('the verification email shows the code and its expiry', () => {
  const { subject, html } = verificationEmail('123456');
  assert.match(subject, /123456/);
  assert.ok(html.includes('>123456<'));
  assert.match(html, /10 minutes/);
});

test('the reset email keeps the link valid inside HTML', () => {
  const { html } = passwordResetEmail('https://example.test/verify?token=a&type=recovery');
  assert.ok(html.includes('href="https://example.test/verify?token=a&amp;type=recovery"'));
  assert.match(html, /Did not ask for this\?/);
});

test('the Telegram welcome fits in a photo caption', () => {
  const caption = telegramWelcomeCaption('A'.repeat(120));
  assert.ok(caption.length <= 1024, `caption is ${caption.length} characters`);
  assert.match(caption, /If something goes wrong/);
});
