# Nestin Mobile — Warm Earthy Sanctuary Design System (`DESIGN.md`)

> **Brand Essence:** A calm, warm, adult **Everyday Assistant & Personal Improvement Sanctuary** where users feel at home (*"nest in"*) — neither cold corporate SaaS nor childish. Holds up identically from the Dashboard and Nest Treehouse all the way into dense inner screens like Personal Money, Notes, Diary, and Settings (strictly personal & offline-first; never a banking or payment app).

---

## 1. Permanent Visual Rules (Enforced Across All Screens)

1. **The 1-Hero Color Rule:**
   - At most **one** top focal/Hero card per screen receives a soft domain-tinted wash.
   - All secondary cards (Agenda, Tool Grids, Charts, Lists, Hydration, Mood, Settings) sit on neutral elevated surfaces (`#FFFFFF` Light / `#222120` Dark) with **zero outline borders**.
2. **No Borders, No Neon Glows, No 3D Bevels:**
   - Depth comes strictly from surface contrast, generous spacing (`16–20dp` card padding, `20–24dp` between major sections), and whisper-soft shadows in Light Mode (`Colors.black @ 4%`, `blurRadius: 12`, `offset: (0, 4)`).
   - Never render bright pastel Light-Mode cards in Dark Mode, and never wrap cards or sprites in rotating neon glow borders or glowing halo rings.
3. **Refined, Smaller Type Scale (Humanist Sans-Serif Only — No Serifs):**
   - Use a single clean humanist sans-serif (`Plus Jakarta Sans` / `DM Sans` fallback), favoring `Regular` (`w400`) and `Medium` (`w500`) weights over heavy bolding:
     - **Screen Greeting / Page Headline:** `20–22sp` (`w600`)
     - **Hero Numeric Display (Clock / Balance):** `26–30sp` (`w600`, `FontFeature.tabularFigures()`)
     - **Section Header / Card Title:** `14–15sp` (`w600`)
     - **Primary Row / Body Text:** `13–14sp` (`w400`–`w500`)
     - **Secondary / Caption / Pill:** `11–12sp` (`w400`–`w500`)
4. **The "Not Too Childish" Threshold:**
   - Keep bird mascots on Hero cards, Treehouse/Nest rooms, and empty states — keep them **out** of dense utility rows (Money ledgers, Tasks, Settings).
   - Never use glossy stock OS emojis for UI controls (like Mood check-ins); use custom flat, desaturated pastel vector/canvas icons instead.
   - Limit subtle living micro-accents (e.g., gentle translucent water wave in Hydration) to max 1–2 calm touches on comfort widgets — never on forms or ledgers.

---

## 2. Warm Earthy Sanctuary Color Tokens (`lib/core/theme/app_colors.dart`)

### Adaptive Neutral Surfaces & Brand Primary
| Token | Light Mode (Warm Oat Sanctuary) | Dark Mode (Warm Neutral Charcoal) | Role |
| :--- | :--- | :--- | :--- |
| `scaffoldBg` | `#F7F5F0` | `#161615` | Warm Oat Cream / Warm Neutral Charcoal (zero blue/indigo cast) |
| `cardSurface` | `#FFFFFF` | `#222120` | Borderless `20dp` radius neutral cards |
| `dockSurface` | `#FFFFFF` | `#2A2927` | Floating pill dock (subtle lift above scrolling cards) |
| `textPrimary` | `#232220` | `#F2EFEA` | Warm charcoal / warm off-white primary ink |
| `textSecondary` | `#6E6A63` | `#9B968F` | Muted earthy secondary ink |
| `primary` / `primaryLight` | `#5F873E` | `#88B364` | Muted sage `nestin` brand primary, `+` FAB, active dock circle, switches |

### 6 Muted Earthy Bird Accents
| Mascot | Domain | Light Accent | Dark Accent | Light Hero Wash | Dark Hero Wash |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Roo** *(Terracotta)* | Time, Alarms, Habits & Discipline | `#C96A5B` | `#DA8577` | `#F5E7E3` | `12%` `#DA8577` over `#222120` |
| **Scout** *(Dusty Denim)* | Everyday Assistance, Weather & Utilities | `#5B82A8` | `#7EA3C7` | `#E6EEF5` | `12%` `#7EA3C7` over `#222120` |
| **Seren** *(Muted Periwinkle)* | Wellness, Hydration & Relaxation | `#8276B5` | `#A398D1` | `#ECEAF6` | `12%` `#A398D1` over `#222120` |
| **Pippin** *(Earthy Sage)* | Reading, Hobbies, Bucket List & Quotes | `#558E72` | `#76B094` | `#E6F0EB` | `12%` `#76B094` over `#222120` |
| **Twill** *(Warm Honey Ochre)* | Notes, Packing, Wishlists & Personal Money | `#C99546` | `#DFB066` | `#F7EEDF` | `12%` `#DFB066` over `#222120` |
| **Echo** *(Warm Cinnamon)* | Diary, Mood, Gratitude Jar & Memories | `#B37A4C` | `#CC966B` | `#F4EAE1` | `12%` `#CC966B` over `#222120` |

### Top Navbar Wordmark (`NestinWordmark`)
Lowercase rounded geometric `Text.rich` wordmark (`FontWeight.w700`):
- **`nest`** → `#232220` (Light) / `#F2EFEA` (Dark or over dark sky backdrops)
- **`in`** → `#5F873E` (Light) / `#88B364` (Dark or over dark sky backdrops)

---

## 3. Slim Icons-Only Floating Pill Dock (`MainNavigationScreen`)

- Rendered strictly on root tabs (`Dashboard` and `Nest`) — never on pushed inner screens.
- **Icons-only (zero text labels):**
  - Left: Rounded-grid icon inside a soft sage-tinted active circle (`48×48dp` target + accessibility `Semantics` label).
  - Center: Circular muted sage-green `+` Quick Capture button (`tap` = `QuickCaptureSheet`, `long-press` = `UniversalSearchScreen`).
  - Right: Minimal house/treehouse icon inside a soft sage-tinted active circle (`48×48dp` target + accessibility `Semantics` label).
- Floats `14dp` above bottom safe-area inset (`BorderRadius.circular(30)`) with `#FFFFFF` + soft shadow in Light Mode and `#2A2927` in Dark Mode. Root scroll views reserve `~100dp` bottom padding so content clears the dock cleanly.

---

## 4. Dashboard, Nest & 6 Bird Houses

- **`HomeDashboardScreen`:**
  - Airy `20–22sp` greeting with single-line date + weather (+ compact BeforeYouGo) and understated `Read` pill.
  - Trimmed 4-element Hero Next Alarm card (`#F5E7E3` Light / `12%` muted terracotta Dark): `"Next alarm"` caption + tabular clock, subtitle (`Title · countdown`), active toggle top-right, and Roo sprite bottom-right with **no glowing halo ring**. Tapping opens Alarms directly (`Test Ring` stays in Roo's House / Alarm editor).
  - Neutral Today's Agenda card with soft circular check rings (`48dp` tap targets).
  - Neutral 2-column Quick Check-In row: Hydration card with delicate rising dusty-periwinkle water wave (`CustomPainter`, respects reduced motion) + `+1 Glass`, and Mood card with **5 custom flat desaturated pastel circle faces** (zero glossy OS emojis).
- **`NestTreehouseScreen`:**
  - 2×3 Rooms Grid uses calm borderless `#FFFFFF` / `#222120` cards (no rotating glow borders), borderless `textPrimary + 6dp dot` pills, and gentle `LivingMascotSprite` idle motion.
  - Illustrated Cutaway Treehouse retains 4-phase lighting, 6-room living prop animations, 6-pose `LivingMascotSprite` walking/blinking/circadian sleep, and strict 1-bird-at-a-time thought/speech bubbles.
- **All 6 Bird Houses:** Enforce the **1-Hero Color Rule** — Hero card uses the bird's pale wash (Light) / `12%` tinted `#222120` (Dark) with **no glowing ring behind the sprite**; all Room Tools tiles sit on neutral `#FFFFFF` / `#222120` surfaces.

---

## 5. Accessibility & Performance Guardrails
- Minimum `48×48dp` interactive tap targets on all navbar icons, dock slots, checkboxes/rings, toggles, and room cards.
- Zero `RenderFlex` overflows across `360–390dp` widths in both Light and Dark themes, in English (`en`) and Bahasa Indonesia (`id`).
- `FontFeature.tabularFigures()` on all clocks, countdowns, and numeric counters.
- Full `TickerMode` gating off-tab / backgrounded + `MediaQuery.maybeDisableAnimationsOf(context)` reduced-motion compliance.
