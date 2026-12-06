# Steadfast — Brand Notes

## v2 (current, 2026-09-21): crisp and trustworthy, palette C "Midnight & Dawn"

Design board: `plan/mockups/v2/index.html` (PNGs in `plan/mockups/v2/png/`). Tokens in
`lib/theme/brand.dart` (`Palette.light` / `Palette.dark`) mirror `plan/mockups/v2/v2.css`.

- **Identity:** wordmark-led. "Steadfast" in Inter Bold with tight tracking, beside an arch
  mark (shelter, and the covenant bow). The six-color rainbow is now a supporting detail: the
  app icon's inner arch and a thin rule under the wordmark on the splash.
- **Type:** Inter for the whole interface. Newsreader (serif) for Scripture only, so verses
  always stand apart from the UI.
- **Color, light:** background `#F6F7F9`, surface `#FFFFFF`, ink `#0E1726`, primary (midnight
  indigo) `#2A3170`, accent (dawn) `#EE8450` with text-safe `#A9481A`, success `#1F8A5B`,
  danger `#B42318`. The hero gradient runs indigo `#2A3170` → plum `#40306E` → rose `#7C4868`.
- **Color, dark:** background `#0A0F18`, surface `#111827`, primary `#A3ABFF`, accent `#FF9E6E`.
  Users can pick System, Light or Dark (Settings → Display).
- **Status:** a green check means protected. Red still means only one thing: protection is off
  or was removed.
- **Surfaces:** cards use a 1px hairline instead of a drop shadow. Radius 16 for cards, 13 for
  buttons.
- **Imagery:** photos of national parks and natural wonders cycle behind verses (a new one on
  the splash each launch, one per day on Home). They remind the user that the God who made
  these made them too (Psalm 139:14). Nine photos from Wikimedia Commons, all public domain,
  CC0 or CC BY, are in `assets/nature/`, and credits are in the app (Settings → Photo credits).
  No CC BY-SA.
- **App icon:** white arch with the rainbow traced inside, on the indigo → plum → rose gradient.
  Source layers are in `assets/icon/`. Launch screens are midnight `#0C1226`.
- **Contrast rule, updated:** never put the dawn accent `#EE8450` as text on white. Use
  `#A9481A` instead.

---

## v1 (superseded): blue, yellow, off-white and the rainbow tile

_Created 2026-09-20. Mockups: [Steadfast App Screens](https://claude.ai/artifact/EcfLZhm6aZqTogduuzbPd3)
(private canvas with six phone screens)._

## Logo

A simple six-color rainbow of stacked arcs, set on an off-white rounded tile shaped like an
app icon.

- **Meaning:** a reminder of God's steadfast love and the covenant of the rainbow.
  *"I have set my bow in the cloud, and it shall be a sign of the covenant between me and the
  earth."* (Genesis 9:13, ESV)
- **Arc colors, outside to inside:** red `#E5484D` · orange `#F28C28` · yellow `#F5C542` ·
  green `#3FA15A` · blue `#2E6FD8` · violet `#7B4FC9`
- **Always on the off-white tile.** The blue and violet arcs get lost directly on the brand
  blue.
- Keep it basic: flat arcs, rounded ends, no gradients, clouds or shading.

## Color palette

| Role | Hex | Use |
|---|---|---|
| Off-white | `#FAF8F2` | Page background, logo tile |
| White | `#FFFFFF` | Cards, inputs, tab bar |
| Blue (primary) | `#1F4E8C` | Splash background, status card, primary buttons, on/off switches, active tab |
| Blue, mid | `#2E63A8` | Accents on blue backgrounds (icon circles, dividers) |
| Blue, soft | `#E4EDF8` | Selected chips, info callouts |
| Yellow (accent) | `#F5C542` | "On" labels, progress bar, active carousel dot, highlights on blue |
| Yellow, soft | `#FFF6D6` | The "I'm struggling" button background |
| Gold text | `#6B4E00` | Text on soft yellow, section labels. Plain yellow fails contrast on white |
| Ink | `#1A2433` | Body text |
| Muted | `#525D6E` | Secondary text |
| Alert red | `#A33B2B` / soft `#F6E3DF` | **Only** for "protection turned off" alerts |

**Contrast rule:** never put yellow text on white or off-white. Use gold text (`#6B4E00`)
instead. Yellow is for fills, and for text only on the blue.

## Type

- **Display and scripture:** Fraunces (serif), used for headings and every verse.
- **Body and UI:** Public Sans.
- Both are free Google Fonts.

## Voice

- **Grace over shame.** A relapse is met with encouragement, never guilt.
- **Honest about privacy.** Say plainly what partners see (protection changes, check-ins,
  blocked counts) and what they never see (screens, browsing).
- Keep it short and warm, and lead with Scripture where it fits.
- Key phrases: "You're protected," "Walking with you," "You're not alone," "His love is
  steadfast."

## Carousel addition

The covenant slide is added to `inspiration-content.md`: **Genesis 9:13**, "His promise is
steadfast."
