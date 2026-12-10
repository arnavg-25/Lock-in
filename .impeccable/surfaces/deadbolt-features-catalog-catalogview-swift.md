---
version: 1
slug: "deadbolt-features-catalog-catalogview-swift"
primary_target: "Deadbolt/Features/Catalog/CatalogView.swift"
related_targets: []
---

# Card Catalog

Scope: Deadbolt/Features/Catalog (opened from the drawer icon on Home). Visitor mode: Operate.
Audience: a student between sessions, adding and fixing cards for a course; also checks what they know.
Job: see each course's cards by Leitner box, add cards one by one or paste a list, edit or delete cards, add/rename/delete courses.
Constraints: native navigation (push from Home, edge-swipe back), 44pt targets, Dynamic Type, VoiceOver labels; mono only for counts.
Chosen direction: Leitner boxes (decision round, user pick). Memorable moment: a course's five box wells filled with paper strips at real counts.
Open decisions: none.

## Direction contract

THESIS: A course is shown as the five Leitner boxes its cards move through, so progress leads and the cards sit one tap below. Refuses the category default of a grouped list of decks with a card count chevron.
OWN-WORLD: Vault-black ground; a bottle-green course switcher; five pit-black box wells holding paper card edges stacked to the real count; verdigris mono counts with small caps labels (New, Shaky, Okay, Good, Known); the selected box ringed in verdigris; the chosen box's cards on a paper index card with red header rule and blue ruling; one verdigris plate.
STORY: The student sees at a glance how much of a course is new versus known, taps a box to list those cards, taps a card to edit it, and adds cards singly or by pasting `term :: definition` lines.
FIRST VIEWPORT: Back to Vault top-left, add-course button top-right; large Bodoni "Card Catalog"; course switcher; five wells about 240pt tall, bottom-aligned, count and label under each; below, the selected box's paper card list; pinned bottom: steel "Paste a list" and verdigris "Add card".
FORM: Leitner boxes, position 5 of 7 on the ordered list; seed:56cdf62d8c7fbf70. Signature move: selecting a box lifts its paper strips 4pt and the list below swaps with a 200ms crossfade.
FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
