# Steadfast — Project Plan

_Created 2026-09-20. Living document. Update it when a decision lands._

---

## 1. Mission

Make real accountability and real parental protection affordable for everyone, so cost is
never the reason someone can't get free of pornography or can't protect their kids.

- **For people who are struggling:** a trusted accountability partner who actually finds out
  when protection is turned off or bypassed, plus grace-centered encouragement rooted in
  Scripture.
- **For parents:** content filtering and app restrictions on their kids' devices without
  paying a premium subscription.
- **Posture:** we're not trying to beat Covenant Eyes. We want to be the accessible option
  for people who can't afford it. Mission first, margin second.

## 2. The competitor, briefly

Covenant Eyes (and its Victory app) is the reference product. Pricing is **verified** against
covenanteyes.com/pricing on 2026-09-22; the rest is from the planning conversation and still
unverified:

| Item | As discussed |
|---|---|
| Pricing | **Verified 2026-09-22:** $18/mo, $198/yr, or $950 lifetime. Every plan covers unlimited devices for up to 10 people in a family. 30-day money-back guarantee |
| Core engine | Periodic on-device screenshots, blurred, scored by an AI vision model for explicit imagery |
| Strength | **Corrected 2026-09-22 from their FAQ:** screenshots catch content inside apps on Android, Mac and Windows. On iPhone they screenshot Safari only and use domain names everywhere else, as Steadfast does. Neither product can see incognito; both alert the partner |
| Privacy cost | Screenshots are blurred on the device and sent to their servers; their policy says blurring makes text illegible "in many, but not all cases." Deleted after 30 days. Details and safe wording in `research.md` |
| Weakness noted | On iPhone it reportedly doesn't use Screen Time integration by default, so it's easier to delete or bypass (still unverified) |

**Why they cost what they cost:** running AI vision on screenshots from every user all day
costs a lot of compute, and storing sensitive imagery brings privacy and legal liability.
Steadfast doesn't use that architecture, and that's where its cost advantage comes from.

## 3. The approach: the "hybrid lightweight" path

We picked the third of three options discussed:

| Option | Cost to run | Privacy | Thoroughness | Verdict |
|---|---|---|---|---|
| 1. Screenshots + AI vision (Covenant Eyes model) | High, per user | Low: stores screen imagery | Highest | Too expensive for the mission |
| 2. DNS/VPN filtering only | Near zero | High | Misses in-app content | Good layer, not enough on its own |
| **3. Hybrid: platform controls + DNS filter + honest reports** | **Low** | **High** | **Good** | **Chosen** |

**The core idea:** use what Apple and Google already give developers for free (Screen Time /
Family Controls on iOS; usage stats, VPN, and device-admin APIs on Android), put a filtering
DNS layer over browsing, and replace screenshot scanning with **integrity-based
accountability**. The partner is told when protection gets weakened, not shown what's on the
screen.

### What "accountability" means in Steadfast v1

These are the signals that matter most and are cheapest to build:

1. **Protection turned off.** Filter disabled, Screen Time authorization revoked, VPN/DNS
   removed, app deleted. The partner gets an alert.
2. **Device went silent.** The app sends a heartbeat. If a device stops checking in, the
   partner is told.
3. **Flagged sites and blocked counts.** An on-device VPN sees the domain of each connection (even
   in incognito) and checks it against a flag list on the device. Only **flagged** domains (adult
   sites and filter-bypass tools) are reported to the partner. Everything else is discarded on
   the device.
4. **Usage summaries** where the platform permits it. Android allows much more here than iOS
   (see §4).
5. **Check-ins.** The user can reach out to their partner on their own ("I'm struggling right
   now"), and a weekly digest goes to the partner.

This is a privacy-respecting model, which is a real selling point for churches and families.
Be honest in the product copy that it's a different model from screen scanning.

## 4. Technical architecture

**Stack:** Flutter for the shared app (onboarding, login, partner dashboard screens,
encouragement carousel, settings). **Native Swift** modules for iOS Screen Time and filtering.
**Native Kotlin** modules for Android monitoring and filtering. A small hosted backend and a
simple web dashboard for partners and parents.

```
┌──────────── Steadfast app (Flutter / Dart) ────────────┐
│ onboarding · partner invites · carousel · settings      │
│        │ platform channels                              │
│  ┌─────┴──────────┐            ┌─────────────────────┐  │
│  │ iOS (Swift)    │            │ Android (Kotlin)    │  │
│  │ FamilyControls │            │ UsageStatsManager   │  │
│  │ ManagedSettings│            │ VpnService (DNS)    │  │
│  │ DeviceActivity │            │ DeviceAdmin         │  │
│  │ On-device VPN  │            │ (Accessibility —    │  │
│  │ (flagged sites)│            │  only if needed)    │  │
│  └────────────────┘            └─────────────────────┘  │
└──────────────┬──────────────────────────────────────────┘
               │ heartbeats, integrity events, counts, flagged sites
        ┌──────▼──────┐        ┌──────────────────────┐
        │  Backend    │──────▶ │ Email/SMS digests +   │
        │ (auth, DB,  │        │ instant alerts to     │
        │  scheduler) │        │ partner / parent      │
        └──────┬──────┘        └──────────────────────┘
               │
        ┌──────▼──────────────┐
        │ Web dashboard       │  partner/parent logs in
        └─────────────────────┘
```

### iOS: the hard part

- **FamilyControls** grants authorization. There are two modes: `.individual` (self-
  accountability, for the adult user) and `.child` (parent-managed via Family Sharing).
- **ManagedSettings** blocks app categories and turns on Apple's built-in adult-content web
  filter.
- **DeviceActivity** handles schedules and usage thresholds.
- **On-device VPN extension (NEPacketTunnelProvider)** forces DNS through the family filter and
  reports flagged domains. Nothing is routed through our servers. **Decided 2026-09-21: this and
  Screen Time are the iOS monitoring route, with no MDM in v1.** See `../build-guides/DECISIONS.md`.
- **Apple requires VPN-type apps to come from an organization account**, so enroll as Digital
  Blind Spots LLC (needs a D-U-N-S number).
- **Big constraint (to verify in the first spike):** Apple deliberately keeps Screen Time
  usage data on the device. App names and usage come to your app as opaque tokens, and the
  usage-report extension is sandboxed away from the network. **So on iOS you probably can't
  send a "here are the apps they used" report to a partner.** The on-device VPN fills that gap
  with flagged *sites* instead. Confirm both in the iOS spike.
- **Entitlement:** distributing an app that uses Family Controls requires requesting the
  Family Controls entitlement from Apple. Request it early, because approval isn't instant and
  isn't guaranteed.

### Android

- **UsageStatsManager** gives real per-app usage, so richer reports are possible here.
- **VpnService** runs a local VPN that forces DNS through the filter, without routing traffic
  through our servers.
- **Device admin** makes uninstalling harder, and the removal attempt itself can raise an
  alert.
- **Accessibility service:** avoid unless it's truly needed. Google Play looks hard at
  monitoring apps that use it and requires prominent disclosure. Try without it first.

### Filtering DNS

Start with an existing family-filter DNS rather than running our own. For example,
Cloudflare for Families (1.1.1.3) is free and blocks malware and adult content. CleanBrowsing
and NextDNS are alternatives if we need configurable categories. Pick one in the first spike.

### Backend and dashboard

It's deliberately boring: auth, a database of devices, partners, events and counts, a
scheduler for digests, and email/SMS delivery. A managed platform (e.g. Supabase or Firebase)
avoids running servers. **No screenshots or browsing content is ever stored.**

## 5. Build method: AI-assisted, solo

Built by Jacob with Claude Pro, ChatGPT Plus, and Perplexity Pro.

- **Where AI helps most:** the Flutter UI, the backend, the dashboard, and Android Kotlin.
  These are well documented and have lots of public code.
- **Where AI is weakest:** iOS FamilyControls, ManagedSettings, and DeviceActivity. They're
  sparsely documented and AI tools tend to invent APIs there. Treat every AI-written Screen
  Time snippet as unverified until it compiles *and* works on a real device. Record what
  actually works in `../build-guides/PLATFORM-QUIRKS.md`.
- **The guard rail:** the `../build-guides/` folder. Every coding session starts by handing the
  AI those files.

## 6. Costs (planning estimates — not verified)

| Item | Estimate | Notes |
|---|---|---|
| Apple Developer Program | $99/yr | Required for TestFlight and the App Store. Confirm at signup |
| Google Play developer account | $25 one-time | Confirm at signup |
| AI tools | Already paid | Claude Pro, ChatGPT Plus, Perplexity Pro |
| Filtering DNS | $0 to start | Free family DNS tier |
| Backend hosting | Free to ~100 devices, then ~$5/mo per 1,000 devices, ~$73/mo per 10,000 | Computed 2026-09-22 from the code and Firebase's published prices (below). The earlier guess of $50–$300/mo at a few thousand users was about 10× high. Confirm in the pilot |
| Mac + iPhone for testing | Existing hardware | A real device is required. Screen Time APIs don't work properly in the Simulator |
| Hired-dev comparison | ~$15k–$40k | Estimate from conversation, only relevant if we ever outsource |

**How the hosting figure was worked out.** Each protected phone checks in every 15 minutes
(`Checkin.kt`), and each check-in is one function call, about one Firestore read and two writes.
That's 2,880 calls, 2,880 reads and 5,760 writes per device per month. At us-central1 prices
(writes $0.09 and reads $0.03 per 100,000; functions $0.40 per million after 2M free) that's
**under a cent per device per month**. Writes hit the free tier first (20,000 a day), which is why
the first ~100 devices cost nothing. Partners are readers and add roughly $0.002 a month each.
FCM push is free, and Auth is free to 50,000 monthly users. The heartbeat interval is the biggest
lever: 30 minutes halves the bill, at the cost of noticing a silent phone later.

**So hosting isn't the real cost.** The costs that matter are store commission (15% under Apple's
and Google's small-business programs, which we have to apply for), card fees (Stripe's flat $0.30
is 9% of a $5 charge but 3.5% of $50, so bill annually by default), and above all **support time**.
A single 20-minute support email costs more than a year's margin on one family. Price for support,
not servers.

**Pricing for users:** not decided. See the working proposal under S-04 below. Confirm it
against real costs in the pilot.

## 7. Open decisions (deferred on purpose)

| # | Decision | Options on the table | Status |
|---|---|---|---|
| S-01 | Legal home (the publishing entity) | Digital Blind Spots LLC (already exists, zero setup) · Turn Two Ministries (nonprofit, deductible donations) · new entity | **Deferred.** Steadfast is an independent project; DBS LLC is only the default publisher for Apple/Google enrollment until this is decided |
| S-02 | Donations | Direct giving via Turn Two Ministries · Indiegogo (allows nonprofits, flexible funding) · none | Deferred. Kickstarter ruled out (all-or-nothing, not built for software) |
| S-03 | Books-as-donation idea | Premium-priced books (men's / children's) that fund the app | Deferred. Needs legal and tax review before anyone treats a purchase as a "donation" |
| S-04 | User pricing | Working proposal below: free for one adult, $50/yr family, $100/yr supporter | Leaning, not decided. Confirm after the pilot |
| S-05 | Scripture translation for in-app text | ESV (licensed, "steadfast" wording) · BSB or WEB (public domain) | Decide before launch. See `inspiration-content.md` |
| S-06 | iOS launch mode | Self-accountability (`.individual`) first vs. parental (`.child`) first | Decide after the iOS spike |

### S-04 working proposal (2026-09-22) — a leaning, not a decision

| Tier | Price | What it is |
|---|---|---|
| **Free** | $0, always | One adult, up to 2 partners, unlimited devices. Self-accountability |
| **Family** | $5/mo or $50/yr | Up to 10 people, unlimited devices, child and teen modes, parent controls |
| **Supporter** | $10/mo or $100/yr | Everything in Family, and it keeps the free tier running |

**The split:** free covers a man fighting this alone, and paid covers protecting a household.
Nobody who needs help tonight hits a paywall.

**Why these choices:**
- **Two partners on the free tier.** A second partner costs about $0.002 a month. One partner is a
  single point of failure: if he drifts or moves away, accountability quietly stops while the app
  still says "protected." Cap it at 2 (maybe 3): more eyes on someone's struggles should stay a
  deliberate choice. Verse to pair with it: Ecclesiastes 4:12, a cord of three strands.
- **One family plan, not two.** $5/$50 for 6 people and $6/$60 for 10 were considered. A $10/yr
  gap doesn't change anyone's decision, but it doubles the SKUs, upgrade paths and support
  questions. One plan for 10 people matches Covenant Eyes' coverage exactly, so the comparison is
  one sentence: the same coverage for $50 instead of $198.
- **$50 rather than something lower,** because support time is the real per-user cost.
- **Billing: monthly and yearly, both offered. Decided 2026-09-22.** Every paid plan comes in
  both. The plan picker shows yearly first and labels it "2 months free," because card fees favor
  it and churn in this category happens exactly when someone is struggling. Monthly stays one tap
  away, and neither is hidden.
- **No lifetime plan.** Covenant Eyes charges $950 for theirs because it's a liability that never
  ends. A cheap lifetime plan means maintaining the app for someone for free for decades.

**Supporter framing.** Say plainly that the free tier costs the business money (servers, the app
stores, keeping protection reliable), and that supporters pay for it. Don't give per-person math
("your $10 covers 3 users"): hosting is so cheap it would look strange to anyone who checked.
Draft copy:

> Steadfast is free for any man fighting pornography, and it always will be. But free isn't free
> to run: servers, the app stores, and the steady work of keeping protection reliable on every
> phone. Supporters are how Steadfast pays for that. You get everything in the Family plan, and you
> keep Steadfast free for the next man who needs it tonight.

- Say "fighting pornography," never "addict." The man who relapsed last night may read this.
- Don't use "donate," "donation," "gift" or "tax-deductible." App Store guideline 3.2.2(iv) bans
  collecting money in-app for charities or fundraisers unless the publisher is an approved
  nonprofit. A supporter plan that includes a real service is an ordinary subscription. If S-01
  lands on a registered nonprofit, guideline 3.2.1(vi) opens up real fundraising (with Apple Pay).
- Keep sponsorship a pool, never a pairing: no "sponsor Dave," and no way for a supporter to see
  who they helped.
- "Always will be" is a public promise. Keep it only if we mean it.

**Supporter gifts by mail — leaning toward, not decided.** Three handwritten cards a year and a
book at Christmas. Estimated about $20 a year per supporter (a card and verse card about $1.50
each; a book about $15.75 with postage and mailer), which leaves about $77 of $100 for the
mission. Quarterly books were considered too: they'd cost about $63 a year and leave only about
$34, which undercuts the supporter pitch. A separate ~$150/yr "Supporter + Books" plan could
offer those instead. If the books are ours (S-03), print-on-demand author copies make every
option much cheaper. Postage and book prices are estimates; check them before committing.

If gifts happen:
- **They can't be sold through in-app purchase.** Guideline 3.1.3(e) says physical goods must be
  paid for another way. Bundling them into a digital subscription isn't addressed, so don't rely
  on it. Sell the gift-bearing Supporter plan on the website through Stripe, which also avoids the
  15% store cut.
- **Annual supporters only**, or after 3 paid months. Otherwise a one-month subscriber costs more
  than he pays.
- **Discreet packaging.** A supporter may be the man fighting this himself. Use a plain mailer and a
  neutral return name, and put nothing about pornography on the outside. Make gifts opt-in.
- **Keep addresses out of the app's backend.** Let Stripe or a fulfillment service hold them, and
  cover them separately in the privacy policy. A list of home addresses tied to a porn-recovery
  app is the most sensitive data we could keep.
- **Packing time and sales tax.** Cards fit in an evening; books scale into real hours, or a few
  dollars an order with a fulfillment service. Physical goods bring sales-tax obligations. Settle
  both alongside S-01.

## 8. Risks

- **Apple's entitlement or review rejects the app.** Mitigation: request the entitlement early,
  keep the design strictly within Apple's parental-control rules, and have the Android pilot
  running regardless.
- **Integrity-only accountability feels thin on iOS.** Mitigation: be honest about it in the
  copy. The heartbeat plus the "protection off" alert covers the most important failure,
  someone quietly turning it off.
- **Children's data.** A parental product handles kids' information, so COPPA and privacy
  policy obligations apply. Collect the minimum: counts and events, never content.
- **Solo bandwidth.** This competes with Digital Blind Spots for Jacob's hours. Budget it as a
  side project so it doesn't crowd out the paying work.
