# ARCHITECTURE — read this before writing any Steadfast code

## What Steadfast is
An accountability and parental-protection app. It alerts an accountability partner or parent
when protection on a device is weakened, and it filters adult content. It is **not** a
screen-scanning product.

## Hard rules (never violate)
1. **Never capture, store, or transmit screenshots, screen contents, or browsing content.**
   We send only events (protection on/off, heartbeat, tamper), counts, and flagged domain names
   (rule 3). No page content, no full URLs, no general browsing history.
2. **Never route user traffic through our servers.** Filtering and monitoring run in an
   **on-device** VPN extension (NEPacketTunnelProvider) and a third-party family DNS.
3. **Only flagged domains leave the device.** The VPN checks each domain against the
   flag list on the device. Unflagged domains are discarded right away and never logged or uploaded.
4. **No MDM, no supervision in v1.** See DECISIONS.md, 2026-09-21.
5. **Only use platform APIs Apple and Google permit for parental control and accountability.**
   No private APIs, no jailbreak or root techniques, no hidden behavior. The user must always
   know the app is running.
6. **Collect the minimum.** Every new field sent to the backend needs a line in `DECISIONS.md`
   saying why.

## Layers
| Layer | Tech | Owns |
|---|---|---|
| App shell | Flutter (Dart) | UI, onboarding, partner invites, carousel, settings, backend calls |
| iOS native | Swift | FamilyControls, ManagedSettings, DeviceActivity, on-device VPN extension (NEPacketTunnelProvider) |
| Android native | Kotlin | UsageStatsManager, VpnService (same flagged-domain logic), DeviceAdmin |
| Bridge | Flutter platform channels | The only path between Dart and native code |
| Backend | Managed (Supabase/Firebase, TBD in DECISIONS.md) | Auth, devices, partner links, events, digests |
| Dashboard | Web | Partner and parent view of events and counts |

## Data that leaves the device (complete list, so update it when it changes)
- `heartbeat` (device id, timestamp)
- `protection_state_changed` (which protection, on/off, timestamp)
- `tamper_detected` (type, timestamp). Types so far: `uninstall_protection_off` (Android device admin turned off in Settings)
- `blocked_count` (period, count)
- `flagged_domain` (domain, flag category, timestamp). **Flagged domains only**, never general browsing. Categories: `adult_or_malware`, `filter_bypass`, `parent_rule` (a domain a parent blocked on a child's phone)
- `vpn_state_changed` (on/off). Detects when monitoring is switched off in Settings
- `usage_summary`: **Android only**, app category plus minutes (see PLATFORM-QUIRKS.md for iOS)
- `user_checkin` (message the user chose to send)
- Registration (once): platform, mode (adult/child) and the owner's first name, used in alert wording ("Jacob's phone")
- Push token (**partners' phones only**): the Firebase Cloud Messaging token, platform and last update, under the partner's own account so alerts can reach them. Protected phones never register one

## How each mode runs on a device

Three modes, chosen at setup (`lib/app/app_settings.dart`). Filtering always runs on the phone
being protected. The backend only carries events between phones and never sees traffic.

| | Adult (my phone) | Child (child's phone) | Parent (parent's phone) |
|---|---|---|---|
| **Filtering** | On-device VPN → Cloudflare for Families. Built on Android | Same VPN. Built on Android | None. It isn't the protected phone |
| **App blocking and limits** | Not needed | iOS: FamilyControls `.child` + ManagedSettings shields + DeviceActivity schedules. Android: needs an enforcement path (see A-4, A-10). **Not built** | Sets the rules. They sync to the child's phone through the backend |
| **Screen time** | Optional | Android: UsageStatsManager by app category (`usageToday`, built). iOS: stays on the device (I-3) | Android: minutes arrive as `usage_summary`. iOS: probably none (I-3) |
| **Tamper detection** | VPN off events + backend heartbeat ("went quiet") | Same. On iOS, `.child` authorization also stops the app from being deleted without the parent | Receives the alerts as push notifications |
| **Requests and reach-out** | `user_checkin` → partner | `user_checkin` → parent (asks for time or an app) | Approves. The answer syncs back to the child's phone |

Until the backend exists, child rules are set on the child's phone behind the lock icon, and
parent mode shows empty states. Requests and reach-outs are logged locally as `user_checkin`.

### Setup is in person; everything after that can be remote

Setting up a child's phone takes the child's phone in hand, once, on both platforms:
installing the app, the VPN consent dialog, Usage Access (Android), and on iOS the parent
approving Family Controls with their own Apple ID on the child's phone. None of these can be
granted remotely by a third-party app.

After setup, with the backend in place, the parent works from their own phone. Rule changes,
approving requests, alerts and weekly summaries all travel through the backend, and the child's
phone applies them locally.
- **Android:** the VPN service is always running, so it can pick up new rules (push or poll).
- **iOS:** ManagedSettings keeps its shields even when the app isn't running. New rules arrive
  by push or the next time the app or its DeviceActivity extension runs. TO VERIFY in the iOS
  spike, including whether app selections made on the parent's phone apply on the child's.

Until the backend exists, changes happen on the child's phone behind the parent PIN.
