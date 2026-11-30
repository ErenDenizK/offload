# Media log: recordings per install

Recordings live outside the repo (they are large and the repo may become public), in `~/OffloadMedia/<date>_<time>_<commit>/`
on the Mac. `ios/scripts/record_flows.sh` records the flows below from the simulator build; flows that need a tap are
recorded by hand into the same folder. One row per install; newest first.

## 2026-11-30 23:12 · app 79d64ac (folder named for 2424625, a docs-only commit on top) · simulator iPhone 18 Pro

Folder: `~/OffloadMedia/2026-11-30_2312_2424625/` (≈ 250 MB)

| File | What | Launch |
|---|---|---|
| 01_home.mp4 | Home, sample day, live light (stone 0) | -resetSample light |
| 02_pop.mp4 | A row's pop opening (morph) | -gallery motion.pop.open |
| 03_work.mp4 | A work opening | -gallery motion.work.open |
| 04_group.mp4 | A stack opening | -gallery motion.group.open |
| 05_strip.mp4 | The deadline strip sliding | -gallery motion.strip.slide |
| 06_stage_canned.mp4 | Stage with canned AI: typed words, placing, tour, the line out of the bot | -cannedAI … -autoSay "Yarın süt almam lazım" |
| 07_stage_wait.mp4 | The same, then the wait phase with the past (time, day, row) | … -waitPhase |
| 08_world_change.mp4 | Stone → water on one spring, two lights cross-fading | -worldFlip |
| 09_water_lagun.mp4 | Water at Lagün (0), curved light | -world water -worldFullness 0 |
| 10_water_derin.mp4 | Water at Derin deniz (1) | -world water -worldFullness 1 |
| 11_group_squares.mp4 | Nine-thing Ev stack opened: squares and full rows (by hand; in water, see note) | -resetSample stack9, scroll, tap Ev |

Note: 11 came up in water because the earlier -worldFlip run had stored its world; since then (this commit) a world
given by launch arguments is never stored.

Not recorded: the phone itself (only Eren drives it), speech (the simulator has no microphone), the overview sheet.
