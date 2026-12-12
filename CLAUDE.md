# Deadbolt

Native iPhone study-lock app. You lock the phone for a study session and review index cards while it's bolted.

## Stack
- Swift 6 (strict concurrency) + SwiftUI, iOS 17.0+, iPhone only, portrait, dark.
- SwiftData (persistence), Swift Charts, Core Haptics, AVFoundation.
- **No third-party dependencies. No network. No analytics.**
- Tests use Swift Testing (`import Testing`) in the hosted `DeadboltTests` target.
- The project file is hand-maintained and uses synchronized folders (objectVersion 77). New files under `Deadbolt/` or `DeadboltTests/` are picked up with no pbxproj edits.

## Commands
Build:
```bash
xcodebuild build -project Deadbolt.xcodeproj -scheme Deadbolt -destination 'platform=iOS Simulator,name=Deadbolt 16 Pro Max' -derivedDataPath build/DerivedData
```
Test:
```bash
xcodebuild test -project Deadbolt.xcodeproj -scheme Deadbolt -destination 'platform=iOS Simulator,name=Deadbolt 16 Pro Max' -derivedDataPath build/DerivedData
```
Screenshots (iPhone SE + 16 Pro Max, written to `screenshots/`):
```bash
tools/screenshots.sh            # default shots
tools/screenshots.sh flaps vault  # specific Design Lab sections
tools/screenshots.sh home-light   # any shot + "-light" captures Light appearance
```
Regenerate assets (needs a Python venv with fontTools in `tools/.venv`):
- `tools/make_fonts.py` cuts static font instances.
- Sounds are CC0 recordings from Kenney Interface Sounds (sources in CREDITS.md).

Debug-only launch args:
- `-designLab [section]` opens the hidden Design Lab. In any build you can also long-press the "Deadbolt" wordmark on Home.
- `-fixture` uses an in-memory store with sample courses and two weeks of synthetic session history. It also skips the notification prompt.
- `-dropSlip` drops the slip on launch.
- `-simulateLock` stands in for Guided Access, which the simulator lacks: arming engages it after 1.5 s.
- `-breakAfter N` drops the simulated lock N seconds in, producing a broken session.
- `-sessionSeconds N` shortens every session to N seconds.
- `-showSettings` opens Settings. `-stats` opens Stats. `-catalog` opens the Card Catalog. `-showLength` opens the length sheet.
- `-breakGame <picker|rapidFire|trueFalse|match|lockPick|combination|ledger>` (with `-simulateLock -dropSlip`) opens a break on the sample course; add `-breakResult` for the result screen.
- Debug builds also offer 1- and 5-minute lengths in the custom-length sheet, for on-device testing.

## Secrets rule
- There are **no API keys or secrets** in this project, and none may be added.
- The signing team lives only in `Config/Local.xcconfig`, which is gitignored. Copy it from `Config/Local.xcconfig.example`. Never commit an Apple ID or Team ID.
- Before every commit, run `git diff --cached --name-only` and confirm none of these are staged: `Local.xcconfig`, `xcuserdata`, `DerivedData`/`build/`, `.env*`, certs or profiles, `.claude/settings.local.json`.

## Lock providers: free vs paid
- All locking goes through `protocol LockProvider` (`Deadbolt/Core/Lock/LockProvider.swift`).
- **Free Apple ID (now):** `GuidedAccessLockProvider` (Phases 2–4). It uses `UIAccessibility.isGuidedAccessEnabled` / `requestGuidedAccessSession`. No private API and no workarounds.
- **Paid developer account (Phase 5, only after the owner confirms):** `ScreenTimeLockProvider` with FamilyControls / ManagedSettings / DeviceActivity. Family Controls is unavailable on a free account. There is no supported workaround, so do not attempt one.

## Rules
- **Core logic must stay pure and tested.** Session timing, scheduling, streaks, spaced repetition and formatting live in plain Swift types with no UI or system side effects, and each change ships with Swift Testing coverage.
- Pure static helpers on SwiftUI view types must be `nonisolated` (view types are MainActor; tests run off the main actor).
- The design system lives in `Deadbolt/DesignSystem`. Use `Theme` colors and `Font.db*` styles only.
- Design rules: see `DESIGN.md`. In short:
  - No glass, no gradients, no default `List`/`Form`, no SF Symbols in the UI chrome, no emoji icons.
  - Depth comes from light on material (plates with a lit edge and thickness, paper with a soft cast shadow). No boxed borders or offset hard shadows (owner revision 2026-12-08).
  - Mono type is only for timers and numbers.
- Don't use `ViewThatFits` around the Home or session screens. Its branches fought mid-animation on small phones. Use a `ScrollView` at accessibility text sizes instead.
- Geometry readers placed under visual transforms see the transformed frame. Record a frame only while the view is at rest.
- Session flow lives in `SessionController`: slip → lock in → locked → result. A `Session` row exists only once the lock engages.
- Design context: `PRODUCT.md` and `DESIGN.md` (Impeccable).
