# Text size and contrast: a study, then a decision (2026-12-10)

From the access audit (`ios/reports/access_audit_2026-12.md`, A1 and A2). Both touch the look, so they are
studied on the simulator first and judged on screenshots, by the lead and then by Eren. Nothing here ships
before that. Owner of the app code: the Mac session.

The feeling to keep: the calm picture stays one picture. A person who needs larger text gets the same home,
with the same order and the same quiet, only easier to read. Nothing truncates, nothing overlaps, and the
second tone still reads as the second tone.

## 1. Contrast: measure first

For each world that ships (stone, water), on the home, the overview, settings and the stage:
- the three text tones (fg, fg2, fg3) as drawn, and the darkest and lightest ground actually behind text of
  that tone (the grounds are textured, so sample the screenshot, not the token);
- the contrast ratio of each pair, the text size and weight it is used at, and which strings use it.

One table per world in `ios/reports/contrast_2026-12.md`. No colour changes yet.

The rule the lead will apply to the table: text a person has to read (titles, notes, values, hours, days)
reaches 4.5 to 1 at sizes under 18 pt and 3 to 1 at 18 pt or above; text that only repeats what a shape
already says (a count beside a filled mark, day-bar letters) reaches 3 to 1. Fixes move the tone's lightness
only, in the world's own hue, and are shown before and after.

## 2. Text size: a study behind a debug flag

Today every text role is a fixed size. Study, behind `-dynamicTypeStudy`:
- text roles follow the system's text size from the standard size up to Accessibility Large, never below the
  standard size, with the scale capped at 1.35;
- rows, the pop and settings lines grow in height with their text; titles may wrap to two lines;
- chrome that is read as a shape stays as it is at every size: the day bar, the strip's cards beyond a scale
  of 1.15, marks, the bot;
- nothing truncates with an ellipsis that did not at the standard size, and nothing overlaps.

Screenshots at three sizes (standard, XXL, Accessibility Large) of: a full home, an empty home, a pop of a
work, the overview, the stage with heard rows, settings root and Bot, the first run's name and world steps.
Put them in `ios/reports/dynamic_type_study_2026-12/` with a short note of what broke and what you did.

Not in the study: sizes above Accessibility Large, a different layout for large sizes, any change at the
standard size (the standard size must stay pixel-identical with the flag on).
