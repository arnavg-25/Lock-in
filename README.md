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

## Development
Commands are in [CLAUDE.md](CLAUDE.md). Font and sound credits are in [CREDITS.md](CREDITS.md).
