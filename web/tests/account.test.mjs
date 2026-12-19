import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { TOTP } from 'otpauth';
import { createAccount } from '../admin/account.mjs';

test('password rotation, session invalidation, pairing, replay and recovery', async () => {
  const sessions = new Map();
  let initial;
  const account = createAccount({ host: 'localhost', sessions, persist: (a) => (initial = a) });
  const password = randomUUID(),
    next = randomUUID(),
    token = randomUUID();
  await account.action('setup', { password });
  const signIn = () => sessions.set(token, Date.now() + 60000);
  signIn();
  await assert.rejects(account.action('password', { password: next, next }, token), { status: 401 });
  await assert.rejects(account.action('password', { password, next: 'short' }, token), { status: 400 });
  await account.action('password', { password, next }, token);
  assert.equal(sessions.size, 0);
  await assert.rejects(account.action('login', { password }), { status: 401 });
  const input = { password: next };
  await account.action('login', input);
  signIn();
  const { secret, image } = await account.action('enroll', input, token);
  assert.match(image, /^data:image\/png/);
  assert.equal(account.status().twoFactor, false);
  await assert.rejects(account.action('enable', { ...input, code: 'no' }, token), { status: 401 });
  const code = new TOTP({ secret }).generate();
  const { codes } = await account.action('enable', { ...input, code }, token);
  assert.equal(sessions.size, 0);
  assert(!JSON.stringify(initial).includes(codes[0]));
  const restart = createAccount({ host: 'localhost', initial, sessions, persist: (a) => (initial = a) });
  await assert.rejects(restart.action('login', input), { status: 401 });
  await assert.rejects(restart.action('login', { ...input, code }), { status: 401 });
  const recover = (i) => ({ ...input, code: codes[i] });
  await restart.action('login', recover(0));
  await assert.rejects(restart.action('login', recover(0)), { status: 401 });
  signIn();
  await restart.action('disable', recover(1), token);
  assert.equal(restart.status().twoFactor, false);
  signIn();
  await restart.action('logout-all', input, token);
  assert.equal(sessions.size, 0);
});
test('Docker keeps an edited password across restarts, rotating the bootstrap file resets it', async () => {
  let data;
  const sessions = new Map();
  const open = (bootstrap) => createAccount({ initial: data, bootstrap, sessions, persist: (a) => (data = a) });
  const password = randomUUID(),
    next = randomUUID();
  const first = open(password);
  sessions.set('test', Date.now() + 60000);
  await first.action('password', { password, next }, 'test');
  const restart = open(password);
  await assert.rejects(restart.action('login', { password }), { status: 401 });
  await restart.action('login', { password: next });
  const rotated = randomUUID();
  await open(rotated).action('login', { password: rotated });
});
