# Core pass 2: the bot rig, sound and haptics (SYSTEMS.md §6 step 2)

Frames:
- `sketches/iskelet/.shots/core_pass2.jpg` — the contact sheet: five designs at real size in four moods, plus the enlarged row.
- `.shots/core2/sounds.png` — each sound's waveform ×16 and spectrum, with its measured peak and length.
- `.shots/core2/app.jpg` — the rig in the app: chooser, listen, waiting, speaking, pop, tour, thinking, home.

Probes are in `.shots/core2/` and `.shots/core1/`. To run one, build first, then `NODE_PATH=$(npm root -g) node <file>`.

## Verified

- `build.py` and `shoot.js` pass with zero console errors.
  - New check: at 360 and 430 px every menu part of the tall pop is above the fold.
- The pass-1 numbers hold:
  - tap → menu: 260 ms;
  - tour: 4.56 s;
  - packed home: 1.59 screens.
- `core1/interrupt.js`: 12 of 12 pass. The menu check now accepts a one-part menu, which was the old false fail.
- `core1/themes.js`:
  - Kil, Minimal, Sakin and Sıcak still draw their own bot with `create(host)`, on the legacy path, with no errors.
  - Minimal prints only Chromium's software-GL ReadPixels notices.
  - Düz uses the rig.
- `core1/reduced.js`: still poses work. Menu appears in 33 ms, tour takes 1.3 s.
- `core2/chooser.js`:
  - Picking a design and a colour in the shell changes the bot live. Bulut sets its own size of 58 px.
  - A theme with its own bot leaves the rig out.
- `core2/sound-render.js`: measured peaks, rendered offline.

  | Sound | Measured | Target |
  |---|---|---|
  | tick | −31.5 dBFS | −32 |
  | whole | −34 | −34 |
  | drop | −37.4 | −36 |
  | listen | −35.7 | −36 |
  | held | −32 | −32 |

  All are within the ±4 dB rule.
- `core2/sound-probe.js`: the call log from a real flow. Times are measured from the tap.
  - Mark: tick at **96 ms**, at the mark fill's contact.
  - Last step of Fizik: whole at **104 ms**.
  - Bırak: drop at about **690 ms**, when the row settles after the pop shrinks.
  - Bot tap: listen sound right at the tap. The mic is then on.
  - Two contacts fired while the mic listens: both logged **`played:false, reason:"speech"`**. Their haptics still fire.
  - Tour: a land haptic about every 0.8 s, then **held** at the tour's end.
  - Muted: logged with `reason:"muted"`.
- Tour line: the rule and its Turkish suffixes are checked (Ev'de, Alışveriş'te, Okul'da, Market'te, Kitap'ta). The demo's five-thing turn lands in five places, so in frames the line falls back to "Beşini yerleştirdim."

## Feeling first: the five designs

All five share one rule: two short eye strokes, no mouth, calm and slightly curious, and it never bounces for show.

- **Çakıl** — *being held steadily.* A river stone that has been carried a lot.
  - Pebble superellipse, matte sand, light from above.
  - Eyes low and wide.
  - The heaviest of the five: it leans slowly (weight 1.25).
- **Damla** — *lightness, nothing weighs here.*
  - A drop with its tip upward. The tip trails behind the motion and sways after a stop.
  - Soft sky blue with a rim of light.
  - Eyes centred. It reacts fastest.
- **Fener** — *a warm, steady presence in a dark room.* Düz's default, because Düz is a desk lamp.
  - A rounded square that glows from inside.
  - Eyes high and close, as dark strokes against its own light.
  - The glow rises with your voice.
- **Bulut** — *exhale; the softest, good at night.*
  - Three lilac lobes breathing out of phase, with a faintly fuzzy edge.
  - Eyes wide apart and slanted.
  - Unhurried.
- **Kor** — *a small light keeping you company.*
  - The smallest at 46 px. A peach ember with no hard edge.
  - Thin slit eyes.
  - A short afterglow trails it in travel.

## Feeling first: the five sounds

A reward is weight, not praise. Each sound is quiet, physical and almost pitchless.

- **tick** (Bitti) — *"that's off my hands."*
  - A dry 8 ms band-passed noise click with a 170 Hz body underneath.
  - Like setting a small thing down on wood.
- **whole** (a whole work ends) — *a longer breath out after effort.*
  - The tick, then a soft low fifth (220 + 330 Hz) 90 ms later, lowpassed.
- **drop** (Bırak) — *letting go, never mistaken for done.*
  - Pink noise swept downward, with no body and no pitch.
- **listen** (tap on the bot) — *"I'm here, go on."*
  - A short rising glide with a little air.
  - It plays before the mic opens, never into it.
- **held** (the end of a placing) — *relief goes down.*
  - A falling fourth (392 → 294 Hz) in sine with a hint of triangle.
  - It is the only sound with a tune.

## What I built

### Bot rig (`core.js`: `BOT_DESIGNS`, `MOODS`, `makeRig`)

- **Drawing:** SVG per instance.
  - Forms: superellipse (pebble, lantern), a drop path with a moving tip, puff lobes, and an ember radial.
  - Materials: matte, soft and glow gradients.
  - A glow halo and a floating shadow.
  - Eyes are two stroked lines in a deep tone of the body colour. **Decision:** SYSTEMS asked for eyes 18% darker than the body. That is unreadable on pastels, so I used 78% toward ink.
- **Channels:** open, gaze, tilt, lean, sx/sy, bob, glow, level and blink. They are written as `--b-*` vars and passed to an optional `skin.draw`.
- **Mood:** from `botSet`. New calls: `attend` beside an opened thing, `wait` on a silent stage.
- **Locomotion:**
  - Lean and stretch come from `emitBot`'s per-frame velocity, and are heavier for Çakıl.
  - Gaze leads toward the destination for 0.5 s.
  - `character.arc` is cheap and in: a perpendicular bow on `.o-bot-body`, a second channel set, so the travel promise is untouched.
- **Gestures:** nod, settle, wake.
- **Blinks and breath:**
  - Blinks every 3–7 s, with a double blink one time in seven.
  - Breath and drift use two-octave value noise.
- **Sleep:** after 60 s without a touch on the home; the next touch wakes it.
- **Voice level:**
  - Synthesised per spoken word in `speakScript` (attack 40 ms, release 220 ms).
  - Emitted as `level` at 30 Hz while the mic is on, and put in `u.level`.
  - Speaking narrows the eyes with its own words.
- **Theme and owner choice:**
  - The theme sets `bot.params.design`; a theme's own `bot.create` still wins.
  - The owner's choice goes through `app.setBot({design, color})`; `app.bot` reports it.
  - The shell's "Bot" control (outside the phone) lists the designs and six colour swatches.

### Sound (`core.js`: `SOUND`, `RECIPES`, `PEAK`, `NORM`)

- Five recipes built into any `AudioContext`, live or offline. `NORM` was calibrated from offline renders so each peak lands on its spec level after master 0.7.
- Audio is unlocked on the first `pointerdown` or `keydown` anywhere.
- Rules:
  - muted, speech (`data-mic="on"`), locked and repeat-within-250 ms are dropped and logged;
  - one sound at a time, with a 9 dB duck over 30 ms;
  - ±3% pitch and ±1.5 dB variation;
  - late night −6 dB, with held becoming a tick.
- Hooked in `emit()`, so the background and the sound share the same contact events:
  - `settle` done/share → tick;
  - `settle` work → whole;
  - `settle` dropped → drop;
  - `settle` held → held;
  - `listen()` → listen.
- The theme timbre is `theme.sound`, clamped.

### Haptics

- `OLI.HAPTICS` is the map as data: land, spread/gather `selection`, and "Bugün değil"-type moves `selection`.
- `navigator.vibrate` patterns are used where the browser has it. The iOS mapping is in THEME_API §9.
- The shell has "Ses" and "Titreşim" toggles.

### Contact timing fix

The sound probe found that the settle "tık" fired on frame 1. Closed rows keep their height since pass 1, so the height spring rested at once, and core's fallback contact fired before the mark's.

- The settle hook now ends only when both its springs rest.
- Its contact is at the fill's half-way point, about 100 ms.
- FX's contact for near-critically-damped springs now also fires at 92% progress, since those barely cross their target.

### The lead's items

- **Tour line:** `placesLine()` names the places from where each placed thing really is, e.g. "İkisi bugünde, biri Ev'de, ikisi Teslimlerde."
  - With more than three places it falls back to the count.
  - It is used only when every op was an add; close and move turns keep their own line.
  - Group names get a locative with an apostrophe; Teslimler and Bekleyenler get none; days are said without a suffix ("biri yarın").
- **360 px:** `fitPop` adds `.is-shorter`, which keeps one explain row, when `.is-short` is not enough. `shoot.js` checks every part at 360 and 430.
- **Keyed row patching: not done, not needed.** Sound and background contacts are announced by the new element (`withContact`). The rig lives on the bot, which is never re-rendered. Velocity is already carried across `innerHTML` re-renders.

### Small shell fix

At phone width the strip now fits: short labels and no tag. When the prova aid shows, the strip scrolls sideways and the aid stays first.

## Changes to shared contracts

- `THEME_API.md`:
  - §1 now lists `bot.params`/`skin` and `sound`.
  - §5 is rewritten: 5a is the rig (designs table, channels, classes, layers), 5b is the legacy `create`.
  - §9 is new: sound and haptics.
- `SPEC.md`: a new section on the bot and sound, including the tour line, marked as provisional copy.
- `theme-base.js`: Düz's hand-drawn bot is removed; it uses the rig with Fener.

## Not done

- `offline` mood: no trigger exists in the sketch.
- Late-night behaviour: built but untested, because the fake clock is 14:20.
- Real microphone level: the level is synthesised from words.
- Device haptics: data and `vibrate` only.
- The background engine: not started, as asked.

## Weakest part (my honest read)

At real size on the home (54 px, mostly at 0.62–0.8 scale beside rows) the moods are hard to read. Listen vs speak differs only in eye height and glow, and think is legible mainly by its upward gaze. The designs themselves read well enlarged. A second weakness: the tour line naming places will rarely show with this demo data, because five things land in five places.

## Notes for the next pass (background engine)

- The rig and the background both consume `emitBot()` → `u.bot`, `level`, `listening`/`thinking`, and contacts with `color`/`kind`.
- `held` is `settle {kind:'held'}` at the tour's end.
- Sound must stay out of the background loop.
- `ctx.quality` is still 3. The rig runs its own rAF, which should join the quality ladder: drop the breath to 30 fps at Q1, freeze at Q0.
