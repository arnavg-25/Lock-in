# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Stack

Swift 6 + SwiftUI, iOS 17 minimum, iPhone only. SwiftData for local persistence, Swift Charts, Core Haptics, AVFoundation. No backend, no accounts, no analytics, no network calls, no third-party dependencies. Screen Time frameworks (FamilyControls, ManagedSettings, DeviceActivity) only after a paid Apple Developer account exists (Phase 5).

## Users

Students (college first, high school welcome) who have lost the ability to focus because of their phone. They study solo, at a desk or in a library, and want the phone to stop being an option for the length of a study block. The app ships publicly on the App Store, so a stranger must understand the lock, its limits and its first session without help: first run and onboarding matter.

## Product Purpose

Deadbolt turns the phone into a brick for a study session. Once a session is bolted there is no end-early button; the timer runs to zero. The only escape valve is a short (~30 s) study-themed mini-game break built from the student's own flashcards, earned by focused minutes. Success is completed sessions, a kept daily streak, and cards actually learned during breaks.

## Positioning

A lock that is strict on purpose and a break that cannot turn into scrolling: the break IS a flashcard game, so the only thing the phone offers mid-session is more studying.

## Operating Context

- Free Apple ID build: the lock is iOS Guided Access (triple-click side button). Breaking Guided Access early breaks the session.
- Paid build (later): Screen Time shields with an allow-list (Phone, Messages).
- Sessions are 15 min minimum; presets 25 / 45 / 60 / 90.
- Breaks: Rapid Fire, True or False, Match; Leitner-weighted cards; decks per course, bulk import as `term :: definition`.
- Streak days use the America/Chicago day boundary.
- Free-provisioned builds expire every 7 days and are re-run from Xcode.

## Capabilities and Constraints

- No end-early control anywhere in the session UI. The locked screen has exactly one tappable control (Take a break).
- Timer truth is stored start/end timestamps, never a running timer.
- Core logic (XP, levels, streaks, break earning, session status, Leitner) is pure Swift with unit tests.
- Emergency behaviour (SOS, incoming calls under Guided Access) must be tested on the real phone and disclosed in onboarding.
- Open: final app name ("Deadbolt" is a working name).

## Brand Commitments

- Working name: Deadbolt. All art, copy, sounds and content are original to the project.
- Voice: short, dry, a little funny. Serious and strict, but rewarding. Examples: "Bolted. See you in 45." / "The vault is closed. Your feed can wait." / "That's not a break, that's a getaway." / "Break earned. Spend it wisely (on flashcards)."
- Binding visual world (build spec, section 4, confirmed by the owner 2026-12-08): "analog bank vault meets library card catalog"; the spec palette (vault black, gunmetal, steel, brass, paper, ink, red, green); split-flap countdown; vault-wheel lock moment; real index-card flashcards; custom line icons. Not a wellness app, not a SaaS dashboard.
- Owner revision (2026-12-08): the Phase 1 rendition read as "AI with blocks". Boxy hard borders and offset hard shadows on everything are retired as the default; render the world as real material (machined steel, light on metal, paper with weight) and let screens flow into one another. Fonts are open again: Impeccable picks OFL faces from the vault/catalog world (mono stays for timers and numbers).
- Owner revision (2026-12-09): brass/yellow read as boring. The palette is now banker's green + verdigris: bottle green (#1E3A2F) replaces gunmetal for fittings, verdigris (#7FBFAE) replaces brass as the one hardware accent. The typewriter face on paper read as AI and is retired; paper uses the system face. See DESIGN.md.
- Motion priorities, all four named by the owner: the bolting ritual, the locked countdown, the flashcard break, and continuous movement between screens.

## Evidence on Hand

None yet. No users, testimonials, or metrics exist; none may be invented. One seeded sample deck will exist for testing.

## Product Principles

1. Strict beats negotiable: no soft exits, no hidden end-early paths.
2. Every break is studying in disguise.
3. Honest about limits: say plainly what the free build cannot block and what iOS lets the user undo.
4. Rewards are earned and tactile: progress should feel mechanical and heavy, not confetti.
5. One hand, one glance: primary actions in the bottom third, state readable at a distance on a desk.

## Accessibility & Inclusion

- 4.5:1 text contrast; state shown by text + icon, never colour alone.
- VoiceOver labels on every control; Dynamic Type to at least XL without breaking layouts.
- Respect Reduce Motion for every flourish (vault spin, flaps, stamps).
- Owner revision (2026-12-09, later): copper read as orange. The hardware accent is now verdigris (#7FBFAE, aged-copper patina) with a deep patina edge (#356A5D). Still metal, still the vault, now cool instead of warm.
