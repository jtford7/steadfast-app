# PLATFORM-QUIRKS — what the platforms actually allow

Each entry is tagged **VERIFIED (date, device, OS)** once proven on a real device, or
**TO VERIFY** if it's an assumption from planning. AI tools: never treat a TO VERIFY entry as
fact.

## iOS

| # | Quirk | Status |
|---|---|---|
| I-1 | Distributing an app that uses FamilyControls requires Apple to grant the Family Controls entitlement. Request it early | TO VERIFY (process and timing) |
| I-2 | Two authorization modes: `.individual` (adult self-accountability) and `.child` (parent-managed via Family Sharing) | TO VERIFY |
| I-3 | Screen Time usage data stays on the device. App identities arrive as opaque tokens, and the DeviceActivityReport extension can't reach the network. **We likely can't send per-app usage to a partner** | TO VERIFY. This is the key question for the iOS spike |
| I-4 | ManagedSettings can turn on Apple's built-in adult-content web filter | TO VERIFY |
| I-5 | The app can observe when FamilyControls authorization is revoked. That's the basis of the "protection turned off" alert | TO VERIFY |
| I-6 | Encrypted DNS settings (NEDNSSettingsManager) can point the device at a filtering DNS, but the user may be able to toggle it in Settings. Detect and alert | TO VERIFY |
| I-7 | Screen Time APIs don't behave properly in the Simulator. Test on a real iPhone | TO VERIFY |
| I-8 | Background execution is limited, so heartbeats have to use what iOS allows (DeviceActivity callbacks, background refresh, push) | TO VERIFY |
| I-9 | A normal app **cannot** watch other apps, the screen, or browsing by "running in the background." The sandbox blocks it, and faking background modes (silent audio, location) to stay alive gets rejected in App Review. Monitoring only happens through Apple's extension points (Screen Time, Network Extension) | TO VERIFY (confirm against current App Review Guidelines) |
| I-10 | **Local on-device VPN (NEPacketTunnelProvider)** can see the domain of every connection (DNS / TLS SNI), including in incognito, but not page content or full HTTPS URLs. It can send a domain log to our backend. This is how the iOS accountability report gets "flagged sites." Traffic stays on the device and is never routed through our servers | TO VERIFY in spike |
| I-11 | Apple's rules for VPN apps: the app must use NEVPNManager, be published by an **organization** developer account (the publishing entity, not an individual), and clearly disclose what it collects. Only one VPN runs at a time. The user can switch it off in Settings, so detect that and alert the partner | TO VERIFY (App Review Guidelines, VPN section) |
| I-12 | iCloud Private Relay, and browsers with their own encrypted DNS, may hide domains from the local VPN. Test both and decide whether to require them off or alert when they're on | TO VERIFY |
| I-13 | **MDM is not needed for v1 and doesn't provide monitoring data anyway.** MDM gives *control* (restrictions, a content-filter payload, and on **supervised** devices, blocking profile removal), not browsing history. Supervising a personal iPhone means wiping it, and running an MDM server needs Apple's MDM push certificate. Reconsider it only for a later "family device lock" tier | TO VERIFY |
| I-14 | A plain **configuration profile** (no MDM server) can install DNS and content-filter settings with a *removal passcode* held by the partner or parent. It's a cheap lock against tampering on unsupervised devices | TO VERIFY. Test on a real device whether the removal passcode holds when the device isn't supervised |
| I-15 | FamilyControls `.child` mode is expected to stop the child deleting the app without parent approval. `.individual` mode is weaker: the adult can revoke it, but that revocation can be detected (I-5) | TO VERIFY |
| I-16 | A **free Apple ID (Personal Team) can't use the Family Controls or Network Extension capabilities.** Without the paid program, the Screen Time and VPN code can't run on a real iPhone. The Flutter UI still runs in the Simulator for free | TO VERIFY. Check Apple's capability-by-membership table |

## Android

| # | Quirk | Status |
|---|---|---|
| A-1 | UsageStatsManager needs the user to grant Usage Access in Settings | TO VERIFY |
| A-2 | VpnService can force DNS through the filter locally. Only one VPN can be active at a time. Routing just the fake DNS address (`10.111.222.2/32`) sends every lookup through us and leaves all other traffic alone | **VERIFIED (2026-09-21, emulator, Android 16 / API 36):** DNS moved to 10.111.222.2, example.com resolved normally and wasn't logged, dns.google got NXDOMAIN and was flagged |
| A-3 | Device admin with **no policies** blocks uninstall: Android refuses to uninstall an active admin, so it has to be turned off first, and `onDisabled` tells us. `admin/UninstallGuard.kt`. Findings: (1) App info offers a one-tap **"Deactivate & uninstall"**, and deactivating **force-stops the app about 0.7 s later**, before the uninstall is even confirmed. So the alert must be sent immediately (`goAsync` + `Checkin.sendNow`); the usual 3 s batch loses it. (2) The force stop also kills the VPN with no "off" event (A-9); the tamper alert covers that, and reopening the app restores protection and logs `stopped_unexpectedly`. (3) While active, **Force stop and Archive are greyed out** in App info. (4) Our `onDisableRequested` warning wasn't shown on the "Deactivate & uninstall" path. (5) Removing it ourselves (`removeActiveAdmin`, used by Start over) does **not** force-stop the app | **VERIFIED (2026-09-29, emulator, API 36):** `adb uninstall` failed with `DELETE_FAILED_DEVICE_POLICY_MANAGER`; Deactivate & uninstall delivered "Uninstall protection turned off" to a test partner before the force stop; Start over removed it with no alert. **TO VERIFY:** the warning text on the Settings → Device admin apps path, and OEM behavior on a real phone |
| A-4 | Google Play scrutinizes monitoring apps, especially ones using the Accessibility API. Avoid it unless there's no alternative, and disclose it prominently if used | TO VERIFY against current Play policy |
| A-6 | Private DNS set to a specific hostname sends lookups over DNS-over-TLS, around the VPN. The app reads `LinkProperties.privateDnsServerName` (needs `ACCESS_NETWORK_STATE`) and warns | Detection built; bypass behavior TO VERIFY on a real phone |
| A-7 | Settings > VPN > **Always-on VPN + Block connections without VPN** is Android's free tamper lock: the internet stops working if Steadfast is off. Put it in onboarding | TO VERIFY |
| A-8 | Cloudflare for Families (1.1.1.3) answers blocked names with 0.0.0.0, and that's how adult/malware sites get flagged with no list of our own | **VERIFIED (2026-09-21, emulator) over DoH:** pornhub.com and xvideos.com answered 0.0.0.0 and flagged `adult_or_malware`. Over plain port-53 DNS it failed on this network (A-14) |
| A-9 | A killed process (force stop, reinstall, battery saver) never runs `onDestroy`, so no "off" event gets logged. The next app launch now records `stopped_unexpectedly`, but only the backend heartbeat catches it in real time | **VERIFIED (2026-09-21, emulator):** reinstall killed the VPN with no event; the next launch logged it |
| A-10 | Since Android 11, `getApplicationInfo` for other apps needs package visibility. The manifest's launcher `<queries>` entry makes launchable apps visible without `QUERY_ALL_PACKAGES`, so `ApplicationInfo.category` (games, video, social) works for usage by category. Apps with no category fall into "other" | Manifest entry added; category results TO VERIFY on a real phone with usage access |
| A-11 | Blocking *apps* on Android has no FamilyControls equivalent for third parties. The options are an Accessibility service (A-4, Play scrutiny), a usage-stats poller that covers blocked apps with an overlay (`SYSTEM_ALERT_WINDOW`), or device owner (ruled out in v1, rule 4). Child-mode app rules and time limits are saved but **not enforced** until this is picked | TO DECIDE. Spike the overlay approach first |
| A-12 | Tooling: `adb shell input text` doesn't reach Flutter text fields on the emulator. Test form input with widget tests, and seed settings for manual runs via `run-as … shared_prefs/FlutterSharedPreferences.xml` | Seen 2026-09-21, emulator |
| A-13 | Parent DNS rules can block youtube.com in every browser, but not the regular YouTube *app*: it and YouTube Kids share Google API hosts (`youtubei.googleapis.com`, `googlevideo.com`). Blocking those would break YouTube Kids. The app needs app blocking (A-11 on Android, ManagedSettings on iOS). `www.youtubekids.com` resolves to a separate host (`youtube-ui.l.google.com`) | **VERIFIED (2026-09-21, emulator):** youtube.com, m.youtube.com and youtu.be refused and flagged `parent_rule`; youtubekids.com and youtubei.googleapis.com resolve. **TO VERIFY on a real phone:** YouTube Kids still plays with youtube.com blocked, and doesn't flood Activity with youtube.com flags |
| A-14 | **Plain DNS to the filter can be intercepted.** On the test network, UDP port-53 queries to 1.1.1.3 were answered by something in between (router, ISP or host software) with *unfiltered* results, so adult sites loaded while protection showed "on". Fix: the VPN sends every lookup over DNS-over-HTTPS to `https://1.1.1.3/dns-query` (fallback `1.0.0.3`). The certificate covers the IPs, so no lookup is needed to reach the filter. If the filter can't be reached, the VPN answers SERVFAIL (fails closed) rather than falling back to plain DNS | **VERIFIED (2026-09-21):** plain 1.1.1.3 returned the real address; DoH returned 0.0.0.0 "Filtered". After the fix, adult domains were blocked on the emulator |
| A-15 | SafeSearch is forced by answering google.* / bing.com / duckduckgo.com with the addresses of forcesafesearch.google.com / strict.bing.com / safe.duckduckgo.com. HTTPS/SVCB record queries for those names get an empty answer so browsers can't learn the real hosts. Search terms themselves are never visible (encrypted) and are never logged (rule 1) | **VERIFIED (2026-09-21, emulator):** www.google.com and google.co.uk resolved to 216.239.38.120, www.bing.com to strict.bing.com. Results page not seen yet (Google showed a robot check to scripted traffic). TO VERIFY by hand in Chrome |
| A-5 | OEM battery optimizers (Samsung, Xiaomi, etc.) kill background services. The heartbeat must tolerate that | TO VERIFY |

## Tooling

| # | Quirk | Status |
|---|---|---|
| T-1 | `dart run flutter_launcher_icons` changes `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` from `YES` to `AppIcon` in `ios/Runner.xcodeproj/project.pbxproj`. That's the wrong setting. Revert that file after regenerating icons. The icon still works because Xcode's default icon set name is already `AppIcon` | Seen 2026-09-21, flutter_launcher_icons 0.14 |
| T-2 | iOS protection can't be tried in the Simulator at all. Network Extension doesn't run there, and FamilyControls needs a real device plus the paid org account (I-16). Until Phase 1b the iOS app shows protection as "Coming to iPhone". Debug builds can use Settings → Developer → Simulate protection to try every screen (see IOS-ENROLLMENT.md) | By design |

## Bypasses found in testing
_Log every way you got around the protection during the pilot, and what was done about it._

| Date | Platform | Bypass | Detected? | Fix |
|---|---|---|---|---|
