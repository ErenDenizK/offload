# 08 · Finishing: where the time goes, and how to plan for it

The owner asked for this directly: the "70 %, 90 %, last 10 %" of a project. This is the lead's own account of Offload after six working days, written so a new project can plan the end from the beginning. Shares are estimates.

## What "done" turned out to consist of

| Layer | What it is | How it felt | Share of effort so far (est.) |
|---|---|---|---|
| 1. Definition | Promise, feelings, the data model, the core loop | Fast, enjoyable, mostly conversation and thinkers | 10 % |
| 2. Structure | The frozen skeleton of every surface, in the browser | Fast once the method existed | 15 % |
| 3. Port | The skeleton rebuilt natively with tokens and parity checks | Steady, measurable | 20 % |
| 4. Behaviour | The AI agent, data paths, undo, dates | One false start, then a rebuild | 15 % |
| 5. Feel | Motion, the bot's liveliness, light, transitions, stutters | Slow: each item needs his eye on his phone | 25 % and rising |
| 6. Completeness | Settings, onboarding, empty state, themes, icon, sounds | Many small surfaces, each with its own verdict loop | 15 % and rising |
| 7. Release | Real users, store, cheaper model, privacy text | Not started | 0 % |

The pattern: layers 1–4 produce an app that works in about half the calendar time. Layers 5–6 are where "works" becomes "his", and they do not shrink with more agents, because the bottleneck is one person's attention on one phone.

## Why the last stretch is long
1. **Feel cannot be delegated or measured to completion.** "Lively", "natural", "not edited by code" are decided by his eye. Each loop is: build → install → he tests when he has time → a dictated message → fix. One loop is rarely under an hour and often a day.
2. **Every secondary surface restarts the design sequence.** Settings, onboarding, the empty state, a third theme and the icon each needed skeleton → verdict → look → verdict → build → verdict. Skipping steps cost a rejected round each time.
3. **Unreviewed work piles up.** Studies wait for a verdict; meanwhile the app moves and the studies go stale (a study drawn with an old bot size; a flow whose picker was redefined three times).
4. **Bugs that only he can produce** (a tap landing low after speaking) cannot be closed by effort, only by instrumenting and waiting.
5. **Reversals.** Taste decisions get revised after living with them: a stage bot that grew, a ground that became earth and then green again. Each is cheap if the value is a token and a switch; expensive if it is baked into layouts.
6. **Polish debt from the fast phase.** Values marked temporary, claims without tests, stock controls left in a corner. They surface at the end, all at once.

## What a new project should do from the first day to shorten the end
- **Put the smallest real thing on his phone in the first days**, and keep one install per working day as the heartbeat. The feel loop starts when the phone has something, not before.
- **Decide the list of secondary surfaces early** (settings, onboarding, empty state, icon, sounds, themes) and give each a one-line plan and an order. Do not let them all open in the last week.
- **Make every taste value a token with a developer switch or slider** when it is first built. A reversal then costs a number.
- **Own controls from the start.** Stock controls left for later become "this page looks broken" at the end.
- **Instrument for him:** build stamp, sample states, a log he can leave on, A/B switches. A bug he feels becomes a bug you can read.
- **Keep at most two things waiting for his verdict.** Everything else is not started. A waiting study has a shelf life of about two days.
- **Write tests when a bug is reported, not at the end.** Especially for destructive paths.
- **Track "code only" vs "seen by him".** A feature is finished when he has seen it on the phone and said nothing against it; record that in the on-phone list.
- **Budget the feel layer explicitly**: assume the time from "it works" to "it feels right" equals the time it took to make it work.
- **Define the release layer on paper early** (who the first users are, what they need that he does not, which model in production, what privacy text) so it is a checklist, not a discovery.

## A way to state progress honestly to him
Report three numbers per surface instead of one percentage: **built** (code exists), **seen** (on his phone), **settled** (he tested and has no open remark). Offload's home: built yes, seen yes, settled mostly. Onboarding: built no, a board exists. A single "80 % done" hides exactly the part that takes longest.
