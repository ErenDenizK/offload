# Themes on the skeleton — maker reports, condensed by the lead

Full frames: `sketches/iskelet/.shots/<id>/` (not committed).

## Sıcak (261k tokens, 23 min)
Feeling: warm evening light in a room; window light on the wall, dust in
the beam. Rose-umber to violet base; sand, peach, sage, butter, sky,
lilac. Rounded type. Bot: a small bun of evening light.
Quiet forms: no-date = outline only; done = flat tinted plate, filled
mark; closed share = half-full mark; dropped = no plate, dash, italic.
Stacks show a pile of the colours inside; Teslimler solid butter plate,
Bekleyenler outline.
Choice parts: full width (one object; the only buttons; generous).
Checks: all pass; packed home 2.07 screens (limit 2.1).
Weakest (maker's own words): the pop scene is uniform warm grey-brown;
window panes soft and blocky up close; bot at the edge of cute.

## Kil (290k tokens, 23 min)
Clay only on what is alive (bot, mark, menu, stage controls, today's
piece). Background: dark plum table, fine tooth, afternoon window light
with a mullion; settled things leave a thumbprint that smooths away.
Quiet forms: no-date = hairline outline; done = imprint with pressed
well and check; closed share = imprint with half-filled well; dropped =
short groove only.
Stacks: Teslimler offset plates; Bekleyenler a recessed hollow.
Choice parts: full width, 54 px, cut pieces of one cream bar.
Checks: all pass; packed home 2.09 screens (spacing unit tightened).
Weakest: window light reads as a literal window; rows inside an open
stack look like top-level rows (10 px indent only); height at the limit.

## Not verifiable in the container (both)
Real rounded type (only Inter here), real fps, iOS Safari rendering.

## API gaps (for ONE batched fix pass on core, with QA.md)
1. Stacks carry no colour of their items (`--o-c` list on `.o-stack`).
   Sıcak reads children with `:has()` on inline styles (fragile).
2. Background painter gets no scroll position.
3. No voice "level" event while listening.
4. No theme-owned notes text (CLAUDE.md asks for a Turkish notes view).
5. Bot gets no pointer/press input; no size helper.
6. No way to register CSS properties from a theme (Kil calls
   `CSS.registerProperty` globally).
7. Both themes built a window-light background: too similar. Lead's
   call: Kil keeps the table and thumbprints and loses the literal
   window; Sıcak keeps the room light.

## From Eren, dictation 10 (for the same core fix pass)
- Stage, waiting state: scrolling the earlier exchanges must push the bot
  down (as in workbench `talk`), and most of the opened view must be the
  scroll area, not a small strip.
- Lead's review: the test chips (Hafif / Dolu / theme / Notlar) overlap
  the phone's content in frames; test controls must sit outside it.

## Minimal (256k tokens, 27 min)
One blue-violet hue, pearl text; the light is the only expressive element.
Background: WebGL shader (own canvas in `layer.dom`; 2D fallback): single
hue gradient, main light, counter-light, a small light following the bot,
per-pixel grain, rare glints. Listening: light gathers to bot and lyric,
swells per word, a ring when a block is caught. Thinking: time at 8%,
light narrows. Settle/spread/gather: rings. Pop: light behind the card.
Quiet forms: no-date = outline + dashed ring; done = filled dot + check;
closed share = half-filled dot; dropped = dash + hairline through title.
Teslimler lit accent edge; Bekleyenler outline only.
Choice parts: full width of a compact bubble (max 300 px).
Adaptive quality step when frames stay under ~45 fps (software GL only).
Weakest: the light is hard to read without motion (listening vs open
stage look alike in stills); pop light only a halo; rows depend on tag
rings for colour.
More API gaps: 8. core takes a 2D context on `layer.canvas` at every
switch, so a theme cannot use WebGL on it. 9. The background gets no
word/highlight events and no bot position.

## Sakin (see runs.csv)
Deep green-black water as live material (WebGL on its own canvas): fine
caustic net at device resolution, 1-px grain; things cast shadows on the
pond floor. Settle = ripple in the thing's colour; stack = mist ripple;
pop = water dims and slows; listening = light breathes around the bot;
words = small swells; thinking = near stillness then a release ripple.
Pond colours: reed, pollen, lily, mist, dusk, shore. Bot: water drop.
Quiet forms: no-date = mist film + resting ring; done = full glossy
drop; closed share = half-full drop; dropped = broken ring, faint strike.
Teslimler raised and warm with a pollen dial; Bekleyenler sunk and cool.
Choice parts: SMALL (max 236 px, under the bot's line) — the only theme
that chose small: "the menu is the bot answering, not a toolbar".
Checks: 12/12 in reduced motion; the full-motion stage run TIMED OUT in
software rendering. Smoothness unproven; most expensive theme.
Weakest: performance; caustics at 1x can read as cracks; bot not pushed.
More API gaps: 10. `settle` carries no element or colour.
