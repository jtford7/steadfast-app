# iOS: from simulated to real protection

Until Apple enrollment, iPhone runs **simulated protection** (debug builds only: Settings →
Developer → Simulate protection). It filters nothing. It exists so every screen can be tried on
iOS. This file is the checklist for replacing it with the real thing (Phase 1b).

## Before you can start (can't be skipped)
1. **D-U-N-S number** for the publishing entity (free; can take weeks).
2. **Apple Developer Program as an organization**, $99/yr. Apple only accepts VPN-type apps from
   organizations (PLATFORM-QUIRKS I-11), and a free Personal Team can't use Family Controls or
   Network Extension (I-16).
3. **Request the Family Controls distribution entitlement** the same day (App Store release
   waits on Apple's approval). The *development* entitlement works as soon as you're enrolled.
4. **A real iPhone.** Network Extension doesn't run in the Simulator (T-2).

## Build steps once enrolled
1. Xcode → Runner target → Signing & Capabilities: set the team; add **Family Controls**,
   **Network Extensions (Packet Tunnel)** and an **App Group** shared with the extension.
2. Add a **Network Extension target** (Packet Tunnel Provider). Port the Android VPN logic
   (`android/.../vpn` and `dns/`):
   - DNS-only tunnel
   - DoH to 1.1.1.3 / 1.0.0.3, failing closed
   - SafeSearch rewrite
   - parent rules
   - flag-only logging (A-14, A-15)

   The event log goes in the App Group container.
3. **FamilyControls:** `AuthorizationCenter.shared.requestAuthorization(for: .individual)` in adult
   mode, `.child` in child mode (needs Family Sharing, and makes Steadfast undeletable without the
   parent).
4. **ManagedSettings:** web content filter (adult), app shields from the parent's rules, and
   `denyAppRemoval` in child mode.
5. **DeviceActivity** monitor extension for bedtime, school time and daily limits.
6. Implement the `steadfast/protection` channel in `ios/Runner/AppDelegate.swift` with the same
   methods as `MainActivity.kt`:
   - `getStatus`, `startProtection`, `stopProtection`
   - `recentEvents`, `logCheckin`
   - `usageToday` (likely unavailable, see I-3)
   - `setBlockedDomains`

   Once the real channel answers, the simulator is simply left off.
7. Test on the iPhone, following CONVENTIONS: every Screen Time call is proven on device before
   it's trusted.
