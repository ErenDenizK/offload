# Motion coverage (device build, 2026-11-30)

What each motion in the spec and tokens does in the build that runs on the phone (not only the Gallery).
Status: **built** = on the token spring, interruptible, checked on the simulator. **partial** = there, but not
the recorded shape. **missing** = not there.

| Motion | Spring / token | Status | Notes |
|---|---|---|---|
| Press squash + release on every tappable | `press`, Press.scale .97 | built | `PressTap`: rows, strip cards, share, work back, group titles, pieces, bot, day line, strip label, Hepsi, past-day stacks, stage controls; menu parts via `PressStyle`. The haptic at touch-down is TEMP (selection): the spec's contact moments have none for a plain press. |
| Mark dot squash (1.08 × .84, +1 y, 110 ms) | Marks.pressScale | built | The mark squashes with its pressable (environment `pressing` from PressTap). |
| Row settle (row → done / dropped) | `settle` | built | AnimatedHeight on settle; matches the row.settle recording. |
| Outcome transitions (Bitti / Bırak → list re-lays) | `settle` | built | The choice and Geri al run inside `withAnimation(settle)`; rows fade/scale in and out; the bot line bubble transitions. |
| Mark state change (open → done fill) | `settle` | partial | Follows the row's settle; no separate fill morph. |
| Strip momentum / snap, day-bar window | `stack`, Strip.momentum | built | SpringDriver; 3.1 % against strip.slide. |
| Group open / close with plates | `stack`, StackPieces | built | 3.6–4.9 % against group.open/close; the plates sliding under is approximated by the bottom room. |
| Work open / close (segment → column, corner morph) | `stack` | partial | The segments become the columns, and the title, hour, leaf and backing plate each move as one element (matched geometry). The corners still cross-fade (Plate has no animatable radius). Height 9.2 % open / 6.1 % close. |
| Pop open / close from every source | `pop` / `popClose`, Pop ramps | built | Rows, strip cards, shares, pieces. Blur in the tree from the first frame; the bot beside the sentence, never behind the choices. |
| Menu ↔ sub-menu with stagger | `menu`, MenuStep | built | |
| Deadline overview open / close | `pop` / `popClose` | built (new) | From the strip label or Hepsi; tap outside closes; card spreads from spreadScale. Parity 4.58. |
| Past open / close, week switch | `pop` / `popClose` / `menu` | built (new) | From "Dün n şey kapandı"; day stacks open on `stack`. Parity passes (1.64). |
| Day line open / close with pieces coming down | `stack`, MenuStep.delay | built (new) | Rows come down from the line in turn; height on stack. Parity 2.85. Not yet compared frame by frame with dayline.open.json. |
| Stage open / close | `scene` + `travel` | built (new) | Stage fades on scene; the one bot travels rest ↔ stage on travel at scale .8 (stage.open / stage.close shape). |
| Words appearing on the stage | `quick` | partial | Each new part fades in (text interpolation); the prototype's 0.24 s per word is not paced. |
| Caught-word ground drawing in | Highlight.grow | missing | The Session gives no caught ranges while listening, so the app has none to draw (the Gallery's come from stage.json). |
| Lyric dim while thinking | Surfaces.lyricDim | built | |
| Placing travel (heard rows fly to their rows) | `travel` | partial | While placing, the stage shows what it heard (ring rows with their place) for half the placing time, then closes with the land haptic, and the bot nods. The rows flying to their places on the home are missing. Not tried end to end: it needs a key. |
| Bot rest / attend / travel / nod / settle | `travel`, `settle` | partial | The rig is ported: a blink every 3–7 s (a double one time in seven, never held shut), breath from value noise, gaze drift, and the moods idle, attend, listen, think, speak (openness, gaze, size). Travel rest ↔ stage and the drop to the current line are built. The nod is built: two soft dips with the eyes down, after an outcome and after placing. Travel to the touched thing and settle are missing. While a pop or a sheet is up the rig holds still (TEMP): any change over the blur doubled the frame time on the simulator; measure on the phone. |
| List re-layout when things appear or leave | `settle` | built | Today rows; groups re-lay on stack. |
| Scroll physics and the bottom fade | native, Surfaces.homeFade | built | |
| Keyboard on the stage | `scene` | built (new) | The lyric holds still; the controls ride above the keyboard; the home behind does not move. |
| Reduce Motion | reducedMotionFade | built | Every app spring goes through `Anim.spring`: with Reduce Motion on, a short fade. The press squash is off, the light holds still, and the bot rig neither breathes nor drifts (it still blinks). |
| Low Power Mode (light quality) | QualityRules | partial | The light holds still in Low Power Mode. The adaptive quality steps (QualityRules down/up by frame time) are not ported. |

## Needs the phone
- 120 Hz frame times, Metal GPU time, energy, launch time.
- The haptic feel of the press at touch-down (TEMP selection) against the contact moments.
- Turkish speech end to end (DictationTranscriber tr_TR): started on the phone with no error; no words were spoken in the test.

## TEMP values awaiting tokens (file:line)

| Value | Where |
|---|---|
| Stage bot scale .8 and line-mid (lyric size × .6), from the prototype's stageX / lineMid | ios/Offload/Offload/Stage/StageLook.swift:257 |
| Stage menu text inset 22 (measured on golden stage.ask) | ios/Offload/Offload/Stage/StageLook.swift:259 |
| Sheet top 78 (overview and past, measured on the goldens) | ios/Offload/Offload/Home/OverviewView.swift:52 |
| Overview day-head to row gap 10 (.o-due-dayhead margin-bottom 6 + .o-due-row margin-top 4) | ios/Offload/Offload/Home/OverviewView.swift:25 |
| Overview and past title role (display × .8, line-height 1.15, .o-pop-title) | ios/Offload/Offload/Home/OverviewView.swift:55 |
| Touch-down haptic (selection) | ios/Offload/Offload/Theme/Press.swift:24 |
| Bot long press → Settings, hold 0.5 s | ios/Offload/Offload/Theme/Press.swift:9 |
| Settings gear at the top-right | ios/Offload/Offload/Views/HomeView.swift:63 |
| Pop bot still (rig cost over the blur) | ios/Offload/Offload/Pop/PopHost.swift:143 |
