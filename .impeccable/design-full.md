---
name: Deadbolt
description: A study lock for iPhone. A bank vault after hours.
colors:
  vault-black: "#121416"
  pit: "#0B0C0D"
  bottle-green: "#1E3A2F"
  bottle-green-deep: "#18302A"
  steel: "#5B636B"
  steel-light: "#A9AEB3"
  verdigris: "#7FBFAE"
  verdigris-deep: "#356A5D"
  paper: "#EFE6D2"
  ink: "#1B1B1B"
  ink-faded: "#55504A"
  locked-red: "#E5484D"
  locked-red-deep: "#8F2A2E"
  unlocked-green: "#3FB27F"
  card-red: "#C8453C"
  card-blue: "#7FA6C9"
typography:
  display:
    fontFamily: "Zilla Slab Bold (OFL, bundled)"
    fontSize: "40pt, scales with largeTitle"
    fontWeight: 900
  title:
    fontFamily: "Zilla Slab Bold / SemiBold"
    fontSize: "30pt, scales with title"
    fontWeight: 700
  heading:
    fontFamily: "Zilla Slab Bold / SemiBold"
    fontSize: "22pt, scales with title3"
    fontWeight: 700
  body:
    fontFamily: "SF Pro (system)"
    fontSize: "17pt Dynamic Type body"
    fontWeight: 400
  fill-in:
    fontFamily: "SF Pro (system)"
    fontSize: "title3"
    fontWeight: 600
  label:
    fontFamily: "SF Pro (system)"
    fontSize: "caption, uppercase, tracking 1.4"
    fontWeight: 600
  mono:
    fontFamily: "JetBrains Mono Deadbolt (OFL, bundled)"
    fontSize: "15-17pt; counters size to width"
    fontWeight: 500
rounded:
  none: "0pt"
  tight: "2pt"
  cell: "3pt"
  plate: "6pt"
spacing:
  xxs: "4pt"
  xs: "8pt"
  s: "12pt"
  m: "16pt"
  l: "24pt"
  xl: "32pt"
  xxl: "48pt"
components:
  plate-primary:
    backgroundColor: "{colors.verdigris}"
    textColor: "{colors.ink}"
    rounded: "{rounded.plate}"
    height: "56pt min"
  plate-secondary:
    backgroundColor: "{colors.bottle-green}"
    textColor: "{colors.paper}"
    rounded: "{rounded.plate}"
    height: "56pt min"
  plate-danger:
    backgroundColor: "{colors.locked-red}"
    textColor: "{colors.ink}"
    rounded: "{rounded.plate}"
  deposit-slip:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.tight}"
    padding: "16pt"
  index-card:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.tight}"
  flap-cell:
    backgroundColor: "{colors.bottle-green}"
    textColor: "{colors.verdigris}"
    rounded: "{rounded.cell}"
---

# Design System: Deadbolt

## Overview

**A bank vault after hours.** Deadbolt locks a student's phone for a study block, and its interface is the vault they lock it in: vault-black walls, banker's bottle-green fittings, polished verdigris hardware, and paper (deposit slips and index cards) that carries everything the student writes. The mechanism is always physical: you drop a slip into a night-depository chute to start, a vault door throws its bolts, split-flap digits count down.

It is strict on purpose and never cute. Depth comes from **light on material** (a lit top edge, plate thickness, paper casting a soft shadow on steel), never from outline boxes or offset slabs. Motion runs on one vertical axis: things drop in, the view descends into the vault, and rises back out.

Key characteristics:
- One verdigris plate is the largest colour field on a screen; everything else is black, green and paper.
- Paper is where the user's own words live; metal is where the app's machinery lives.
- Numbers are always mono; the engraved serif is reserved for the wordmark, titles and words cast into metal.

## Colors

### Primary
- **Verdigris** (`#7FBFAE`): the one hardware accent. Chute plate, primary plate button, wordmark, flap digits, the vault wheel's handwheel. `verdigris-deep` (`#356A5D`) is its thickness edge, screw heads and the rule on a slip.

### Secondary
- **Bottle green** (`#1E3A2F`): fittings and panels: flap leaves, the vault door face, secondary plates. `bottle-green-deep` is the shadowed lower flap leaf.

### Neutral
- **Vault black** (`#121416`) ground; **pit** (`#0B0C0D`) for wells and the chute's mouth.
- **Paper** (`#EFE6D2`) with **ink** (`#1B1B1B`) and **faded ink** (`#55504A`).
- **Steel / steel-light**: rules and secondary text on dark (steel-light passes 4.5:1 on black and green).

### State
- **Locked red** `#E5484D`, **unlocked green** `#3FB27F`. Always paired with a word or icon, never colour alone.

### Named Rules
- **The One Plate Rule.** At most one verdigris plate per screen, and it is the primary action.
- **Paper Is the User's.** Anything the user typed or chose sits on paper; the app never prints its own chrome on paper.
- Every text pair is unit-tested for contrast (`Contrast.textPairs`, `Contrast.uiPairs`).

## Typography

- **Engraved (Zilla Slab, Black/Bold):** the wordmark, screen titles, section headings, words cast into a plate ("NIGHT DEPOSITORY", uppercase, tracked).
- **UI (SF Pro, system):** all body copy, buttons, form labels and filled-in values. Follows Dynamic Type natively.
- **Mono (JetBrains Mono):** timers, minutes, counts. Every measurement and nothing else.
- Labels: caption weight semibold, uppercase, tracking 1.4 (`.dbLabelStyle()`), used as form field names, never as a kicker above a heading.

## Layout

- 4-pt scale (`Theme.Space`), screen margins 24pt.
- Primary actions live in the lower half: on Home the slip and chute travel as one unit low on the screen.
- At accessibility text sizes, screens that no longer fit become scrollable (`ViewThatFits`) instead of truncating.
- iPhone only, portrait.

## Elevation & Depth

- **Plates:** 1pt lit top edge (white 32% on verdigris, 9% on green) + 3pt thickness in the deep tone below. Pressing sinks the plate onto its thickness.
- **Paper:** contact shadow (black 35%, r1 y1) + soft cast shadow (black 55%, r14 y10).
- **Wells:** pit-coloured, with a darker upper wall.
- No offset hard shadows, no outline-box borders, no glass, no gradients.

## Shapes

Machined, nearly square: plates 6pt continuous corners, flap cells 3pt, paper 2pt. Minute boxes on a slip are square printed boxes.

## Components

### Plate buttons (`.plate`, `.plate(.secondary)`, `.plate(.danger)`)
Verdigris / green / red plates, min height 56pt, haptic on press, sink 3pt when pressed. Disabled: pit fill, no edge.

### Deposit slip
Paper form: "Deposit slip" label, verdigris-deep rule, course menu (fill-in font), four minute boxes (25/45/60/90; selected = inked black), and a line stating the breaks it earns. Tilted -1.5° at rest; leans with the drag.

### Night-depository chute (signature)
Verdigris plate with four screws, engraved "NIGHT DEPOSITORY", a pit-black mouth whose lip warms toward paper as a slip approaches, and "Drag the slip in, or tap to drop". It is a real button (VoiceOver: "Drop the slip. Bolt <course> for <n> minutes."). Drop sequence: slip squares up over the slot (0.3s, ease-out) → is pulled in, clipped at the mouth's centre line (0.42s, accelerating) → plate thuds → the view descends into the vault (0.8s ease-in-out).

### Vault door + split-flap countdown
The door bolts (0.95s, clunk haptic + sound), steps back to 128pt, and verdigris-on-green split-flap digits cascade to the remaining time.

### Session stage (lock in → locked → result)
One stage below Home, so the vault door carries through every step:
- **Lock in:** the door is open. Engraved title "Lock in", the verdigris instruction "Triple-click the side button, then tap Start.", and a paper setup card that is open the first time. "Take the slip back" is pinned at the bottom.
- **Locked:** the door bolts (clunk), steps back to 112pt, and the flaps cascade. Below: the course, "Bolted. See you in N.", then in the bottom third "Breaks available: N" and the only control, a "Take a break" plate (disabled at 0, with "Next break in mm:ss").
- **Result:** a state label with an icon (green "Vault open" or red "Broken"), an engraved one-liner, a plain summary line, and a "Back to the slip" plate. Rising back to Home issues a fresh slip from above.

### Hold-to-confirm
Holding the chute plate for 1.2 s drops the slip. Twelve haptic steps escalate, and a paper edge slides along the mouth's lip as progress. Releasing early springs back. VoiceOver activates it directly.

### Index card
Paper with red header rule, blue ruling, grain, seeded ±1.5° tilt and the paper shadow.

### Line icons
Custom 24-grid line icons, one stroke weight, square caps; verdigris on dark by default.

### Card Catalog (Leitner boxes)
Opened from the drawer icon on Home. Engraved "Card Catalog", a segmented course switcher (verdigris selection), then five pit wells, New / Shaky / Okay / Good / Known, filled with paper strips up to 16 per well and a mono count. Selecting a well rings it in verdigris and lifts its strips 4pt. The list below swaps with a 200 ms crossfade. Cards sit on a paper panel with a red header rule. "Paste a list" (secondary) and "Add card" are pinned to the bottom. Missed cards drop to New; known cards move up one box.

### Card editor and Paste a list
Card editor: front and back fields on a paper panel. Adding keeps the sheet open for the next card. Paste a list: a mono editor on paper, one `term :: definition` per line (a tab also works), with a live "N cards, M skipped" summary and a "File N cards" plate.

### Break flow (inside the locked phase)
"Take a break" swaps the countdown for the break and shrinks the door to 64pt; the session clock keeps running.
- **Picker:** "Pick your break", two grouped lists, "Study <course>" (Rapid Fire, True or False, Match) and "Rest your brain" (Lock Pick, Combination, Ledger). Each row has a drawn verdigris glyph, a title and a blurb. Card games grey out with the reason when the course has under 4 cards. "Not now, back to the vault" keeps the break banked.
- **Game frame:** engraved title, mono score in verdigris, and a 30-second split-flap clock top right. Controls live in the bottom third (plates, or the dial itself).
- **Games:** Rapid Fire (index card flips; swipe or Knew it / Didn't), True or False (card shows a term and a back; streak multiplier ×1–×4), Match (4 paper fronts vs 4 shuffled backs), Lock Pick (stop the pointer in the verdigris notch; the notch narrows and the pointer speeds up each level), Combination (watch the 6-position dial, tap the sequence back), Ledger (sums in the counter face, four plate answers).
- **Result:** "BREAK OVER", the score ticks up like an odometer in the counter face (under 600 ms; instant with Reduce Motion), a one-line summary, and "Back in the vault". No play again.

### Stats ("Your keys", key chain)
Opened by tapping the streak at the top right of Home (mono number, verdigris once today counts). Zilla Slab "Your keys"; a 64pt verdigris counter streak with "day streak"; the last 14 days as interlocking chain links (kept verdigris, missed bottle-green, today dashed until kept; links fill in left to right, 30 ms apart, instant with Reduce Motion); the master-key plate (paper key drawing, "Level N · Rank", mono XP, verdigris bar); "This week" Swift Charts bars (bottle-green, today verdigris, Chicago days); a totals line (banked, sessions, % kept); the Key board: achievements as paper key tags with a punched hole, locked tags dashed; tapping a tag flips it to show what it was for, when, or what is left.

### Result progress ledger
Under the session result: "+N XP" in mono verdigris (with the vault bonus noted), "Level N" or "Level up: N", the XP bar filling over 0.5 s, the rank and XP to the next level, and one "Earned: <achievement>" line per new achievement.

### Light appearance (the vault by day)
Every token in Theme has a day and a night value. Day: ground #EDE8DC, fittings #D5E3DB (lower flap leaf #C8D9CF), recess #C9D2CC with a #AEB9B2 upper wall, paper #FBF7EC, steel #737B81, text #1B1B1B / #4C5550, verdigris #2E6B5B (deep #1E4A3F) with paper text on verdigris plates (`Theme.onAccent`), red #B02E33, green #1C7049, softer cast shadow (18%). The chute's slot stays pit-black in both. Contrast pairs for both appearances are unit-tested.

### Settings sheet
Gear (drawn safe-dial icon) beside the catalog drawer on Home. "Appearance" segmented control (Match iPhone / Light / Dark), then "Leaving Guided Access": triple-click, passcode, End, and the force-restart fallback.

## Do's and Don'ts

### Do:
- Do start every session with a physical act (the drop) and let the screen move with it.
- Do keep numbers in mono and words in SF Pro; reserve Zilla Slab for engraving.
- Do honour Reduce Motion: drops, descents and flaps become fades and instant swaps.
- Do label synthetic sample data in code and replace it before release.

### Don't:
- Don't add outline-box borders or offset hard shadows to fake depth.
- Don't put a kicker/eyebrow label above a heading.
- Don't use a typewriter or "technical" mono for prose; mono is only for measurements.
- Don't add a second verdigris plate or an end-early control to a bolted session.
- Don't use glass, gradients, SF Symbols in chrome, or emoji icons.
