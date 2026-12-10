---
version: 1
slug: "deadbolt-features-stats-statsview-swift"
primary_target: "Deadbolt/Features/Stats/StatsView.swift"
related_targets: []
---

# Stats

Scope: Deadbolt/Features/Stats (opened by tapping the streak, top right on Home). Visitor mode: Operate.
Audience: a student between sessions checking whether today counts, how close the next level is, and what they have earned.
Job: read the current and longest streak, level, rank and XP to the next level, this week's minutes by day, lifetime totals, and achievements (earned with dates, locked with what's left).
Constraints: native navigation (push from Home, edge-swipe back), Swift Charts for the week, 44pt targets, Dynamic Type, VoiceOver labels on the chain, key and every tag; mono only for numbers; America/Chicago days.
Rules (shape round, user answers): XP = minutes of a completed session, +25% when breaks were earned and none used, 0 when broken. Streak = days with at least one completed session; a broken session neither counts nor resets.
Chosen direction: Key chain (decision round, user pick). Memorable moment: the streak drawn as a chain, one link per day.
Open decisions: none.

## Direction contract

THESIS: Progress is the keyring you carry out of the vault: the streak is a chain with one link per kept day, the level is the master key, achievements are key tags on a board. Refuses the category default of a grid of stat cards and ring charts.
OWN-WORLD: Vault-black ground; verdigris chain links (spent days dim bottle-green); a bottle-green master-key plate with a paper key drawing, level, rank and a verdigris XP bar; a Swift Charts bar week in bottle-green with today in verdigris; paper key tags punched with a hole, locked tags as dashed outlines; mono for every number.
STORY: The student taps the streak on Home, sees the big streak number and its chain (today's link outlined until a session keeps it), reads level and XP to go on the master key, scans this week's bars and totals, then taps a tag to read what it was for or what is left.
FIRST VIEWPORT: Back to Vault top-left; Bodoni "Your keys"; a 64pt mono streak number with "day streak"; the chain of the last 14 days below it; "Longest N" caption; the master-key plate; the week chart starts above the fold.
FORM: Key chain, position 7 of 7 on the ordered list (the roll's lead); seed:4bc11e12329eeaf412278740a455659c. Signature move: on open, the chain's kept links fill in left to right, 30ms apart (instant with Reduce Motion), and tapping a tag flips it to show its detail.
FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
