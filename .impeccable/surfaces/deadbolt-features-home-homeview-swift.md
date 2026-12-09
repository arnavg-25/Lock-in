---
version: 1
slug: "deadbolt-features-home-homeview-swift"
primary_target: "Deadbolt/Features/Home/HomeView.swift"
related_targets: []
---

# Home (Night Drop)

Scope: Home, the app's first screen, and the path from it into a bolted session. Visitor mode: Operate.
Audience: students studying solo; public App Store, so a first-time visitor must read it unaided.
Task: see today's progress and streak, choose course + minutes, commit a session.
Memorable moment: the slip is swallowed by the verdigris chute and the screen descends into the vault.
Unresolved: course management lives one level down (drawer sheet) — shape in Phase 3.

## Direction contract

THESIS: Starting a session is a bank deposit: one cast-bronze night-depository chute owns Home and you commit a study block by dropping a filled slip into it. Refuses the category default of a preset list over stat cards with a big Start button.

OWN-WORLD: Vault-black wall (#121416) with banker's bottle-green fittings (#1E3A2F); one verdigris plate (#7FBFAE, deep edge #356A5D) as the only large colour field; paper slips (#EFE6D2) with ink in the system face; Bodoni Moda engraved on the plate and in the wordmark; JetBrains Mono for every number; SF Pro for UI copy. No boxed borders or offset hard shadows: depth comes from light (top highlight edge, dark mouth, paper tilt and soft cast shadow).

STORY: The student reads today's deposited minutes and streak, fills the slip (course, minutes), and drops it. The chute swallows the slip, the plate clunks, the view descends into the vault door, which bolts, and the split-flap countdown takes over. Once dropped, it is in the vault until the time is up.

FIRST VIEWPORT: Wordmark top-left, streak top-right; the deposit slip tilted -1.5° in the top third (course row + 25/45/60/90 minutes); the verdigris chute centred, about 300x190 pt, its dark mouth the target; "Deposited today" total in large mono in the bottom third (until Phase 2 records sessions: an honest empty line, no invented numbers). Primary action: drag the slip into the mouth, or tap the chute (a real button with a VoiceOver label).

FORM: Night Drop, position 7 of the ordered list (re-roll round 1), seed:8fd1c0b8e842ef9c. Signature interaction: slip dragged into the mouth is clipped as it slides in, plate clunks with haptic + sound, then a continuous downward descent into the vault door and the split-flap countdown. Motion grammar: single vertical axis, damped, no bounce; Reduce Motion crossfades.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
