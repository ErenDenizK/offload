# Bildiklerim and the stage's kept line (§90), app side

Built per `ios/handoff_memory_app_side.md`; strings from `docs/research/memory_proposal_2026-12-10.md` §4, plus the
lead's two suggestions ("Bunu zaten biliyorum.", "Numaraları ve para tutarlarını aklımda tutmam.").

- The build flag `AgentConfig.memory` is a developer switch (Geliştirici → "Hafıza (§90)", or `-memory`); it is
  always false in a release build. With it off, nothing the app sends, shows or stores changes, and the Settings row stays hidden.
- Stage: a turn that only kept something shows "Aklımda tutuyorum: …" with "Unut" instead of the heard line
  (`stage_kept.png`). "Unut" forgets the fact, and the line goes with it.
- Page: the note, his switch, the facts grouped by kind, one field (80 characters), and "Hepsini unut" after the
  question. A long press on a fact gives "Unut"; VoiceOver gets it as an action.
- Export: `Snapshot.exportData()`. Without facts the keys are `queue,state` (the existing test still passes); with a
  kept fact they are `knows,queue,state` (MemoryUITests).

Tests: `MemoryUITests` (canned turns, two cases, both pass). Screenshots are from simulator 4EB3200C, at the
standard text size:

| File | What |
|---|---|
| stage_kept.png | the kept line with "Unut" after "annem Ayşe, her pazar arıyorum" |
| page_empty.png | the page with nothing kept |
| page_facts.png | two facts added by hand (Diğer) and the refusal for an amount of money |
| page_forget_all_ask.png | the question before "Hepsini unut" |
| page_off.png | his switch off: the note, no field |

Not shot yet: a page with the person/work/routine groups filled from kept turns.
