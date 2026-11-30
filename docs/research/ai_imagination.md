# AI imagination: what it could sense, infer, remember and do

Asked for in dictation 63: an agent that imagines without asking how it would be built, "sanki bir
bilim kurgu", mood, tiredness, odd measurements, reactions, edge cases. This is the opposite of
`ai_questions.md` (grounded, root causes); it does not repeat it. Written 2026-11-30.

Format per idea: **idea** · works: what he feels · wrong: what he feels · reach.
Reach: **NOW** = the phone and the model already give it · **LATER** = new sensing or long memory ·
**FICTION** = not buildable today.

One line that holds every idea below: **signals change how it behaves, never what it says about him.**
It may be quieter because he sounds tired; it never says "yorgun görünüyorsun".

---

## A. The voice

1. **Pace meter.** Words per second against his own normal; fast = flooded, slow = tired or thinking. · works: it keeps up, then slows with him · wrong: it treats a fast good mood as panic · NOW
2. **Pause reading.** Long pauses mid-sentence mean he is still thinking; it waits instead of cutting in. · works: never interrupted · wrong: it waits forever after he is done · NOW
3. **Trailing-off detector.** A sentence that fades ("bir de şey vardı…") becomes a held half-thought, not dropped. · works: "even the half-thing is kept" · wrong: noise becomes a fake item · NOW
4. **Sigh and exhale.** A sigh before a task name marks the task as heavy. · works: heavy things get softer slots · wrong: a cold or a yawn reads as dread · LATER
5. **Laughter marker.** A laugh while naming something means it is light; it may go in a fun gap. · works: feels understood · wrong: nervous laughter is not light · LATER
6. **Voice energy curve.** Pitch and loudness across a day, compared only to that same morning. · works: the day bends to him · wrong: a noisy café reads as exhaustion · LATER
7. **Whisper mode.** He whispers (library, night); it answers on screen only, haptics off, no sound. · works: discreet without asking · wrong: it goes silent when he just talked low · NOW
8. **Code-switch as signal.** More English mid-sentence often means work or school context; it files accordingly. · works: things land in the right place · wrong: a stereotype about his own speech · NOW

## B. Time and rhythm

9. **Personal clock.** Learns his real day boundary (he lives till 02:00), not the calendar's. · works: "yarın" at 01:00 means the right day · wrong: a rare early night breaks it · NOW
10. **Absence-aware greeting.** After 4 days away it opens with "Hepsi yerinde." and nothing else. · works: coming back costs nothing · wrong: any hint of "where were you" · NOW
11. **Return-in-a-minute.** He opens, closes, reopens within 60 s: he forgot why he came; it shows the last thing he said. · works: rescued mid-blank · wrong: the wrong thing shown · NOW
12. **Golden hours.** Learns when he actually closes things (e.g. 21:00–23:00) and proposes heavy work there. · works: plans that fit · wrong: it locks him into his past · LATER
13. **Morning fog rule.** Before his first coffee-hour it shows only one thing. · works: the morning is gentle · wrong: on a sharp morning it hides too much · NOW
14. **Sunday-night weight.** Learns the week-start dread window and offers to shape Monday the evening before, once. · works: the Sunday knot loosens · wrong: it pokes a rest evening · LATER
15. **Lateness of the night.** After midnight, replies get shorter, the light dims, nothing new is proposed. · works: it tucks him in · wrong: he is at his most productive and it brakes · NOW

## C. What he does vs what he says

16. **Move counter, silent.** Something moved 4 times is not a scheduling problem; it asks once whether it is too big or not his. · works: the stuck thing finally gets a shape · wrong: feels like a tally of failures · NOW
17. **Avoidance shape.** Things he never touches cluster (calls, forms, money); it offers the smallest first step for that kind. · works: "it gets me" · wrong: a diagnosis he did not ask for · LATER
18. **Said-vs-done gap.** He says "bugün çok iş var" but closes one thing; it learns to plan for his real load, not his words. · works: plans stop overflowing · wrong: if it ever shows the gap, pure guilt · LATER
19. **Hyperfocus guard.** 3 hours without opening the app on a day with a fixed 18:00: one quiet nudge 40 min before, nothing else. · works: does not miss the thing that matters · wrong: breaking a good flow for nothing · NOW
20. **Burst capture.** Ten things in two minutes = a dump; it holds all, plans nothing, says "Hepsi burada, sonra bakarız." · works: unloading stays unloading · wrong: something urgent sits unplanned · NOW
21. **Re-said thing.** He says the same thing a third time across days: it is weighing on him; it shows where it already is. · works: "oh, it's held" · wrong: "you already said this" tone · NOW
22. **Edit hesitation.** He opens a thing, hovers, closes without change: it was hard to decide; next time it offers two ready choices. · works: decisions get lighter · wrong: reading too much into a glance · NOW

## D. Body and world

23. **Sleep-aware morning.** From Health sleep data: after 4 hours of sleep, today's plan is offered at half size. · works: someone took care · wrong: a creepy "you slept badly" · NOW (HealthKit)
24. **Step and motion state.** Walking = voice only, huge text, no choices; still = full view. · works: usable on the move · wrong: switches mid-thought · NOW
25. **Place memory.** At the pharmacy, "ilaç" surfaces; at school, the class things. · works: the right thing at the right door · wrong: being tracked · NOW (geofence)
26. **Weather fit.** Outdoor errands slide to the dry day. · works: quiet competence · wrong: moving things he wanted fixed · NOW
27. **Calendar density.** A day with 5 meetings gets no new placements; it says "Bugün dolu, yarına koydum." · works: protected · wrong: it hides that something fits in a gap · NOW
28. **Music as mood.** What he plays (calm vs loud) tunes the bot's motion speed. · works: a companion in sync · wrong: surveillance of taste · LATER
29. **Typing rhythm.** Many deletions and short bursts mean stress; it answers shorter. · works: less to read · wrong: a slow keyboard is not stress · NOW
30. **Heart rate spike while speaking** (watch). It offers only to hold, never to plan, in that moment. · works: no decisions under stress · wrong: a run read as panic · LATER
31. **Phone face-down.** He flips the phone down: it treats the evening as rest and keeps everything until morning. · works: rest is respected · wrong: hides the 21:00 call · LATER

## E. Inferred states and what it does

32. **Overwhelm mode.** Fast pace + many items + "her şey" words → the screen shows one thing and the bot sits close. · works: the room gets smaller · wrong: hiding things when he wanted to see all · NOW
33. **Good-day mode.** Several closes, light voice → it offers one extra from the held pile, only once. · works: riding the wave · wrong: punishing a good day with more · NOW
34. **Flat day.** Few words, slow, nothing closed by 17:00 → it offers to move everything to tomorrow in one tap. · works: permission to stop · wrong: giving up on a day he still wanted · NOW
35. **Spiral catch.** Venting with no task inside: it only listens, says "Duydum.", stores nothing. · works: safe to vent · wrong: a task he hid inside is lost · NOW
36. **Confidence-aware silence.** When it is unsure what state he is in, it acts as if neutral. · works: it never misreads loudly · wrong: none; this is the default · NOW

## F. Memory

37. **His words dictionary.** "mat ödev" = matematik ödevi, "Coffs" = the fixed meeting; learned from corrections. · works: being known · wrong: a wrong entry repeated forever, so each is visible and deletable · NOW
38. **People graph.** Names with one fact each (Ayşe: group project); "onu ara" resolves from context. · works: no explaining · wrong: mixing two Ayşes · NOW
39. **What worked last time.** The form passed once when split in three; it offers the same split next time. · works: the app learns his tricks · wrong: last time's trick fails today · LATER
40. **Tone preference.** He corrects "çok uzun" twice: replies stay shorter for good. · works: it listens · wrong: none if visible · NOW
41. **Mood of the day, forgotten at night.** Energy is a signal of today only; at 04:00 it is erased. · works: each day is fresh · wrong: none; this is the line Eren drew · NOW
42. **Seasonal echo.** A year later: "Geçen yıl bu hafta vize vardı." when exam weeks near. · works: foresight · wrong: unwanted memories · FICTION (needs a year)

## G. Acting on the day

43. **Gap filler.** A free 25 minutes appears (meeting cancelled): it offers one thing that fits 25 minutes. · works: time feels found · wrong: rest time eaten · NOW
44. **Rest evening shield.** He marks or it learns a rest evening; nothing is placed there, even by him without a second yes. · works: guilt-free evening · wrong: an urgent thing waits · NOW
45. **Soft deadline sense.** Knows "cuma" means "sometime before the weekend" for him, "sabah" means before noon. · works: fewer wrong slots · wrong: a real hard deadline softened · LATER
46. **Pre-chewed first step.** For a big thing it holds the first 5-minute step ready, shown only when he opens it. · works: starting is easy · wrong: patronising for easy things · NOW
47. **Quiet re-shape overnight.** At night it re-orders tomorrow by what is fixed and by his golden hours, shown as "Yarını biraz düzenledim." with one undo. · works: wakes to a clear day · wrong: surprise changes break trust · NOW

## H. The bot's body as a gauge

48. **Breath matches his.** The idle breath slows when he is calm, never faster than his pace. · works: co-regulation · wrong: cheesy if noticed · LATER
49. **Weight in the hands.** When it holds many things it floats a little lower; after closing it rises. · works: a felt sense of load without numbers · wrong: becomes a guilt meter, so it is capped and subtle · NOW
50. **Heavy eyelids at night.** It gets sleepy after midnight, inviting him to stop. · works: warmth · wrong: judging his hours · NOW
51. **Looks away while he vents.** It turns slightly, like a friend who does not stare. · works: privacy within the app · wrong: feels ignored · NOW

## I. Calm delight

52. **The long-carried close.** A thing held 3 weeks closes: one slower exhale, a lower sound. No words. · works: a private moment · wrong: none if rare · NOW
53. **First frost.** The first cold morning, the light is a shade cooler. · works: the app lives in his world · wrong: none · NOW
54. **Empty-day gift.** A day with nothing fixed: the header just says "Bugün senin." · works: freedom · wrong: when the day is empty because he gave up · NOW
55. **Remembered small thing.** He once said he wanted to read a book; months later, on a rest evening, it is quietly there. · works: being held across time · wrong: an old wish feels like debt · LATER

---

## Ten I would bet on, ranked

1. **Burst capture (20).** It is the promise itself: a dump stays a dump, no decisions asked.
2. **His words dictionary (37).** Being understood in his own short forms is the daily bond and it is cheap.
3. **Absence-aware greeting (10).** ADHD use comes in gaps; returning without guilt decides whether he returns.
4. **Personal clock (9).** He unloads at night; a wrong "yarın" breaks trust at the worst hour.
5. **Overwhelm mode (32).** The tense arrival is the core scene; making the room smaller is the relief.
6. **Mood of the day, forgotten at night (41).** It lets the app use energy without keeping a record, exactly his line.
7. **Move counter, silent (16).** The thing moved four times is where the real weight is; one good question unlocks it.
8. **Rest evening shield (44).** Relief must include protected time, or the app is only a better to-do list.
9. **Pre-chewed first step (46).** Starting is his hard part; a ready 5-minute step lowers the wall.
10. **Weight in the hands (49).** Load felt in the bot's body instead of a number keeps control without a list.

## Five that should never be built

1. **Said-vs-done shown to him (18 as a view).** Any visible gap is a guilt ledger, the exact thing the brief forbids.
2. **Naming his state aloud** ("stresli görünüyorsun"). Wrong half the time, intrusive the other half; signals may steer, never speak.
3. **Mood history or a weekly mood chart.** Turns relief into self-monitoring and keeps the most private data for no gain.
4. **Microphone always listening for sighs.** The creepiness and battery cost outweigh any signal; sense only while he speaks to it.
5. **Productivity score or "best day" detection.** A score invites streaks and comparison; a good day needs no grade.

## What this implies for the context system

Each turn the agent gets five layers, smallest that works, in this order (stable first for caching):

- **Character and contract** (fixed, cached): the voice, the never-list, the rule "signals steer, never speak". ~2,000 tokens.
- **Durable facts about him** (slow, his to see and delete): his words dictionary, people, tone preferences, golden hours, rest evenings. Capped at ~40 lines. ~400 tokens.
- **Rolling summary** (written by the model at the end of each conversation, replaced, not appended): what was decided in the last day or two, what was left open. ~200 tokens.
- **The view and recent talk**: today, next 7 days, titles of the rest; the focused thing; the current conversation's last turns. ~1,500–3,000 tokens.
- **Signals of the moment** (code-computed, one line, never stored past 04:00): local time and his day boundary, minutes since last open, pace vs his normal, burst flag, sleep hours if allowed, calendar density, walking/still. ~60 tokens.

Code computes every signal; the model never measures, it only reads labels like `pace: fast_for_him`. That keeps the
reading cheap, testable on fake data, and lets a wrong signal be switched off without touching the prompt.

**Cost sense** (Haiku at the repo's cached 0.10/0.50 USD per million tokens): ~5,000 input tokens per round, two rounds
on average with tools, ~400 output tokens → about 0.001–0.002 USD per utterance, less with the fixed part cached.
One extra small call per conversation for the rolling summary adds ~0.0003. Fifty utterances a day is about 0.05–0.10 USD:
the signal layer is nearly free; the view is what grows and must be trimmed.
