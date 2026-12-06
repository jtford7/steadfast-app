# Steadfast

> "Blessed is the man who remains steadfast under trial…" (James 1:12)

A low-cost Christian accountability and parental-protection app, built in Flutter.

**Live web preview:** https://steadfast-app.jtford727.workers.dev

## What it does

- **Android:** an on-device, DNS-only VPN sends lookups to Cloudflare for Families. Filter-bypass tools and blocked sites get flagged, and all other traffic is discarded on the device.
- **iOS:** the same DNS-only protection, built as a Packet Tunnel extension.
- **Event log:** records protection turning on or off, flagged sites, unexpected stops and check-ins. Per-app screen time stays on the device.
- **Accountability partners:** invites, check-ins, an "I'm struggling" reach-out, and push alerts, all through a Firebase backend.

`STATUS-NOTES.md`, `plan/` and `build-guides/` cover status, plans, architecture and decisions.

## Tech stack

- Flutter / Dart, with native Kotlin (Android) and Swift (iOS)
- Firebase: Auth, Firestore, Cloud Functions and Cloud Messaging
- Cloudflare Workers for the web preview

## Run it

```bash
flutter pub get
flutter run                     # Android emulator or device
cd backend && npm install && (cd functions && npm install)
npm run emulators               # local Firebase emulators (needs Java 21)
npm test
```

## How AI was used

AI coding agents (Claude Code) built it, working from the instructions in `CLAUDE.md`, `AGENTS.md` and `build-guides/`. Jacob made the product decisions and tested on real devices.
