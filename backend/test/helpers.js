import { deleteApp, getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

export const PROJECT = 'demo-steadfast';
const FN = `http://127.0.0.1:5001/${PROJECT}/us-central1`;
const AUTH = `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST ?? '127.0.0.1:9099'}`;
const FS = `http://${process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8080'}`;

export function admin() {
  const app = getApps()[0] ?? initializeApp({ projectId: PROJECT });
  return getFirestore(app);
}

export async function closeAdmin() {
  await Promise.all(getApps().map(deleteApp));
}

export async function clearAll() {
  await fetch(`${FS}/emulator/v1/projects/${PROJECT}/databases/(default)/documents`, { method: 'DELETE' });
  await fetch(`${AUTH}/emulator/v1/projects/${PROJECT}/accounts`, { method: 'DELETE' });
}

async function signUp(body) {
  const r = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake`, {
    method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ ...body, returnSecureToken: true }),
  });
  const j = await r.json();
  if (!j.idToken) throw new Error(`sign up failed: ${JSON.stringify(j)}`);
  return { uid: j.localId, token: j.idToken };
}

export const signUpAnonymous = () => signUp({});
export const signUpEmail = (email) => signUp({ email, password: 'test-password-123' });

/** Calls a callable function; resolves to `result`, or rejects with the function's error status. */
export async function call(name, data, token) {
  const r = await fetch(`${FN}/${name}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify({ data }),
  });
  const j = await r.json();
  if (j.error) throw Object.assign(new Error(j.error.message), { status: j.error.status });
  return j.result;
}

export async function ingest(body) {
  const r = await fetch(`${FN}/ingest`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  return { status: r.status, body: await r.json() };
}

export async function quietCheck(now) {
  return (await fetch(`${FN}/runQuietCheckForTests?now=${now}`)).json();
}

export async function alertsFor(uid) {
  const snap = await admin().collection('alerts').where('recipientUid', '==', uid).get();
  return snap.docs.map((d) => d.data()).sort((a, b) => a.at.toMillis() - b.at.toMillis());
}
