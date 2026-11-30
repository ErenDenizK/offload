# The bot at rest: what it does today, and a livelier proposal (D70 #4)

Numbers only. Nothing changes until Eren rules on the sketch's "Varlık" section (sketches/bot_reactions, pick f).

## Today (Home/BotView.swift, BotRig; mood `idle` unless the scene sets one)

| Part | Today |
|---|---|
| Breath | Body bob from value noise (two octaves), period ≈ breath / 1.6 = 3.4 s at rest; amplitude 1.4 × bobK 0.45 = 0.63 viewBox units (of 100) ≈ 0.4 pt. No squash with the breath. |
| Float | None: the body sits on its spot. |
| Gaze | Drift target every 2–6 s, ±0.6 × ±0.35 of the eye's range, eased at 5/s (≈ 0.2 s). Never returns to the centre on purpose. |
| Blink | Every 3–7 s, 0.16 s, closes to 8 %; 15 % of blinks are doubles (0.12 s apart). |
| Openness / size | Eased to the mood (6/s, 4/s); idle open 1, size 1. |
| Rare idles | None. |
| Shadow | Drawn, but still: it does not answer the breath. |
| Colour | The theme's (Tokens.Bot), through the world. |
| In the pop | Held still (TEMP `-popBotLive` turns the rig on): a still Canvas over the pop's blur cost ~30 ms a frame on the simulator; not measured on the phone (waits for the perf run). |
| Reduce Motion | No breath, no drift, no gestures; the blink stays. |
| Update rate | 30 Hz (TimelineView minimumInterval 1/30). |

## Pick f in the sketch (sketches/bot_reactions/index.html:1019, `restLife` :1099)

| Part | Pick f |
|---|---|
| Breath | Noise at T × 0.3 (period ≈ 3.3 s); squash 0.012 × 1.8 = 2.2 % (sx 1 + sq × 0.75) and bob 0.5 × 1.8 = 0.9 units, capped at 1.6. |
| Float | Hover 4 units up, ±40 % on slow noise at T × 0.19 (period ≈ 5 s); a touch tilts the body 2° toward it. |
| Gaze | "Lively": a small saccade every 1.1–3.2 s, ±0.8 × ±0.5, 30 % of them back to the centre, on the eye spring. |
| Blink | Every 3–7 s; 15 % doubles 0.28 s apart. |
| Rare idles | Every 20–40 s one of "shift", "look" (never the same twice running). |
| Shadow | 1.5 × darker/larger, breathing with the body; a 0.3 halo. |
| Colour | One step lighter: hi #ffd9c2, body #ffb98f, lo #e0906c. |
| Squint | The sketch narrows the lively eyes on slow noise (× 1.3); the lead's brief says never squinting, so 0 here. |

## Proposal (native, one step lighter than f where it moves)

| Part | Proposed | Change from today |
|---|---|---|
| Breath | period 3.4 s (unchanged), squash 1.8 % (sx + 0.75 sq), bob 0.8 units | adds squash, bob × 1.3 |
| Float | hover 3 units (≈ 2 pt at 67 pt) ± 40 %, period ≈ 5 s | new |
| Shadow | scales and fades with the float (higher = smaller, lighter): 1 − 0.15 × hover share | new |
| Gaze | saccade every 1.4–3.4 s, ±0.7 × ±0.45, 30 % back to centre, eased 8/s | livelier, returns to centre |
| Blink | unchanged (3–7 s, 15 % doubles), double gap 0.2 s | double gap from 0.12 to 0.2 |
| Squint | none | — |
| Rare idles | every 25–45 s a "look" (gaze sweep to one side and back, 1.2 s); "shift" waits for its drawing | new |
| Colour | the theme's (a colour step is a world/theme decision, not the rig's) | none |
| Pop | the same rig in the pop once the perf run says the blur holds | drops the TEMP |

Cost: the same 30 Hz Canvas; the float and shadow are two numbers per frame. All of it goes through NativeChoices with this report's ids; Reduce Motion keeps only the blink.
