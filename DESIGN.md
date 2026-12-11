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

<!-- impeccable:design-map -->
Name: Deadbolt
Colors: primary accent, the one hardware plate: verdigris #7FBFAE; fittings, panels, flap leaves: bottle-green #1E3A2F; ground: vault-black #121416; the user's words: slips, cards: paper #EFE6D2 (+2 more in the sidecar)
Fonts: Zilla Slab Bold (OFL) (display, title); Zilla Slab SemiBold (heading); SF Pro (system) (body, fill-in, label); JetBrains Mono Deadbolt (OFL (mono)
Spacing: xxs 4pt, xs 8pt, s 12pt, m 16pt, l 24pt, xl 32pt, xxl 48pt
Radius: none 0pt, tight 2pt, cell 3pt, plate 6pt
Elevation:
- Plates: 1pt lit top edge (white 32% on verdigris, 9% on green) + 3pt thickness in the deep tone below.
- Paper: contact shadow (black 35%, r1 y1) + soft cast shadow (black 55%, r14 y10).
- Wells: pit-coloured, with a darker upper wall.
Don't:
- Don't add outline-box borders or offset hard shadows to fake depth.
- Don't put a kicker/eyebrow label above a heading.
- Don't use a typewriter or "technical" mono for prose; mono is only for measurements.
- Don't add a second verdigris plate or an end-early control to a bolted session.
- Don't use glass, gradients, SF Symbols in chrome, or emoji icons.
Do:
- Do start every session with a physical act (the drop) and let the screen move with it.
- Do keep numbers in mono and words in SF Pro; reserve Zilla Slab for engraving.
- Do honour Reduce Motion: drops, descents and flaps become fades and instant swaps.
- Do label synthetic sample data in code and replace it before release.
- Do pair every colour with a light value (DayPalette): pale banking hall ground #EDE8DC, pale green fittings #D5E3DB, deep verdigris #2E6B5B as the accent with paper text on plates. Settings → Appearance: Match iPhone / Light / Dark.
- Do keep a break inside the vault: it shrinks the door, never leaves the locked stage, and ends on its own after 30 s.
- Do stamp a level-up: a verdigris plate with rivets lands at scale (180 ms) and the ledger jolts once (280 ms). New achievements rise out of a recessed drawer as paper strips. Every step stays under 600 ms; Reduce Motion shows the end state.
- Do cap text at AX2 app-wide and plate labels at AX1. Past that, rows stack (ViewThatFits) and screens scroll; never break a word mid-line.
- Do keep onboarding to four steps, with a progress bar of four capsules: course → cards → Guided Access → test bolt. Actions pinned at the bottom behind a 1 pt hairline.
Components (full file): plates, deposit slip, chute, vault door + flaps, session stage, hold-to-confirm, index card, line icons, Card Catalog, card editor, break flow, Stats (key chain), result progress ledger, level plate, achievement drawer, onboarding, app icon (tools/make_icon.swift).
Full: .impeccable/design-full.md (read a section when you need its detail)
