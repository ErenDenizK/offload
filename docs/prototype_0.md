# Offload — Prototype 0: Finding the 10/10 Vision

### Purpose

Prototype 0 is for **design, not for the technical system.** It finds the north star: the input, the output, how the app looks and feels in daily use, the vibe and the aesthetic. Everything built later is measured against it. That is how it raises our engineering bar: the real app's job is to deliver Prototype 0's feeling with real data, real latency and flawless performance.

Prototype 0 and V0 are different things:
- **Prototype 0** explores several divergent worlds.
- **V0** is the one chosen and merged direction, scripted end to end as the reference for V1.

There is no deadline. Quality matters more than speed here, and it is fine if Prototype 0 starts only after the research and setup are solid.

Read `design_brief.md` first. It is the soul this prototype must express. Everything below is guidance. Change it if you see a better way, and say why.

### Explore whole worlds, not parts

Feeling comes from the whole, not from the sum of the parts. A button can be beautiful alone and feel wrong next to the texture, the light and the sound. So Prototype 0 explores **a few complete, coherent visions.** Each has its own material kit, layout, bot and interaction character. Eren lives each one on his iPhone, and then the best parts are merged.

- **Make the worlds really differ,** not just in skin. Good axes to vary:
  - **Home structure.** For example: close to Eren's sketch (header + cards), a single "next step" focus, or a spatial "shelf."
  - **Bot form and personality.** Light, gaze, or character; 2D or 3D; how it talks, its tone of voice and attitude. The bot itself is decided; everything about how it looks and behaves is explored. Stay in the "Grokbot" spirit, but exclusive to Offload.
  - **Motion personality.** For example: precise and quick, slow and breathing, or soft and springy.

  If two worlds end up alike, replace one.
- **At least one world stays close to Eren's sketch. At least one deliberately goes somewhere he would not have thought of.**
- Each world comes with a short page:
  - the feeling it bets on,
  - why it is built this way,
  - the design problems it solves,
  - the problems it creates.

### Moments to prototype

These moments are a reference list. Each world shows the moments it needs in order to prove its bet. Every world must show moments 2, 8 and 9.

Use fake data that is realistic for a student's life: an assignment due Sunday, an evening study session at a café, buying stickers and a screen protector, a shower, tidying the desk, a fixed online appointment on Monday at 16:00. Also use one **"worst day"** dataset: many tasks, a few overdue, a clash, and a long dictation while offline. A world that only shines with five tasks fails.

1. **First glance of the day.** What is on me? It should be understood in 2 seconds, through the header.
2. **The hero moment: unloading.** Tap the bot once. It comes close and listens. A messy brain-dump appears as live words on the lyric stage. Then the transcript dissolves into tasks that fly into place, carried by the bot.
3. **Typing instead.** The same stage, entered through the keyboard.
4. **An open-ended input.** The background blurs and big bold choices appear. You answer by tap or by voice.
5. **Planning.** A big job (about 20 hours, due Friday) is split across days, and you can see the split.
6. **Completing.** A batch done by voice, a single one by touch, and the reward for each.
7. **Disruption.** "Something came up on Tuesday." The plan reshuffles, then the app asks "OK?"
8. **Light day vs packed week / worst day.** The same screens stay clear in every case.
9. **Waiting.** Use realistic latency, about 1–3 seconds for transcription and AI. The waiting must look calm and beautiful. Never fake instant responses that the real app can't deliver.
10. **Offline / error.** No network, but your words are not lost.
11. **Recent conversation.** Scroll up on the stage into the fading past.
12. **Closing the day.** A calm ending. Unfinished items are "held for tomorrow" and are never shown as red or overdue.

### Tensions to resolve

These tensions are real. Name how each world resolves them.

- **Bot charm vs distraction.** The bot stays still while you read. It never covers the text it works on; for example, it can dock at the edge of the card. Give it a "liveliness ladder": still when idle, attentive when listening, purposeful when working, and delightful only rarely.
- **Reward vs "no cheerleader."** The reward is physical: settling, weight, release. It is not praise, confetti or counters.
- **Relief, made sensory.** At the end of every flow, the space opens up, the motion slows down, and the sound gets lower and sparser.
- **Pastels on dark.** Body text meets accessibility contrast (WCAG AA). Color is never the only carrier of meaning; pair it with a shape or an icon.
- **Motion budget.** Frequent actions are quick. Hero motion is reserved for rare moments.
- **Shader and texture cost** vs a smooth ProMotion display and battery life.
- **A moving tab bar** vs thumb habits.
- **Type.** Test every font candidate with Turkish characters: ğ, ş, ç, ö, ü, ı, İ.

### Sound and haptics

Each world defines a small set of named events, about 8. For example: listen-start, word-land, task-settle, complete-single, complete-batch, reshuffle, error, day-close. Each event has three parts: a haptic pattern, a sound character, and its visual twin.

When the ringer is off, sound is off and haptics carry the experience. Judge sound on the phone's own speaker in a quiet room, not only on headphones.

### Judging fairly

- **Same conditions for every world.** Every world runs the same script, the same datasets and the same latency timings, so the comparison is fair.
- **On the device.** Eren judges on his iPhone. He lives with each world long enough to get past the first "wow." Screen recordings are only for sharing, because they can't carry haptics, latency or thumb feel.
- **Order.** Vary which world he sees first.
- **The core tests:**
  - **The arc and the promise.** Does tension → release → order → relief land? Does it feel like a shelf you can lean on?
  - **2-second test.** Open the app and understand the state immediately.
  - **Control test.** Do I trust that nothing is lost? Do I know the next step?
  - **20th-use test.** Is it still charming the 20th time, and never in the way?
  - **Never blocking.** Every animation can be interrupted, touch responds at once, and no frames drop.
  - **Accessibility.** It stays beautiful with large Dynamic Type and with Reduce Motion on.
- **A cheap extra signal.** Before and after the hero moment, Eren (and maybe one friend) rates his tension from 0 to 10.

### Deliverables

1. The worlds as SwiftUI builds on Eren's iPhone, using fake data and scripted flows.
2. One page per world, plus a short screen recording for sharing.
3. After Eren picks and the merge round is done, a **design language document**. It contains:
   - tokens,
   - the material kit (color, texture, light, motion, sound),
   - the haptic and sound palette,
   - the bot's behavior and motion rules,
   - the personality and tone-of-voice guide.

   V1 is built from this document.

### Out of scope for Prototype 0

Real speech-to-text, real AI calls, real persistence and architecture are out of scope. Run technical feasibility tests (STT and others) in parallel and separately. They only answer one question: can the real app deliver this feeling?

