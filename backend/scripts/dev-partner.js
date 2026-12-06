// Developer tool for the local emulators: acts as a partner for a registered phone.
//   node scripts/dev-partner.js pair <deviceId> [email] [lockPassword]
//                                                   create an invite and accept it (default lock: 1234)
//   node scripts/dev-partner.js invite <deviceId> [partnerName]  print a new invite code
//   node scripts/dev-partner.js alerts [email]            list that partner's alerts
//   node scripts/dev-partner.js quiet [hoursFromNow]       run the "went quiet" check at a future time
import { initializeApp } from 'firebase-admin/app';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';

process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
const PROJECT = 'demo-steadfast';
const AUTH = 'http://127.0.0.1:9099';
const FN = `http://127.0.0.1:5001/${PROJECT}/us-central1`;
const db = getFirestore(initializeApp({ projectId: PROJECT }));

async function partnerToken(email) {
  const body = (path) => fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/${path}?key=fake`, {
    method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ email, password: 'dev-password-123', returnSecureToken: true }),
  }).then((r) => r.json());
  const signedIn = await body('accounts:signInWithPassword');
  const j = signedIn.idToken ? signedIn : await body('accounts:signUp');
  return { uid: j.localId, token: j.idToken };
}

const [cmd, arg, arg2, arg3] = process.argv.slice(2);
if (cmd === 'pair') {
  const device = (await db.collection('devices').doc(arg).get()).data();
  if (!device) throw new Error(`No device ${arg}`);
  const owner = (await db.collection('users').doc(device.ownerUid).get()).data();
  const code = 'DEV' + Math.random().toString(36).slice(2, 5).toUpperCase();
  await db.collection('invites').doc(code).set({
    ownerUid: device.ownerUid, ownerName: owner.displayName, partnerName: 'Mark',
    createdAt: FieldValue.serverTimestamp(), expiresAt: Timestamp.fromMillis(Date.now() + 864e5), used: false,
  });
  const partner = await partnerToken(arg2 ?? 'mark@example.com');
  const r = await fetch(`${FN}/acceptInvite`, {
    method: 'POST', headers: { 'content-type': 'application/json', authorization: `Bearer ${partner.token}` },
    body: JSON.stringify({ data: { code, lockPassword: arg3 ?? '1234' } }),
  }).then((x) => x.json());
  console.log(r.error ? r.error : `Paired: ${arg2 ?? 'mark@example.com'} now walks with ${r.result.ownerName} (code ${code})`);
} else if (cmd === 'invite') {
  // Prints a fresh invite code for a registered phone, to type into a partner's app.
  const device = (await db.collection('devices').doc(arg).get()).data();
  if (!device) throw new Error(`No device ${arg}`);
  const owner = (await db.collection('users').doc(device.ownerUid).get()).data();
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  let code = '';
  for (let i = 0; i < 6; i++) code += alphabet[Math.floor(Math.random() * alphabet.length)];
  await db.collection('invites').doc(code).set({
    ownerUid: device.ownerUid, ownerName: owner.displayName, partnerName: arg2 ?? 'Mark',
    createdAt: FieldValue.serverTimestamp(), expiresAt: Timestamp.fromMillis(Date.now() + 7 * 864e5), used: false,
  });
  console.log(code);
} else if (cmd === 'alerts') {
  // Look the partner up by email: they may have signed in with an email link (no password).
  const email = arg ?? 'mark@example.com';
  const users = await db.collection('users').where('email', '==', email).limit(1).get();
  const uid = users.empty ? (await partnerToken(email)).uid : users.docs[0].id;
  const snap = await db.collection('alerts').where('recipientUid', '==', uid).get();
  const rows = snap.docs.map((d) => d.data()).sort((a, b) => a.at.toMillis() - b.at.toMillis());
  for (const a of rows) console.log(`${a.at.toDate().toLocaleTimeString()}  ${a.kind.padEnd(15)} ${a.title} | ${a.body}`);
  if (!rows.length) console.log('No alerts yet.');
} else if (cmd === 'quiet') {
  const at = Date.now() + Number(arg ?? 7) * 36e5;
  console.log(await fetch(`${FN}/runQuietCheckForTests?now=${at}`).then((r) => r.json()));
} else {
  console.log('usage: pair <deviceId> [email] [lock] | invite <deviceId> [name] | alerts [email] | quiet [hours]');
}
process.exit(0);
