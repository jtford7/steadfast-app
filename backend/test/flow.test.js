import assert from 'node:assert/strict';
import { after, beforeEach, test } from 'node:test';

import { admin, alertsFor, call, clearAll, closeAdmin, ingest, quietCheck, signUpAnonymous, signUpEmail } from './helpers.js';

beforeEach(clearAll);
after(closeAdmin);

/** A protected phone with one partner, the way the app sets it up. */
async function pairedPhone() {
  const owner = await signUpAnonymous();
  const device = await call('registerDevice', { platform: 'android', mode: 'adult', ownerName: 'Jacob' }, owner.token);
  const { code } = await call('createInvite', { partnerName: 'Mark' }, owner.token);
  const partner = await signUpEmail('mark@example.com');
  const accepted = await call('acceptInvite', { code: code.toLowerCase(), lockPassword: 'marks-lock-1' }, partner.token);
  assert.equal(accepted.ownerName, 'Jacob');
  return { owner, device, partner };
}

test('turning protection off alerts the partner, with a push', async () => {
  const { device, partner } = await pairedPhone();
  const res = await ingest({
    ...device,
    protectionOn: false,
    events: [{ type: 'vpn_state_changed', at: Date.now(), state: 'off', reason: 'revoked' }],
  });
  assert.equal(res.status, 200);
  assert.equal(res.body.accepted, 1);
  const alerts = await alertsFor(partner.uid);
  assert.equal(alerts.length, 1);
  assert.equal(alerts[0].kind, 'protection_off');
  assert.equal(alerts[0].title, 'Protection turned off');
  assert.match(alerts[0].body, /Jacob's phone/);
  const d = (await admin().collection('devices').doc(device.deviceId).get()).data();
  assert.equal(d.protectionOn, false);
});

test('partners see the category of a blocked site, never the domain', async () => {
  const { device, partner } = await pairedPhone();
  await ingest({ ...device, protectionOn: true, events: [{ type: 'flagged_domain', at: Date.now(), domain: 'bad.example', category: 'adult_or_malware' }] });
  const [a] = await alertsFor(partner.uid);
  assert.equal(a.kind, 'flagged');
  assert.ok(!JSON.stringify(a).includes('bad.example'));
});

test('a resent batch is not counted twice, and unknown events are dropped', async () => {
  const { device, partner } = await pairedPhone();
  const batch = {
    ...device,
    protectionOn: true,
    events: [
      { type: 'user_checkin', at: Date.now(), message: 'Please pray for me' },
      { type: 'screenshot', at: Date.now(), image: '...' },
    ],
  };
  const first = await ingest(batch);
  const second = await ingest(batch);
  assert.deepEqual([first.body.accepted, first.body.dropped], [1, 1]);
  assert.equal(second.body.accepted, 0);
  const alerts = await alertsFor(partner.uid);
  assert.equal(alerts.length, 1);
  assert.equal(alerts[0].body, 'Please pray for me');
});

test('a wrong device secret is refused', async () => {
  const { device } = await pairedPhone();
  const res = await ingest({ deviceId: device.deviceId, secret: 'nope', events: [] });
  assert.equal(res.status, 403);
});

test('a phone that stops checking in is reported once, then back online', async () => {
  const { owner, device, partner } = await pairedPhone();
  const later = Date.now() + 7 * 60 * 60 * 1000;
  assert.equal((await quietCheck(later)).alerted, 1);
  assert.equal((await quietCheck(later)).alerted, 0); // only once
  assert.equal((await admin().collection('users').doc(owner.uid).get()).get('status.quiet'), true);
  let alerts = await alertsFor(partner.uid);
  assert.deepEqual(alerts.map((a) => a.kind), ['went_quiet']);

  await ingest({ ...device, protectionOn: true, events: [] });
  alerts = await alertsFor(partner.uid);
  assert.deepEqual(alerts.map((a) => a.kind).sort(), ['back_online', 'went_quiet']);
});

test('an anonymous account cannot become a partner, and invites work once', async () => {
  const owner = await signUpAnonymous();
  await call('registerDevice', { platform: 'android', mode: 'adult', ownerName: 'Jacob' }, owner.token);
  const { code } = await call('createInvite', { partnerName: 'Mark' }, owner.token);
  const anon = await signUpAnonymous();
  await assert.rejects(call('acceptInvite', { code, lockPassword: 'marks-lock-1' }, anon.token), { status: 'PERMISSION_DENIED' });
  const partner = await signUpEmail('mark@example.com');
  await call('acceptInvite', { code, lockPassword: 'marks-lock-1' }, partner.token);
  const other = await signUpEmail('someone@example.com');
  await assert.rejects(call('acceptInvite', { code, lockPassword: 'other-lock-1' }, other.token), { status: 'NOT_FOUND' });
});

test('registering needs a signed-in user', async () => {
  await assert.rejects(call('registerDevice', { platform: 'android', mode: 'adult' }), { status: 'UNAUTHENTICATED' });
});

test('the partner sets the lock password when accepting; it replaces the temporary one', async () => {
  const owner = await signUpAnonymous();
  await call('registerDevice', { platform: 'android', mode: 'adult', ownerName: 'Jacob' }, owner.token);
  await call('setTemporaryLock', { password: 'my-temp-pass' }, owner.token);
  assert.deepEqual(await call('lockStatus', {}, owner.token), { hasLock: true, setBy: 'temporary', partnerName: null });
  assert.equal((await call('checkLock', { password: 'my-temp-pass' }, owner.token)).ok, true);

  const { code } = await call('createInvite', { partnerName: 'Mark' }, owner.token);
  const partner = await signUpEmail('mark@example.com');
  await assert.rejects(call('acceptInvite', { code, lockPassword: '123' }, partner.token), { status: 'INVALID_ARGUMENT' });
  await call('acceptInvite', { code, lockPassword: 'marks-lock-1' }, partner.token);

  assert.equal((await call('lockStatus', {}, owner.token)).setBy, 'partner');
  await assert.rejects(call('checkLock', { password: 'my-temp-pass' }, owner.token), { status: 'PERMISSION_DENIED' });
  assert.equal((await call('checkLock', { password: 'marks-lock-1' }, owner.token)).ok, true);
  // Once a partner holds the lock, the owner can't replace it.
  await assert.rejects(call('setTemporaryLock', { password: 'sneaky-pass' }, owner.token), { status: 'FAILED_PRECONDITION' });
});

test('wrong lock passwords lock checking after five tries, even for the right one', async () => {
  const owner = await signUpAnonymous();
  await call('setTemporaryLock', { password: 'my-temp-pass' }, owner.token);
  for (let i = 0; i < 4; i++) {
    await assert.rejects(call('checkLock', { password: 'guess-' + i }, owner.token), { status: 'PERMISSION_DENIED' });
  }
  await assert.rejects(call('checkLock', { password: 'guess-4' }, owner.token), { status: 'RESOURCE_EXHAUSTED' });
  await assert.rejects(call('checkLock', { password: 'my-temp-pass' }, owner.token), { status: 'RESOURCE_EXHAUSTED' });
  const lock = (await admin().collection('locks').doc(owner.uid).get()).data();
  assert.ok(!JSON.stringify(lock).includes('my-temp-pass')); // only a hash is kept
});

test('testing default: a 4-digit lock like 1234 is accepted on the emulator', async () => {
  const owner = await signUpAnonymous();
  await call('setTemporaryLock', { password: '1234' }, owner.token);
  assert.equal((await call('checkLock', { password: '1234' }, owner.token)).ok, true);
});

test('partners get a status summary without events', async () => {
  const { owner, device } = await pairedPhone();
  await ingest({ ...device, protectionOn: true, events: [{ type: 'flagged_domain', at: Date.now(), domain: 'x.example', category: 'adult_or_malware' }] });
  const u = (await admin().collection('users').doc(owner.uid).get()).data();
  assert.equal(u.status.protectionOn, true);
  assert.equal(u.status.quiet, false);
  assert.ok(!JSON.stringify(u).includes('x.example'));
});
