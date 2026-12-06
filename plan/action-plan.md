# Steadfast — Action Plan

_What happens next, in order. Check items off as you go and add the date._
_Business structure and final pricing are intentionally **not** on this list yet._

---

## Phase 0: Set up (one sitting, $0)

- [x] 2026-09-21: Create the Steadfast repo (`/Users/jacob/Documents/Projects/steadfast-app`). On 2026-09-21 the plan moved here from the Digital Blind Spots repo, so this repo now holds both the plan and the code. Keep code out of this
      business repo. This folder holds the plan, not the source.
- [x] 2026-09-21: Copy `build-guides/` into the root of that repo. Tell Claude / ChatGPT to read them at
      the start of every session.
- [x] 2026-09-21: Install Flutter, JDK 17, Android Studio + SDK 36 and the `steadfast_pixel` emulator. Android toolchain is clean.
- [x] 2026-09-29 (found installed): Install Xcode from the Mac App Store (needed before Phase 1b). CocoaPods
      isn't installed; the project has Swift Package Manager folders, so Flutter may not need it. Confirm in Phase 1b.
- [x] 2026-10-09: D-U-N-S number received (reported by Jacob). Apple organization enrollment
      remains pending; the publishing entity is still subject to S-01.

> **Enrollment timing (decided 2026-09-21):** Jacob will hold off on the $99 Apple Developer
> Program until the app is otherwise working. So the build order is **Android first, iOS
> last.** Android, the backend, the dashboard, and the Flutter UI can all be built and tested on
> real devices for $0.

## Phase 1: Prove the risky parts on Android + build the backend ($0)

- [ ] **Android spike.** Write a bare Kotlin app that:
  - [x] 2026-09-21: reads per-app usage via UsageStatsManager (built; needs the user to grant access)
  - [x] 2026-09-21: runs a local VpnService forcing DNS through the family filter
  - [x] 2026-09-21: checks each domain against the flag list on the device, keeps flagged ones only, and discards the rest
  - [x] 2026-09-21: logs the VPN being switched off (revoked in Settings, stopped, or killed)
  - [x] 2026-09-29: device admin to catch uninstall attempts (verified on the emulator, A-3)
  - [ ] test on a real Android phone: live 0.0.0.0 flagging (A-8), Private DNS bypass (A-6), Always-on VPN (A-7)
- [x] 2026-09-21: Pick the filtering DNS provider: Cloudflare for Families (see `DECISIONS.md`).
- [x] 2026-09-21 (local emulators): Backend on Firebase: accounts, devices, partner links, event log, heartbeat, partner lock password. Next: partner screens, push, a real project.
- [x] 2026-09-21 (v0.4 screens: onboarding with three modes, adult tabs, child home and requests, parent controls, safety, weekly summary, verses): Flutter UI in the Steadfast theme (`brand-notes.md`). It runs in the iOS Simulator for free,
      so the screens can be built before enrollment.

## Phase 1b: iOS (enroll when this phase starts)

- [ ] Enroll in the Apple Developer Program ($99/yr) **as an organization** (the publishing entity from S-01, default Digital Blind Spots LLC,
      using the D-U-N-S number). Apple only accepts VPN-type apps from organization accounts.
- [ ] Request the Family Controls **distribution** entitlement the same day. Apple approves it on
      its own timeline, and it blocks App Store release.
- [ ] **iOS spike.** Write a bare Swift app that:
  - [ ] requests FamilyControls authorization (`.individual`)
  - [ ] turns on the adult-content web filter via ManagedSettings
  - [ ] detects when authorization is revoked
  - [ ] runs an on-device VPN extension using the same flag-list logic as Android
  - [ ] detects the VPN being switched off in Settings
  - [ ] tests whether iCloud Private Relay or browser secure-DNS hides domains from the VPN
  - [ ] tests whether a configuration profile's removal passcode holds on an unsupervised iPhone
  - [ ] **answers the key question: what usage data, if any, can leave the device?**
        Write the answer in `PLATFORM-QUIRKS.md`.
- [ ] Decide S-06 (self-accountability or parental first on iOS) based on the spike.

## Phase 2: Minimum lovable version

- [x] 2026-09-21: Flutter app shell: onboarding, sign-in, "invite your accountability partner," settings.
- [x] 2026-09-21 (Kotlin): Wire the Kotlin spike into Flutter via platform channels. The Swift side
      waits on Phase 1b; debug builds use simulated protection in the meantime.
- [x] 2026-09-21 (local emulators): Backend: accounts, devices, partner links, event log, heartbeat.
- [x] 2026-09-22: Partner screens: join by code, set the lock password, alerts and people.
- [x] 2026-09-21: Alerts: "protection turned off" and "device went silent" reach the partner's
      alert list right away. They still need push to arrive when the app is closed.
- [ ] FCM push, so an alert reaches the partner without opening the app.
- [ ] A real Firebase project and a deploy. Everything so far runs on the local emulators.
- [ ] Real email-link sign-in (needs the hosted project and app-link setup). On the emulators,
      debug builds read the link back from the Auth emulator instead.
- [ ] Fix the People tab coming up empty right after accepting an invite, until the app reopens.
      2026-10-10: fix written (held listeners, pull-to-refresh, loading vs. empty). Confirm on a device.
- [ ] Weekly digest email to the partner.
- [ ] Simple web dashboard where the partner or parent logs in and sees events and counts.
- [x] 2026-09-21: Encouragement carousel on the loading and home screens (from `inspiration-content.md`).
- [ ] Privacy policy draft: what we collect (events and counts) and what we never collect
      (screens, browsing content).

## Phase 3: Private pilot

- [ ] Install on your own devices first. Live with it for a week.
- [ ] Try to break it: delete the app, turn off the VPN/DNS, revoke Screen Time, use
      incognito. Log every bypass in `PLATFORM-QUIRKS.md`.
- [ ] Recruit a small circle of friends as a mix of users, partners, and parents.
      Distribute via TestFlight (iOS) and internal testing (Play Console).
- [ ] Track the real per-user hosting cost. That number replaces the estimate in the plan.
- [ ] Short feedback check-in with each tester: Did it help? Did your partner actually act
      on alerts? What felt invasive, and what felt too thin?

## Phase 4: Decide, then go wider

Only after the pilot:

- [ ] Resolve S-01 (legal home: DBS LLC vs. Turn Two Ministries) and S-02 (donations).
- [ ] Set user pricing (S-04) from real costs.
- [ ] Settle the translation (S-05) and finalize in-app scripture text.
- [ ] Submit to the App Store and Google Play.
- [ ] Build a one-page site with the carousel and a church or family-group invite angle.

---

## Next single action

**Test on a real Android phone: live 0.0.0.0 flagging (A-8), Private DNS bypass (A-6) and
Always-on VPN (A-7).** These are the last unknowns that could still change the design, and none of
them can be proven on the emulator. The pilot can't start until they're answered.

Two things worth doing first, because they're short or because the clock is long:

1. **D-U-N-S number received 2026-10-09.** This prerequisite is complete. Apple organization
   enrollment still waits until Phase 1b, per the enrollment timing decision above.
2. Install Xcode and CocoaPods, so Phase 1b isn't waiting on a download.

After the phone testing: FCM push and a real Firebase project, so alerts arrive when the
partner's app is closed.
