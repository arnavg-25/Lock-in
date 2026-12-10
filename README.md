# Deadbolt

A study lock for iPhone. You bolt the phone for a session and flip through index cards until the timer opens the vault.

Built with SwiftUI for iOS 17+. It has no accounts, no network and no third-party code.

## Run it on your iPhone (free Apple ID)
1. Open `Deadbolt.xcodeproj` in Xcode.
2. Set your signing team. Pick **one** of these:
   - Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and set `DEVELOPMENT_TEAM` to your Team ID. This file is gitignored.
   - Or, in Xcode, open target **Deadbolt** → Signing & Capabilities and choose your *Personal Team*. Xcode writes this into `project.pbxproj`. Don't commit that change.
3. Plug in the iPhone and trust the computer. On the phone, go to Settings → Privacy & Security → **Developer Mode** → On (the phone restarts).
4. Pick your iPhone as the run destination and press **⌘R**.
5. On first launch, go to Settings → General → VPN & Device Management, open your developer profile, and tap **Trust**.

**Free-account limit:** the app stops launching after 7 days. To renew it, plug in the phone and press ⌘R again. Your data stays.

## How a session works (free Apple ID: Guided Access)
1. Fill in the deposit slip: course, minutes (25/45/60/90, or `···` for any length from 15 min to 4 h), and how often a break is earned (default: one per 25 focused minutes).
2. Drag the slip into the night-depository slot, or press and hold the verdigris plate for about a second.
3. **Lock in:** triple-click the side button, then tap **Start**. The timer starts the moment Guided Access does. Before that, "Take the slip back" cancels and nothing is recorded.
4. While locked, the app shows the countdown, the course and "Breaks available". There is no end-early button.
   **Take a break** opens a picker of six 30-second games. Study games use only this course's cards (Rapid Fire, True or False, Match; they need 4+ cards). Brain games need none (Lock Pick, Combination, Ledger). The session clock keeps running during a break.
5. **Ending:** when the timer hits zero the vault opens. Triple-click, enter your Guided Access passcode, and tap **End** (top left). iOS doesn't let an app end Guided Access on a personal iPhone (only on supervised, managed devices), so this step is always yours. Forgot the passcode? Force-restart the phone. If you leave Guided Access before the end, the session counts as **broken**.

The timer runs on stored start and end times, so it survives screen lock, backgrounding and relaunch.

### One-time Guided Access setup
1. Settings → Accessibility → Guided Access → **On**.
2. Passcode Settings → **Set Guided Access Passcode**. Pick one you won't type on reflex, or have a friend set it.
3. In Passcode Settings, turn **Face ID off**. Otherwise a glance lets you out.

If the triple-click opens a menu instead, another accessibility shortcut is also assigned. Pick Guided Access from the menu, or remove the others in Settings → Accessibility → Accessibility Shortcut.

## Progress
- **XP:** 1 per minute of a completed session, plus 25% when you earned breaks and used none. A broken session earns 0.
- **Levels:** each takes 60 XP more than the last (level 2 at 60, level 5 at 600), each with a rank from Teller up to Master of the Vault.
- **Streak:** days (America/Chicago) with at least one completed session. A broken session doesn't count, and doesn't reset it.
- **Stats:** tap the streak at the top right of Home. The chain shows the last 14 days, the key shows your level, then this week's minutes, totals, and 12 achievements (tap a tag to see what it's for).

## Appearance
The gear on Home opens Settings: **Match iPhone**, **Light** or **Dark**.

## Cards
Tap the drawer icon on Home to open the **Card Catalog**. Each course has five Leitner boxes (New → Known). Cards you miss in a game drop back to New and come up more often; cards you know move up a box.
- **Add card:** one at a time.
- **Paste a list:** one card per line, `term :: definition` (a tab between them also works). Duplicates and blank lines are skipped.
- A sample course, "Sample: Cell Biology" (12 cards), is filed on first launch so the games work right away. Delete it from the catalog's ⋯ menu.

### Trade-offs of the free build
- Guided Access holds back notifications until you leave it. The "vault open" notification shows up then.
- **Emergency SOS and incoming calls during Guided Access:** not yet tested on a device. Results will be recorded here after the Phase 2 phone test.
- Screen Time shields (which would keep Phone and Messages usable and need no triple-click) require a paid Apple Developer account. This build doesn't use them.

## Development
Commands are in [CLAUDE.md](CLAUDE.md). Font and sound credits are in [CREDITS.md](CREDITS.md).
