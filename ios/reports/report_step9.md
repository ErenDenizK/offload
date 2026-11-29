# Report — steps 8 and 9 (stage, contact moments, performance)

Contact sheet `parity_step8.jpg` (top native, bottom golden): stage.listening, stage.speaking, stage.ask, stage.heard.

## Stage (compare.py; TEMP words from the goldens)


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| stage.ask | no | [-15, -1] | 6.18 / 54.24 |  |
| stage.heard | no | [-4, 2] | 2.88 / 10.91 |  |
| stage.listening | no | [8, -1] | 2.64 / 6.38 |  |
| stage.speaking | no | [12, 3] | 4.89 / 22.42 |  |
| stage.thinking | no | [10, -7] | 7.16 / 37.58 |  |
| stage.typing | no | [4, 7] | 4.18 / 19.1 |  |

## Pops on the kit's menus and sentence parts


Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).

| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |
|---|---|---|---|---|
| menu.less | no | [10, 4] | 3.96 / 17.74 | pop.card (40.65, [1.0, -1.0]) |
| menu.notToday | no | [5, 3] | 3.29 / 11.86 | pop.card (16.88, [0.0, -1.5]) |
| menu.pickDay | no | [5, 3] | 3.66 / 14.36 | pop.card (16.88, [0.0, -1.5]) |
| menu.whole | no | [3, -4] | 12.05 / 75.4 | pop.card (41.23, [-3.0, 2.5]) |
| pop.closedShare | no | [-16, 24] | 20.04 / 79.36 | pop.card (39.95, [0.0, -0.5]) |
| pop.done | no | [3, 4] | 2.23 / 10.32 | pop.card (18.59, [-2.0, 0.5]) |
| pop.share | no | [10, 12] | 4.53 / 21.15 | pop.card (40.65, [1.0, -1.0]) |
| pop.steps | no | [1, -11] | 14.0 / 74.23 | pop.card (39.14, [1.0, -1.0]) |
| pop.strip | no | [5, 12] | 3.14 / 13.02 | pop.card (47.82, [-1.5, -0.5]) |
| pop.thing | no | [5, 4] | 3.45 / 12.1 | pop.card (53.16, [1.0, 0.5]) |
| pop.waiting | no | [5, 3] | 3.03 / 9.7 | pop.card (16.88, [0.0, -1.5]) |

## Motion since step 7
- Work: the recording opens with the label row's space at once (17.9 pt step) and springs the rest from rest on
  `stack` (fits within 1.5–2.1 % with k, c fixed). Native does the same: open 6.4 % worst, settle 26 / 26 frames;
  close 9.9 %, settle 27 / 26. Part of the remaining error is simulator frame drops (sparse samples).
- Closed groups keep `Gap.Today.groupToRow` below them (the back plates' room).

## Performance (step 9)
See ios/BUILD_LOG.md "Step 9". Pop p50 49.5 → 16.7 ms on the simulator; idle, strip and the double home hold 16.7 ms.

## Not done / asks (batched)
- Stage fixtures per stage.* id (lines, caught ranges, bot line, heard rows with place, ask choices, history for
  stage.waiting / stage.placed); the heard rows' ring mark; lyric text roles; the hint's breath range; sound rules as
  tokens. The app's StageView still draws the slice's stage: it moves onto StageLook when the fixtures exist.
- Device numbers (120 Hz, Metal GPU time, energy, launch) need Eren's phone.

## Eren's phone: the exact clicks
1. Finder → `offload/ios/Offload/Offload.xcodeproj` → double-click (Xcode opens it).
2. In the left list click the blue **Offload** project icon, then under TARGETS click **Offload**.
3. Tab **Signing & Capabilities** → tick **Automatically manage signing**.
4. **Team** → choose your Apple ID (if missing: Add an Account… → sign in with your Apple ID).
5. **Bundle Identifier** → replace `com.example.offload` with `com.erendenizk.offload`.
6. Connect the iPhone by cable → on the phone tap **Trust** and enter the passcode.
7. iPhone: Settings → Privacy & Security → **Developer Mode** → on (the phone restarts; confirm after restart).
8. Xcode top bar: the device menu → pick your iPhone → press **▶ Run**.
9. If the phone says "Untrusted Developer": Settings → General → VPN & Device Management → your Apple ID → Trust,
   then press ▶ again.
