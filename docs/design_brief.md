# Offload — Design Brief: Soul, Feeling, Language

This is a design project first. The app's whole job is emotional: to take friction and clutter out of a full head and give back relief, and to do it in a way you bond with. So we work as designers, not as app developers. Every touch, motion, color, texture, sound and word must answer three questions: **Who are we? Who is the user? Why does this exist?**

Everything here is direction, not a final spec. It records what Eren feels and why. Prototypes decide the final form. You can propose better ideas or reject these, if you explain why.

---

### 1. The promise

> **"Say it, forget it, I'm holding it."**
> *(Turkish: "Söyle, unut, ben tutuyorum.")*

**Metaphor: a shelf you can lean on.** Your hands are full of things and you don't know what to do with them. The app is a shelf next to you: "Put it here. I'll hold it. Go do your thing. Later, take them back one by one, in order, and clear them."

### 2. Who is the user? (as a feeling)

A full head, always rushing, someone who likes control but is tired. He arrives **tense** and must leave **lighter**.

Root causes, found by asking "why?" again and again:

1. **Why does he forget?** He keeps things in his head, because capturing costs more than remembering at that moment. Capturing costs more because every capture demands decisions: where, how detailed, when. It demands decisions because tools are built for *organizing*, not for *unloading*.
   → **Unloading is the user's job. Organizing is the app's job. Never ask for both at the same moment.**
2. **Why do to-do lists cause anxiety?** The list grows and reminds you of everything unfinished. That brings guilt. Guilt makes you avoid the app, and avoiding it means you forget more. The root is that the list shows everything, all the time, with equal weight.
   → **What matters now is visible. Everything else is visibly "held safely."**
3. **What is "control" really?** Seeing everything is not control; it drowns you. Control is two things: **trust** that nothing is lost, and **knowing the next step**.
   → **A screen does not need to show everything. It must show trust and the next step.** (This is why there is no endless scrolling.)

### 3. Who are we? (as a feeling)

- **We are:** a calm hand. A reliable companion who takes weight off your shoulders. Warm, competent, rarely and lightly playful.
- **We are not:** a coach, a nag, a cheerleader or a productivity guru. We create no guilt, no streak pressure and no alarm-red. We don't cheer with exclamation marks.
- **Where the two axes meet:** a tense mind meets a calm hand, and the result is **relief** (*ferahlık*). That is the core emotion of the whole product.

**The emotional arc of every session:** tension → release (you speak, the words flow) → order (things settle into place) → relief ("done, clean"). Design every interaction, animation and sound for this arc.

**Relief, in sensory terms:** at the end of a flow, the space opens up, the motion slows down, and the sound gets lower and sparser. A reward is physical (settling, weight, release), never praise or confetti. Unfinished things are "held for tomorrow," never shown as red or overdue.

### 4. The bot — the brand, embodied

The assistant is a living agent on screen. It moves with you: it flies, floats, listens and reacts. It is the calm hand, made visible.

- **Eren loves the "Grokbot" designs and wants something in that spirit, but exclusive to us**, not a copy. 2D vs 3D is open; 3D may not suit a daily utility app. How much "face" it has (pure light → light with a gaze → a full character) is open too.
- **Its movement is the AI's cursor.** When the AI changes something, users usually miss what changed and where. The bot flies to the task it is editing and edits, crosses out or adds right there. Its motion shows where the change happened. This makes the idea functional, not only emotional.
- Its behaviors (from Eren's sketch): it greets you in the header; it comes close and listens when you talk, nodding; it goes to a task to work on it; it "takes your hand" and changes page with you.
- **Rules:** it never covers what you are looking at, never makes you wait, moves fast, and doesn't wander for show. It must still be charming on the 20th use.
- **Personality** (a starting direction only; the bot's look, personality, tone of voice and motion are explored through prototypes like everything else): calm, competent, warm. It speaks short, everyday, informal Turkish ("sen"), e.g. "Tamam, üçü kapandı." / "Pazartesi boşsun, oraya 3 saat koyayım mı?" Its character lives mostly in motion, timing, haptics and sound, not in words. A rare, small surprise is welcome, for example when a long-postponed task finally gets done.
- Its name is open.

### 5. Interaction ideas (from Eren's sketch — inspiration, not requirements)

The sketch is in `docs/references/eren_sketch_01.jpg`. Eren drew it thinking only of looks, not utility. Any part can be dropped. **Start from the feelings in sections 1–3, not from this layout.** The ideas below are useful mainly because they show what Eren is reaching for.

- **Header first.** The screen never starts directly with data. A header greets you and answers "is everything under control?" before you read the list: a short summary, maybe a gentle assessment, maybe 1–2 small buttons. This is where the feeling of control lives.
- **Task cards.** A color code that acts as a quiet tag (not a full fill), drawn from a small set of soft tones. Optional icon or symbol, chosen by the assistant so the user makes no decision. Cards can group in twos or threes. Progressive disclosure: no empty fields, and details appear only when they exist.
- **Bottom navigation** like Apple's tab bar (Liquid Glass), with the bot's home in a separate circle at the right, in thumb reach (for example 2+1 or 3+1; the number of pages is open). When idle, you tap the bot right there. When the bot flies off to work, the bar can shift and re-center, and it makes room again when the bot returns. Eren likes this dynamic version; this app does not demand reflexes, so moving tabs is acceptable. Alternatives are welcome.
- **The dictation stage.** Tap the bot once and it comes close and starts listening. One tap, not two. Your words appear large on screen, like Apple Music's live lyrics: the newest line is bright, and older lines fade away. The background shows grain, blur and breathing light. The bot sits near the top and reacts.
- **Keyboard.** Typing must exist (in class or a library you can't talk), but as a second door to the *same* stage. Typed words appear in the same lyric typography. The input method changes; the stage does not.
- **Recent conversation.** Scrolling up on the stage continues the fade into the past: what you said, what the bot answered, what it did ("added 3 tasks"). **The log is the continuation of the fade**, so live and past share one design. Only recent exchanges are kept, with no permanent chat archive.
- **Choice questions.** When the assistant asks something, the background blurs and big, bold options appear: real choices, not chat bubbles. You answer by tapping or by voice.

### 6. The material kit

Not only a color palette. A full kit in five layers that all come from the same feeling: **color, texture, light, motion, sound.** All of it is made in code (shaders / procedural), so it stays sharp. See the Nessie reference: a moving light wave and grain behind glass.

- **Base:** one dark base tone for the first prototype. Eren's reference (Nessie) is a deep dark blue. The exact tone is open, and a warm dark is one candidate.
- **Accents:** soft, natural pastel palettes (Tolan-like warmth: sand, peach/terracotta, sage, butter, soft blues) for the bot, task colors and groups.
- **Type:** soft and warm. Candidates are SF Pro Rounded for UI (native) and a warm serif for display.
- **Idea:** light could follow the time of day, warm and bright in the morning and dim and calm at night. The app would feel time. This is open.
- Liquid Glass stays subtle and clearly native. Glass makes sense only because there is a material behind it.

### 7. References — and why each one is here

A reference is useful only if you know **what** to take from it. Take only that part. Don't copy the rest, and don't assume our app is like the reference.

**`eren_sketch_01.jpg` — Eren's first sketch.**
- **Take:** the intent. A header before the data. Soft, color-tagged cards that can group. A nav bar with the bot's home on the right. A bot that flies to what it works on. The lyric-style dictation stage. Big, bold choice cards.
- **Not:** a layout to reproduce. It is a quick thumbnail, drawn for looks only.

**`nessie_reference.png` — a personal finance app.**
- **Take only:** the material feeling. Grain, a moving light wave behind glass, a deep dark base, two-font pairing (italic serif display + sans), and calm glass cards.
- **Not:** its content, its layout, or anything about money. Offload is not a finance app.

**Grok Bot (xAI) — the spirit Eren wants for our bot.**
- Source: "Designing Grok Bot for a world of persistent agents", x.ai/news/designing-grok-bot (Sep 2026).
- Screenshots: `grokbot_ref_01.png` (the avatar family: one pair of eyes, many shapes and colors), `grokbot_ref_02.png` ("Done" state, celebratory ribbons), `grokbot_ref_03.png` ("Waiting" state: only the eyes change, and the mood changes), `grokbot_ref_04.png` (avatars at small size in a UI), `grokbot_ref_05.png` (dynamic wallpaper from light to dark through the day).
- **Take:**
  - **Character construction.** Simple geometric shapes (circle, blob, rounded square, triangle, hexagon, cloud, drop) in flat bold colors, with two short slanted strokes for expressive eyes. Distinction comes from controlled variation, not detail. Eren's sketch already draws a bot like this.
  - **State through motion.** The avatar itself shows state through motion: idle, thinking, working, waiting, blocked, done. At rest it is "calm and slightly curious." It acknowledges a task, kicks into gear, and settles when done. There are no separate status indicators.
  - **Reassurance first.** Motion gives the first reassurance that work is happening. Details stay available on demand.
  - **Time-of-day wallpaper.** Their wallpaper shifts lighter in the morning and darker at night. This matches our time-of-day light idea.
  - **The form of an answer is part of the answer.** Show structured UI, not prose.
  - Their closing principle: "as agents take on more responsibility, the interface should ask less of the person."
- **Not:** a copy. Our bot must be clearly our own. Our context is also different: a single bot on a phone, living inside a calm personal space, not a roster of work agents on a desktop.

**Tolan (Portola) — Eren loves its warmth, palette and typography.**
- Sources: tolans.com and its App Store page.
- Screenshots: `tolan_home.jpg` (the brand site) and `tolan_app_store.jpg` (app screens, including the dark night-sky card).
- **Take:**
  - Warm cream / off-white grounds.
  - Soft meadow greens, sunny yellows and oranges, pastel pink, lilac and blue.
  - Soft, clay-like 3D characters with friendly faces.
  - A heavy, confident grotesk wordmark against gentle illustration.
  - Warm, cinematic, golden-hour photography in the brand.
  - One very useful screen: a **dark night-sky background with a glowing, soft-edged card.** It proves that warm pastels and a dark base can live together. That is exactly our case.
  - A user quote on their store page: "like having a diary that talks back to you and organizes your messy brain." This is close to our user's need.
- **Not:** the companion-chat model (chat bubbles, a friend you spend time with). Not its light-mode-first world. We are dark-based, and our bot takes load off you; it doesn't ask for your time.

More references can be added to `docs/references/` later. Each new one gets a one-line note saying what to take from it.

### 8. How we design

- **Work as a designer.** For every decision, state the feeling it serves and the reason behind it. When a problem appears, ask "why?" until you reach the root cause, then fix the root.
- **Good design brings good usability.** A great design is both beautiful and easy to use. We don't trade one for the other.
- **Minimalism by synthesis.** Merge many ideas into a few strong primitives; don't just cut.
- **Every good idea raises new problems.** Eren finds a nice idea and immediately sees three problems with it. That is normal. Bring those problems into the open and solve them in prototypes. Don't hide them.

