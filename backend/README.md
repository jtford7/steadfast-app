# Steadfast backend (Firebase)

Partner alerts: the protected phone checks in, and partners get alerts. Runs locally on the Firebase
emulators, and there's no cloud project yet.

## Run it
```
cd backend && npm install && (cd functions && npm install)
npm run emulators      # Auth :9099, Firestore :8080, Functions :5001, UI http://localhost:4000
npm test               # 23 tests: event rules, full flows, security rules
```
Needs Java 21 (`brew install openjdk@21`). The scripts point at it.

**Emulator data is kept between runs** in `backend/.emulator-data/` (git-ignored). It's saved when
the emulators exit cleanly, so stop them with Ctrl-C; closing the terminal or `kill -9` skips the
save. A phone keeps its sign-in, and without this every restart wiped the account it pointed at
(`INVALID_REFRESH_TOKEN`, see `DECISIONS.md`). To start clean, delete the folder. `npm test` always
starts empty.
The Android emulator reaches the Mac as `10.0.2.2`. For a real phone, build with
`--dart-define=BACKEND_HOST=<Mac IP>`.

## How it works
- **registerDevice** (callable, anonymous sign-in): creates `devices/{id}` and returns a secret. The
  native VPN keeps the secret and posts to **ingest** every 15 minutes and on each new event.
- **ingest** (HTTP, device secret): drops anything not on ARCHITECTURE's list, dedupes resends,
  updates `lastSeen`, and writes `alerts/*` for each partner (category only, never the domain).
- **checkQuietDevices** (every 15 min): no check-in for 6 hours means "went quiet", once, then
  "back online".
- **createInvite / acceptInvite:** 6-character code, valid 7 days, used once. The partner signs in
  with email and sets the **lock password**.
- **setTemporaryLock / lockStatus / checkLock:** scrypt hash in `locks/{owner}`, which no client can
  read. Five wrong tries lock checking for 1, 2, 3... minutes.
- Push goes through FCM once a real project exists (logged only in the emulator).

Testing default for every password and PIN: **1234** (the emulators accept 4 characters; production needs 6).

Dev helper: `node scripts/dev-partner.js pair <deviceId> [email] [lock] | invite <deviceId> [name] | alerts [email] | quiet [hours]`.

Two-device test: Android emulator = protected phone, iOS Simulator = partner (choose "I'm someone's partner", any email, the code from `invite`, lock 1234).
