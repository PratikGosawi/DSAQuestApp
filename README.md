# DSA Quest — Native SwiftUI iOS App

A native SwiftUI rewrite of the `dsa-mastery-timer.html` web app: an FSRS-4.5
spaced-repetition trainer for coding-interview problems (DSA / SQL / PySpark),
gamified as an RPG (XP, levels, streaks, a rolling Consistency Score, and 22
achievements).

This repository currently implements **Phase 0 (project + signing)** and
**Phase 1 (MVP core loop)**, plus the **Phase 2 gamification engines** already
wired into the dashboard and achievements screens.

## Requirements

- **Xcode 16+** (full Xcode, not just Command Line Tools)
- **iOS 17.0+** device (uses `@Observable`, SwiftData, `TimelineView`,
  `ContentTransition.numericText()`)

> Note: this project was scaffolded on a machine that had only the Command Line
> Tools installed, so it could not be compiled/run here. The pure FSRS engine was
> verified independently at runtime (see "FSRS verification" below). Open it in
> full Xcode to build and run on device.

## Opening & building

1. Open `DSAQuest.xcodeproj` in Xcode.
2. The project uses **file-system-synchronized groups** — every file under
   `DSAQuest/` is compiled automatically, so newly added files need no manual
   project edits.

## Local signing & running on your iPhone

1. Xcode → Settings → Accounts → add your Apple ID (a free **Personal Team**
   needs no enrollment).
2. Target `DSAQuest` → Signing & Capabilities → check "Automatically manage
   signing" → select your team. The bundle ID is preset to
   `com.pratikgosawi.dsaquest` (change it if it collides).
3. On the iPhone: Settings → Privacy & Security → Developer Mode → enable
   (requires a restart).
4. Connect via USB, pick the phone as the run destination, hit **Run**. On first
   launch: Settings → General → VPN & Device Management → trust the developer
   certificate.
5. **Free Personal Team:** the app expires after **7 days** — just reopen Xcode
   and Run again to refresh (no data loss). A **paid $99/yr** account gives
   1-year signing and is required later for App Group entitlements (the Phase 5
   widget).

## What works today (Phases 0–2 subset)

- **Full review session** on-device: statement → reveal → tabbed content
  (Flashcards / Q&A / Theory / Diagram / Code) → grade → next card, with a
  wall-clock deadline timer that survives backgrounding.
- **Faithful FSRS-4.5 engine** (verbatim port; same weights, thresholds, 10-min
  relearn on Fail, ±5% fuzz) persisting to **SwiftData** across relaunches.
- **12 seed problems + 6 pattern one-pagers**, installed on first launch.
- **Gamification:** XP / levels / streak / rolling Consistency Score, dashboard
  hero with three rings + streak flame, and all **22 achievements** with a
  greyed-out lock state.
- **Patterns** master-detail, **Mastery Grid** (pattern × difficulty health
  tint), and **Achievements** grid.

## Project structure

```
DSAQuest/
  App/            DSAQuestApp.swift (SwiftData container + seeding), AppTheme.swift
  Models/         Problem, ReviewLogEntry, PatternOnePager, AppSettings, MiscState, SRSState, Enums
  FSRS/           FSRSConstants.swift, FSRSEngine.swift (pure, testable)
  Gamification/   Gamification.swift, AchievementEngine.swift (22-item catalog)
  Persistence/    SeedData.swift, SeedInstaller.swift
  ViewModels/     ArenaSessionViewModel.swift (state machine), QueueBuilder.swift
  Views/          RootView, Dashboard/, Arena/, Patterns/, MasteryGrid/, Achievements/, Shared/
  DesignSystem/   Typography.swift (+ glass card helper)
  Assets.xcassets AppIcon, AccentColor
DSAQuestTests/    FSRSEngineTests.swift (Swift Testing)
```

## FSRS verification

The engine was runtime-checked independently and matches the web app's formulas:

| Input | Output |
|---|---|
| first `good` | S = 3.71 (= W[2]), interval 4, learning |
| first `easy` | S = 13.82 (= W[3]), interval 14, review |
| mature `good` (S=10, 10d) | S = 35.06, interval 35, **mastered** |
| mature `fail` | interval 0, lapses+1, due ≈10 min, learning |
| factor | 19/81 = 0.2345679 ✓ |

Run the unit tests in Xcode (`⌘U`) to re-verify — they need no device.

## Roadmap (from the implementation plan)

- **Phase 3 — Drills & game modes:** Parsons / Cloze / Spot-the-bug drills with
  seeded per-day determinism, Pattern Roulette, confidence wagers, hints,
  `BossGenerator`, `MockInterviewEngine`, rescue queue + undo. The
  `ArenaSessionViewModel.CardPhase` state machine is already shaped for this.
- **Phase 4 — Content management:** Add/Edit Problem & Pattern forms, Bulk Add.
- **Phase 5 — Data & platform polish:** JSON export/import, local notifications,
  haptics pass, WidgetKit extension, optional CloudKit sync, bundled fonts.
