# DECISIONS — the running log

Newest at the bottom. Each entry covers what was decided, why, and what it rules out. If you
switch AI tools or come back after a break, read this first.

---

## 2026-09-20 — Architecture: hybrid lightweight, not screenshot + AI vision
Platform controls plus filtering DNS plus integrity-based accountability.
**Why:** screenshot scanning is expensive per user and stores sensitive imagery. Affordability
is the mission.
**Rules out:** capturing or analyzing screen content.

## 2026-09-20 — Stack: Flutter shell + native Swift (iOS) + native Kotlin (Android)
**Why:** one codebase for the UI, with native code only where the platform requires it
(Screen Time only works from Swift).
**Rules out:** a pure-Flutter solution for device controls.

## 2026-09-20 — Name: Steadfast (James 1:12)

## 2026-09-20 — Legal home deferred
Default publisher during R&D is Digital Blind Spots LLC. Turn Two Ministries or a new entity are
still options (S-01).

## 2026-09-21 — iOS monitoring: Screen Time + on-device VPN, no MDM, flagged sites only
**Decided:** no MDM for v1. Use Screen Time APIs (control, and detecting when protection is
removed) plus an on-device VPN extension that logs the domains the phone connects to, so the
iOS report can show flagged sites. MDM is held back for a possible later family-lock tier.
See PLATFORM-QUIRKS I-9 to I-15.
**Partner visibility:** flagged domains only (adult sites, and tools for getting around filters). Every other domain
is checked on the device and thrown away, never uploaded. This is more private and still catches what
matters.
**Why:** it's the only route that gives iOS partners real signal without asking families to wipe
and supervise their phones.
**Rules out:** MDM and device supervision in v1, and uploading full browsing history.
**Requires:** Apple Developer enrollment as an **organization** (the publishing entity, default Digital Blind Spots LLC), which
needs a D-U-N-S number.

## 2026-09-21 — Build order: Android first, iOS last
Apple Developer enrollment ($99/yr, organization) waits until the app otherwise works.
**Why:** don't spend on Apple until there's a working product.
**Consequence:** the iOS Screen Time and VPN code can't be tested on a real iPhone before
enrollment (PLATFORM-QUIRKS I-16). Android, the backend, the dashboard, and the Flutter UI come
first, all at $0. The D-U-N-S number is requested early because it's free and slow. The LLC's
EIN doesn't replace it.

## 2026-09-21 — Filtering DNS: Cloudflare for Families (1.1.1.3)
Free; blocks malware and adult content; answers blocked names with 0.0.0.0, so the VPN can flag
them without keeping its own adult-site list. Filter-bypass hosts (public DNS-over-HTTPS
endpoints) are the only on-device list (`FlagList.kt`).
**Revisit if:** we need configurable categories per family (then look at NextDNS/CleanBrowsing).

## 2026-09-21 — App code lives in its own repo
`/Users/jacob/Documents/Projects/steadfast-app` (Flutter, bundle id `com.digitalblindspots.steadfast`).
Its `build-guides/` copy is the one that gets updated during coding.

## 2026-09-21 — Steadfast is an independent project
The plan, brand notes, inspiration content and mockups moved out of the Digital Blind Spots
repo into `plan/` here. This repo is now the single home for everything Steadfast. It isn't
part of the Digital Blind Spots business. Which entity publishes it is still S-01.

## 2026-09-21 — Mockups rebuilt on a shared design system (v0.2)
`plan/mockups/` now shares one stylesheet, `steadfast.css`, with tokens that match `brand.dart`.
Screens use iOS chrome (status bar, nav bars, tab bars, home indicator). Grouped lists replace a
bordered card around every element. Section headers are sentence case, not spaced gold capitals.
Scripture is limited to one verse per screen, and the copy uses real data instead of placeholders.
**Rules the Flutter UI should follow:** alert red appears only for "protection turned off", and
never for "what partners don't see". Yellow text appears only on blue. Serif type is for titles
and verses only.
The Flutter UI now follows these mockups. Its shared pieces are in `lib/widgets/grouped_list.dart`
(`Section`, `GroupedList`, `ListRow`, `IconTile`, `SurfaceCard`), and its type styles are in
`Brand`. Features that need the backend (partner invites, delivering messages) show honest empty
states. The app never shows sample data such as the mockups' "Mark".

## 2026-09-21 — Three modes, and settings stored on the device until the backend exists
Setup asks "Who will use this phone?" and offers **adult** (accountability), **child** (a
child's phone set up by a parent), and **parent** (a parent's own phone). The mode, partners,
the child profile and child rules are saved with `shared_preferences` on the phone
(`lib/app/app_settings.dart`) and never sent anywhere.
**Why:** it lets every screen work now without inventing a backend. It also keeps rule 6:
no new field leaves the device.
**Consequences:**
- Child requests ("30 more minutes", "a new app") are logged as the existing `user_checkin`
  event, so there's no new data type.
- Child rules live behind the lock icon on the child's phone, behind a parent PIN (see the
  next entry).
- Category, app and time rules are saved but not enforced yet (PLATFORM-QUIRKS A-11). The
  screens say so plainly.
- The safety screen marks SafeSearch, YouTube Restricted Mode and removal alerts "Coming" and
  doesn't count them as on.
**Revisit when:** the backend lands. Then settings sync, and requests need their own event
type (added to ARCHITECTURE's list first).

## 2026-09-21 — Parent PIN on the child's phone
Parent controls on a child's phone open only with a 4-digit parent PIN. It's created at the end
of child setup, and older installs are asked to create one the first time the lock is tapped.
Only a salted, iterated SHA-256 hash is stored, never the digits. After 5 wrong tries entry
locks for 1 minute, then 2, then 3, and so on. Leaving the app locks the controls again.
**Why:** without it, a child can change their own rules.
**Limits, stated plainly:** a 4-digit PIN slows a child down; it isn't strong security. The
real backstop is that deleting or disabling Steadfast is recorded, and once the backend exists
the parent is alerted by the heartbeat. "Forgot PIN" can only be fixed by reinstalling until
accounts exist. After that, the parent resets it from their own phone.

## 2026-09-21 — YouTube Kids "Approved Content Only" instead of topic flagging
We don't flag topics or keywords inside videos. That would mean reading screens (hard rule 1).
It's impossible on iOS, and on Android it would read captions at best, never speech. Instead:
1. **Setup guide** (Parent controls → YouTube Kids): a checklist for installing YouTube Kids,
   choosing "Approved Content Only", setting a passcode, and reviewing "Watch it Again" weekly.
   Steadfast can't see inside YouTube Kids, so the parent ticks the steps off themselves.
2. **Blocking:** a parent rule makes the on-device VPN refuse youtube.com, youtu.be and
   youtube-nocookie.com on the child's phone (on by default for ages 5–12). These are flagged as
   `parent_rule`. The regular YouTube app needs app blocking (A-13).
3. **Sunday reminder** in parent mode: a local notification (flutter_local_notifications), 7 PM
   weekly, inexact so no exact-alarm permission is needed. The watch history stays in YouTube
   Kids. Steadfast never sees it.
**Why:** choosing what's allowed beforehand catches more than flagging afterwards, and it works
on both platforms without breaking the privacy promises.

## 2026-09-21 — Design v2: palette C, Inter/Newsreader, dark mode, creation photos
Rebrand to a crisp, trustworthy look (see `plan/brand-notes.md` v2 and `plan/mockups/v2/`).
Palette C "Midnight & Dawn" was chosen from three options. It's wordmark-led: an arch mark, with
the rainbow moved to supporting roles.
**How it's built:** `Brand` colors are getters on the active `Palette`, so every widget follows
light/dark without passing a context around. `SteadfastApp` resolves the setting (System, Light,
Dark) against the phone's appearance, and on a change swaps the palette and marks every element
for rebuild. The user's choice is stored in `AppSettings.themeMode`.
**Photos:** nine images from Wikimedia Commons, bundled under `assets/nature/` (2.8 MB, resized to
1800px). Only public domain, CC0 and CC BY licenses are used, with CC BY credited in
Settings → Photo credits. No CC BY-SA, because its share-alike terms are unclear inside an app.
A test fails if a photo lacks a credit or uses a share-alike license.
**App icon (done 2026-09-21):** the white arch with the rainbow traced inside, on the
midnight-to-dawn gradient. Source layers are in `assets/icon/`, generated with
flutter_launcher_icons for iOS, Android adaptive, and Android 13 themed (monochrome). The native
launch screens (iOS storyboard, Android launch background and the Android 12+ splash) are midnight
`#0C1226` so they blend into the photo splash.
**Still to do:** bundle Inter and Newsreader as assets instead of fetching them at runtime.

## 2026-09-21 — Upstream DNS over HTTPS, fail closed, SafeSearch forced
Found in testing: plain DNS to Cloudflare for Families was intercepted on the network, so adult
sites loaded while the app said "protected" (PLATFORM-QUIRKS A-14). The VPN now:
1. Sends every lookup to Cloudflare for Families over DNS-over-HTTPS (`dns/Doh.kt`), by IP.
2. Fails closed. If the filter is unreachable, apps get SERVFAIL, never an unfiltered answer.
3. Forces SafeSearch on Google, Bing and DuckDuckGo (`dns/SafeSearch.kt`, A-15).
**Privacy:** unchanged. Cloudflare already received every lookup (now encrypted in transit). We
still log only flagged names, and search terms are neither visible nor recorded.
**Revisit if:** Cloudflare's DoH is slow or blocked on some networks, in which case add DoT as a
second path. Also YouTube Restricted Mode, the same technique via restrict.youtube.com, once we've
verified it doesn't break YouTube Kids.

## 2026-09-21 — "Protect your home Wi-Fi" guide for parents
Steadfast filters only the phone it's installed on. A new guide (Settings → Protect your home
Wi-Fi; also on the parent's Family tab and in parent controls) walks parents through putting a
family DNS filter on their router, so laptops, TVs, consoles and guests are covered too.
- **Filters offered:** Cloudflare for Families (1.1.1.3 / 1.0.0.3; adult and malware), CleanBrowsing
  Family (185.228.168.168 / 185.228.169.168; also SafeSearch, proxies/VPNs, mixed sites), and NextDNS
  (parent-chosen categories, apps and games, and schedules; free to 300,000 lookups a month, then
  $1.99/mo). All checked against the providers' own pages on 2026-09-21.
- **Router paths:** eero and Google Nest Wifi, from their support docs; others generic. Xfinity-type
  provider gateways often lock or redirect DNS (same class of problem as A-14), so the guide points to
  bridge mode with your own router, or NextDNS.
- **Test step:** Cloudflare's official test page `nudity.testcategory.com` (no adult content), or
  `test.nextdns.io`.
- Steadfast never sees or changes the home network. This is guidance only.
**Revisit:** re-check the addresses, prices and router menus before each release. They change.

## 2026-09-21 — Simulated protection for iOS testing (debug builds only)
Real iOS protection can't run before Apple enrollment or in the Simulator. To try every screen on
iPhone anyway, debug builds have Settings → Developer → Simulate protection
(`lib/platform/simulated_protection.dart`). It answers the protection channel with pretend status,
events and usage, stored locally, and can create test events (blocked adult site, bypass attempt).
**Guardrails:**
- It's only reachable when `kDebugMode` is true, so it's compiled out of release builds.
- Every protected status says "Simulated for testing. Nothing is filtered".
- Nothing is sent anywhere.

**Replace it with:** the real iOS channel, per `build-guides/IOS-ENROLLMENT.md`.

## 2026-09-21 — Backend: Firebase, partner alerts, partner-set lock, protection on by default
**Backend:** Firebase (Auth, Firestore, Cloud Functions, and later FCM), in `backend/`. Built and
tested on the local emulators with no cloud project yet. Clients only read; every write goes through
Functions. The phone checks in from native code with a per-device secret, so alerts don't depend on
the app being open.
**Partners** sign in with email and accept a 6-character invite code. Alerts carry the category and
time only, never the domain. Raw events (which hold flagged domains) are readable only by the owner.
**Lock password:** set by the partner when accepting, remotely. The user sets a temporary one at the
end of setup, and the partner's replaces it. It's needed to turn off protection, start over, or
remove a partner. On a child's phone, the parent PIN plays this role. Only an scrypt hash is kept,
server-side, and guesses are rate-limited.
**On by default:** setup ends by turning protection on, in adult and child mode. It stays "wanted"
until turned off with the password or PIN, so it restarts when the app opens, after a reboot, and
after an update or reinstall (`vpn/ProtectionIntent.kt`). Verified on the emulator. Turning the VPN
off in Android Settings can't be blocked by an app, but it alerts the partner immediately.
**New data leaving the device (rule 6):** only the listed events, now actually uploaded, plus a
heartbeat. Registration also stores platform, mode and the owner's first name for alert wording.
**Not built yet:**
- the partner's own screens (enter code, set password, alert list); `backend/scripts/dev-partner.js`
  stands in for now
- email-link sign-in wiring
- FCM push
- a real Firebase project and deploy

## 2026-09-22 — Partner screens; 1234 as the testing default
- **Partner mode:** "I'm someone's partner" at setup. The partner signs in with an email link, enters
  the 6-character code, and sets the lock password. Then three tabs:
  - **Alerts:** urgent and unread first, with guidance to lead with grace, and "I've reached out".
  - **People:** live status (Protected / Protection off / Phone went quiet) and last check-in.
  - **Settings:** account, home Wi-Fi guide, appearance.
- Partners see a status summary the backend keeps in `users/{owner}.status`. Never events.
- **Email link on the emulators:** no email is sent. Debug builds read the link back from the Auth
  emulator (`/emulator/v1/.../oobCodes`) and sign in straight away. A real email link needs a hosted
  project and app-link setup.
- **Testing default for every password and PIN: 1234.** Debug builds prefill it. The emulators
  accept 4-character lock passwords; production requires 6.
- iOS debug builds may use local networking (`NSAllowsLocalNetworking`) to reach the emulators.
  Firebase on iOS needs an iOS-format app id, or it crashes on start.
**Open:** once, straight after accepting, the People tab was empty until the app reopened (alerts
updated live). Watch for it, and add a pull-to-refresh or re-subscribe if it recurs.

## 2026-09-22 — Backend errors say what actually went wrong
"Couldn't save it. Check your connection and try again." on the last setup step turned out to mean
the Firebase emulators weren't running. In debug builds every backend call goes to the emulators on
the Mac, so when they're down, nothing works and the phone's connection is fine.
- `Backend.setTemporaryLock` now returns a message instead of a bool: null when it saved, otherwise
  why. The screen shows that message rather than guessing.
- When nothing is listening, debug builds name the cause and the fix: "Couldn't reach the Steadfast
  emulators at <host>. Start them with `npm run emulators` in backend/". Release builds keep the
  plain connection wording, since there's no emulator to talk about.
- A `FirebaseFunctionsException` with a message (like "Your partner has set the lock password.")
  is shown as the server wrote it.
**Do the same** for the other swallowed calls when they next confuse someone: `createInvite` returns
a bare null, and `lockStatus` swallows everything.
**Also noticed:** in `lock_setup_screen.dart`, `setMode(AppMode.adult)` runs *after*
`setTemporaryLock`, so the `registerIfNeeded` inside it returns straight away — mode isn't set yet.
The device registers on the next launch from `main.dart` instead. Harmless, but it means a phone
isn't registered while the first session is still open.

## 2026-09-22 — checkLock and lockStatus have to sign in too
"Can't check the password right now. Connect to the internet and try again." on Settings → Start
over, with the emulators running fine. `checkLock` and `lockStatus` were the only backend calls
that gave up when `FirebaseAuth.currentUser` was null instead of signing in, so they returned
"offline" without ever asking the server. Every other call does `await _signedIn()` first.

There's no user yet whenever nothing has registered the phone: parent mode never calls
`registerIfNeeded`, and on a fresh install nothing has run before the first lock prompt. So the
lock was unopenable on exactly the phones that had never talked to the backend.

Both now call `_signedIn()` inside the try, like the rest of the class.
**Watch for:** anonymous sign-in is what ties a phone to its data. Any new call that reads or
writes per-user state needs `_signedIn()` first, or it fails this same way.

That wasn't the whole of it. The same message came back, and the real cause was a **stored sign-in
that outlived its account**: the phone keeps the session, the Auth emulator forgets every account
when it restarts, and the token refresh then fails with `INVALID_REFRESH_TOKEN`. The Android
Functions SDK reports that as `java.util.concurrent.ExecutionException: 1 out of 2 underlying
tasks failed`, which `checkLock` swallowed into "offline", so the prompt blamed the network.
- `_signedIn()` now asks for a fresh token first and, if the account is gone, signs out and signs
  in again instead of failing every call forever.
- This is not only an emulator problem. In production a deleted account would leave a phone that
  can never turn protection off or start over, because both need the lock check to reach the
  server. Locked out for good, by a server-side change the user can't see.
- `checkLock`'s `catch (_)` is why this took three passes to find. It now logs. **Don't write a
  silent catch in this class**; "offline" is a conclusion, not a default.
Verified on the Android emulator: the stale session was detected, a new anonymous account created,
and Settings → Start over went through.

## 2026-09-29 — Uninstall protection (Android device admin)
Steadfast can now ask to be a **device admin with no policies**. Android won't uninstall an active
admin, so deleting Steadfast means turning it off in Settings first, and that sends the partner an
urgent alert: "Uninstall protection turned off. Steadfast can now be deleted from Jacob's phone."
- **No policies, on purpose.** It never locks, wipes or restricts the phone. Android's own consent
  screen shows an empty list of powers, and our explanation says so. Turning it off is always
  possible; the point is that it can't happen quietly. (ARCHITECTURE rule 5: the user always knows.)
- **Asked for at the end of setup**, right after the VPN consent, in adult and child mode. If
  declined, Home (adult), the parent hub (child) and Safety offer it again.
- **Start over removes it without an alert.** Start over already requires the lock password or
  parent PIN, so the app removes the admin itself and marks the removal as sanctioned first.
  "Turn off protection" leaves it on: pausing the filter isn't removing the app.
- **The alert is sent immediately.** Deactivating from App info force-stops the app within about
  0.7 s (A-3). The receiver holds the broadcast open with `goAsync()` and sends at once. Limit: the
  HTTP timeouts total 20 s, longer than a receiver is allowed, so on a very slow network the send
  can be cut off. The event stays in the local log and goes with the next check-in if the app
  survives; if it doesn't, the partner hears "went quiet" after 6 hours.
- **Data (rule 6):** no new fields. `tamper_detected` was already on the list; this adds the kind
  `uninstall_protection_off`.
- **TO VERIFY before release:** Google Play's policy on device-admin apps. Accountability apps use
  it, but Play reviews it, and the store listing will need to disclose it (see A-4).

## 2026-09-29 — Emulator data survives restarts
`npm run emulators` now imports from and exports to `backend/.emulator-data/` (git-ignored). The
phone keeps its sign-in across emulator restarts, and before this every restart deleted the
account it pointed at. That's what made the lock look broken on 2026-09-22. Data is saved only on
a clean exit (Ctrl-C). `npm test` still starts empty.

## 2026-09-29 — Push for partners; emulators or the real project
**Push:** partners' phones register for Firebase Cloud Messaging when they open the partner app
signed in (`lib/backend/push.dart`). The token is stored at `users/{uid}/tokens/{token}` with the
platform and a timestamp, which only that partner can read or write (the rules already allowed
it). Alerts marked `push` are sent with the same title and body the Alerts tab shows, never a
domain, high priority, on an Android channel `partner_alerts` created at high importance. Tokens
Firebase reports as dead are deleted when a send fails. Signing out deletes this phone's token.
**Data (rule 6):** the push token, platform and a timestamp, for partners only. Protected phones
don't register: they never receive alerts.
**Emulators or cloud:** debug builds use the emulators unless run with
`--dart-define=BACKEND=cloud`; release builds always use the real project, whose settings live
in `lib/backend/cloud_config.dart`. What used to key off "debug build" now keys off "emulators":
the 4-character lock minimum, prefilling 1234, and the emulator email-link shortcut. Against the
real project a debug build needs 6 characters, like the server.
**Not on the emulators:** FCM only works with the real project, so push is skipped there
(the server already only logged it).
**iOS partners** get no push until Apple enrollment: it needs an APNs key from the paid program.

## 2026-10-06 — Free-service stack review (research, no migration decision)
Compared Pages + Neon + Clerk + Resend + R2 with the existing Firebase backend.
The five services still need an API/server runtime, scheduled quiet-device checks, push
delivery, and a replacement for Firestore live subscriptions. Current Android check-ins
run every 15 minutes (96 per device per day, before events). Frequent queries can keep a
serverless database awake, so scale-to-zero savings must be measured with this workload.
The existing backend and partner push code are implemented locally; the action plan's
unchecked FCM item is stale. Cloud testing is still required.

Verified against provider documentation on 2026-10-06:
- Firebase Functions deployment requires Blaze billing; no-cost quotas do not guarantee a
  zero bill: https://firebase.google.com/docs/functions/faq-and-troubleshooting
- Pages has a 100-project account limit, not unlimited sites:
  https://developers.cloudflare.com/pages/platform/limits/
- Neon's October 2 announcement raised free storage to 1 GB per project; compute remains
  100 CU-hours per project/month (capacity multiplied by time, not simply elapsed hours):
  https://neon.com/blog/neon-free-plan-1-gb-per-project
- Clerk (not "Clark") lists 50,000 monthly retained users per app on Hobby; MFA is Pro:
  https://clerk.com/pricing
- Resend lists 3,000 emails/month and 100/day on Free:
  https://resend.com/pricing
- R2 Standard free allowances are 10 GB-months, 1 million Class A (write-type) operations
  and 10 million Class B (read-type) operations/month; direct R2 egress is free:
  https://developers.cloudflare.com/r2/pricing/

Recommendation for consideration: keep Firebase for the pilot, consider Pages for the
website/dashboard and Resend for digests, and defer R2 until an actual file-storage need.
No stack change has been approved or implemented. Privacy and partner-access rules apply
to any future replacement backend.

## 2026-10-09 — D-U-N-S number received

Jacob reports receiving the D-U-N-S number for Apple Developer organization enrollment.
The prerequisite is complete; the number itself is not recorded here. This does not confirm
paid Apple Developer membership or resolve S-01 (the publishing entity). The existing decision
to defer enrollment until Phase 1b remains in effect.

## 2026-10-10 — Partner app: steadier lists and an unread badge
The People tab could come up empty right after accepting an invite (open item from 2026-09-22).
Likely causes, both fixed: each tab opened a new Firestore listener on every rebuild, and a list
that hadn't answered yet was drawn as an empty one. A listener that fails also stays closed.
- `PartnerShell` now holds the alerts and people subscriptions. It opens fresh ones on
  pull-to-refresh, after returning from "Walk with someone else", and on returning to the app
  after an error.
- Each list shows loading, empty ("No one yet") and "couldn't load, try again" states separately.
- Each person card keeps its own status stream, so new alerts don't flash "Loading" on it.
- The Alerts tab shows a badge counting unread urgent alerts (`BrandTabBar.badges`). The badge uses
  the primary color, not red: red is kept for "protection off".
No new data leaves any phone (rule 6). Not yet tried on a device against the emulators.
