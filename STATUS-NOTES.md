# Steadfast

> "Blessed is the man who remains steadfast under trial…" (James 1:12)

A low-cost Christian accountability and parental-protection app.

## Status (2026-09-21)

**Android, working on the emulator**
- On-device DNS-only VPN forwards lookups to Cloudflare for Families.
- Filter-bypass tools and filter-blocked sites are flagged. Everything else is discarded on the
  device.
- The event log records protection on/off, flagged sites, unexpected stops and check-ins.
- Screen time per app is read via usage access, and stays on the device.

**Flutter UI (blue/yellow/off-white, rainbow logo)**
- Splash, Home (protection status), "I'm struggling" reach-out, and Activity ("what your
  partner will see").

**Not yet built**
- The backend: partner invites, heartbeat, alerts.
- iOS native code. That comes in Phase 1b, after Apple enrollment.

## Layout
- `plan/`: project plan, action plan, brand notes, inspiration content, design mockups
- `build-guides/`: architecture rules, conventions, platform quirks, decisions log
- `lib/`: the Flutter app; `android/`: native Kotlin (VPN, event log, usage)

See `CLAUDE.md` for how to work in this repo.
