> **HISTORY ONLY (2026-12-01).** Do not use as instructions. Open questions for Eren now live in docs/STATE.md (top) and docs/handoff/README.md. See "How we work now" in docs/work_system.md.

# Open for Eren

Decisions that are his, shortest first. The lead asks one at a time in chat;
this list keeps the rest from being forgotten. Updated at the end of every
stretch.

| # | Question | Why it is his | Where the background is |
|---|---|---|---|
| 1 | May the lead create a `main` branch from the first commit, so pull requests have a base? | The repo has only the working branch; pushing to another branch needs his word | work_system › Retrospective 10 |
| 2 | Which name and address should appear for him on commits? (Now added as a co-author with his GitHub handle.) | His account and his credit | decision_log §28 |
| 3 | The home's last line: always "Önceki günler", or name yesterday? | A feeling trade-off | research/past/proposal.md |
| 4 | Repeating to-dos (sport every Tuesday): in V1 or later? | Changes V1 scope | research/day_shape/timed_things.md |
| 5 | Does the spread-work model feel right once tried? | Only his hand can tell | spread_work_model.md, the skeleton |
| 6 | Which looks continue (Minimal, Tolan-warm, Sakin, Kil)? | Taste | the themes on the skeleton |
| 7 | Choice parts full width or small? | Taste | themes show both |
| 8 | Hold or tap to talk about a thing; tap-talk / hold-type on the bot? | Feel in the hand | idea_pool.md |
| 9 | Is a calendar side needed at all beyond the shape line, and should the weekly schedule enter V1 (the brief kept routines out)? | Scope | research/day_shape/ |
| 10 | Ten real recorded sentences for the speech-to-text test | Only he can record | research/speech_to_text.md |
| 11 | One clause of dictation 5 could not be read: "ikisi videolar artık gelecek sürümde" | Meaning unclear | eren/dictation_5 |

12. **How many Opus makers for a round of visual directions?** (dictation
    10) He doubts four at once is sensible in future. Lead's proposal to
    discuss: two directions at a time, the second pair only after he has
    seen the first; or one maker producing light "first look" frames of
    all directions before any full theme is built.

13. **Stage, waiting:** should the microphone stay live the whole time the
    stage waits (so "söyle ya da yaz" is always true), and should the stage
    close by pulling down / tapping empty space instead of tapping the bot?
    (critic; your design says tap the bot, listen ~2 s, then wait.)
14. **One counter per work:** a spread work shows hours only and its steps
    become the names of the days' shares; a stepped work without hours
    shows steps only. (critic, taste)
15. **The opened thing says each fact once:** two plain sentences instead
    of the label/value table. (critic, taste)
16. **"Bırak" or "Vazgeç"?** The critic says "Bırak" can be read as "not
    now". (taste)
17. **Bot customization:** the systems proposal lets you change the bot's
    form and colour, eyes and character fixed. Enough, or more?

## 18. Recurring and hourly things (from dictation 16)
Should the app have its own form for things that repeat (one unit a day,
"drink water every hour")? Lead's view: possible as one more shape of a
"work" (the segmented line), but it must never turn into streaks or a
record of misses; needs his decision before any build.

## From the Swift core (2026-11-29), `ios/OffloadCore/README.md` "ASSUMED"
19. "Haftaya salı" said on a Saturday: the Tuesday in 3 days or the one in 10? (The core returns both and the bot would ask.)
20. Planning limits: day 08:00–23:00, at most 6 work hours a day, shares in half hours. Right for him?
21. "Daha az yaptım, 1 saat": does it close today's share (the rest is re-spread), or leave today's share open?
22. Routines (a class every Tuesday): fixed entries on the day line, with no "skip this week" yet. Needed in the first version? (links to items 4, 18)
Lead to reconcile (not his): op names differ between tech_ai_dictation.md and the core (core wins); `say` inside the ops; "waiting" = undated (SPEC) vs waiting on someone (`waitingOn`): keep both as separate fields; fixed entries are not things (SPEC wins; capture prompt to be updated).

## From the assistant design (2026-11-29), docs/research/assistant.md
23. Cost: about $0.05 on a light day, about $0.20 on a heavy day (about $6 a month) on his own Claude key. Fine? (estimate; unmeasured)
Lead decided for now (he delegated direction; overrule any): asking notifications are OFF at install and offered once in context; at most one a day and three a week; the assistant remembers a preference only after he says yes, and Settings shows and deletes what it remembers.
