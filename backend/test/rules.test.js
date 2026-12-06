import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';

import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc } from 'firebase/firestore';

let env;

before(async () => {
  const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8080').split(':');
  env = await initializeTestEnvironment({
    projectId: 'demo-steadfast-rules',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'), host, port: Number(port) },
  });
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users/owner'), { displayName: 'Jacob', sharing: { flaggedSites: true } });
    await setDoc(doc(db, 'users/owner/partners/mark'), { name: 'Mark' });
    await setDoc(doc(db, 'devices/d1'), { ownerUid: 'owner', protectionOn: true });
    await setDoc(doc(db, 'devices/d1/events/e1'), { type: 'flagged_domain', domain: 'bad.example' });
    await setDoc(doc(db, 'deviceSecrets/d1'), { hash: 'x' });
    await setDoc(doc(db, 'locks/owner'), { hash: 'x', salt: 'y', setBy: 'partner' });
    await setDoc(doc(db, 'alerts/a1'), { recipientUid: 'mark', ownerUid: 'owner', kind: 'flagged', read: false });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();

test('a partner reads the device and their own alerts', async () => {
  await assertSucceeds(getDoc(doc(as('mark'), 'devices/d1')));
  await assertSucceeds(getDoc(doc(as('mark'), 'alerts/a1')));
  await assertSucceeds(updateDoc(doc(as('mark'), 'alerts/a1'), { read: true }));
});

test('a partner never reads raw events (they hold domains)', async () => {
  await assertFails(getDoc(doc(as('mark'), 'devices/d1/events/e1')));
  await assertSucceeds(getDoc(doc(as('owner'), 'devices/d1/events/e1')));
});

test('strangers see nothing', async () => {
  await assertFails(getDoc(doc(as('stranger'), 'devices/d1')));
  await assertFails(getDoc(doc(as('stranger'), 'alerts/a1')));
  await assertFails(getDoc(doc(as('stranger'), 'users/owner')));
});

test('nobody reads device secrets or writes alerts and devices directly', async () => {
  await assertFails(getDoc(doc(as('owner'), 'deviceSecrets/d1')));
  await assertFails(getDoc(doc(as('owner'), 'locks/owner')));
  await assertFails(getDoc(doc(as('mark'), 'locks/owner')));
  await assertFails(setDoc(doc(as('owner'), 'alerts/fake'), { recipientUid: 'mark', kind: 'protection_on' }));
  await assertFails(updateDoc(doc(as('owner'), 'devices/d1'), { protectionOn: true }));
  await assertFails(updateDoc(doc(as('mark'), 'alerts/a1'), { kind: 'changed' }));
});

test('the owner changes only their name and sharing', async () => {
  await assertSucceeds(updateDoc(doc(as('owner'), 'users/owner'), { sharing: { flaggedSites: false } }));
  await assertFails(updateDoc(doc(as('owner'), 'users/owner'), { admin: true }));
});
