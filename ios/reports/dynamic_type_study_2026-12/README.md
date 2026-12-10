# Text-size study (2026-12-10), behind `-dynamicTypeStudy`

Not shipped: it stays behind the flag until Eren has seen these sheets. Each sheet is one screen at the standard
size (L), XXL and Accessibility Large, side by side. Shot by `OffloadUITests/DynamicTypeStudyUITests` (TYPE_OUT,
TYPE_ARGS, TYPE_SIZES), stone world, still light, still bot.

## What it does
- Every text role (`TextRoleModifier`) scales by the system body size over 17 pt, never below 1, capped at 1.35:
  XXL is 1.24, Accessibility Large and above 1.35.
- Chrome read as a shape keeps its size: the day bar (cap 1), the strip's cards (cap 1.15), marks, leaves, the bot.
- Settings pieces grow with their text (minimum height unchanged) and a long title wraps to two lines.

## What broke and what was done
- Settings › Bot at Accessibility Large: "Ne kadar konuşsun" truncated next to Az / Olağan. Now wraps to two lines,
  the piece grows.
- Nothing else truncates or overlaps on the nine screens: the pop's lines and buttons, the overview rows, the
  stage's heard rows and the first run's steps all grow with their text.
- Seen but left: at XXL and up, the home's lower rows sit further down, so less of the day fits above the bot; the
  strip's card titles grow only to 1.15, by the brief.

## Standard size unchanged
At the standard size, flag on against flag off, two runs each: overview, pop, Settings and Settings › Bot are
identical. Home, empty home, the first run and the stage differ only where they differ between two runs without
the flag (the clock, the light, the bot's breath), by the same amounts.
