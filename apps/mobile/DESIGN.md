# Nestin Mobile — Alive Open-Canvas Sanctuary (`DESIGN.md`)

> **Brand Essence:** A calm, atmospheric, grown-up **Everyday Assistant & Personal Improvement Sanctuary** where users feel at home (*"nest in"*). Pairs warm open-canvas breathing room with soft top-bleed sky washes, single focal hero moments, anchored mascot companions, and crisp hairline utility lists — strictly local-first & offline, never a banking or payment app.

---

## 1. The 3-Tier Illustration & Layout Rule

1. **Tier 1 — Atmospheric Open-Canvas Headers & Focal Moments:**
   - Top headers use `AtmosphericSkyWash` (`lib/ui/widgets/sanctuary_primitives.dart`): a soft top-bleed time-of-day or domain gradient fading seamlessly into the scaffold canvas (`#F7F5F0` Light / `#161615` Dark) with zero rectangular box border trapping the header.
   - Primary Hero cards use `22dp` borderless rounded surfaces with whisper Light Mode shadow (`Colors.black.withValues(alpha: 0.04)`, `blurRadius: 12`, `offset: Offset(0, 4)`) and lightweight `AtmosphericBackdropPainter` scenes (subtle layered dawn treetop silhouettes for Roo/Home, soft starry twilight wash for Seren) keeping left-side copy clean and high-contrast.
2. **Tier 2 — Anchored Mascots (Max 1 Per Screen):**
   - Birds sit directly on the open top-right canvas or perched naturally along the top-right edge of the primary Hero card (`Stack(clipBehavior: Clip.none)` with subtle elliptical ground contact shadow) — never trapped inside a small square icon box on the left of a list row.
3. **Tier 3 — Unboxed Hairline Utility Rows (`SanctuaryHairlineRow`):**
   - Daily utility lists (`Today` Agenda, `Body Care`, Tasks, Settings) render directly on the open canvas with thin minimalist line icons (`20–22dp`, unboxed), crisp title-first typography, quiet right-aligned metadata or compact action pill, `0.5dp` hairline dividers (`#232220` / `#F2EFEA` at ~9% opacity), `>= 48dp` tap targets, and **zero illustrations or cartoon clip-art on list rows**.

---

## 2. Warm Humanist Sans Typography (Offline-Safe)

- Standardized on **Plus Jakarta Sans** bundled locally in `assets/fonts/` (`Regular 400`, `Medium 500`, `SemiBold 600`, `Bold 700`) and registered in `pubspec.yaml` — **zero serifs** anywhere and zero runtime network font fetching.
- **Scale (`360–390dp`):**
  - **Hero Page Title / Greeting:** `26–28sp` (`w700`, tight height `1.15`)
  - **Hero Metric / Clocks:** `28–30sp` (`w700`, `FontFeature.tabularFigures()`)
  - **Section Header:** `16–18sp` (`w600`)
  - **List / Row Title:** `14–14.5sp` (`w500–w600`)
  - **Secondary Body / Row Value:** `13sp` (`w400`)
  - **Overlines / Captions:** `11–11.5sp` (`w600` uppercase `letterSpacing: 0.8` for overlines)
- Enforce `FontFeature.tabularFigures()` on all clocks, countdowns, timers, and numeric counters.

---

## 3. Alive Open-Canvas Color Tokens (`lib/core/theme/app_colors.dart`)

### Adaptive Surfaces & Inks
| Token | Light Mode (Warm Oat) | Dark Mode (Warm Charcoal) | Role |
| :--- | :--- | :--- | :--- |
| `scaffoldBg` / `openCanvas` | `#F7F5F0` | `#161615` | Continuous warm oat / charcoal open canvas |
| `cardSurface` / `sheetSurface` | `#FFFFFF` | `#222120` | Elevated borderless cards, sheets & floating dock |
| `darkFocalAudioCard` | `#1C1B22` | `#1C1B22` | High-contrast focal media player card (1dp `#F2EFEA` @ 10% sheen in Dark) |
| `textPrimary` | `#232220` | `#F2EFEA` | Warm charcoal-espresso / warm ivory primary ink |
| `textSecondary` | `#6E6A63` | `#9B968F` | Warm muted stone secondary ink |
| `hairline` / `border` | `#232220` @ `9%` | `#F2EFEA` @ `9%` | Delicate `0.5dp` hairline dividers |
| `primary` / `primaryLight` | `#5F873E` | `#88B364` | Nestin brand wordmark & active dock sage |

### Signature Muted & Grown-Up Bird Accents
| Mascot | Domain | Light Accent | Dark Accent | Light Hero Wash | Dark Hero Wash |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Roo** *(Terracotta)* | Time, Alarms, Tasks, Timers & Dock `+` | `#C96A5B` | `#DA8577` | `#F8ECE8` | `12%` `#DA8577` over `#222120` |
| **Seren** *(Periwinkle)* | Wellness, Calm Support, Hydration & Sleep | `#7B74A8` | `#9D96C9` | `#ECEAF6` | `12%` `#9D96C9` over `#222120` |
| **Scout** *(Dusty Denim)* | Everyday Assistance, Weather & BeforeYouGo | `#5B82A8` | `#7EA3C7` | `#E6EEF5` | `12%` `#7EA3C7` over `#222120` |
| **Pippin** *(Muted Sage)* | Reading, Interests, Breaks & Healthy Habits | `#558E72` | `#76B094` | `#E6F0EB` | `12%` `#76B094` over `#222120` |
| **Twill** *(Warm Ochre)* | Notes, Packing, Wishlists & Personal Money | `#C48A3A` | `#DEA85B` | `#F7EEDF` | `12%` `#DEA85B` over `#222120` |
| **Echo** *(Amber-Walnut)* | Diary, Mood, Gratitude Jar & Memories | `#B87B3A` | `#D49A5A` | `#F4EAE1` | `12%` `#D49A5A` over `#222120` |

---

## 4. Slim Floating 3-Slot Pill Dock (`MainNavigationScreen`)

- Rendered strictly on root tabs (`Dashboard` and `Nest`) — never on pushed inner screens.
- Pure-white (`#FFFFFF` Light / `#222120` Dark) full-pill bar with soft shadow and generous bottom scroll clearance.
- Left: `Dashboard` grid icon (`48×48dp`). Center: raised muted-terracotta (`#C96A5B` Light / `#DA8577` Dark) circular `+` Quick Capture button (`tap` = `QuickCaptureSheet`, `long-press` = `UniversalSearchScreen`). Right: `Nest` treehouse icon (`48×48dp`).

---

## 5. Guardrails & Accessibility
- Minimum `48×48dp` interactive tap targets on all header icons, dock slots, check rings, and hairline rows.
- Zero `RenderFlex` overflows across `360–390dp` widths in both Light and Dark themes, in English (`en`) and Bahasa Indonesia (`id`).
- Honor `MediaQuery.maybeDisableAnimationsOf(context)` across all painters and transitions.
