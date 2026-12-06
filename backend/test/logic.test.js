import assert from 'node:assert/strict';
import { test } from 'node:test';

import { alertFor, cleanEvent, pushMessage, quietAlert } from '../functions/src/events.js';

const now = Date.UTC(2026, 8, 21, 12);

test('keeps only allowed fields and drops unknown event types', () => {
  assert.deepEqual(cleanEvent({ type: 'vpn_state_changed', at: now, state: 'off', reason: 'revoked', extra: 'x' }, now), {
    type: 'vpn_state_changed', at: now, state: 'off', reason: 'revoked',
  });
  assert.equal(cleanEvent({ type: 'browsing_history', at: now, url: 'https://example.com' }, now), null);
  assert.equal(cleanEvent({ type: 'flagged_domain', at: now, domain: 'x.com', category: 'made_up' }, now), null);
  assert.equal(cleanEvent({ type: 'user_checkin', at: now, message: '' }, now), null);
});

test('rejects events from the far past or future', () => {
  assert.equal(cleanEvent({ type: 'vpn_state_changed', at: now - 40 * 864e5, state: 'on' }, now), null);
  assert.equal(cleanEvent({ type: 'vpn_state_changed', at: now + 60 * 6e4, state: 'on' }, now), null);
});

test('partners get the category of a blocked site, never the domain', () => {
  const a = alertFor({ type: 'flagged_domain', at: now, domain: 'secret.example', category: 'adult_or_malware' }, { ownerName: 'Jacob' });
  assert.equal(a.kind, 'flagged');
  assert.ok(!JSON.stringify(a).includes('secret.example'));
  assert.match(a.body, /adult or unsafe site/);
  assert.equal(a.push, true);
});

test('family-rule blocks are recorded but do not push', () => {
  assert.equal(alertFor({ type: 'flagged_domain', at: now, domain: 'youtube.com', category: 'parent_rule' }).push, false);
});

test('owners can turn off flagged-site alerts, but not protection alerts', () => {
  const flagged = { type: 'flagged_domain', at: now, domain: 'a.example', category: 'adult_or_malware' };
  assert.equal(alertFor(flagged, { shareFlagged: false }), null);
  assert.equal(alertFor({ type: 'vpn_state_changed', at: now, state: 'off' }, { shareFlagged: false }).kind, 'protection_off');
});

test('protection off and going quiet push; turning back on does not', () => {
  assert.equal(alertFor({ type: 'vpn_state_changed', at: now, state: 'off', reason: 'stopped_unexpectedly' }, { ownerName: 'Jacob' }).push, true);
  assert.equal(alertFor({ type: 'vpn_state_changed', at: now, state: 'on' }).push, false);
  assert.match(quietAlert('Jacob').title, /Jacob's phone went quiet/);
});

test('uninstall protection turned off pushes an alert that says what it means', () => {
  const e = cleanEvent({ type: 'tamper_detected', at: now, kind: 'uninstall_protection_off' }, now);
  assert.deepEqual(e, { type: 'tamper_detected', at: now, kind: 'uninstall_protection_off' });
  const a = alertFor(e, { ownerName: 'Jacob' });
  assert.equal(a.kind, 'tamper');
  assert.equal(a.push, true);
  assert.equal(a.title, 'Uninstall protection turned off');
  assert.match(a.body, /can now be deleted from Jacob's phone/);
  // Other tamper kinds keep the general wording.
  assert.equal(alertFor({ type: 'tamper_detected', at: now, kind: 'other' }).title, 'Steadfast was tampered with');
});

test('a push carries the alert title and body, high priority on the partner alerts channel', () => {
  const alert = alertFor({ type: 'vpn_state_changed', at: now, state: 'off' }, { ownerName: 'Jacob' });
  const m = pushMessage(['t1', 't2'], alert);
  assert.deepEqual(m.tokens, ['t1', 't2']);
  assert.deepEqual(m.notification, { title: alert.title, body: alert.body });
  assert.equal(m.android.priority, 'high');
  assert.equal(m.android.notification.channelId, 'partner_alerts');
  assert.equal(JSON.stringify(m).includes('kind'), false); // nothing beyond what the partner is shown
});
