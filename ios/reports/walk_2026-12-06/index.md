# Cold walk, 2026-12-06

Own simulator (Offload Mac 18 Pro, iOS 26), Debug build own2 at 0b6f718 plus later app-free commits; installed app on the phone is 752e949.
Two languages (tr, en) × loads: `empty`, `light`, `full`, plus `blank` (no sample), `erase` (delete everything) and `gallery` (state gallery).
File name: `<lang>_<load>_<surface>.png`. Canned model answers (`-cannedAI`), canned failures (`-cannedFail`), speech states (`-speechProblem`). All data is the fake sample.

## Facts asked for

- **How settings is entered:** a long press on the bot or on the stage's resting bar. There is no onboarding and no visible settings button.
- **First launch after "delete everything":** the blank clock home (date line, `Bugün açık.` / `Today is open.`, the large clock, the bot). See `*_erase_after` and `*_erase_relaunch`.

## Notes from the walk log

- In the `empty` load the stage acts target the one fixed entry (a timed class on a later day). `move` with a day only, `close` and `not_today` on it end `unclear` in both languages: a fixed entry needs a time to move and is not closed or skipped ahead of its day. A choice of the walk script, not an app fault.
- `en_full_stage-drop` caught the stage before the drop applied, and `en_full_stage-not_today` ended `unclear`, while the same steps passed in tr. The Mac's load average was far above 5 during the walk, so these two are timing, not confirmed faults.
- Reshot later with longer waits (the first captures were taken too early under load): `tr_light_speech-micDenied` (the walk's first shot showed the plain home; a refused microphone does show its line) and both `*_light_picker` (the walk caught the bot risen but before the dots, the step button and `Tamam` faded in; they are there at 24 s).
- The passed-time shots `*_light_rolled-shift{1,3,8}-{home,pop}` come from RolledRowUITests (commit 0b6f718).

## Shots

| load | surface | tr | en |
|---|---|---|---|
| blank | home-A | [tr](tr_blank_home-A.png) | [en](en_blank_home-A.png) |
| blank | home-B | [tr](tr_blank_home-B.png) | [en](en_blank_home-B.png) |
| empty | home | [tr](tr_empty_home.png) | [en](en_empty_home.png) |
| empty | stage-add | [tr](tr_empty_stage-add.png) | [en](en_empty_stage-add.png) |
| empty | stage-close | [tr](tr_empty_stage-close.png) | [en](en_empty_stage-close.png) |
| empty | stage-drop | [tr](tr_empty_stage-drop.png) | [en](en_empty_stage-drop.png) |
| empty | stage-edit | [tr](tr_empty_stage-edit.png) | [en](en_empty_stage-edit.png) |
| empty | stage-move | [tr](tr_empty_stage-move.png) | [en](en_empty_stage-move.png) |
| empty | stage-not_today | [tr](tr_empty_stage-not_today.png) | [en](en_empty_stage-not_today.png) |
| empty | stage-restore | [tr](tr_empty_stage-restore.png) | [en](en_empty_stage-restore.png) |
| erase | after | [tr](tr_erase_after.png) | [en](en_erase_after.png) |
| erase | relaunch | [tr](tr_erase_relaunch.png) | [en](en_erase_relaunch.png) |
| full | home | [tr](tr_full_home.png) | [en](en_full_home.png) |
| full | stage-add | [tr](tr_full_stage-add.png) | [en](en_full_stage-add.png) |
| full | stage-close | [tr](tr_full_stage-close.png) | [en](en_full_stage-close.png) |
| full | stage-drop | [tr](tr_full_stage-drop.png) | [en](en_full_stage-drop.png) |
| full | stage-edit | [tr](tr_full_stage-edit.png) | [en](en_full_stage-edit.png) |
| full | stage-move | [tr](tr_full_stage-move.png) | [en](en_full_stage-move.png) |
| full | stage-not_today | [tr](tr_full_stage-not_today.png) | [en](en_full_stage-not_today.png) |
| full | stage-restore | [tr](tr_full_stage-restore.png) | [en](en_full_stage-restore.png) |
| gallery | dayline.open | [tr](tr_gallery_dayline.open.png) | [en](en_gallery_dayline.open.png) |
| gallery | group.open.4 | [tr](tr_gallery_group.open.4.png) | [en](en_gallery_group.open.4.png) |
| gallery | menu.notToday | [tr](tr_gallery_menu.notToday.png) | [en](en_gallery_menu.notToday.png) |
| gallery | overview | [tr](tr_gallery_overview.png) | [en](en_gallery_overview.png) |
| gallery | past | [tr](tr_gallery_past.png) | [en](en_gallery_past.png) |
| gallery | pop.thing | [tr](tr_gallery_pop.thing.png) | [en](en_gallery_pop.thing.png) |
| gallery | pop.work | [tr](tr_gallery_pop.work.png) | [en](en_gallery_pop.work.png) |
| gallery | stage.ask | [tr](tr_gallery_stage.ask.png) | [en](en_gallery_stage.ask.png) |
| gallery | stage.heard | [tr](tr_gallery_stage.heard.png) | [en](en_gallery_stage.heard.png) |
| gallery | stage.listening | [tr](tr_gallery_stage.listening.png) | [en](en_gallery_stage.listening.png) |
| gallery | stage.placed | [tr](tr_gallery_stage.placed.png) | [en](en_gallery_stage.placed.png) |
| gallery | stage.placing | [tr](tr_gallery_stage.placing.png) | [en](en_gallery_stage.placing.png) |
| gallery | stage.speaking | [tr](tr_gallery_stage.speaking.png) | [en](en_gallery_stage.speaking.png) |
| gallery | stage.thinking | [tr](tr_gallery_stage.thinking.png) | [en](en_gallery_stage.thinking.png) |
| gallery | stage.typing | [tr](tr_gallery_stage.typing.png) | [en](en_gallery_stage.typing.png) |
| gallery | stage.waiting | [tr](tr_gallery_stage.waiting.png) | [en](en_gallery_stage.waiting.png) |
| gallery | strip.many | [tr](tr_gallery_strip.many.png) | [en](en_gallery_strip.many.png) |
| light | fail-400 | [tr](tr_light_fail-400.png) | [en](en_light_fail-400.png) |
| light | fail-401 | [tr](tr_light_fail-401.png) | [en](en_light_fail-401.png) |
| light | fail-402 | [tr](tr_light_fail-402.png) | [en](en_light_fail-402.png) |
| light | fail-429 | [tr](tr_light_fail-429.png) | [en](en_light_fail-429.png) |
| light | fail-500 | [tr](tr_light_fail-500.png) | [en](en_light_fail-500.png) |
| light | fail-529 | [tr](tr_light_fail-529.png) | [en](en_light_fail-529.png) |
| light | fail-noKey | [tr](tr_light_fail-noKey.png) | [en](en_light_fail-noKey.png) |
| light | fail-offline | [tr](tr_light_fail-offline.png) | [en](en_light_fail-offline.png) |
| light | fail-refusal | [tr](tr_light_fail-refusal.png) | [en](en_light_fail-refusal.png) |
| light | fail-timeout | [tr](tr_light_fail-timeout.png) | [en](en_light_fail-timeout.png) |
| light | fail-truncated | [tr](tr_light_fail-truncated.png) | [en](en_light_fail-truncated.png) |
| light | home | [tr](tr_light_home.png) | [en](en_light_home.png) |
| light | picker | [tr](tr_light_picker.png) | [en](en_light_picker.png) |
| light | rolled-shift1-home | [tr](tr_light_rolled-shift1-home.png) | [en](en_light_rolled-shift1-home.png) |
| light | rolled-shift1-pop | [tr](tr_light_rolled-shift1-pop.png) | [en](en_light_rolled-shift1-pop.png) |
| light | rolled-shift3-home | [tr](tr_light_rolled-shift3-home.png) | [en](en_light_rolled-shift3-home.png) |
| light | rolled-shift3-pop | [tr](tr_light_rolled-shift3-pop.png) | [en](en_light_rolled-shift3-pop.png) |
| light | rolled-shift8-home | [tr](tr_light_rolled-shift8-home.png) | [en](en_light_rolled-shift8-home.png) |
| light | rolled-shift8-pop | [tr](tr_light_rolled-shift8-pop.png) | [en](en_light_rolled-shift8-pop.png) |
| light | settings-bot | [tr](tr_light_settings-bot.png) | [en](en_light_settings-bot.png) |
| light | settings-data | [tr](tr_light_settings-data.png) | [en](en_light_settings-data.png) |
| light | settings-developer | [tr](tr_light_settings-developer.png) | [en](en_light_settings-developer.png) |
| light | settings-key | [tr](tr_light_settings-key.png) | [en](en_light_settings-key.png) |
| light | settings-knows | [tr](tr_light_settings-knows.png) | [en](en_light_settings-knows.png) |
| light | settings-notify | [tr](tr_light_settings-notify.png) | [en](en_light_settings-notify.png) |
| light | settings-sound | [tr](tr_light_settings-sound.png) | [en](en_light_settings-sound.png) |
| light | settings | [tr](tr_light_settings.png) | [en](en_light_settings.png) |
| light | speech-downloading | [tr](tr_light_speech-downloading.png) | [en](en_light_speech-downloading.png) |
| light | speech-micDenied | [tr](tr_light_speech-micDenied.png) | [en](en_light_speech-micDenied.png) |
| light | speech-recognitionDenied | [tr](tr_light_speech-recognitionDenied.png) | [en](en_light_speech-recognitionDenied.png) |
| light | speech-turkishUnsupported | [tr](tr_light_speech-turkishUnsupported.png) | [en](en_light_speech-turkishUnsupported.png) |
| light | speech-unavailable | [tr](tr_light_speech-unavailable.png) | [en](en_light_speech-unavailable.png) |
| light | stage-add | [tr](tr_light_stage-add.png) | [en](en_light_stage-add.png) |
| light | stage-close | [tr](tr_light_stage-close.png) | [en](en_light_stage-close.png) |
| light | stage-drop | [tr](tr_light_stage-drop.png) | [en](en_light_stage-drop.png) |
| light | stage-edit | [tr](tr_light_stage-edit.png) | [en](en_light_stage-edit.png) |
| light | stage-move | [tr](tr_light_stage-move.png) | [en](en_light_stage-move.png) |
| light | stage-not_today | [tr](tr_light_stage-not_today.png) | [en](en_light_stage-not_today.png) |
| light | stage-restore | [tr](tr_light_stage-restore.png) | [en](en_light_stage-restore.png) |
| light | stage-wait | [tr](tr_light_stage-wait.png) | [en](en_light_stage-wait.png) |
| light | world-water | [tr](tr_light_world-water.png) | [en](en_light_world-water.png) |
