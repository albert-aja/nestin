# Nestin Mobile — Crisp Neutral Open-Canvas Sanctuary (`DESIGN.md`)

> **Brand Essence:** A calm, crisp, adult **Everyday Assistant & Personal Improvement Sanctuary** where users feel at home (*"nest in"*) — neither cold corporate SaaS nor muddy sepia card soup. Holds up identically from the Dashboard and Nest Treehouse all the way into dense utility screens like Alarms, Tasks, Timers, Digital Discipline, Personal Money, Notes, Diary, and Settings (strictly personal & offline-first; never a banking or payment app).

---

## 1. Permanent Visual & Structural Rules

1. **Open-Canvas Inner Screens (Zero "Card Soup"):**
   - Inner utility screens (`Alarms`, `Edit Alarm`, `Tasks & Routines`, `Calendar`, `Reminders`, `Pomodoro & Timers`, `Digital Discipline`) float directly on one continuous flat canvas (`#FFFFFF` Light / `#101012` Dark).
   - Hierarchy comes from generous `20–24dp` horizontal margins, open vertical rhythm, typography contrast, and ultra-thin `0.5dp` hairline dividers (`#E6E6EA` Light / `#232328` Dark) — never stacked rounded-rectangle card boxes around every row, time wheel, or toggle.
2. **Outer Shell & 1-Hero Color Rule (`Dashboard`, `Nest`, Bird Houses):**
   - Root hubs where subtle surface lift is needed sit on `#F7F7F5` (Light) with `#FFFFFF` borderless cards, or `#101012` (Dark) with `#1C1C1F` elevated surfaces.
   - At most **one** top focal/Hero card per hub receives a soft domain-tinted wash; all secondary surfaces remain neutral with zero outline borders and zero neon halo rings.
3. **Single Top-Right `+` Icon Button (Dock-Free Inner Screens):**
   - All pushed inner screens remain **dock-free** (no bottom floating navbar) and **FAB-free** (zero chunky bottom `New ...` floating pills).
   - Primary creation uses a single delicate domain-accent `+` icon button (`48×48dp` tap target, no pill wrapper) in the top-right AppBar.
4. **True-to-Life Smaller Mobile Typography (`360–390dp` Scale, Humanist Sans-Serif Only):**
   - Single clean humanist sans-serif (`Plus Jakarta Sans` / `DM Sans` fallback), favoring `Regular` (`w400`) and `Medium` (`w500`) over heavy bolding:
     - **AppBar / Page Title:** `17–18sp` (`w600`)
     - **Hero Metric (Screen Time / Clocks):** `32–40sp` (`w500–w600`, `FontFeature.tabularFigures()`)
     - **Full-Screen Timer / Bedside Alarm:** `56–64sp` (`w500–w600`, `FontFeature.tabularFigures()`)
     - **List / Item Title:** `14sp` (`w500`)
     - **Secondary Body / Row Value:** `13sp` (`w400`)
     - **Metadata / Captions / Presets:** `11–11.5sp` (`w400–w500`)
5. **Slim Interactive Elements, Icon-Only Swipes & Calm Motion:**
   - **Check Rings:** Petite `18–20dp` circular spring check rings inside invisible `48×48dp` tap targets.
   - **Swipe Actions (`SwipeActionCard`):** Icon-only gently scaling glyph on soft Semantic Sage (complete/advance) or soft Coral (delete) with zero text labels so nothing clips mid-drag, paired with a 4-second Undo snackbar.
   - **Progress & Tabs:** Ultra-thin `2.5–4dp` smoothly animated progress bars (`TweenAnimationBuilder`), flat text tabs with a `2dp` animated underline over a `0.5dp` hairline, and crisp white-thumb switches.

---

## 2. Crisp Neutral Sanctuary Color Tokens (`lib/core/theme/app_colors.dart`)

### Adaptive Neutral Surfaces & Inks (Zero Muddy Brown/Sepia, Zero Blue/Indigo Cast)
| Token | Light Mode (Crisp Sanctuary) | Dark Mode (True Neutral Charcoal) | Role |
| :--- | :--- | :--- | :--- |
| `openCanvas` | `#FFFFFF` | `#101012` | Continuous flat canvas for all inner utility screens |
| `scaffoldBg` | `#F7F7F5` | `#101012` | Root hub / subtle-lift backdrop |
| `cardSurface` / `sheetSurface` | `#FFFFFF` | `#1C1C1F` | Root hub cards & modal bottom sheets |
| `dockSurface` | `#FFFFFF` | `#1C1C1F` | Floating root 3-slot pill dock |
| `textPrimary` | `#18181A` | `#F2F2F4` | Crisp charcoal / crisp off-white primary ink |
| `textSecondary` | `#6C6C72` | `#9A9AA2` | Neutral secondary ink |
| `textMuted` | `#8E8E93` | `#787880` | Caption / metadata ink |
| `hairline` / `border` | `#E6E6EA` | `#232328` | Ultra-thin `0.5dp` hairline dividers |
| `bedsideBg` / `bedsideSheet` | `#101012` | `#18181B` | Dark bedside alarm/timer alert & challenge surfaces |
| `primary` / `primaryLight` | `#5F873E` | `#88B364` | Nestin brand wordmark & root dock `+` accent |

### Sparing Domain Accents & Semantic Status
| Mascot / Role | Domain | Light Accent | Dark Accent | Light Hero Wash | Dark Hero Wash |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Roo** *(Clean Coral)* | Time, Alarms, Tasks, Timers & Discipline | `#E25D48` | `#E8725E` | `#FBECE9` | `12%` `#E8725E` over `#1C1C1F` |
| **Semantic Sage / Pippin** | Completion, Healthy Allowances, Breaks, Reading | `#558E72` | `#76B094` | `#E6F0EB` | `12%` `#76B094` over `#1C1C1F` |
| **Scout** *(Dusty Denim)* | Everyday Assistance, Weather & Utilities | `#5B82A8` | `#7EA3C7` | `#E6EEF5` | `12%` `#7EA3C7` over `#1C1C1F` |
| **Seren** *(Muted Periwinkle)* | Wellness, Awakening Handoff, Hydration & Aid | `#8276B5` | `#A398D1` | `#ECEAF6` | `12%` `#A398D1` over `#1C1C1F` |
| **Twill** *(Warm Ochre)* | Notes, Packing, Wishlists & Personal Money | `#C99546` | `#DFB066` | `#F7EEDF` | `12%` `#DFB066` over `#1C1C1F` |
| **Echo** *(Warm Cinnamon)* | Diary, Mood, Gratitude Jar & Memories | `#B37A4C` | `#CC966B` | `#F4EAE1` | `12%` `#CC966B` over `#1C1C1F` |

> **Accent Restraint:** Roo Clean Coral (`#E25D48` / `#E8725E`) is used strictly for 1–2 focal cues per screen (top-right `+`, active underline, active switch track, primary gesture/play orb). Never flood every button, circle, or row with coral, and never leak stock green or loud yellow/amber into Roo screens.

---

## 3. Slim Icons-Only Floating Pill Dock (`MainNavigationScreen`)

- Rendered strictly on root tabs (`Dashboard` and `Nest`) — never on pushed inner screens.
- Left: Dashboard grid icon (`48×48dp` target). Center: Nestin sage `+` Quick Capture button (`tap` = `QuickCaptureSheet`, `long-press` = `UniversalSearchScreen`). Right: Nest cottage icon (`48×48dp` target).
- Accompanied in the global root overlay by:
  - **Full-Screen Ringing Overlay:** Covers all routes immediately when an Alarm or Custom Timer fires (including over Android lock screen and from killed state).
  - **Floating Mini-Timer Pill:** Slim tappable pill when a Pomodoro or Custom Timer runs in the background while navigating elsewhere in Nestin.

---

## 4. Accessibility & Performance Guardrails
- Minimum `48×48dp` interactive tap targets on all AppBar icons, dock slots, check rings, petite icon toggles, switches, and gesture controls.
- Zero `RenderFlex` overflows across `360–390dp` widths in both Light (`#FFFFFF`) and Dark (`#101012`) themes, in English (`en`) and Bahasa Indonesia (`id`).
- `FontFeature.tabularFigures()` on all clocks, scroll wheels, countdowns, and screen-time metrics.
- Full `TickerMode` gating off-tab / backgrounded + `MediaQuery.maybeDisableAnimationsOf(context)` reduced-motion fallbacks (including tap triggers on gesture-orb screens).
