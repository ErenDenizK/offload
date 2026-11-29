# Core pass 1: İskelet on "Düz" (round 3, track C, with the motion runtime of track D step 1)

Feeling served: relief. Nothing waits on words, a result is shown where it happened, a tap is never
swallowed, the history can be read. Style-independent: all of it is in `core.js`, `core.css`,
`shell.html`; Düz (`theme-base.js`) only tunes it.

Contact sheet: `sketches/iskelet/.shots/core_pass1.jpg` (packed home, pop mid-open at 160 ms, the opened
pop with menu, a done row in an open stack, waiting, waiting scrolled up, mid-tour, end of tour).

## Measured, before → after (390×780 app, Playwright Chromium)

| What | Before | After |
|---|---|---|
| Tap → first actionable menu part | 1.38 s (menu settled 1.83 s) | **0.25–0.33 s** (reduced motion 0.03 s) |
| Tall pop on open | auto-scrolled 171 px, title and ✕ off screen | scrollTop 0, title and ✕ visible, short layout + "Ayrıntılar" |
| Placing tour, 5 things, stage close → idle | 14.3 s (QA: 17.5 s), home back at top, 0 of 5 visible | **4.56 s**, ends at the placed things, 2 of 5 in view (others glow above), stacks left open; reduced motion 1.3 s |
| Heard rows → tour | 3.6 s | ~1.75 s (1.3 s + 90 ms per row; any tap continues) |
| Packed home | 2.01 screens (check at 2.1) | **1.59** (check at 1.6) |
| Waiting history | 24 px strip scrollable, bot never moves | scroll area 672 px, 88/90 probe points hit it (the 2 misses are the bot itself), touch drag scrolls 290 px, bot pushed down 72 px into the bottom strip |
| Tap during the tour | eaten as "rush" | finishes the tour at once (all placed, stacks open, glows), then does what it hit |
| Stack spread | body height jumped in one frame (QA-02) | continuous; spread→gather→spread reversal max 16 px/frame, no restart |

Checks run: `python3 build.py`; `node shoot.js` (all pass, zero console errors); my probes in
`.shots/core1/` (`interrupt.js` tap-mid-motion suite, `themes.js` four frozen themes + Düz through a full
flow, `reduced.js`, `glow.js`, `hist.js`; run with `NODE_PATH=$(npm root -g) node <file>` after a build).

## Stage 1: accepted items

1. **History scrolls everywhere, pushes the bot.** `.o-stage-past` is now most of the stage (safe top + 24 px
   to 84 px above the bottom); lyric/heard layers have `pointer-events:none`; the stage takes no pointer events
   unless it is the scene. The bot and its line are the last item of the scroll flow (`.o-wait-tail`); the
   bot follows its slot on scroll, clamped to the bottom strip beside the controls. Fake history grew to five
   exchanges so it actually scrolls. Fixes QA-04, QA-11 (the 360 px wrap overlap is gone: flow layout).
2. **Menu with the card.** Menu at 45 % of the pop, bot line and travel in parallel (words 30 ms apart,
   never blocking). No auto-scroll. `fitPop()` lays the card out short (`.is-short`: first two explain rows,
   steps' count) with "Ayrıntılar" to open it in place. "ya da söyle" appears with the menu (QA-23). The
   question on the stage follows the same rule (menu with the question). Fixes QA-03.
3. **Placing tour.** Rewritten around a tour object: ≤ 5 visits of ~0.8 s (bot travel with the scroll at the
   same time, the stack opened by the bot at 45 % of its travel and left open, land on arrival), the rest in
   one sweep, end scroll shows all placed things if they fit, else the last one; `.is-placed` glow 4.2 s in
   the thing's colour, continuous across re-renders (negative animation delay). Any click/wheel/touch-move
   finishes it and the click is re-hit-tested where the finger is. Fixes QA-12, QA-29.
4. **Truthful waiting (wording only).** "Dinlemeyi durdurdum. Mikrofona dokun ya da yaz." The talk control is
   lit only while the mic listens (also visible in listen/speak now, with a slash while off); tapping it
   while listening stops, while speaking finishes. `data-mic` on the root. Stage closing by the bot is
   unchanged (Eren's).
5. **Quiet ≠ done.** Quiet rows keep a fainter plate (`color-mix` 45 % + hairline) and their title weight;
   done = full-colour dot; dropped = dash and one 1 px strike; closed rows 48 px high (QA-15).
6. **Float line.** On a `surface-2` pill above the bot (tail corner at the bot). It stays until the next touch
   or a finger scroll (not the bot's own scroll), not a timer. Copy no longer contradicts itself: "Teslim
   pazartesi. Yaklaştığı için bugünde sessizce tutuyorum." or "… Teslimlerde tutuyorum.", chosen from what
   the home really shows. Fixes QA-31 (backing).
7. **Test controls outside the phone.** Core draws no aid; it dispatches `oli:aid` and `app.aid()` runs it.
   Shell: phone width → a 40 px tool strip above the app (cool grey, dashed edge, monospace, the aid button
   first and light blue); laptop → a column beside the phone. Checked by `shoot.js` at both sizes.
8. **Highlight per line, rounded ends.** Three background layers (cap, strip, cap) with
   `box-decoration-break: clone`, so every line box closes on itself; drawn by transition when caught.
9. **Packed ≤ 1.6.** A "full day" (> 6 things on you, model-level, `data-dense`): nothing quiet pulled into
   today, top 21 %, later days on one line, tighter gaps. 1.59 screens.

"Also" list: stack as container (`.o-stack-rail` in the children's colours, children inset 14 px);
"Bugün" label; Düz's top means something (below); stack colours on `.o-stack` (`data-colors`, `--o-c`,
`--o-c0..3`, `--o-cs`).

## QA.md

- **QA-01 (blocker)** fixed: "Geri aç" is semantic (`reopen()`), not a single-use snapshot. Reopening a whole
  work also reopens its closed share. **QA-05**: extra hours stay logged (only today's closed hours return).
- **QA-02** fixed (spring spread from the measured height). **QA-03, 04, 11, 12** fixed as above.
- **QA-06** voice "pazartesiye" on a work with no share today: "Bugün bunun payı yok, dokunmadım.", nothing
  removed; the menu path guards the same. **QA-07**: a closed/dropped thing is not moved by voice.
- **QA-08** closed/dropped works explain themselves as closed (no plan, no bar; steps shown inert, QA-21).
- **QA-09** "Sonra" is offered only for things without a deadline.
- **QA-10** reset during speech: the speech loop checks its generation after every wait; generations are now
  monotonic across resets (`fresh()` continues the counter).
- Minors fixed: 13 (6 px jump: margin always on), 14 (44 px targets: ✕, back header, "ya da söyle",
  "Geçen hafta", controls, pinned head), 15, 16 (the whole pinned card opens), 17 (soon rows get today's
  menu), 20 (comma; "Yarım saat"), 21, 22 (past flags keyed by day), 23, 24 (bot follows its slot after an
  in-place change), 25 (kind line "Bugünkü pay kapandı" / "Bugün payı yok"; "Geri aç"), 26 (count stays a
  number), 28 (already-done answers are said, not "çeviremedim"), 29, 30, 31 (backing).
- **Not done:** 18 (no "Bugün değil" on later/due/waiting rows; fixed-day "Yeni tarih"), 19 (step name vs
  work name for a closed one-step work), 27 (double-tap on a mark opens the closed row; unconfirmed intent),
  31's second half (sentence wrap shift at "Bugün için bir şey kalmadı."), 32 (stage positions other than
  waiting are still placed in px at open), 33 (left-only indent is now intended: the rail lives there).
  The "inconsistencies in the rules" list is untouched except the toolbar note and the 1.5-screen rule.

## Stage 2: the motion runtime (SYSTEMS.md §6 step 1)

- `FX` in `core.js`: spring channels `x y sx sy o h clip ps st` per element, `{x, v, t}`, SwiftUI-style
  parameters (`k = (2π/d)²`, `c = 4π(1−bounce)/d`), 1/240 s sub-steps, rest thresholds from SYSTEMS. A new
  target keeps value and velocity. Promises resolve `{done}` and never reject; `.at(p)` is the cue;
  `contact` fires at the first crossing. Staggered starts apply their start values at once.
- `ctx.to/set/clear/moving/val/seq/stagger/contact/signal/time/quality/character/spring`.
  `ctx.signal` aborts when the generation (the user's intent) changes.
- Springs table and clamps as SYSTEMS §1 (`OLI.SPRINGS`, `OLI.SPRING_RANGE`); without `motion.springs`
  the `d-*` tokens scale the springs they belong to.
- The five motions in Düz on springs (`SDEF`): settle (height + mark fill, contact at the fill), pop (the
  card starts at the row's place and height, uniform, clip opens; no squash: QA-23), stack spread/gather
  (from the current height, reversible, the rail unrolls), travel (bot; things shrink into a stack title
  instead of fading), land (contact at first crossing); plus unsettle, menuStep, past-week switch, FLIP of
  moving rows (velocity carried from the old element across `innerHTML` re-renders).
- Press state on every tappable on pointer-down (`scale` property, so it composes with motion; reduced
  motion: brightness), released on up/cancel/8 px move.
- Busy flags removed: `S.busy` (now only a test readout of the tour), `MENU.busy`, `S.weekBusy`, the
  "pop must be home" guards. A tap during a closing pop goes to the home (the closing card leaves in the
  ghost layer); the bot during a closing pop opens the stage. In-place menu changes show the next menu at once.
- Background events at contact with `el`, `color`, `kind`; `land`; spread/gather `colors`; `scroll`;
  `bot` (per frame while moving); `frame(t, dt, pointer, u)`. Root: `data-bot-mood`, `data-motion`,
  `data-daypart`, `data-dense`, `data-mic`. Theme `notes` slot shown in the shell's Notlar.
- **Legacy path:** a theme with any motion hook function runs its hooks and the legacy WAAPI defaults for
  the rest (`OLI.legacy`, also `ctx.defaults`). Kil, Minimal, Sakin, Sıcak all take it; each built, switched
  live and ran mark → stack → pop → menu → stage → question → tour → waiting with zero console messages
  (Minimal shows Chromium's software-GL "GPU stall due to ReadPixels" notices while screenshotting; those are
  driver notices, not app messages). New moods `attend`/`wait` reach old skins as `idle`.

Interruption suite (`.shots/core1/interrupt.js`), all clean: stack reversed twice mid-spread (continuous,
clean end state); close a pop mid-open then tap another row mid-close (new pop in ~190 ms); two menu parts
fast; mark then open 50 ms later; stage open → close mid-travel (bot home); reset mid-speech (bot home);
tap mid-tour (finished, all placed, the tap acted); past week ×5; rail ×6; menu forward/back ×4.

## Decisions I made (and why)

- **Full day = more than six things on you**, not six entries: by entries the light load was already
  "full". Near deadlines stay in Teslimler on such a day: a due thing is not "waiting".
- **Stacks the bot opened stay open** after the tour: gathering them later on a timer would be a change
  without a cause; the user gathers them.
- **The float line leaves on the next touch or finger scroll**, never on a timer (no cause).
- **The bot in waiting rests in the bottom strip** when pushed, beside the controls, never over text.
- **Short pop layout** instead of a smaller type or a scrolling pop: the title and ✕ must be there on arrival.
- **Straight spring travel, no arc** for the bot and things; `character.arc` is accepted and stored but not
  used yet (the rig pass can bow the path with a perpendicular channel).
- **Legacy path is per theme, all or nothing**, so a frozen theme never mixes a WAAPI hook with a spring on
  the same element.
- **Shell strip at phone width takes 40 px from the app** (the app is 390×780 inside a 390×820 viewport in
  `shoot.js`). On a real phone the app is 40 px shorter in the prototype; that is the honest price of
  controls that are really outside.
- Copy I wrote: "Dinlemeyi durdurdum. Mikrofona dokun ya da yaz.", "Ayrıntılar", "Bugün bunun payı yok,
  dokunmadım.", "Bu kapanmıştı, dokunmadım. İstersen geri açarım.", "Bunlar zaten öyleydi, dokunmadım.",
  "Teslim … Yaklaştığı için bugünde sessizce tutuyorum." / "… Teslimlerde tutuyorum.", kind lines
  "Bugünkü pay kapandı · …", "Bugün payı yok · …", "Bitti · bütün iş", "Bıraktın", explain row "Durum".

## Changes to shared contracts

- `SPEC.md`: full day rule and labels; "Geri aç" semantics; quiet vs done; menu with the card and the short
  layout; truthful waiting and the scrolling history; the placing tour; "Sonra" only without a deadline;
  never-dropped taps; test controls outside.
- `THEME_API.md`: §1 `notes`, `app.aid()`, `oli:aid`, root attributes (and a warning that `data-load` is on
  the root: `shoot.js` had a selector collision because of it); §3 stack colours, `.o-stack-rail`,
  `.is-placed`, `.is-short`/`.o-pop-more`, waiting classes, mic `.is-on`/`.o-ctl-off`, `.o-proto-aid`
  removed; §4 `frame(..., u)`, event table; §5 moods; §6 rewritten: 6a springs/character/ctx, 6b hooks as the
  legacy path.
- `shoot.js`: phone viewport 390×820, aid via the shell, new checks (menu ≤ 450 ms, unscrolled pop, history
  touch-scroll + bot push, tour ≤ ~5 s with things visible, packed ≤ 1.6, controls outside at both sizes),
  scoped shell selectors, Masayı topla for the deep-menu flow.

## Weakest part (my honest read)

The end of the tour. It is short and truthful now, but on a full day five things span the whole page, so the
home ends on the last one and only two of five are in view; the other three glow out of sight above. The
"Beşini yerleştirdim" pill does not say where. A better end may be one calm pull-back that shows the span,
or the bot's line naming the places ("İkisi bugünde, biri Ev'de…"); that needs a decision. Second: rows are
still rebuilt with `innerHTML`, so a row moving when its neighbour re-renders keeps its velocity only by my
carry-over; theme state on rows is still lost (critique §5.2: a keyed patch is the next technical step).
Third: at 360×720 the short pop still puts the fourth menu part below the fold.

## Notes for myself (bot rig, sound, background engine)

- Contacts already exist: `ctx.contact(el)` / `withContact()`; sound should hang on `emit()` for `settle`
  (kind done/share/work/dropped), `land`, `gather`, and the tour's `settle {kind:'held'}` (the "held" signature).
  The "never with speech" rule needs `data-mic`/`ST.phase`.
- The bot: `botSet()` already separates mood (`I.botMood`, `data-bot-mood`) from the legacy state; `emitBot()`
  publishes position/velocity per frame while it moves (`FX.vel(botEl,'x')`) — use it for lean/squash. The
  host transform is `translate(x,y) scale(s)` on `.o-bot`, press scale on `.o-bot-body` via `scale`.
  `character.arc` is unused. Voice level: `I.u.level` is 0; synthesise it in `speakScript`.
- Background engine: `uniforms()` builds `u` each frame; `ctx.time` is the fixed fake clock (`NOW`);
  `ctx.quality` returns 3. Düz's lamp is still a 2D canvas (legacy `create`), drawn per frame from a cached
  base; grain is a static DOM layer at device px. The four frozen themes call `getContext('2d')` themselves.
- Pop/past share one container; a closing pop interrupted by a new one moves its `.o-pop-scroll` into
  `.o-ghosts` (`detachClosing()`).
- `S.tour` holds the tour; `finishTour()` is the collapse; `place()` order is the home's reading order.
- Probes in `.shots/core1/`; `lib.js` mounts `dist/index.html` at 390×820.
