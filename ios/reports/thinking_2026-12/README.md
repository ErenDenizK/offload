# The bot's thinking state, round 6 (ROUTE queue 17), behind `-thinkingProps`

Design: `sketches/bot_reactions/round6.html` and NOTES.md "Round 6". The layout is the lead's option (e): the prop
lands in the bot's own column, just BELOW the bot and in front of it. The lyric never moves.

- **Code.**
  - `Home/ThinkingProps.swift`: the wait (trigger table, cue queue, the sketch's springs and arcs) and the drawing (cloud, laptop, magnifier) in the bot's own units, which are the sketch's.
  - `BotView` takes the wait.
  - `StageLook` starts the wait when the stage thinks, answers it when the phase changes, and holds the heard rows back while a prop is in the column.
- **Flag.** Off by default; debug only (`-thinkingProps`). Not in the phone build.
- **Timeline.**
  - 0 s: the existing nod.
  - 0.36 s: the think pose with the slow sway.
  - 1 s: the clay cloud.
  - 5.5 s: the cloud leaves and one prop comes out.
  - The prop is the magnifier when the first streamed tool is `view` or `thing`, otherwise the laptop. Streaming is off today, so it is always the laptop. `-thinkingTool view` forces the magnifier for checks.
- **The answer** cuts whatever runs:
  - the lid closes first, then the laptop goes home on the same spring;
  - a cut in flight turns the prop back;
  - the answer's line shows at once, and the rows wait until the column is clear.
- **Reduce Motion:** one still pose, no cloud, no prop.
- **Colours:** the world's own (room surfaces for the laptop, cream for its screen, the magnifier and the cloud). No new palette. Coffee is not built.

## Files

Canned turns. The answer time is the wait's own clock, logged at the answer. Every frame shows that clock above the bot (`-thinkingClock`, debug only).

| Case | Answer at | Frames | Clip |
|---|---|---|---|
| a normal turn | 2.27 s | 2.2_strip.png | 2.2.mp4 |
| cut in flight | 6.02 s (the laptop launched at about 5.8 and is turned back on its arc) | 6_cut_strip.png | 6_cut.mp4 |
| a long turn | 9.03 s | 9_strip.png | 9.mp4 |

The strips are screenshots taken one after another by the UI test (`ThinkingUITests`), about 0.3 s apart. The clips are
simulator recordings. They drop frames under the Mac's load, so judge the motion on the phone, not from them.

## Known and open

- **The gaze down to the prop** (gy 0.9 to 1.1, as in the sketch) reads weakly at the app's bot size. The eyes look nearly forward.
- **The laptop** is about 40 pt wide and dark on the dark ground; its screen light is faint.
- **Magnifier, down-front:** the bot does not roll to the glass, and the glass does not magnify its eye. In the sketch both need the prop beside the bot. Here it searches through the glass from above, and the glass nudges along the floor.
- **Not verified:** Reduce Motion, and the magnifier, in a recording.

## Pass 2 (lead, 2026-12-10)

Files:
- `pass2_9_strip.png`: the 9 s case. The answer came at 9.02 s.
- `pass2_reduce_motion_strip.png`: Reduce Motion (debug `-reduceMotion`), 9 s.
- `pass2_gaze_closeup.png`: at 2.25 s the bot looks up at the cloud; at 8.87 s it looks down at the laptop.

What changed:
- **Laptop:**
  - It is drawn at `Column.scale` 1.15 (it was 0.82), so when open it is about the bot's width. The floor moved down to `floorDrop` 74 so the lid stays clear of the ball.
  - The deck and lid use a lighter plum, made from the world's own surfaces lifted toward fg4.
  - The screen is brighter, its beam is about three times stronger, and the light it throws on the face is at the sketch's × .85.
- **Gaze:** the downward gaze to a prop is 1.9 times the sketch's (`Column.gazeDown`). The upward look at the cloud is unchanged.
- **Magnifier:** not built in this pass. It comes only with streaming, which is off.
- **Reduce Motion:** one still pose, no cloud, no prop. The rows come when the answer arrives.

## On by default in debug builds (lead, 2026-12-10)

- **Default:** `ThinkingWait.enabled` is on in debug builds. It turns off with the Geliştirici switch "Düşünürken eşyalar" or `-noThinkingProps`. A release build never shows the props.
- **The beam:** before this change it reached toward the start of his dimmed words. The laptop's drawing is now masked to the bot's column: its light fades out between x 62 and 100 in bot units. See `pass2_beam_before_after.png` (top: before, bottom: after).
