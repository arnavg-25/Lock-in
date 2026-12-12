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

### Every 7 days: reinstall
A free Apple ID signs the app for 7 days. After that it opens to a blank screen or a "no longer available" alert. Your courses, cards and history are stored on the phone, and reinstalling over the top keeps them.
1. Plug the iPhone into the Mac and unlock it.
2. Open `Deadbolt.xcodeproj`, pick the iPhone as the run destination, and press **⌘R**.
3. If Xcode says the profile has expired or can't be found, go to Signing & Capabilities and press **Try Again**, or toggle *Automatically manage signing* off and on.
4. **Don't delete the app from the phone** to "start fresh". That erases its data.

Free accounts can also have only 3 sideloaded apps at once. Xcode refuses with a "maximum number of apps" error if you go over.

## First launch
One pass, four steps: name your first course → paste some cards (or skip) → set up Guided Access → a 15-minute test bolt with the slip already filled in. To run it again: gear on Home → **Run the first-time setup again**.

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
- **XP:** 1 per minute of a completed session, plus 25% when you earned breaks and used none (the vault bonus), plus a little for break games (up to 10 each, by score). A broken session earns 0.
- **Levels:** each takes 60 XP more than the last (level 2 at 60, level 5 at 600). Titles: Intern → Clerk → Archivist → Librarian → Vault Keeper → Keymaster → Deadbolt, then Deadbolt II, III…
- **Streak:** days (America/Chicago) with at least one completed session. A broken session doesn't count, and doesn't reset it.
- **Streak shields:** every 7th day kept earns a shield (hold up to 3). A missed day spends one instead of resetting the streak.
- **Achievements:** 13, including First Bolt, Zero-break hour, Five-day streak, 10 hours locked, Night owl and Perfect match. New ones slide out of a drawer on the result screen.
- **Stats:** tap "N day streak" under the Deadbolt wordmark. The chain shows the last 14 days (shield-saved days in dark green), the key shows your level, then this week's minutes, totals, and the achievements (tap a tag to see what it's for).

## Settings
The gear on Home: appearance (**Match iPhone**, **Light** or **Dark**), sound effects on/off, how to leave Guided Access, and replaying the first-time setup.

## Accessibility
- Text follows your iPhone's text size up to Accessibility size 2 (AX2). Past that, single words stop fitting a phone line, so the app caps there.
- With **Reduce Motion** on, the slip drop, vault wheel, split-flap timer, level-up stamp and achievement drawer appear without moving. Only short fades remain.
- Every control has a VoiceOver label. The timer, the streak chain and the week chart read out as sentences.

## Cards
Tap the drawer icon on Home to open the **Card Catalog**. Each course has five Leitner boxes (New → Known). Cards you miss in a game drop back to New and come up more often; cards you know move up a box.
- **Add card:** one at a time.
- **Paste a list:** one card per line, `term :: definition` (a tab between them also works). Duplicates and blank lines are skipped. Everything below lands in this box first, so you can fix lines before filing.
- **From Quizlet:** open the set → ⋯ → **Export** → Copy text (keep "Tab" between term and definition, "New line" between rows) → paste.
- **From Anki:** File → Export → *Notes in Plain Text* → AirDrop or save to Files → **Import file**.
- **Import file:** a `.csv` (first two columns), `.tsv` or `.txt` from the Files app. Google Sheets/Excel: File → Download → CSV.
- **Scan a page:** photograph a glossary, a textbook's key terms or your notes. Text is read on the iPhone and never uploaded. Lines like `Term - definition` or `Term: definition` become cards, and wrapped definitions are joined. Anything it can't split is left for you to edit.
- **Why no Canvas or online decks:** Deadbolt has no network access by design, and Canvas has no flashcards to pull. Download course files or slides from Canvas and scan or paste the key-terms pages instead.
- A sample course, "Sample: Cell Biology" (12 cards), is filed on first launch so the games work right away. Delete it from the catalog's ⋯ menu.

### Trade-offs of the free build
- Guided Access holds back notifications until you leave it. The "vault open" notification shows up then.
- **Emergency SOS and incoming calls during Guided Access:** not yet tested on a device. Results will be recorded here after the Phase 2 phone test.
- Screen Time shields (which would keep Phone and Messages usable and need no triple-click) require a paid Apple Developer account. This build doesn't use them.

## Troubleshooting
- **Triple-click does nothing:** Guided Access is off. Settings → Accessibility → Guided Access → On. On iPhones with a Home button, triple-click the Home button.
- **Triple-click opens a menu:** another accessibility shortcut is assigned too. Pick Guided Access, or remove the others under Accessibility Shortcut.
- **The vault opened but I'm still locked in:** that's expected. iOS doesn't let apps end Guided Access. Triple-click, enter the passcode, tap **End**.
- **Forgot the Guided Access passcode:** hold side + volume to force-restart the phone. That session counts as broken.
- **The session shows as broken but I didn't leave:** a broken session means Guided Access ended before the timer did. That includes an iOS crash or restart, or the phone dying. There's no appeal. Start another.
- **Lock in doesn't start the timer:** the timer starts only when Guided Access actually begins. Check that the side-button triple-click shows the Guided Access screen and that you tapped **Start**.
- **No sound:** check the ring/silent switch and **Sound effects** in Settings.
- **App won't open after a week:** it expired. See *Every 7 days: reinstall*.
- **Build fails with a signing error:** set your team (step 2 above). If `Config/Local.xcconfig` exists, check that `DEVELOPMENT_TEAM` has your 10-character Team ID.

## Development
Commands are in [CLAUDE.md](CLAUDE.md). Font and sound credits are in [CREDITS.md](CREDITS.md).
