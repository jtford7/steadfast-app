import { createHash, randomBytes, randomInt, scryptSync, timingSafeEqual } from 'node:crypto';
import { initializeApp } from 'firebase-admin/app';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import * as logger from 'firebase-functions/logger';
import { HttpsError, onCall, onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';

import { INVITE_ALPHABET, QUIET_MS, alertFor, backOnlineAlert, cleanEvent, pushMessage, quietAlert } from './src/events.js';

initializeApp();
const db = getFirestore();
const emulated = process.env.FUNCTIONS_EMULATOR === 'true';

const sha256 = (s) => createHash('sha256').update(s).digest('hex');

function requireAuth(request) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  return request.auth;
}

/** Everyone currently walking with [ownerUid]. */
async function partnersOf(ownerUid) {
  const snap = await db.collection('users').doc(ownerUid).collection('partners').get();
  return snap.docs.map((d) => d.id);
}

/** Writes one alert per partner, then pushes the ones marked `push`. */
async function notifyPartners(ownerUid, deviceId, alert, at = Date.now()) {
  const partners = await partnersOf(ownerUid);
  if (partners.length === 0) return 0;
  const batch = db.batch();
  const { push, ...content } = alert;
  for (const recipientUid of partners) {
    batch.set(db.collection('alerts').doc(), {
      ...content,
      recipientUid,
      ownerUid,
      deviceId,
      at: Timestamp.fromMillis(at),
      read: false,
    });
  }
  await batch.commit();
  if (push) await sendPush(partners, content);
  return partners.length;
}

// Firebase's answers that mean a token will never work again (app uninstalled, token rotated).
const DEAD_TOKEN_CODES = new Set(['messaging/registration-token-not-registered', 'messaging/invalid-registration-token']);

async function sendPush(uids, content) {
  if (emulated) {
    logger.info('push (emulator, not sent)', { uids, title: content.title });
    return;
  }
  const refs = [];
  for (const uid of uids) {
    const snap = await db.collection('users').doc(uid).collection('tokens').get();
    refs.push(...snap.docs.map((d) => d.ref));
  }
  if (refs.length === 0) return;
  const res = await getMessaging().sendEachForMulticast(pushMessage(refs.map((r) => r.id), content));
  // Forget tokens that will never work again, so they don't pile up.
  const dead = res.responses.flatMap((r, i) => (!r.success && DEAD_TOKEN_CODES.has(r.error?.code) ? [refs[i]] : []));
  await Promise.all(dead.map((ref) => ref.delete()));
  logger.info('push sent', { success: res.successCount, failure: res.failureCount, removed: dead.length });
}

/**
 * Called by the app on the protected phone after it signs in. Creates the device and returns a
 * secret the native VPN uses for check-ins (only its hash is stored).
 */
export const registerDevice = onCall(async (request) => {
  const auth = requireAuth(request);
  const { platform, mode, ownerName } = request.data ?? {};
  if (!['android', 'ios'].includes(platform) || !['adult', 'child'].includes(mode)) {
    throw new HttpsError('invalid-argument', 'platform and mode are required.');
  }
  const secret = randomBytes(32).toString('hex');
  const device = db.collection('devices').doc();
  const now = FieldValue.serverTimestamp();
  await db.runTransaction(async (tx) => {
    tx.set(device, { ownerUid: auth.uid, platform, mode, createdAt: now, lastSeen: now, protectionOn: false, quietAlerted: false });
    tx.set(db.collection('deviceSecrets').doc(device.id), { hash: sha256(secret) });
    tx.set(
      db.collection('users').doc(auth.uid),
      { displayName: typeof ownerName === 'string' && ownerName ? ownerName.slice(0, 60) : 'Your friend', sharing: { flaggedSites: true } },
      { merge: true },
    );
  });
  return { deviceId: device.id, secret };
});

/**
 * Check-in from the phone's native code: heartbeat plus any new events. Authenticated by the device
 * secret, so it works when the app itself isn't running.
 * Body: { deviceId, secret, protectionOn, events: [{ type, at, ... }] }
 */
export const ingest = onRequest(async (req, res) => {
  if (req.method !== 'POST') return res.status(405).send('POST only');
  const { deviceId, secret, protectionOn, events = [] } = req.body ?? {};
  if (typeof deviceId !== 'string' || typeof secret !== 'string' || !Array.isArray(events) || events.length > 200) {
    return res.status(400).json({ error: 'bad request' });
  }
  const [deviceSnap, secretSnap] = await db.getAll(db.collection('devices').doc(deviceId), db.collection('deviceSecrets').doc(deviceId));
  if (!deviceSnap.exists || !secretSnap.exists || secretSnap.get('hash') !== sha256(secret)) {
    return res.status(403).json({ error: 'unknown device' });
  }
  const device = deviceSnap.data();
  const owner = (await db.collection('users').doc(device.ownerUid).get()).data() ?? {};
  const ownerName = owner.displayName ?? 'Your friend';

  // Events get deterministic ids so a resend after a dropped connection isn't counted twice.
  const cleaned = events.map((e) => cleanEvent(e)).filter(Boolean);
  const refs = cleaned.map((e) => db.collection('devices').doc(deviceId).collection('events').doc(sha256(JSON.stringify(e)).slice(0, 32)));
  const existing = refs.length ? await db.getAll(...refs) : [];
  const fresh = cleaned.filter((_, i) => !existing[i].exists);

  const batch = db.batch();
  cleaned.forEach((e, i) => { if (!existing[i].exists) batch.set(refs[i], e); });
  batch.update(deviceSnap.ref, {
    lastSeen: FieldValue.serverTimestamp(),
    quietAlerted: false,
    ...(typeof protectionOn === 'boolean' ? { protectionOn } : {}),
  });
  // What partners see about the person: on/off, last check-in, quiet. Never events or domains.
  batch.set(db.collection('users').doc(device.ownerUid), {
    status: {
      protectionOn: typeof protectionOn === 'boolean' ? protectionOn : device.protectionOn ?? false,
      lastSeen: FieldValue.serverTimestamp(),
      quiet: false,
      platform: device.platform,
    },
  }, { merge: true });
  await batch.commit();

  if (device.quietAlerted) await notifyPartners(device.ownerUid, deviceId, backOnlineAlert(ownerName));
  for (const e of fresh.sort((a, b) => a.at - b.at)) {
    const alert = alertFor(e, { ownerName, shareFlagged: owner.sharing?.flaggedSites !== false });
    if (alert) await notifyPartners(device.ownerUid, deviceId, alert, e.at);
  }
  return res.json({ ok: true, accepted: fresh.length, dropped: events.length - cleaned.length });
});

/** The protected person invites a partner. Returns a short code to share. */
export const createInvite = onCall(async (request) => {
  const auth = requireAuth(request);
  const partnerName = String(request.data?.partnerName ?? '').slice(0, 60);
  const owner = (await db.collection('users').doc(auth.uid).get()).data() ?? {};
  let code = '';
  for (let i = 0; i < 6; i++) code += INVITE_ALPHABET[randomInt(INVITE_ALPHABET.length)];
  await db.collection('invites').doc(code).set({
    ownerUid: auth.uid,
    ownerName: owner.displayName ?? 'Your friend',
    partnerName,
    createdAt: FieldValue.serverTimestamp(),
    expiresAt: Timestamp.fromMillis(Date.now() + 7 * 24 * 60 * 60 * 1000),
    used: false,
  });
  return { code };
});

// ---------------------------------------------------------------------------------------------
// Lock password: set by the partner, needed on the protected phone to turn protection off, start
// over, or remove a partner. Stored only as an scrypt hash in locks/{ownerUid}, which no client can
// read; the phone asks checkLock. Until a partner accepts, a temporary password set at setup.
// ---------------------------------------------------------------------------------------------

// 6 characters in production; 4 on the emulators so testing can use 1234 everywhere.
export const LOCK_MIN_LENGTH = emulated ? 4 : 6;
const LOCK_ATTEMPTS = 5;

function hashPassword(password, salt = randomBytes(16).toString('hex')) {
  return { salt, hash: scryptSync(password, salt, 32).toString('hex') };
}

function validPassword(p) {
  return typeof p === 'string' && p.length >= LOCK_MIN_LENGTH && p.length <= 128;
}

function lockDoc(setBy, password, extra = {}) {
  return { ...hashPassword(password), setBy, failures: 0, lockedUntil: null, updatedAt: FieldValue.serverTimestamp(), ...extra };
}

/** Before a partner accepts: the owner's own temporary lock. Refused once a partner has set one. */
export const setTemporaryLock = onCall(async (request) => {
  const auth = requireAuth(request);
  if (!validPassword(request.data?.password)) {
    throw new HttpsError('invalid-argument', `Use at least ${LOCK_MIN_LENGTH} characters.`);
  }
  const ref = db.collection('locks').doc(auth.uid);
  await db.runTransaction(async (tx) => {
    const cur = await tx.get(ref);
    if (cur.exists && cur.get('setBy') === 'partner') {
      throw new HttpsError('failed-precondition', 'Your partner has set the lock password.');
    }
    tx.set(ref, lockDoc('temporary', request.data.password));
  });
  return { ok: true };
});

/** Who set the lock, for the phone's wording ("Enter the password Mark set"). */
export const lockStatus = onCall(async (request) => {
  const auth = requireAuth(request);
  const snap = await db.collection('locks').doc(auth.uid).get();
  if (!snap.exists) return { hasLock: false };
  return { hasLock: true, setBy: snap.get('setBy'), partnerName: snap.get('partnerName') ?? null };
});

/**
 * The phone checks a typed password. Five wrong tries lock checking for 1 minute, then 2, 3...
 * Answers { ok: true } or throws permission-denied (with attemptsLeft) / resource-exhausted.
 */
export const checkLock = onCall(async (request) => {
  const auth = requireAuth(request);
  const password = String(request.data?.password ?? '');
  const ref = db.collection('locks').doc(auth.uid);
  const result = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) return { ok: true, noLock: true };
    const lock = snap.data();
    const now = Date.now();
    if (lock.lockedUntil && lock.lockedUntil.toMillis() > now) {
      return { locked: true, retryInSeconds: Math.ceil((lock.lockedUntil.toMillis() - now) / 1000) };
    }
    const given = Buffer.from(hashPassword(password, lock.salt).hash, 'hex');
    if (timingSafeEqual(given, Buffer.from(lock.hash, 'hex'))) {
      tx.update(ref, { failures: 0, lockedUntil: null });
      return { ok: true };
    }
    const failures = (lock.failures ?? 0) + 1;
    const lockout = failures % LOCK_ATTEMPTS === 0;
    tx.update(ref, {
      failures,
      lockedUntil: lockout ? Timestamp.fromMillis(now + (failures / LOCK_ATTEMPTS) * 60_000) : null,
    });
    return lockout ? { locked: true, retryInSeconds: (failures / LOCK_ATTEMPTS) * 60 } : { wrong: true, attemptsLeft: LOCK_ATTEMPTS - (failures % LOCK_ATTEMPTS) };
  });
  if (result.locked) throw new HttpsError('resource-exhausted', 'Too many tries.', { retryInSeconds: result.retryInSeconds });
  if (result.wrong) throw new HttpsError('permission-denied', 'Wrong password.', { attemptsLeft: result.attemptsLeft });
  return { ok: true, noLock: result.noLock === true };
});

/** A partner (signed in with email, not anonymously) accepts an invite code. */
export const acceptInvite = onCall(async (request) => {
  const auth = requireAuth(request);
  if (auth.token.firebase?.sign_in_provider === 'anonymous') {
    throw new HttpsError('permission-denied', 'Partners sign in with email.');
  }
  const code = String(request.data?.code ?? '').trim().toUpperCase();
  const lockPassword = request.data?.lockPassword;
  if (!validPassword(lockPassword)) {
    throw new HttpsError('invalid-argument', `Choose a lock password of at least ${LOCK_MIN_LENGTH} characters.`);
  }
  const invite = db.collection('invites').doc(code);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(invite);
    const inv = snap.data();
    if (!snap.exists || inv.used || inv.expiresAt.toMillis() < Date.now()) {
      throw new HttpsError('not-found', 'That code has expired or was already used.');
    }
    if (inv.ownerUid === auth.uid) throw new HttpsError('failed-precondition', "You can't be your own partner.");
    const existing = await tx.get(db.collection('users').doc(inv.ownerUid).collection('partners'));
    const lockRef = db.collection('locks').doc(inv.ownerUid);
    const lock = await tx.get(lockRef);
    tx.set(db.collection('users').doc(inv.ownerUid).collection('partners').doc(auth.uid), {
      name: inv.partnerName || auth.token.email || 'Partner',
      email: auth.token.email ?? null,
      primary: existing.empty,
      since: FieldValue.serverTimestamp(),
    });
    tx.set(db.collection('users').doc(auth.uid).collection('watching').doc(inv.ownerUid), {
      ownerName: inv.ownerName,
      since: FieldValue.serverTimestamp(),
    });
    tx.set(db.collection('users').doc(auth.uid), { email: auth.token.email ?? null }, { merge: true });
    tx.update(invite, { used: true, usedBy: auth.uid });
    // The first partner's password replaces the temporary one. Backups don't override it.
    if (!lock.exists || lock.get('setBy') !== 'partner') {
      tx.set(lockRef, lockDoc('partner', lockPassword, { partnerUid: auth.uid, partnerName: inv.partnerName || null }));
    }
    return { ownerName: inv.ownerName };
  });
});

/** Finds phones with no check-in for QUIET_MS and tells their partners once. */
export async function runQuietCheck(now = Date.now()) {
  const cutoff = Timestamp.fromMillis(now - QUIET_MS);
  const snap = await db.collection('devices').where('quietAlerted', '==', false).where('lastSeen', '<', cutoff).get();
  for (const d of snap.docs) {
    const owner = (await db.collection('users').doc(d.get('ownerUid')).get()).data() ?? {};
    await d.ref.update({ quietAlerted: true });
    await db.collection('users').doc(d.get('ownerUid')).set({ status: { quiet: true } }, { merge: true });
    await notifyPartners(d.get('ownerUid'), d.id, quietAlert(owner.displayName), now);
  }
  return snap.size;
}

export const checkQuietDevices = onSchedule('every 15 minutes', async () => {
  const n = await runQuietCheck();
  logger.info('quiet check', { alerted: n });
});

// Emulator only: lets tests run the quiet check at a chosen time.
export const runQuietCheckForTests = emulated
  ? onRequest(async (req, res) => res.json({ alerted: await runQuietCheck(Number(req.query.now) || Date.now()) }))
  : undefined;
