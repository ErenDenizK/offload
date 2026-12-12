# Offload — Decision Log

Source: planning conversation between Eren (EDK) and Claude, 2026-11-28.
Status legend: **Decided** · **Leaning** (direction agreed, details open) · **Open** (to be explored in prototypes or by Fable) · **Parked** (good idea, after V1) · **Rejected**.

---

### 1. Product essence

- **Decided — One job.** You pour out what is in your head by voice. The app turns it into a clear, doable picture of your days and takes the load off you. Everything else serves this loop.
- **Decided — Product = UI + AI together.** A UI built exactly for managing your own time and tasks, and an AI that drives that UI for you (adds, groups, plans, moves, completes — with refined animation). The user mostly talks to the assistant instead of touching every control. "The AI is the hand that operates the UI."
- **Decided — Feeling over features.** The goal is an emotional bond with the app: the relief of "done, clean, under control." Feature lists do not sell; feel does.
- **Decided — Minimalism by synthesis, not by cutting.** Generate many ideas, then merge the essence of many into a few strong primitives. Ask "which primitive does this idea melt into?", not "does this feature get in?"
- **Decided — Personal first.** Built for Eren's own daily use. Sharing with a few close people (via TestFlight) is fine. A public/commercial product is out of scope (it would need a paid backend and billing — a different project).
- **Decided — Name: Offload.** Repo: `offload`. "Lightly" kept as a possible tagline feel.

### 2. The real problem (from Eren's own examples)

- Most items are **small and frequent**: shower, tidy the desk, send a mail, buy stickers, buy a screen protector. The pain is **forgetting while rushing around** and **the friction of capturing**.
- Classic to-do apps create their own anxiety: delete or tick? too detailed or too short? too many items? Even paper feels easier. **The app must take these micro-decisions away from the user.**
- Google Calendar is great for hard-timed things (meetings, classes, exams, flights) but feels absurd with 1–2 loose tasks and is unclear for week-long work.
- **Leaning — Center of gravity:** instant capture + glanceable "what's on me" first. Planning big work second (but still core).

### 3. What a "thing" is (data model draft)

**Leaning — "Time hardness."** Every item relates to time differently:

| Kind | Example | Notes |
|---|---|---|
| Fixed | Online appointment Monday 16:00; a class; a flight | Calendars do this well. Needs reminders. |
| Deadline | Course assignment due Sunday; "finish by 19:00" | May have a time on the deadline. |
| Window / loose | Buy a screen protector "in the next 2 days"; stickers "I've been putting off for weeks" | Nobody handles this well. Likely the app's identity. |
| Instant | Shower, tidy desk — today, now | Tiny, frequent. |
| With subtasks | "Tidy my room" → items | Subtasks optional. |
| Time block | "Tonight at the café, work until 02:00" | Can be linked to a deadline task (the assignment). Linking is **Open** (may be too complex). |

- **Decided — Done items do not vanish.** They are recorded as history ("done"), kept out of sight so clutter never sits in front of the user.
- **Decided — No empty fields.** Progressive disclosure: an item shows only what it has. No "Add description" placeholders. If it has a description or subtasks, they appear when expanded.
- **Open — Routines** (fixed weekly schedule like classes) as a quiet background layer behind user tasks. Concept liked, usefulness not confirmed.
- **Open — Exact definition of "done"** for big work (tick vs. hours completed).

### 4. Capture and completion

- **Decided — Voice first, with a live word-by-word transcript.** Seeing the words appear removes the worry that the recording failed, and it feels like emptying your head.
- **Decided — Eren does not trust Apple's built-in dictation.** Choose the best STT on accuracy / speed / cost. Hard requirement: **Turkish with English words mixed in mid-sentence** must transcribe correctly. Cloud streaming vs on-device is **Open** (Fable researches and tests).
- **Decided — Batch completion by voice.** "Shower, desk, mail — done." The assistant completes them with a satisfying animation.
- **Decided — The assistant decides the detail level.** However long you talk, the list shows a short title; details stay inside.
- **Decided — Completion has a reward:** animation + haptic (+ maybe sound). Exact visual is **Open** — strike-through was only a paper metaphor, not the design.
- **Leaning — Assistant entry point** is not a plain mic button; it should feel like "touch your assistant." iOS entry points (lock-screen widget, Control Center control, Action Button) are welcome.

### 5. Assistant behavior

- **Decided — Short and result-focused**, not a chat app. The visual result is the product. (Concept "C – chat assistant" rejected.)
- **Decided — Question rule:** a clear instruction ("add this, due Friday") → just do it. An open-ended input ("I have this assignment, make me a study plan") → propose or ask ("Shall I put it like this, or do you want to?"), with ready-made answer options.
- **Decided — Planning by conversation:** "~20 hours of work, due on day X" → splits it, suggests days based on free time, asks short questions with quick-reply chips, reschedules when something new comes up ("Something came up Tuesday" → shifts things, shows the new plan, "OK?").
- *(Superseded by section 12b: the bot is decided; its form stays open.)* **Open — Visual presence / character.** Spectrum to prototype: none (text only) → an abstract living presence (e.g. light/form that breathes and reacts, fitting the texture/light aesthetic) → a full character (Duolingo / Tolan style). Goal is emotional bond without exploding scope.

### 6. AI architecture (Fable designs; these are goals)

- Models: Haiku for parsing/capture, Sonnet when real planning/reasoning is needed (routing rule). Local on-device LLM rejected for V1 (Turkish quality too low).
- Context system: send a compact summary, not full history — active items, next ~2 weeks of fixed schedule, a few durable notes about the user. Must be **correct, fast, smart, and cheap**.
- Memory: what to remember, what to forget, how to store it (e.g. tree/layers), how it improves itself — **Open**, Fable proposes.
- Each person uses their **own API key** (separate key per person in the Anthropic Console with its own spend limit). No key in the repo or the build; entered on device and stored securely.

### 7. Design direction

- **Decided — Native iOS (SwiftUI, iOS 26), full dark mode only.** One theme, perfected.
- **Superseded (2026-11-30, T74#7, §59–§60): Liquid Glass is not used; the app has its own clay material.** Originally: Decided — Subtle Liquid Glass, clearly native; use native capabilities (widgets, haptics, Apple design system, ConcentricRectangle for corner harmony).
- **Decided — Material behind the glass.** Natural, high-quality textures (grain, paper, light, water, motion). Must be **native/procedural (GPU shaders) or very high resolution** — low-res textures look cheap. Maybe 1–2 selectable textures, or one fixed.
- **Decided — Control feeling.** Bounded, visible, glanceable: no endless scrolling, no "is something hidden below?" anxiety. Everything looks under control.
- **Decided — Scales both ways.** 2 items and a packed week with classes must both look clear. No weak side.
- **Decided — Sound effects, animations, haptics are first-class**, not decoration.
- **Leaning — Layout:** a single vertical feed felt wrong; some mix of vertical and horizontal, bounded. Horizontal "week ribbon" felt scary. Eren approved none of the layouts discussed. → **Open for prototypes.** (See 12b for later leanings from his sketch; all are starting points, not decisions.)
- **Reference** (not a target to copy): "Nessie" app screenshot — deep dark gradient with grain and a moving light, two fonts (italic serif display + sans body), glass cards, one hero element, grouped calm card, floating "Quick capture" pill.
- ChatGPT image available for app icon, mood boards, illustrations. Not for in-app textures (resolution). UI icons: SF Symbols first.

### 8. Quality bar ("the last 10%")

- **Decided — V1 bar:** every page, menu, and motion passes Eren's eye, and the two core functions (capture, management/planning) work perfectly.
- **Decided — Polish is a system, not a phase:** spacing scale (multiples of 4/8), type scale, limited color set, concentric radii, plus a screenshot-based audit loop (alignment, density, spacing, radius harmony) that every screen passes before it counts as done.
- Human fine-tuning is where apps become good; so the app must stay small enough for every part to be fine-tuned.

### 9. Process

- **Decided — Prototype-driven.** Eren wants to learn the prototyping discipline. Several divergent prototypes per question (3–5 typical; one specific feature may need 10). Each prototype ships with a short rationale page: what question it answers, why it is built this way.
- **Decided — V0 = "stage show":** fully fake, scripted, but the feel is real — a demo of how the app will feel. Purpose: find the ~90% right idea cheaply before building for real.
- **Decided — Planning happens before building**; ADRs, research notes, good documentation.

### 10. Build system (how the work is done)

- **Decided — Fable 5.2 as orchestrator** of a multi-agent system: assigns each job to the right model (Opus / Sonnet / Haiku) with the right prompt and context, runs independent work in parallel, keeps the main context clean, and **designs, runs, measures and improves the work system itself**.
- Eren talks mainly to the orchestrator (max two sessions at a time).
- Keep the system light: an orchestrator plus a few clear roles, no more than the work needs.
- Reference: Eren's `ErenDenizK/pofu` repo has a multi-agent system and a proven cloud→macOS-CI screenshot pipeline that Fable built for that project.
- Every step, success and mistake is data; recurring lessons become skills.

### 11. Tooling

- **Decided — Karpathy guidelines** (forrestchang/andrej-karpathy-skills), added to the project CLAUDE.md (not the global plugin).
- **Leaning —** skill-creator (Anthropic) and a skill-finder skill. Candidate iOS skills (Liquid Glass, Apple HIG audit) — Fable evaluates; every external skill is audited and approved by Eren before install.
- Mobbin: not now (single project). Use own screenshots, Apple apps, free Dribbble; buy a month only if references fall short.
- Apple Developer Program: Eren is now eligible and will join within days (needed for stable installs, TestFlight, widgets).
- **Leaning — Repo may be public like pofu** (standard CI runners are free on public repos). Personal data and secrets stay out. Prototypes use fake data.
- Planning docs live in the repo under `docs/`: `fable_brief.md`, `design_brief.md`, `prototype_0.md`, `decision_log.md`, plus `references/`.

### 12. Parked (after V1)

- Achievements / healthy history views of done work.
- Location awareness / maps (e.g. knowing a favorite café).
- Daily / journal version of the app.
- Apple Calendar import/sync, Google Calendar sync.
- Public release / monetization.

### 12b. Design round (later the same day) — details in `design_brief.md` and `prototype_0.md`

- **Decided — This is a design project.** Work like designers. Every touch and every motion is designed around identity, feeling and a "why". Use root-cause ("why?") chains.
- **Decided — Promise: "Say it, forget it, I'm holding it."** ("Söyle, unut, ben tutuyorum.") Metaphor: a shelf you can lean on.
- **Decided — Core emotion: relief** (a tense mind meets a calm hand). Arc: tension → release → order → relief.
- **Decided — Control = trust + next step**, not seeing everything.
- **Decided — The assistant is a living, moving bot** in the "Grokbot" spirit but exclusive to us. It flies to the task it edits, listens close, greets, and changes page with you. Its motion is the AI's cursor. **Open:** 2D/3D, how much face, name. Fable picks which directions to prototype.
- **Decided — Prototype 0 is for design, not tech.** It explores about 3 complete worlds with realistic latency. Its output is a design language document.
- **Leaning — Header first** (summary / control feeling). Quietly color-tagged task cards from soft palettes, with groups. Apple-style nav bar with the bot's home on the right (2+1 / 3+1), shifting dynamically when the bot leaves. Eren is fine with moving tabs; the "dock becomes stop/undo" idea did not convince him.
- **Leaning — One tap on the bot starts listening.** The keyboard is a second door to the same lyric-style stage (newest line bright, older lines fade). The recent-conversation log is the continuation of the fade. Choice questions use big bold options on a blurred background.
- **Decided — Material kit = color + texture + light + motion + sound**, all procedural. **Leaning — one dark base tone for the first prototype** (the reference was deep blue; the exact tone is open). Soft natural pastels (Tolan-like) for the bot, tasks and groups. Soft type. **Open:** light following the time of day.
- **Decided — Model roles:** Fable leads and thinks; a Fable subagent only for rare hard problems; Opus makes; Sonnet checks; Haiku does light work.
- **Decided — Fable is free to propose, change or reject** anything in these docs, with reasons.

- **Decided — Feeling first, then utility, then technique** for every screen and micro-interaction. Technical work is built to serve a feeling.
- **Decided — Fable's role evolves:** more hands-on at the very start, then steadily pure orchestration as the app grows.
- **Decided — Every reference carries a note on what to take from it.** Nessie is used only for its material feeling (grain, light, dark, type pairing), not for its content. Grok Bot and Tolan notes are in `design_brief.md`.
- Prototype 0 has no deadline.
- **Decided — Main work runs in a cloud session**, so the project moves even while the Mac is off. The Mac is used sometimes, through a local session with Remote Control. The two sessions coordinate only through the repo. Fable designs a way to see the iOS UI without the Mac (for example a GitHub Actions macOS runner with Simulator screenshots).
- **Decided — Fable's first step is to explain back what it understood**, and what it finds unclear or weak, before doing any work.

### 13. Rejected

- PWA (can't deliver Liquid Glass and native feel).
- Chat-style assistant as the main UI.
- Horizontal week ribbon as the main layout (felt scary).
- Strike-through as a fixed completion design (it was only a metaphor).
- Items silently disappearing forever.
- On-device LLM for V1.
- ChatGPT-image textures inside the app.

### 14. Kickoff session with Fable (2026-11-28)

- **Decided — Browser sketches come before SwiftUI.** Fast HTML studies narrow
  the direction; SwiftUI on the iPhone remains the only place feel (haptics,
  motion, thumb reach) is judged. Web is a sketchbook, never the product.
  Eren's condition: this must raise quality, not lower it.
- **Decided — Prototype 0 centers on interaction logic:** what lives where,
  how the user and the app reach each other. Material, bot form and sound
  serve that structure and are explored inside it.
- **Decided — Technical choices are Fable's** to make and report. A local Mac
  session can be proposed by Fable when it is needed.
- **Open — the form of "held safely."** With no endless scrolling and done
  items kept, where do the unseen items live and how are they reached?
  Main question for Prototype 0.
- **Open — the plan needs a schedule it does not have.** Routines are outside
  V1 and calendar import is parked, yet planning by free time and a clear
  "packed week with classes" both need the fixed schedule.
- **Open — live transcript vs offline.** Speech-to-text needs a service other
  than Anthropic (a second key). If it is cloud-only, offline capture cannot
  show live words. Correcting a misheard word is also undefined.
- **Open — calm vs honest.** A truly missed deadline must be stated truthfully
  without red or guilt.
- **Open — bot as cursor vs speed** in batch edits.
- **Leaning — keep Prototype 0 worlds narrow** (first glance, unloading,
  packed day, waiting) so the exploration itself can be finished.

### 15. Sketch round 1 feedback (2026-11-28)

- **Rejected — a single "next step" home.** It felt like chaos, not calm.
  The need is to see everything, organized.
- **Decided — the top of the home is a generous greeting and overview.**
  Items gather lower, in thumb reach.
- **Decided — scrolling is allowed when needed,** below the overview, judged
  by thumb reach, hierarchy and simplicity. (Refines "no endless scrolling":
  a scroll must be bounded and its end visible.)
- **Decided — no reference is a starting point for the visual language.**
  Each reference is a single hint. Offload's language (color, texture, type,
  light, motion, sound, bot) is designed from the feelings in the design
  brief. Nessie's navy gradient, light blob and italic serif are not ours.
- **Decided — order of work:** settle structure first, then propose several
  truly different visual language directions (each with color and texture
  world, typography, motion personality, bot character). Eren picks one and
  it is then applied to the structure.
- **Decided — every sketch artifact carries the lead's notes:** what is being
  tried, what works, what does not, own ideas, and the question for Eren.
- **Open — a better split than "Bugün / Bende".** Sketch 02 tries two.
- pofu access is not needed for now.

### 16. Sketch round 2 feedback (2026-11-28)

- **Rejected — shelves / everything-as-dots in the overview.** Too dense,
  tiring, anxious; weeks presented badly.
- **Decided — home structure is one flow (Akış):** overview on top, today
  below, later days further down, with a visible end. It limits what you see.
- **Decided — the flow must adapt to any load** and show clearly: what is for
  today, what has a deadline, split work, steps and descriptions. Items vary
  in size from big to small. The UI's strength is being adaptive and clear;
  it takes the best of a to-do list and a calendar.
- **Decided — the bot scrolls and guides** the user to the changes it made.
- **Decided — the bot talks a little,** not only "got it". Input is natural
  conversation, not plain dictation; the app can mark the important parts of
  what was said.
- **Decided — understood items are shown at equal width.**
- **Decided — one artifact is updated in place.** A new artifact is opened
  only at big jumps, so old ones remain as a log.
- **Decided — sketch notes are pinned on objects,** and wide screens can show
  states side by side.
- **Open — bot at the top or at the side** of the stage. Lead prefers side.
- **Open — the "Yaz" (keyboard) button.** Eren is not sure it stays.
- **Later — bot look concepts** (alternatives, fixed vs customizable), then
  task-specific bot animations. **Later — the full design system,** when the
  time is right.

### 17. Sketch round 3 feedback (2026-11-28)

- **Decided — the bot does not go to a corner on the stage.** It stays at
  the top side, or left, level with the first line of the dictation.
- **Decided — one tap must never mean two things.** Consistency of touch is
  a rule (see product_logic P4).
- **Decided — things can be changed on the thing itself,** not only through
  the bot. How (direct controls, the bot coming to the thing, both) is
  prototyped.
- **Decided — a deadline does not place a thing on its due day.** The user
  may or may not want to do it today (product_logic P2).
- **Decided — the home must not only grow downward.** Grouping is prototyped.
  The fixed schedule and calendar cannot be listed as to-dos (P1).
- **Open — where done things go, their form, and a log** (P6 is the proposal).
- **Open — keyboard button alternatives, the conversation log, and whether
  tapping the bot opens a dated log with "type" and "talk" buttons**
  (Eren's proposal; prototyped as one of three variants).
- **Open — a nav bar, only if a real use is found.**
- **Decided — presentation:** one workbench artifact with all versions
  logged, notes at the side or as a box near the object, wide screen used,
  and answer fields for Eren.
- **Decided — motion is continuous everywhere now,** before the full design
  system exists (P7). Days are opened by the bot, visibly.
- **Decided — plain prototyping goes to Opus.** The lead does logic,
  direction and review (see work_system "Orchestration").
- **Decided — audit every scenario and gap, then compress** into few
  principles. First draft: `docs/product_logic.md`.

### 18. Workbench feedback (2026-11-28)

- **Decided — the version log drops "Üç ev"** and numbering restarts at 1
  from the structure rounds.
- **Decided — no drawers.** Eren is not a drawer person. Opened things and
  panels grow as a pop-up from the object, with a light blur behind. Tapping
  may open the description; the bot may also come to the thing and offer the
  options itself. Alternatives stay open on purpose.
- **Priority — the completion model.** "Done" and "drop" get confused, and
  for split work it is unclear whether the whole work or today's share is
  finished. This is one of the problems the app exists to solve. Lead's
  proposal to test: the mark closes what you see (today's share for split
  work, the whole thing otherwise); three endings only: Bitti, Bugün değil,
  Bırak.
- **Decided (small) — the transcript highlight is continuous,** not broken
  per word. The top overview gets more room (space and structure, not font
  size). Bottom controls float over the content instead of sitting in a box.

### 19. Presentation correction (2026-11-28)

- **Decided — the main review surface is a whiteboard of screenshots.** The
  workbench felt too big; nothing fit; side-by-side comparison was missing.
  The whiteboard shows every variant's key moments small and side by side,
  each frame with a short code. Eren dictates what he likes and dislikes by
  code. Live prototypes remain available for trying things by hand.
- **Decided — no prototype is expected to win whole.** Each has good and bad
  parts; the next step blends the liked parts.
- **Decided — components can be judged piece by piece on a board,** not only
  inside a full app screen. Spread-out work (today's share vs the whole) is
  the first such board, with 3–5 directions.

### 20. Whiteboard dictation 1 (2026-11-28)

Kept:
- **Decided — the top of every screen keeps empty space;** no screen starts
  with text at the very top. The space gains meaning once the background is
  designed.
- **Liked — "the shape of the day" as a piece.** Its place is open (above the
  things, inside the overview, or elsewhere).
- **Liked — a full, dense home in one flow** (like GA1), no tabs.
- **Decided — related small things form a smart stack on the home,** like
  several notifications collapsed into one: one line with a title ("Ev"),
  tap to expand in place. Multi-step work expands the same way.
- **Decided — a thing opens in place as a pop with a blurred background.**
- **Decided — no action buttons in the opened thing.** Choices come as the
  bot's conversational question menu, opening step by step (e.g. Ertele →
  Yarın / Bir gün seç / Sonra). One can always answer by talking or typing
  instead of choosing.
- **Direction — "open and say":** open a thing, the bot comes beside it, then
  talk, type or choose. Hold-to-talk is charming but not an easy gesture;
  hold vs tap stays open.
- **Decided — the choice menu is one bubble split into parts:** outer corners
  round, inner joins flat or barely rounded (as in Eren's sketch).
- **Decided — typing writes directly in the large lyric area,** never in a
  field and the lyric area at once. Talk and keyboard controls are small.
- **Liked but with a cost — hold-to-talk with the home visible:** smartest and
  most compact, but it gives up the airy full-screen stage Eren loves.
- **Open — the past:** browse by going to earlier days, split by dates.
- **Open — subtasks must feel better** than a plain checklist.

Rejected:
- Bugün / Günler / Geçmiş tabs; the week as rows of colorless lines.
- A timeline as the home: "this is not a calendar app".
- Life-area folders as the home (maybe a separate page later).
- The "no time" tray.
- Large keyboard and talk buttons.

- **Decided — start the visual language now.** The single grey look hides
  hierarchy and makes everything tiring to read.

### 21. Details recovered from dictation 1 (2026-11-28)

The raw dictation is kept verbatim in `docs/eren/`. A second pass found
these points missing from section 20:

- **The opened thing explains too little.** Its description and context must
  be richer than a title and a meta line.
- **While a question menu is shown, tapping the bot lets you give your own
  answer** by typing or dictating; the menu itself offers ready examples.
- **Idea — tap the bot to talk, hold the bot to type** (the reverse of the
  "Bas konuş" variant). Eren doubted it is possible; it is. Worth testing.
- **GA4 looked clean** even though its purpose was unclear; cleanliness of
  the opened thing is valued.
- **The past:** not everything in one place; browse earlier days, split done
  things by dates or by something smarter.
- **Rule — every long dictation is archived verbatim** in `docs/eren/` and
  re-read against the decision log before the next round starts.
- **Rule — a visual language is the whole atmosphere, not a palette:**
  feeling, texture as a real material (mist, sand, water were his examples),
  light and shaders, background, animation, typography with sizes and
  alignment, and the feeling of every component.
- **Rule — the lead solves shared problems once** (structure, content,
  interaction rules) so makers spend their effort only on what differs.

### 22. Dictation 2, after trying the prototypes by hand (2026-11-28)

Raw text: `docs/eren/2026-11-28_dictation_2.md`.

Home:
- **Gün rayı is the base** (liked overall), minus the Günler rows of lines.
- **Rejected again, with reasons:** the timeline (against the app); life
  areas (it makes you pick a folder instead of informing you).
- **Decided — "whenever" things are not put aside.** Separating things with
  no time (a tray, a "Ne zaman olursa" corner) makes them fall out of sight;
  they matter too at some point. (Changes product_logic P3.)
- **Decided — collapsing needs a real gathering animation,** not only a hide.
- **Open — a smarter past.** A past that keeps growing downward is disliked.
- **Decided — floating bottom controls, maybe a very light blur;** no bar or
  line cutting the bottom off.

Talking:
- **Proposal to build — tap the bot: it listens for a short moment.** If you
  speak, it keeps listening and the stage continues. If you say nothing, it
  understands you are reading and drops to a waiting state where the recent
  exchange is visible and two small, minimal controls (keyboard, talk) sit
  in thumb reach.
- **Decided — the bot moves with you on the stage;** it is not parked on a
  talk button at the bottom right.
- **Liked — a stage with no past showing** while you talk.
- **Kept for elsewhere — the pull-up panel of "Bas konuş":** a good component,
  wrong place; it costs too much of the screen's feeling here.
- **Doubt — two taps to start talking** (the log-first variant).
- **Decided — the highlight covers a whole block of meaning** with one
  continuous line ("Kargoyu aldım, faturayı da ödedim"), never word by word.

Touching:
- **Rejected — editing by hand with fields and chips ("Elle").** Manual
  editing needs a different form.
- **Decided — after a tap the bot comes beside the thing and names the
  possible changes and additions itself.**
- **Open — steps are confusing:** opening, ticking, finishing, closing a
  thing that has steps takes too many meanings at once. Simplify.

Process:
- **Decided — design is not independent of structure.** Makers are not fully
  free: they work inside shared systems and decide the details within them.

### 23. Visual directions, first look (2026-11-28)

Raw text: `docs/eren/2026-11-28_dictation_3_visual.md`.

- **Decided — Su and Kil continue; Mürekkep and Keçe are dropped.**
  Order of preference: Su, Kil, Mürekkep, Keçe. None is complete.
- **Su — keep:** closest to the concept Eren first felt; cleanest, most
  minimal, most calming; it understands that the background is the material;
  a moving background matters; its question menu and its grouping fit our
  structure best. **Fix:** too colorless and monotone, too thin and too
  simple; the half-fake glass buttons.
- **Kil — keep:** the palette, the liveliness, the bot's character and
  reactions (the best of the four), the question scene, the project detail,
  the menus and buttons, the roomier feel, the share bar that says
  "3 sa · 3 sa · 2 sa", textures that are barely visible and feel real.
  **Fix:** the background is blurry and means nothing; too maximalist,
  everything is clay; things open piece by piece and steps do not match our
  structure; a single small thing ("Market") does not read as its own thing.
- **Mürekkep — dropped:** things and menus do not separate; too plain; no
  grouping, everything under each other tires; horizontal menu; textures
  shout. (Its stage fit his idea slightly better than Su's.)
- **Keçe — dropped:** everything is texture and mud-colored, the same
  texture everywhere; a flag on every thing makes the flag meaningless;
  broken highlight lines; the question block and project info are not good.
- **Rule — texture belongs mainly to the background,** as a live, optimized
  shader. Not every surface is textured, never the same texture everywhere.
  Textures are high resolution and quiet; they must not shout.
- **Rule — the home has a moving background.**
- **Direction — more pastel, a warm soft language** (the warmth Eren likes
  in Tolan), on our dark base.
- **Decided — a highlight that wraps closes on each line** (rounded ends per
  line); it never ends as a flat cut at the line break.
- **Open — choice buttons full width (Kil) or small (Su).**
- **Idea — Kil could grow into something Eren had not imagined;** worth
  thinking about on its own, at least for questions, motion and character.

### 24. Dictation 4 (2026-11-28)

Raw text: `docs/eren/2026-11-28_dictation_4_spread_work.md`.

- **Named — two visual directions:** "Sakin" (from Su) and "Neşeli" (from
  Kil, may mix in the soft pastel warmth Eren likes in Tolan). Tolan is not
  a direction of its own; it is a second or third prototype to compare.
  Eren will narrow them himself, then may show friends.
- **Spread work — merge, do not choose.** "We will not be minimal by having
  few features; we will be minimal by merging all of them." Share-per-day
  and the persistent card end at the same place and may depend on the kind
  and size of the work (big work could be pinned on top). Logging hours,
  steps and the band are each good as something the bot offers when the
  work calls for it, but all three at once would be confusing.
- **Method — the lead runs an internal diverge / question / merge loop**
  (independent proposals and critiques) and returns one adaptive, minimal
  solution. The same loop is to be used in a few more places.
- **Clarified — the scenario chips at the top of the spread-work tiles are
  test controls,** not design. They looked ugly because they were read as
  part of the component; future boards keep test controls visually outside
  the component.

### 25. Dictation 5 (2026-11-28)

Raw text: `docs/eren/2026-11-28_dictation_5_minimal_and_overnight.md`.

- **Added — a third visual direction, "Minimal" (monochrome).** The texture
  is only a simple, single-hue gradient at very high resolution, with
  colors, light and glints; grain; and a light that reacts to speech and
  sound rather than merely drifting. It keeps the minimalism of the current
  neutral system, which Eren also finds beautiful.
- **Possible outcome — three looks kept:** Minimal, Sakin (from Su) and
  Neşeli (from Kil). Any of them may still be cut.
- **Decided — work continues overnight, under control.** No runaway budget;
  the lead chooses what is worth doing while Eren sleeps and reports in the
  morning.

### 26. Dictation 6 (2026-11-28)

Raw text: `docs/eren/2026-11-28_dictation_6_orchestration_and_checks.md`.

- **Decided — eight agent runs is a ceiling, not a target.** Eren finds the
  number high. The lead plans fewer and says what each is for.
- **Decided — the lead strengthens the orchestration itself:** roles,
  models, briefs and rules are written down (`docs/work_system.md`,
  `.claude/agents/`), and the repo may be reorganized as the work needs.
- **Decided — an audit ledger.** Every message from Eren is itemized and
  each item traced: decided, built, open, deferred, rejected or lost
  (`docs/eren/LEDGER.md`). Earlier messages of the session were added to
  the archive for this.
- **Later — the bot's designs and whether it can be customized;** the
  conversation menu details.
- **Context — possible future:** if the app works for Eren, then friends,
  then perhaps a public app; the current design-first route keeps that
  easy. Not a goal now. This is Eren's first app that uses an AI API.
- **Open — the technical side:** when and how it starts, and an honest
  check of what was skipped on purpose and what was forgotten.
- **Open — commits and pull requests.** Eren's habit in other repos: the
  assistant commits with a standard convention and opens pull requests for
  big steps, which he reviews. Whether fewer, larger steps suit this
  project is to be agreed.
- **Open — timed things:** what is a routine (school), what is "when I am
  busy", and what is a thing I chose to do at a time (sport) that should
  stay a to-do. An old idea: fixed things shown faint behind, own things in
  front; Eren had not accepted it for fear of confusion. To be thought
  through as its own question.

### 27. After the first ledger audit (2026-11-28)

`docs/eren/LEDGER.md` itemized 273 statements; 6 had no trace and several had
weak ones. Recovered here:

- **Rule — Eren's messages are speech-to-text.** They contain mis-heard
  words ("sunum" for "Su'nun", "kill" for "Kil"); read for meaning, note
  the reading, and ask once when a clause cannot be recovered.
- **Kept — Eren liked the bot's screen (the dictation stage) from the start**
  (M3). It has survived every round.
- **Principle — big and small together:** the app must work both as what the
  eye takes in at once from top to bottom, and as many small interactions
  that each add feeling (M3).
- **Clarified — the stepwise "seçim dialı" (M7) was not dropped:** it became
  the choice menu that opens step by step inside one bubble (SPEC).
- **Clarified — the bot's home at the bottom right of the home screen
  stays** (it is from Eren's own sketch). His objection (D2) was to the bot
  being fixed on a talk control while he speaks; on the stage it travels.
- **Recorded — commits:** Eren thinks of commits as shared work between him
  and Claude, with a standard convention, and pull requests for big steps.
- **Open — one clause of dictation 5 could not be read** ("ikisi videolar
  artık gelecek sürümde"); to ask once.
- **Parked ideas now have a home:** `docs/idea_pool.md`.
- **Corrected — product_logic.md** now says which of its principles were
  overturned.
- **Still owed — the morning report** for the overnight work.

### 28. Dictation 7, before sleep (2026-11-28)

Raw text: `docs/eren/2026-11-28_dictation_7_before_sleep.md`.

- **Decided — a first technical step on cheap models,** inside the lead's
  own environment and on Eren's Claude membership: test how well a small
  model (Haiku) turns spoken, rambling Turkish into things. No API key and
  no spending needed for this. Eren has an unused 200 USD API credit for
  later.
- **Decided — speech-to-text starts with free options** (Apple's on-device
  recognizers, local Whisper-class models); paid cloud services only if
  those fall short. The lead decides the technical route.
- **Allowed — the Karpathy guidelines may be installed** if not present.
  They are already written into `CLAUDE.md` in our own words; nothing is
  installed for now.
- **Decided — pull requests at big steps, no version numbers yet.** Numbers
  make Eren anxious; the list of pull requests is the history. Both names
  appear; it is stated openly that Claude did the work under Eren's
  direction, and his direction is credited and visible on his account.
- **Corrected — not every message is dictation.** Long unbroken text is
  dictated; text with paragraphs and line breaks is typed by hand.
- **Open — whether the app has a calendar side at all,** especially for
  fixed routines. Eren is doubtful.
- **Directions, as Eren now lists them (may change):** (1) Minimal, close to
  the current monochrome system; (2) a slightly happy one with the kind of
  colors he likes in Tolan — the current system plus those colors and a
  little texture, close to the original brief, "closest to us"; (3) Sakin;
  (4) Kil-like. He expects Kil and the happy one to merge, and perhaps
  Sakin and Minimal too.
- **Decided — budget:** many agents are fine on cheap models; on Opus at
  most four at once (five as a hard ceiling).
- **Asked — the lead reviews the whole process** and makes the system
  stronger and more automatic: see work_system › Retrospective, Round
  protocol, Budget rules.

### 29. Dictation 8 (2026-11-28)

Raw text: `docs/eren/2026-11-28_dictation_8_compaction_models_texture.md`.

- **Decided — Eren compacts the lead's context** at a convenient moment;
  the lead keeps `docs/STATE.md` current so nothing depends on memory.
- **Decided — the lead may still make things itself.** Fable plans and Opus
  makes in most cases, but for some design, artistic or "find the beautiful
  element" work Fable doing it directly (or a Fable subagent) is right.
  Choosing who does what is the lead's job; there are no agents below
  agents.
- **Principle — quality first.** A result that has to be redone is the real
  cost. Handing work from one model to another can raise cost and lower
  quality, or keep quality and be cheaper and faster; choose per task.
- **Principle — brief each model in its own way.** Opus and Fable are
  goal-driven: give the goal and the important details, they find the path.
  Sonnet and Haiku need precise task definitions.
- **Note — Eren looked at pofu's plan-then-execute system and did not like
  it much.**
- **Decided — texture scale: zoom out.** "High resolution" means a fine,
  small-scale texture: the closer the texture, the more artificial it
  looks; the further out, the more real. (See the first reference for the
  kind of fineness meant.) He liked the example outputs otherwise.

### 30. Dictation 9 (2026-11-28)

Raw text: `docs/eren/2026-11-28_dictation_9_qa_and_system.md`.

- **Started — a QA sweep of the skeleton on a cheap model:** tap and scroll
  consistency, menu paths, state logic, animation defects, visual
  consistency. Output: `sketches/iskelet/QA.md`. A maker fixes from it.
- **Method to use more — unattended iteration in big steps:** a harsh
  independent critic names strongest and weakest points, a maker revises,
  for a few rounds, before Eren looks. Not required tonight.
- **Asked, firmly — the lead designs its own work system** from its own
  knowledge and judgment (research if needed), not by echoing Eren's
  remarks, and reports back on it. The aim is to make agents stronger, not
  to restrict them. First measured signals are now in work_system; a full
  redesign by the lead is owed (see `docs/STATE.md`).

### 31. Skeleton first; themes frozen; work system v2 (2026-11-28 night to 11-29)

From dictations 10 and 11 and typed message 12 (`docs/eren/`).

- **Decided (Eren):** the four themes (Minimal, Sıcak, Sakin, Kil) are
  material for a conversation, not products. No more work on them until he
  has spoken about each. They stay switchable on the skeleton.
- **Decided (Eren):** effort goes to the shared, style-independent system:
  motion, sound, the bot and its designs, background and texture engine,
  optimization, skeleton improvement rounds, with ruthless critique first.
- **Decided (Eren):** not many Opus doing the same thing in different ways
  at once. Rule in `docs/work_system.md` ("Parallel variants").
- **Decided (lead):** Work system v2 (`docs/work_system.md`): two-layer
  reports, one contact sheet per piece, round packs, `docs/eren/EYE.md`,
  one writer at a time on shared files, `docs/runs.csv`.
- **Decided (lead, round 3):** critique items 1–3 and 5–9 accepted, item 4
  wording only, 10–12 wait for Eren; SYSTEMS.md accepted with its build
  order (motion runtime, then bot rig with sound and haptics, then
  background engine). See the end of `sketches/iskelet/ROUND3.md`.
- **Built:** core pass 1 (`sketches/iskelet/reports/core_pass1.md`): menu
  arrives with the card (1.38 s to about 0.3 s), placing tour 14.3 s to
  4.6 s, scrolling history that pushes the bot, test controls outside the
  phone, semantic "Geri aç", spring motion runtime without busy flags.
- **Provisional (lead, for Eren):** at the end of placing, the bot's line
  names the places ("İkisi bugünde, biri Ev'de, ikisi Teslimlerde.").
- **Open:** `docs/OPEN_FOR_EREN.md` items 12–17.

### 32. One version, from Kil; parts chosen one by one (2026-11-29, dictation 13)

- **Decided (Eren):** Minimal is out. Sıcak's window is out. One version
  only, based on Kil, blended with Sıcak's warmth and text treatment and
  with Sakin's idea of a living background (far fewer lines, darkening
  gently downward). Green is doubtful.
- **Decided (Eren):** the theme is fixed; palette, texture, background,
  light, motion and marks are chosen piece by piece from variants of the
  same version, not as separate prototypes.
- **Decided (Eren):** opening the bot never leaves the home; it comes
  forward over the blurred home. The header never moves with load. At
  most two type sizes. No left rail on groups.
- **Decided (Eren):** forms of groups, works with shares and deadlines
  are prototyped plainly as variants before any animation.
- **Decided (Eren):** the bot is customizable, based on Kil's bot; body
  animations and small activities are designed on the skeleton first.
- **Method (Eren):** reviews get guiding, specific questions.
- **Open:** he did not follow the tour line or OPEN items 12–17; explain
  each plainly, one at a time. `main` branch question still unanswered.
- Round pack: `sketches/iskelet/ROUND4.md`.

### 33. Forms reviewed; the product is the UI plus the bot (2026-11-29, dictation 14)

- **Decided (Eren):** deadlines must be seen early, never only after
  scrolling. A day axis (B), a long shelf page (A), two snapping floors
  (D) and a counters map (G) are out as page forms.
- **Kept as concepts (Eren):** C's foldering of a group and showing a
  thing small in square pieces; F's boxes for a group and for deadlines;
  E's horizon logic for deadlines (its drawing is not good enough yet);
  E's graphic and F's line for a work with shares (undecided).
- **Decided (Eren):** from here, many quick versions per object
  (deadlines first), chosen piece by piece.
- **Stated (Eren), the product's core:** the app's offer is a UI that
  gives the most fitting, minimal, least tiring form for any load, joined
  with a bot that helps. Those two lead the project. Readability
  (fullness, emptiness, lines) is judged by his eye tests.
- **Later:** home-screen widgets (deadline horizon, a project's progress,
  small or priority things).
- **Decided (lead, on his request):** budget review and rules in
  `docs/work_system.md` ("Budget review 11-29").

### 34. Material picks; the background is sea-floor light (2026-11-29, dictation 15)

- **Decided (Eren):** palette Erik ve kayısı. Deadline shown as the
  calendar leaf (Takvim yaprağı). Marks: the Yıldız family of shapes.
- **Decided (Eren):** the background is not lines of any number. It is
  soft natural light as on a sea floor under a slight swell: alive,
  light, filtering. Rings, filament nets and crossing strokes are out.
  The lead researches how such light is made well and cheaply.
- **Rejected (Eren):** edge glow anywhere in the UI; the finish-pole and
  day-bead deadlines; thick and ruler day lines; the ring highlight.
- **Open, being iterated:** caught-word highlight (underline is back in
  the running, with soft ground + light and a calmer clay strip); the
  day line (sentence line, a version that drops entries downward, an arc
  only if it means something); what a mark's shape means and who assigns
  it; the "today's share closed" mark; the pile of marks on a group.
- **Later:** a mood slider between palettes as part of a theme system.

### 35. Object studies reviewed; the pool; study pages change (2026-11-29, dictation 16)

- **Decided (Eren):** his items live in one consolidated pool, merged
  across dictations, with outdated and conflicting items marked. The
  lead owns the system; a Sonnet agent rebuilds it when needed
  (`docs/eren/POOL.md`; the ledger stays as the per-dictation trace).
- **Deadlines, out:** Oluk (meaningless beads), Işık, Taşlar, Nehir, Yay,
  Şafak, Aralık, Cümle (plain text as the UI answer betrays the idea).
- **Deadlines, kept as ideas:** Mercek (his pick, needs soul), Deste
  (not vertical), Takvim (as one horizontal block, with a good empty
  state), Yaklaşan's ordered logic; his own idea of a horizontal strip
  slid with a finger, where light, thing and values change.
- **Groups:** opens on tap, no miniature preview, no reaching inside a
  closed group. Blend G1, G2, G3; fix tile text balance and alignment.
- **Works:** W1 (week graph) is the clear one; W8 liked, maybe with
  numbers; W3 liked, should expand to the weekly view; W2 may suit step
  tasks. No "behind plan" display, no sentence as UI.
- **Principle (Eren):** prototypes cover every situation; the system
  takes the strongest of each and adapts to all.
- **Study pages (Eren):** he does not read a Notes view. Each option
  must show on its face what to judge, its logic, and when it is used.
- **Open:** a system for hourly or recurring things (OPEN_FOR_EREN 18).

### 36. Light chosen; marks settled; highlight and day line narrowed (2026-11-29, dictation 17)

- **Decided (Eren):** the background light is the gentle-swell family
  (A turned up, equal to F "Dip ışığı"), tuned: swell and speed about
  1.12, scale 0.95. The plain texture is right; colour and material in
  the texture may be explored.
- **Decided (Eren):** marks = the refined Yıldız family. A shape means
  the thing's area and the area's name is written beside it. "Today's
  share closed" = the small cream tick bead.
- **Highlight (Eren):** the text must come forward, always; a bar may
  exist only with a gap from the text and must not dominate. Dropped:
  drawn underline as it was, glowing words, half-height pen, clay strip.
- **Day line (Eren):** collapsed form is the sentence line (A or B). No
  chevron on things that open. A tap turns it, in one beautiful motion,
  into a vertical day schedule with detail; both forms are one UI.
- **Pile on a closed group (Eren):** a loose cluster of three with
  hierarchy (one in front, one up-right, one back-left), none too small,
  variety visible.
- **Method (lead, from his remark):** when what he wants is clear, do
  not pad a round with unrelated variants.

### 37. Round 2 picks; less to review; the trail (2026-11-29, dictation 18)

- **Groups (Eren):** pieces are squares when the name fits, rows when
  not; the form steps with the number of things (few = rows, many =
  squares). Every change of form is a morph on the spring system;
  nothing is erased and redrawn. Sliding squares are out.
- **Deadlines (Eren):** Sıra is the form ("loved it"): equal cards,
  several visible, the next one peeking. A tap opens an overview: the
  home blurs and all deadlines come forward in a calendar list. Out:
  Deste, Takvim şeridi, Pencere, the day strip under Kaydır. Mercek
  stays a widget candidate.
- **Works (Eren unsure; lead decides for the build, to be judged in the
  skeleton):** the share in front, the whole behind; a tap grows the
  whole into the week graph with real column heights; states in
  different colours; numbers on one common line under the columns. The
  step-task form is not built ("pretty, says nothing").
- **Review load (Eren):** he is shown at most three options per part,
  chosen by the lead; the rest stay folded away. Questions go to him
  only when the answer changes what is built.
- **The trail (Eren):** the staged prototypes and decisions are kept as
  material for a later presentation: `docs/JOURNEY.md`.
- **Next (lead):** stop separate studies for decided parts; build them
  into the skeleton as one skin (core pass 5) so he reviews one thing.

### 38. Decided by the lead without asking (2026-11-29, under the review-load rule)

- **Surface under the light:** "Işıkla beliren kil" (`sketches/light2/`,
  variant 6): the clay is smooth in the dark and shows its grain only
  where the light falls. The six surfaces differed only subtly, so this
  was not sent to Eren as a question; he will see it in the skeleton.
  Plates carry no texture.
- **Pile of marks on a closed group:** "Dengeli üçlü"
  (`sketches/material3/`): front 21 px, up-right 18, back-left 17.
- **Day line text:** no "Şimdi" word (the glowing bead is now); "2 sa
  boş" only when it fits; a full day folds its tail into "+3".
- **Waiting for Eren (one page, one question):** which of three
  highlights brings the caught words forward most without shouting
  (https://claude.ai/artifact/3KJeHccENPnU17tNYtqtK1).

### 39. Nothing hidden; batched decisions; bot work starts (2026-11-29, dictation 19)

- **Corrected (Eren):** options are never hidden from him. All are
  shown; the lead sorts them into "look here" (highlighted), "similar
  to the above" and "probably not" so he can skip without losing
  anything. Light round 2 is therefore published too.
- **Decided (Eren):** he reviews in batches, together, from one tidy
  page; the lead keeps working in between.
- **Started (lead):** the bot study (base = Kil's bot; body animations,
  reactions, activities, customization), which had been recorded since
  dictation 13 but not begun. A pool rebuild with a gap audit.

## §40 — Dictation 22: the bot stays the plain ball; surface and day line corrected (2026-11-29)

- **Bot:** only the main character (the plain clay ball). Its charm is that it is not human. No other forms, no eye variants, no wardrobe, no ready bots; customization is colour only, with the theme. Hands off by default; the face does not change beyond eyelids; few props and reactions, each drawn and tuned to a high standard (quality over count). This supersedes the wardrobe wish of dictation 21.
- **Highlight:** A "Aydınlık zemin" is final. No underline anywhere.
- **Surface:** the lead's pick "Işıkla beliren kil" (§38) is overruled. Flat clay (or a much softer blend with it); sea sand and velvet stay as options.
- **Light:** current colour or slightly warmer, never more plum (open; he is unsure).
- **Day line:** the bead-and-string drawing is rejected as cheap; the vertical form should assemble from flying pieces, not swing as one rope. Collapsed form goes back to the plain sentence line.
- **Work:** the open form must be small again.
- **Week-ahead look** returns to the bottom of home.

## §41 — Pops: design A (2026-11-29)
Eren liked the pop study and chose A ("Bot söyler: bir cümle, sonra seçenekler"): the touched row comes forward, the bot says the facts once, then the choices. To fix while bringing it in: a simple thing barely grows (opening must still feel like opening); the bot must not cross the choices while travelling; the leaf's day label is a third type size.

## §42 — Dictation is never the keyboard's; toward the port (2026-11-29)
- Dictation happens only on the app's own stage. The iPhone keyboard's dictation (its mic key and its UI) is a design "no". Engines to test, in this order: Apple's on-device speech API used inside our own stage (it is an API, not the keyboard), and a Whisper-class cloud model; he accepts a modest cost.
- The week look is the "Sıra" day bar he saw in the deadlines 2 study (one window around the days the visible cards cover), or nothing. Samples A and B are rejected.
- The visual side is near its end; the technical side and the port begin: pure-Swift core first, then the device steps of docs/research/tech_ai_dictation.md.

## §43 — Bot parked; Apple Developer Program (2026-11-29)
- The bot is parked until Eren returns to it for taste. In the skeleton it stays as it is; no held squint. No new bot studies or samples meanwhile.
- He will join the paid Apple Developer Program when convenient (no weekly re-install).

## §44 — First product code: OffloadCore (2026-11-29)
`ios/OffloadCore` is a pure-Swift package (no UI, speech, network or persistence) built and tested on Linux: model, operations (the model's tool-call schema), validator and reducer with undo, Turkish date resolution by code, share planner, day summary. 41 tests / 224 cases pass. Where docs disagreed: the core's op names win; fixed entries are not things; "undated" and "waiting on someone" are separate fields. Assumptions that are Eren's to confirm: OPEN_FOR_EREN 19–22.

## §45 — The first installable slice: OffloadKit and the app (2026-11-29)
`ios/OffloadKit` (pure Swift, Linux-tested) holds everything that can be verified: the Claude client (`claude-haiku-5-5`, structured output with the core's operation schema, effort low, cached system prompt), the slice's state machine, the offline queue, usage cost, persistence and the home/pop derivations. `ios/Offload` is a thin SwiftUI layer over it. Decided by the lead: (1) persistence is one Codable JSON file, not SwiftData (the core is already Codable; testable here); (2) every utterance is held in the queue before the call, so nothing he says is lost; network, key and busy failures place it later, refusals and unreadable answers keep the words on the stage; (3) "Sına" calls GET /v1/models (free); (4) the kit returns structured lines and the app words them from String Catalogs (Turkish development language, English second; owner's request); the bot's line comes from the model in the app's language; the date table stays Turkish behind a protocol; (5) Apple's mandatory standards only (privacy manifest, purpose strings, export key, portrait, icon slot); accessibility defaults kept, Reduce Motion respected. Unverified items are listed in `ios/README.md`.

## §46 — Port order: the home's feeling first (2026-11-29)
On the phone the home screen's feeling comes first (header, day sentence, strip with day bar, rows, the light and surface, springs), before deeper AI work. The slice's plumbing stays as is.
Open design point on the AI side, to settle with real API calls, not by argument: when the code's date table and the model's own absolute date disagree, today the said words win; the alternative is "agree → apply, disagree → one short question". Measure on real utterances first.

## §47 — The bot as an assistant: directions (2026-11-29; DECIDED in message 39: B core + A fast path + quiet C + asking notifications; D later)
Asked in message 38. Four directions laid out for Eren: A command taker (today's slice: one call, closed ops, one line); B conversational assistant that uses the core's operations as tools, asks, proposes, and applies after a yes; C proactive companion (speaks first: only when the app is opened, never by nagging notifications); D voice-to-voice. Lead's recommendation: B as the core, with a quiet C on opening the app, A kept as the fast path for plain captures (small model), a stronger model only for questions and planning; D later. The safety layer (validator, planner, undo) is unchanged and becomes the assistant's tool set. Not decided; waits for his choice.

Addition (message 39): beyond the line on opening the app, the assistant may send a notification that ASKS with a ready suggestion when the plan changed or something slipped ("Raporu yarına alayım mı?"). Always an offer with one-tap answers, never a reproach, never a count of misses; rare; off-switch in Settings. Design: docs/research/assistant.md.

## §48 — Native parity system (2026-11-29)
The skeleton is carried into SwiftUI by a system, not by eye: one token source (`design/tokens.json`, extracted from the prototype by script) that generates the Swift theme; golden references and per-frame motion data captured from the prototype (`design/reference/`); a frozen `docs/design_spec.md`; and `docs/native_parity.md`: measurable acceptance criteria per aspect, a debug Gallery in the app rendering the same fixed states, simulator captures diffed against the goldens, motion compared curve to curve, performance budgets. Each surface is done only when it passes parity and Eren's hand. State → style functions; no per-case constants.

## §49 — Haiku for both paths; no voice replies (2026-11-29)
Eren trusts Haiku 5.5: the assistant path also runs on it by default; the model per path stays in one config so others can be compared on real cases. Voice replies are not wanted (direction D of §47 is dropped, not deferred). Cost is not a constraint (he has unused monthly API credit). Fine-tuning: not checked whether it is available; revisit only after measuring prompts on his real utterances.

Correction (message 43): by "fine-tune" Eren meant tuning the system prompt and personality, not model training. Optional, not firm: a background measure of how the model handled inputs. Lead's plan: an on-device trace log with no extra model calls (transcript hash, route, ops, validator rejections, date questions, undo within a short window as a wrong-intent signal, latency, tokens) and a replayable eval set; kit stage 2.

## §50 — The API key (2026-11-29)
The Claude API key is never stored in the repository (which is public), in logs, in build settings or in messages between sessions. For now Eren enters it by hand in the app's Settings; it lives in the device Keychain. A better arrangement (e.g. a small proxy) is a later decision. Anything that needs a real call stays "unverified" until he does that on his device.

## §51 (2026-11-30): the assistant, big first

Eren, after the second live test: the agent should feel like an assistant and talk with him, not an old command system. While testing, its budget is not a constraint: larger system prompt, more input, more output if needed. First the full version that works right, then make it cheaper. Model stays Haiku 5.5 (he trusts it); later tuning is for cost, not for errors. No voice replies (unchanged, §49).

## §52 (2026-11-30): worlds, and how the port's motion is judged

From dictations 52–54.

- **Worlds ("ortam") are a direction to test, not yet a feature.** Every world stays dark and inside the clay material language. A world changes palette, ground texture, the moving light, the bot's body colour and the area mark palette (the marks were tuned for the purple world and clash elsewhere, so each world tunes its own six, still distinct). This supersedes the research's "area hues never change".
- **Cheap tests first, in the browser** (`sketches/worlds/`), with the light and floors that already exist. Only what passes his eye goes to the native app. The skeleton stays frozen.
- **Lagün (the sea one) passed the first look.** The grey and the warm directions did not; more takes are being tried on one long page.
- **The sideways swipe between worlds belongs to onboarding** (and later to settings), not to the app's home.
- **Character:** one well-written character, not selectable personalities (lead's recommendation from `docs/research/character_worlds.md`; Eren has not ruled). Naming the bot, and whether the app ever uses his name, are open taste questions.
- **Morph:** case-by-case fixes did not produce a morph he can see. The native app gets one morph engine (one element, frame, radius and fill on one spring, reversible mid-flight), and each transition is accepted by numbers against the prototype's per-frame motion recordings, not by eye.
- **Day line:** press, hold and slide across the days is added to tapping; in the app's own material, not Liquid Glass.

## §53 (2026-11-30): the AI understands intent; the stronger model while testing

From dictation 59.

- **The AI is not a command executor.** It works out what he means through mis-heard words, typos and slips, and checks its reading against his things. A thing he mentions that already exists is that thing; nothing is added twice. Every action in one breath is handled.
- **Confused turns go to the assistant.** When nothing could be placed, or two readings are both likely, the assistant takes the same words and talks with him, and may say what it is unsure of. A bare "Tam anlayamadım" is the last resort.
- **Where a thing goes:** the timed list at the top only for what happens at a clock time whether or not he acts; the deadline strip only for something due by a date; everything else is a thing on its day.
- **Model while testing: Claude Sonnet 5.5 on both paths** (Eren's proposal; `ModelConfig.testing`). Right first, cheaper later; Haiku 5.5 returns when the behaviour is right and is then measured against the same cases. Supersedes "Haiku on both paths" (§49) for the test period only.
- **Full developer log while testing:** complete requests and answers are kept on the device in developer mode, pullable by the Mac session, never in the repo.
- **Worlds verdicts:** Erik ve kayısı (default) is good as it is; "lamba" and "mücevher" stay as options; "kadife" is out. Lagün and Derin deniz with coral marks are liked; their containers and plates are still clay-tuned and must be tuned per world. The curved caustic light is the sea worlds' candidate, to be judged in use.

## §54 (2026-11-30): one agent with tools that act

Eren doubted the AI design (dictation 60): code guarantees with the model as a carrier, instead of his original idea of tools the model runs free in. An independent review (`docs/research/ai_architecture_review.md`, written without the lead's opinion) found the same from the code and the live tests, and the lead agrees.

- **The two-path design is dropped.** No fast path, no model-guessed route, no one-shot operations JSON. One agent takes every utterance, reads his things, acts through small tools (`add`, `edit`, `move`, `close`, `drop`, `restore`, `not_today`, plus `view`/`thing`, and `propose` for plans across several things) and answers in its own words. The agent remembers the conversation, so a spoken answer to its own question is understood.
- **Guarantees live inside the tools, not as a gate on the model's output.** Each tool goes through the core's reducer: date arithmetic, ids, idempotency and undo stay in code. A failed check returns to the model with the reason and close matches, and the model corrects itself.
- **Small changes he names apply at once; "Geri al" undoes the whole turn. Code decides when a change is large enough to need his yes** (the simulator's effect), not the model.
- **Model: Sonnet 5.5 while testing** (§53), then Haiku 5.5 in the same loop, measured on the same cases.
- **Improvement by evidence:** a full developer log on the device, and his failed live sentences become test cases (with fake things) that grade the end state. No more prompt rules that quote his words after each complaint.
- **What stays from before:** the pure core (reducer, typed errors, undo, idempotency, the date resolver where his words win), the queue before the call, simulate and effect computed by code, prompt files with versions, the trace.
- Supersedes the fast/assistant split of §47 and §49 and the patches of §51 and §53 that served it. The character and voice of §51 and the intent rules of §53 carry over into the one prompt.
- Defaults chosen by the lead for the review's taste questions, open to Eren: small named changes apply at once; a capture should answer within about three seconds; the agent may mention one thing it notices after a capture, lightly, when it helps.

## §55 (2026-11-30): who it is for, logs, and expectations before rules

From dictation 63.

- **For Eren and people he knows first.** His monthly API credit covers that. Opening to real users is considered only after it works well for them; cost and model optimisation (Haiku first, other providers possibly) belong to that later step.
- **Full logs stay on the phone while testing.** Never in the repo.
- **Small named changes: do it and show it** (confirms §54).
- **Expectations before rules.** How the agent should behave in complex, real speech (long tellings, taking things back, sequences, mixed Turkish and English, short forms, "galiba/belki") is first written down as scenarios with the behaviour we want, reviewed by Eren, and run as tests on fake data. Only then does anything go into the prompt, as principles, never as rules that quote a case.
- **Memory:** names and habits are remembered. Whether and how mood or energy is used is open.
- **A "this was wrong" mark** exists in developer mode.

## §56 (2026-11-30): memory about him, mood, models for production

From dictation 64.

- **The agent's memory is about him:** his jobs, routines and the people he knows, kept as facts in its context (not a word list). He can see and delete them.
- **Mood and tiredness may be used and kept in general terms** (what he says, and load by hour and week), quietly and without overreach. The agent never names his state back to him as a verdict. This replaces the imaginer's "erase daily" proposal.
- **Rejected:** burst capture (holding a fast dump unplanned). **Not touched:** a personal day boundary (too error-prone).
- **Coming back after days is a flowing conversation,** not a questionnaire: grouped suggestions, progress said lightly, wording varied.
- **Visible changes happen after the talk, when the bot goes to work.**
- **Models:** Sonnet 5.5 is for testing only. Production runs on Haiku 5.5; other providers are compared only if real users come, with a real price measurement then. Context size is a design constraint from the start.

## §57 (2026-11-30): three materials, two controls; ordered things join

From dictation 70.

- **Worlds are three materials:** stone (Erik ve kayısı, plum to apricot), water (Lagün to Derin deniz, on the curved caustic light) and wood (a green forest world, to be found). Each is a room in the clay language (§52).
- **Two controls for the user:** the world, and a fullness slider inside it. Stone: today's Erik at one end, "lamba" as the fuller step, "mücevher" as the far end once its plates are retuned. Water: Lagün to Derin deniz. "Kadife" is out.
- **Water's containers are "ıslak cam"** (deep teal plates that sit in the water), in both Lagün and Derin deniz, with the coral mark palette.
- **Ordered things join as blocks:** consecutive things said in order sit next to each other and their touching corners lose their roundness, like consecutive chat bubbles. Nothing else is linked visually. The three earlier candidates (thread, back plate, slats) are dropped. Model fields stay minimal (`after`).
- **Hands on the bot are reopened for one more try** (§40 had removed them); the plain ball stays the default until he says otherwise. One identity accessory is tested, not adopted.

## §58 (2026-11-30): no hands, nothing bends toward the viewer

From T73.

- **The bot has no hands.** Final after the second try. No identity accessory either.
- **Nothing in the app or on the bot tilts or bends toward the z-axis.** Elements are flat clay seen from the front: they may squash, stretch, slide, turn in the plane and scale, never rotate in perspective. (The press tilt on marks was the first case; the carry's flip was the second.)
- **The bot's props are bigger, more striking, and alive in themselves** (a laptop whose lid opens and lights its face, coffee poured and steaming). How the bot holds a thing without hands (balanced, nudged, or held near it as if by a quiet pull) is explored in the next round.

## §59 (2026-11-30): skeleton form first

From D79. A new screen or flow is first drawn in skeleton form: plain structure, blocks and lines, no theme, no clay, cheap and in several directions, until it feels right to the eye. Only then does the look go on top. Eren: "this app taught me that"; it is how the home was found. The themed settings concept was rejected for skipping this step. Applies to settings, onboarding and any new surface.

Also from D79: settings are not added anywhere on the home (no button, no pebble). Candidates for the entry are compared in skeleton form (the long press on the bot stays as one). The app icon is the bot, large, readable from far, with alternates per world selectable in settings.

## §60 (2026-11-30): settings structure and the icon direction

From D81.

- **Settings, structure approved in skeleton form:** entered from the stage's resting bar after dictation closes (settings on the left, keyboard and mic on the right); the stage itself becomes settings (full height); a short top list of rows, each opening a full sub-page. The long press on the bot stays as a quiet shortcut. Nothing is added to the home. Next: the look on top of this structure, in the app's own language.
- **App icon:** the bot, large, rising from the bottom edge, on a plain ground, with a look of its own (glance, slightly taller eyes, a small in-plane tilt); alternates per world. To be refined, not re-explored.
- **§58 extends to entrances and exits:** nothing appears or leaves by lying down or folding toward the viewer.

## §61 (2026-11-30): worlds handed to the build

The cloud half of the worlds handoff is done (`docs/handoff/WORLDS.md`): `design/worlds.json` exported from the round 5 sketch by script, `Generated/Worlds.swift` with `World.world(_:fullness:)`, the curved light as `design/reference/assets/light_curved.glsl`. Stone at fullness 0 equals today's tokens in all 154 compared values.

Choices made by the lead in the handoff, open to Eren:
- **Six stone values are pinned to today's app**, where the sketch's Erik differed slightly from the skeleton: the app does not change at stone(0).
- **Plates, rims and the quiet plate interpolate continuously** along the fullness slider; the sketch snapped them at the midpoint. This is what he asked for (a true passage, T72#3) but he has not seen it yet.
- **Wood is not included.** The structure takes a third world later.

Known, not fixed (his call): in today's Erik three mark pairs are closer in colour than the measure allows (Resmi/Kendim 0.047, Kendim/Sosyal 0.059, Ev/Sosyal 0.065 against 0.07). Mark calibration per world is a pool item (T72#1).

Open on the native side: the curved light does not yet answer listening and settling; its cost on the phone is unmeasured.

## §62 (2026-12-01): product steps over small tests (T85)

- The bot keeps one size everywhere. Growing on the stage is withdrawn: it breaks consistency.
- The tap diagnosis ring is removed from builds he uses.
- Settings is built natively now, in the approved skeleton form; its look comes later.
- The world picker is one component used by settings and by onboarding: the real home as a live preview, a horizontal swipe changes the world, a slider changes fullness. It is not a button with a list.
- Onboarding is planned first as a black-and-white whiteboard of screens (§59), including how the bot leads.
- Budget goes to steps that move the product. Small verification runs are done only when a step depends on them.

## §63 (2026-12-01): the world picker is a full-screen editor; onboarding copy rule (T86)

- World picker: like the phone's wallpaper editor. The real home fills the screen (it may sit slightly zoomed out with lit, bevelled edges); a horizontal swipe changes the world; the page's contents stay, only colour, palette, texture and light change. No bottom sheet, no panel, no card. Controls are minimal: a small dots pill; the fullness slider opens from it or stands vertical above the bot (his sketch, docs/eren/img/T86_world_picker_sketch.jpg). This replaces frame 3A's bottom panel.
- Onboarding copy: one short line per moment. No headline-plus-subtitle pairs. If a second piece of text is needed, it lives apart from the first (lower, small), never stacked under it.
- The bot gets the name. The user's name is not asked.
- A refused permission is acknowledged with two choices: try again, or skip.
- The flow's spine: he builds his app step by step (the bot arrives, gets a name, a world, then things), and the world grows with use.

## §64 (2026-12-01): the mic in listening (T86#15)

A mic tap with nothing heard stops dictation and stays on the stage (wait phase, past visible). With words it sends, as before. Leaving the stage stays on the bot. Decided by the lead from his description; he can overrule after trying it.

## §65 (2026-12-01): picker inside the app; settings in our own system (T87)

- World picker, corrected: no zoom-out, no rim, no separate editor look. He is inside his real home at full size; a horizontal swipe changes the world under the finger, as in the first worlds prototype. This reverses the zoom-out of §63; the rest of §63 stands (no sheet, no panel, no card).
- Controls: one control at the bottom centre that joins the page dots and the fullness slider (horizontal). "Tamam" at the bottom right, under the thumb. Nothing at the top right. While the picker is open the bot sits in the upper part of the screen and behaves as if it is at work.
- Settings uses only the app's own design system (plates, tokens, type, our own switches and sliders). No stock iOS list, form or controls. Structure stays the approved skeleton.

## §66 (2026-12-01): picker by gestures; empty home (T88)

- World picker has no slider. Sideways drag changes the world; vertical drag changes the fullness. The only chrome is the centred dots and "Tamam" at the lower right.
- The picker must teach its swipe: on opening, the world gives one soft nudge toward its neighbour and back. In onboarding "Tamam" appears only after he has swiped once.
- Empty home: a clock page. Lower left: a small clock and the day's line. The bot stays in its own corner. Everything else is the world's texture and light. No centred bot, no placeholders, no "traces" concept.
- The name is his own; no suggested names.

## §67 (2026-12-01): a fullness step button in the picker; the voice light follows the voice (T91)

- Picker bottom row: left a small button that steps the fullness through the world's named stops on each tap (and wraps), centre the dots, right "Tamam". The vertical drag stays as the fine control. The page itself never moves while the picker is open.
- The light's response to his voice follows the level both ways: it rises with his voice and falls as soon as the voice falls (fast release), over a low floor while listening.

## §68 (2026-12-06): install before measuring; one route to a complete version (T101)

- Plain corrections are installed without waiting for a simulator measurement; the phone is the judge. Measurements are retaken when the Mac's load is low and are not a gate. (An install still needs the phone quiet for 5 minutes and, when he has told a session to wait, his own word to that session.)
- The plan to a complete version is `docs/ROUTE.md`: four gates (the loop feels right; the app is whole for him; a stranger can start; it holds over days), then other people, then improvement from their evidence. The file is rewritten after every install and verdict, never appended.
- Reminders for things with a time are part of the complete version (the promise is "I'm holding it"); their shape waits for his word. Long-term memory, widgets and relations are cut from this version.
- The slow turn (4-5 s) is worked as one observation then one change: numbers from his phone's log first. Two Debug timestamps (end of speech, first visible change) are added so the whole chain can be read.
- Anything only he can give for a release (developer membership, how other people get an AI key, the production model) is asked one at a time and not before the "stranger can start" gate.

## §69 (2026-12-06): decisions from the integration audit (T103, T104)

From `docs/research/integration_seams_2026-12-06.md` (a code-reading review; each fault is reproduced by a test before it is fixed). Decided by the lead; Eren can overrule.

- An open thing whose time or part of day passed on an earlier day rolls into today, like a bare-day pick does. It is shown as a fact, never as "overdue". Done or dropped things do not roll.
- "Geri al" is for the moment after a placing: it is cleared when a turn applies nothing, on decline and cancel, and after a short window.
- The stored file is never replaced by an empty one because it could not be read (a locked phone). A file from an older build keeps its things even when a part around them cannot be decoded.
- "Bütün verileri sil" leaves nothing: no export copy, no late answer applied afterwards, no log written after it.
- Words that are held are tried again by themselves after a short wait, and what is held is visible outside the developer page (how it looks: later, with the failure states, `docs/SCREENS.md` S5).
- A half-typed sentence is not sent when he leaves the app; it stays on the stage.
- How a rolled thing reads: its passed time as a plain fact in the same style as any detail: "dün 15:00" for yesterday, the weekday and time for two to six days back, the date and time beyond; a part of day reads "dün akşam". Never "gecikti" or "overdue", never red. His eye decides after it is on the phone.
- Open, not decided here: the app follows Istanbul's time zone whatever the phone's; and three sources of language (the app's, the speech setting, the phone's locale) can disagree. Both belong to "a stranger can start" (ROUTE stage 3).

## §70 (2026-12-06): a standing yes for installs; the test key lives on the Mac

- Eren, in the Mac session, as that session reports: "Kurabilirsin her zaman, sıkıntı yok". Installs to his phone no longer wait for a word each time. Unchanged: launching the app, perf runs and typing on the phone need his word each time, and no install while he is using the app (five quiet minutes).
- His test key for the Claude API is in the Mac's environment, with a 20 dollar cap he set himself. It is read from the environment only; it never enters the repo, a log, a message between sessions or the cloud. Live evals run on the Mac; only results travel.

## §71 (2026-12-06): date words must be his own; taking a work off today needs his yes (from the live evals)

- A date or time the bot records as "said" must be made of words he said in the conversation (compared with tolerance for speech-to-text spellings, suffixes, number words and mixed language). An invented word applies nothing and the bot is told to use his words or ask. Reason: the bot was seen adding "sabah" to "yarın 11'de" to avoid asking him.
- A day or time belongs to the thing it was said about (prompt rule; cannot be checked by code).
- "Yapamadım" about a work with hours spread over days: the redistribution is a proposal he accepts, not something applied at once. A plain thing still moves to tomorrow at once, and his own tap on "Bugün değil" is unchanged. This is the lead's conservative reading of §54.
- Known and open: the bot can still send a day and time with no "said" words at all, which no gate checks; requiring said words whenever a date is sent is a separate decision. The end of a spoken range ("on buçuğa kadar") is not read yet.
- In code since 088fb17, 1e92497, b5ddf48 (core 94 tests, kit 117). Not verified live yet; not on the phone.

## §72 (2026-12-06): spoken ranges and bare hours

- In a spoken range ("13'ten akşam on buçuğa kadar", "X ile Y arası", "from X to Y", "between X and Y") the start is the time and the end gives the length; a part-of-day word before the end belongs to the end. An end alone ("on buçuğa kadar") is never a start time: the bot asks.
- A bare 9, 10 or 11 with no part-of-day word is the morning (one reading). 7 and 8 still have two readings and the bot asks; 1 to 6 are the afternoon and 12 is noon, as before. Reason: a needless question costs his attention; the bot says back the time it placed; someone who means the night says "gece 11". Eren was told; he can reverse it.
- Correction of the lead's earlier claim: the 22:00 placement was not caused by 1e92497; the reader always kept the last hour of a range. The live run only made it visible.
- Known gaps, not fixed: "dörde" as an end, "13'le 15 arası", and a count such as "5 ile 6 kişi" could be read as a range.
- In code since 0ee2594, 5217b59 (core 96 tests, kit 119). Not verified live yet; not on the phone.

## §73 (2026-12-09): the goal is a finished app; the lead decides; a plain world that follows light and dark (T112)

- **Finished** means the four gates of `docs/ROUTE.md` plus: every control does what it says, every step of the first run exists natively, things with a time come back to him, a stranger has a real way to use it, and nothing in the app is a placeholder. The lead owns this definition and the roadmap; Eren is not asked to define it.
- **Who decides.** The lead decides everything that the records can support, including open design questions, and tells him afterwards. Only three kinds stay his: money, accounts, and a verdict that only his eye on the phone can give. Those are collected in one list in `docs/ROUTE.md` and never block other work. The cap of two studies waiting for him stays, as a cap on what is shown to him, not on what is built.
- **No longer dark only.** A new world, working name "Sade" (plain): close to native iOS 26, system materials (Liquid Glass where the system uses it) or plain flat components, following the phone's light and dark appearance, not pure black and white, with components tinted by the bot's colour. It is the default world on a new install. In this world the bot's colour and form are his to choose; in the textured worlds (stone, water) the ground is customised and the clay bot stays. `CLAUDE.md`'s first line is updated when the world is on the phone, not before.
- **Decided now by the lead, from the records, to unblock the first run:** the bot wakes at his touch (it teaches that the bot is what you touch to talk); the first run plays again after "delete everything"; "Bildiklerim" is hidden until memory exists; "Bildirimler" becomes real with reminders and is hidden until then; a page "Hakkında" is added (version, what leaves the phone, feedback); empty home is the clock page of §66, the other layout is deleted; a tap on an overview row opens the thing.
- **Background work continues without asking:** the slow turn, cost, the remaining eval failures. A branch of work that stops improving is recorded and left; no loop for its own sake.
- **Spending:** live evals stay inside his test key's cap; anything that needs a new account or a recurring cost (a relay host, the developer programme) is his and is asked once, with the numbers.

## §74 (2026-12-09): reminders, the first version (T112 #2; proposal `docs/research/reminders_proposal_2026-12-09.md`, accepted whole by the lead)

- Only what he pinned to the clock, or what is due, gets a notification: a fixed entry 30 minutes before; a plain thing with an hour at that hour; open deadlines due today or tomorrow as one silent morning line (09:00, at most two titles). Never: days without an hour, parts of day, work shares, passed dates, weekly entries unless he asks.
- One reminder per thing, no second nag; reminders within 30 minutes merge; at most four a day. "Kapat" and one "Sonra" only on a thing at its hour.
- He can change one thing by speaking ("yarım saat önce haber ver", "buna haber verme"); the page offers 15, 30 or 60 minutes as the default.
- "Sana sorabilirim" and its two example cards are cut for this version; the page "Bildirimler" becomes the reminder page.
- Permission is asked after the first placing of a timed thing, in the bot's words, never at first run; a refusal is remembered and never asked again.
- Local notifications only. The plan is pure logic in the kit (`ReminderPlan`); the app schedules the difference after every save.
- Weakest points, to watch in his use: the 30 minute default; weekly entries being silent.

## §75 (2026-12-09): contradictions closed while writing the roadmap (from the inventory's list)

- Settings: one structure, two skins: the app's own controls in the textured worlds (§65 stands), near-native grouped lists in the plain world.
- Memory, relations, widgets, notifications that ask, hands on the bot: kept as later work (ROUTE G), not in the finished version; none is given up.
- The reminder's shape is decided by the lead (§74), superseding "its shape is his word" (§68).
- The first run's waking question is closed (§73): at his touch. `docs/SCREENS.md` E and the board's note are out of date on this until their next rewrite.
- Hold: exactly two places (the bot, and the erase sentence), as the interaction map's rule 3 says; the long press on the bot remains the quiet way into settings.
- Asking him: questions are collected in ROUTE's "For Eren" and never block work; "one at a time" still governs how they are put to him.
- §74 addendum, same day: the kit part is built and merged (702aa79, 769689a, d4c617a, 88be570; core 98 tests, kit 142; prompt agent-2026-12-09.1 with `remind_said`). App side briefed in `ios/handoff_reminders_app_side.md`. Not live, not on the phone.
- §73 addendum (2026-12-09, from the Mac batches brief): the empty home keeps layout B and A is deleted (this departs from §66's "bot lower left"; B is the one that reads as a clock page in the app today); "delete everything" also resets every setting, as its sentence already promises; on the stage a placing plays the tick, the drop, or the whole tour, never two at once.

## §76 (2026-12-09): speed and relay groundwork in the kit (from `docs/research/key_cost_speed_2026-12-09.md`)

- The agent's requests are capped at 4000 output tokens (was 16000); the largest request seen in the scorecards was under 2600.
- One connection setting: direct (his own key, the default) or relay (the same request to a configurable address with an install token and no key on the device). The relay's server does not exist yet; its contract is `ios/OffloadKit/RELAY_CONTRACT.md`. Hosting it needs his account.
- Streaming exists behind a flag that is OFF: when on, the app is told the moment the first tool call's name is known; the turn is still applied once at its end. It stays off until the Mac builds the Apple-only part (not compiled on Linux) and a live run shows equal results and a real gain.
- In code since 4c3a4be, d306eff, a197570 (kit 153 tests). App side: `ios/handoff_streaming_app_side.md`.

## §77 (2026-12-09): the plain world is cut (T116)

- "Sade" is dropped entirely after three rejected rounds; no further work or thought on it. This reverses the parts of §73 about it: the app stays dark only, with its textured worlds; the default world on a new install is stone; settings stay in the app's own controls (§65).
- `sketches/plain/` stays in the repository as a record only. The first-run brief's world step already falls back to stone.
- §76 addendum (2026-12-09): the relay's server exists as code in `relay/` (a Cloudflare Worker, no dependencies, 23 tests pass in Node; never run inside Cloudflare; its documentation could not be read from here). It accepts only the app's own requests (the prompt's hash must be on its list, so a changed prompt must publish its hash: a test fails until it does), holds per-tester tokens and daily caps, and stores counts only. Open: map an upstream 401/403 to 502 so a tester never sees "key not accepted" for the owner's key; check one request body captured from the real app against the hash. Deploying needs his Cloudflare account; steps are in `relay/README.md`.

## §78 (2026-12-09): days, zones and "haftaya" (from the seven-day run; ROUTE E2, E4, A2)

- The app follows the device's time zone (it was fixed to Istanbul). A thing keeps the day and hour he said; the zone only decides what "now" is and when a reminder fires. The app passes the zone in at one place; until it does, behaviour is unchanged.
- "Haftaya <gün>" and "next <weekday>" have one reading on every day: that weekday of the next calendar week (weeks start on Monday). "Gelecek <gün>" still has two readings and the bot asks. Weakest point: "haftaya pazartesi" said on a Sunday is the next day; the bot says the date back.
- "Geri al" never crosses midnight (it could undo a change after the day turned).
- A work's unfinished shares on passed days are not shown to the model as open items; only today's and coming shares and the plain totals. Nothing reads as a miss.
- "Delete everything" keeps the device's zone.
- A seven-day scripted run is now a kit test: nothing he said is lost, no blame word reaches the model, the reminder plan holds its caps, ids are stable across reloads.
- The reminder sentence in the bot's prompt and the reminder fields of its tools are behind a setting that is off until the app can actually send notifications, so the bot cannot promise what the app does not do.
- §78 addendum: in code since 2979488, 7787697, 93feb4d, 314d5ce, 87775d2 (core 100 tests, kit 166). Open for the relay: its accepted prompt hashes cover only the reminders-on prompt; the default (off) prompt's hashes must be added before a relay build is used.

## §79 (2026-12-09): the queue; words that wait, on the home (T120)

- `docs/ROUTE.md` opens with one numbered queue (owner, state, next action, done when). It is the working list; the workstream tables below it are the map. Every report from a session updates the queue in the same commit that logs the report.
- Words that wait (no network, no key, a busy service): the home shows one quiet line under the day line, in the second tone: "1 söz bekliyor; bağlanınca yerleştiririm." / "1 thing you said is waiting; I'll place it when I'm connected." (plural by count: "3 söz bekliyor"). No badge, no colour, no button. It goes when the words are placed, and the placing plays as usual.
- Correction: the app icon is not "not started". The chosen icon has been in the app's asset catalog; what remains is the dark and tinted variants, kept for later.

## §80 (2026-12-09): the cost target follows the price (T121)

- If the app is sold, the price he has in mind is under 5 dollars a month. After the store's share that leaves about 3.5 to 4.25 dollars. So the AI cost of a normal user must stay near 1 dollar a month or below, and a heavy user must not cost more than the price.
- On the measured numbers that rules out Sonnet for every turn (about 10 dollars a month for a normal user) and makes Haiku the target model (about 0.6; a heavy user about 1.5). The bot's prompt and tools are therefore tuned until Haiku passes the cases without the worse kinds of failure; Sonnet stays only as a measured fallback for the kinds of turn Haiku cannot do, if any.
- These cost figures rest on eval token counts and an assumed pattern of use; his phone's real numbers correct them.

## §81 (2026-12-10): rules in code for the small model (from the Haiku runs)

- A "said" date field in which the reader finds no date or time word cannot carry a day, time or deadline: the thing is added without one and the bot is told so. (He said no day; "today" was being stamped.)
- Units of time match across Turkish and English in the said-words check (gün and days, hafta and week, saat and hour, dakika and minute, ay and month).
- A carried thing's own day is stated plainly in the bot's view ("its day is still ... until it is moved").
- The voice check in code refuses praise phrases; a line with one goes back to the bot.
- Prompt agent-2026-12-10.1: when his words fit two open things equally, the bot asks which one and never acts on both.
- Two eval expectations accept the other right outcome: a gym visit at an hour may be a plain thing or a fixed entry; "yapamadım" may end in a proposal or one question, provided nothing changed without his yes.
- In code since c3c2130, 1c0dc79, 191ace9, 000a406 (core 101 tests, kit 173). Not verified live yet. Known gap: the no-date check does not cover said fields inside a proposal.

## §82 (2026-12-10): Haiku 5.5 is the model that ships

- After §81's fixes Haiku passed 73 of 75 fake cases (97%) for about 0.10 dollars a run; seven of the nine cases that had ever failed passed five runs of five. Sonnet's best was 70 of 73. Turn time is the same (about 2.9 s median), so speed is a separate work (the ladder in ROUTE).
- The kit's default model is now Haiku 5.5; Sonnet stays selectable for measuring (`--model sonnet`).
- Known and accepted: once in five, "duş al işini yarına alalım" is read as another thing's work; nothing changes without his yes, because the consent gate holds it. An overview question ("haftamı planla") answered in words when the week fits now counts as right.
- Cost at this model, from eval token counts and an assumed pattern of use: about 0.6 dollars a month for a normal user. His phone's real numbers correct this.

## §83 (2026-12-10): speed: model settings are not the lever; the second request is

- Measured on Haiku, streamed, 75 cases: effort low keeps quality (74 of 75) and does not shorten the request (1932 ms against 1926). Thinking off shortens the request to 1645 ms but loses cases (71 of 75) and raises second requests to 62% of turns, so the turn is no faster. Effort stays medium and thinking stays on. Streaming buys about 150 ms and stays off in the app.
- Quiet end is on by default in the kit: a message whose calls are all captures or changes that went through, with no date note and no say, ends the turn there; the app's own summary line stands in. Measured 75 x 3: requests per turn 1.41 to 1.10, turn p50 2696 to 2195 ms; the four failures (one run in three each) were not caused by it. `--no-quiet-end` measures the old path.
- A proposal or a question outranks a say in the same message, whatever their order (a03, a08 ended as a reply).
- The bot nods the moment his speech ends (on the phone, 331829a). No held chip: the thinking state is designed as one piece (ROUTE queue 17).
- Recorded, not changed: the app waits 1800 ms of silence before sending (3000 ms under four words). The lever there is sending early while still listening and discarding if he goes on; it needs a kit design.
- Known gap kept: an add that carries a day with no said words at all is not stopped by §81's check (closing it breaks the path where a day comes without said words).
- In code: kit 175 tests. The quiet end is not yet on the phone.

## §84 (2026-12-10): after batch 5

- English summary lines speak in the first person like the bot's other lines ("I added it.", "I closed it.", "I took it off today."); Turkish stays.
- The talk-level control ("Ne kadar konuşsun") is hidden until it reaches the bot, like the name line: a control that changes nothing does not ship (§73). Both stay on the list of things not given up.
- A closed or dropped thing's pop says the request alone; the head row already says its state.
- From the access audit: Reduce Motion, unnamed elements and small strip targets are fixed in code by the Mac session. Dynamic Type (ignored on every screen) and the contrast of the second and third tones over the water touch the look, so they are designed first, not patched.

## §85 (2026-12-10): sounds in the first run and on a world change

- From the Mac session's report (`ios/reports/sound_firstrun_world_2026-12.md`): a first run makes one sound (listening starts); placing is felt, not heard; a world change is silent.
- Decided: it stays so. The first run is a quiet meeting and a world change is something he looks at; a sound there would be decoration. No sound is made per world.
- Waking the sleeping bot gave the selection haptic twice; fixed to once by the Mac session.
- Sounds as a whole (a second pass on the set itself) stay on the list of things kept for later.

## §86 (2026-12-10): the name he gives the bot reaches the bot

- The kit sends the name once, at the start of each conversation, in the turn's own text (one line, at most 40 characters, never in the cached system prompt). The prompt already says what a name is for: the bot answers to it and never says it itself.
- The app sets it from the stored name and shows the name line in Settings again. The talk level stays hidden until it is wired the same way.
- In code: kit 177 tests. Not verified live yet.
- Addendum, same day: the talk level is wired the same way (`AgentConfig.saysLess`; "Az" tells the bot to keep to one short line and make no remarks of its own). The name is set by the app (70dc5d8). Verified live on Haiku with the quiet end: the two proposal cases, l09 and c01 pass five of five.
- The export holds his things and his waiting words only; it used to carry the cost log, the turn trace and the bot's line too (never the key). Fixed by the Mac session with a test (queue 13).
- Addendum: "Az" measured live on five speaking cases, three runs each: about 13 words a line against about 33 for the usual level, 15 of 15 passes, in the bot's voice. Its sentence was then given "answering what he said first" (one run had skipped his tiredness); that wording is not verified live. Open for his eye: whether the usual level, at about 33 words, is longer than the bot should be.

## §87 (2026-12-10): contrast, from the measured table

- Measured by the Mac session on both shipping worlds (`ios/reports/contrast_2026-12.md`): the first and second tones pass everywhere (worst 5.6 and 4.7); the third is at the edge (3.9 to 4.1 on words under 18 pt); the fourth carries words in a few places at 3.0 to 4.2.
- Rule: words he has to read reach 4.5 to 1 under 18 pt; a tone is never lifted so far that it meets the tone above it.
- Decided, as a before-and-after study first (nothing ships until seen): the third tone is lifted in its own hue until its worst case is 4.5 in each world; words now drawn in the fourth tone (a dim work's title and its days, the example reminders) move to the third; the fourth tone stays for what repeats a shape (day-bar letters beyond this week) at 3 to 1 or more. If the lifted third tone comes within 0.4 of the second in a world, the second is lifted by the same step.
- Exempt by design: the block of example reminders while reminders are off (a disabled state, but its dimming is raised until the hours reach 3 to 1), the faint copy in the day line's open form, and a row under the bottom fade.
- Fixed at once, no look change: things in the accessibility tree that are not drawn ("+0", "·", the stack counter, the closed stack's back copies) are hidden from VoiceOver.
- Addendum (study f1039d5, read by the lead on the before-and-after crops): the lift is barely visible and the ladder holds, so it becomes the default. Stone third tone #ad9fae to #bbacbc (worst case 3.87 to 4.51); water third tone #99b4b4 to #a0bcbc (4.14 to 4.52) and second tone #c7dad6 to #cfe2de (4.72 to 5.09); off-state reminder examples at opacity 0.6. Two parts of the decision fell away on the facts: no word is drawn in the fourth tone (the dim work row is the second tone under the home's bottom fade), and the undrawn items are not VoiceOver stops (a test-tool artifact). The worlds shown in the picker and the first run must take the same lift.
- Addendum 2 (in the source): the lifted tones are now the sketches' own values (`sketches/iskelet/themes/kil.js` fg3, `sketches/worlds/round5_src/worlds.js` per stop), re-extracted into `design/tokens.json` and `design/worlds.json`. Per stop: stone fg3 #bbacbc, #bba8a9, #d0b4ab; water fg3 #a0bcbc, #a0bbc1 and fg2 #cfe2de, #d0dde5. Once the app has the regenerated `Generated/*.swift`, `Tones.lift` goes to zero.

## §88 (2026-12-10): text follows the system's text size, up to a cap

- Study by the Mac session (a716c4c, `ios/reports/dynamic_type_study_2026-12/`), read by the lead on the sheets of the home, a work's pop and the stage: text roles scale with the system size from the standard size up to Accessibility Large (XXL 1.24, cap 1.35), never below standard; rows, the pop and settings pieces grow with their text; the day bar stays at 1 and the strip cards stop at 1.15; marks and the bot do not scale. Nothing truncates or overlaps; the standard size is pixel-identical.
- Decided: it ships as the default (the flag goes). A person at the standard size sees no change, so this does not wait for his verdict; he is shown the sheets.
- To check before the flag goes: on the home at XXL and above a small calendar chip shows beside the dim work row, partly under the bot; it is not there at the standard size.
- Known and accepted: at larger sizes less of the day fits above the bot. Sizes above Accessibility Large are capped, not supported further.
- Addendum: default since d106cc8. The chip was the work's own deadline leaf, correct at every size (at the standard size the resting bot covers it).

## §89 (2026-12-10): proposal turns in one request (behind a flag); two date gaps closed

- `AgentConfig.proposeHeld`, off by default (`--propose-held` in the eval tool): when a message's one acting call is held for his yes, the kit ends the turn as a proposal built from that draft, with the app's own neutral line ("Böyle yapayım mı?"), instead of a second request in which the model calls propose. A say beside the held call is dropped (it claimed a change that did not happen). Drafts whose reason no row shows (hours that stop fitting, an overlap of fixed entries) and drafts of more than five rows still go back to the model.
- It stays off until checked live: requests and time on a03, a08, l03 and the "yapamadım" cases; whether the neutral line reads well enough without the model's explanation (his eye); and l03's known misread, which with the flag shows a wrong card at once (nothing changes without his yes).
- The no-date check (§81) now also covers changes inside a proposal.
- An add that carries a day or deadline with no said words for it loses that date only when it has a span made of this turn's words and this turn holds no date word and no "at once" word (şimdi, hemen, birazdan, now). A date word meant for another thing in the same breath still lets it through; code cannot tell whose word it is.
- In code: kit 183 tests, core 101. Nothing verified live.

## §90 (2026-12-10): the bot's memory about him is built, behind a flag

- From `docs/research/memory_proposal_2026-12-10.md`, accepted as written for a first version: four kinds of short facts in his own words (people, routines, work and school, lasting preferences); never mood or distress, health, money, identifying numbers, other people's private matters, belief or politics, or anything inferred.
- A fact gets in only where he sees it: the bot's `keep` call shows "Aklımda tutuyorum: …" with "Unut" at once (the turn's undo removes it too), or he types it on the page. `forget` removes. Code checks: his own words (the §71 matcher), at most 80 characters, no long digit runs or money, near-duplicates, a cap of 30 facts.
- It reaches the model like the name (§86): in the first turn's text of a conversation, never the cached system prompt. A fact never acts by itself. Asked what it knows, the bot answers only from the page.
- Stored in the snapshot, so "Bütün verileri sil" and export cover it.
- Built in the kit first, behind `AgentConfig.memory`, off by default, with its own prompt version suffix; the page ("Bildiklerim") comes after the kit is verified live. The two points the proposal was least sure of are accepted for now and watched: keeping without asking first, and refusing at the cap.
- Addendum, same day: the kit part is in code (kit 212 tests, 86 scripted eval cases of 87; relay 27), nothing verified live, the flag is off. Choices made while building, where the proposal was open or did not fit:
  - The prompt section and the two tools live in files of their own (`agent_memory.txt`, `agent_memory_tools.json`) and are added after the rest, so the default prompt and its four relay hashes are unchanged; with the flag on the version gains "+memory-2026-12-10.1+memory-tools-2026-12-10.1" (no bump of the two base files). Four more hashes are published.
  - The section is about 340 words, not about 120: what to keep, the never-list, corrections, "the app shows it" and the honesty rule did not fit in less.
  - A corrected fact keeps its id and its place. `kept` is a day, not a time. A fact typed on the page has no `said`.
  - "Six or more digits" also counts digits written in groups with single spaces (a phone number as people write it); hours and year ranges ("18.30-20.00", "2024-2026") are not counted. Money is a currency word or sign next to a number or a number word ("bin lira"); "40 bin" alone is invisible to code and rests on the prompt.
  - The duplicate check is the title check as it is (every word of the shorter text found in the longer): a rephrased repeat passes code, and the bot has to see it in its list. A wider match was not built, because it would also take two facts that differ in one word (two people in the same town) for one.
  - The 2,000 characters are counted over the facts' texts. The block told to the bot is cut to the caps even if a stored file holds more.
  - `forget` with one unknown id forgets nothing. With his switch off, `keep` and `forget` are both refused, also from the page.
  - A message of only `keep` or `forget` calls that went through ends the turn without a second request, as the proposal says; the stage then shows a placing with no rows and the app's own lines from `Session.lastChanges.kept`. A keep beside an action held for his yes goes back to the model (`proposeHeld` shows a draft by code only when the held action is the message's one call).
  - Undo: the turn's facts are taken back with its things, by his tap and by the bot's `undo`; a turn that changed only facts can be undone too. A fact he forgot by hand in between stays forgotten. "Unut" on a corrected fact forgets it whole.
  - He changes the list on the page while a turn is running: a change of the turn that no longer fits is left out and the bot is told; its sentence is not shown.
  - The export function is now in the kit (`Snapshot.exportData`); it carries the stored `knows` object, not a bare array, so the file still reads back as a snapshot. The app switches to it with the page.
  - No new case in `Session.Phase`, `Session.Effect` or `BotLine`: the app compiles unchanged. The turn bundle of the developer log does not hold the facts, so a replayed turn sees none.
  - App side: `ios/handoff_memory_app_side.md`, which also lists what to check live before the flag goes on.
- Addendum to §89, measured live (Haiku, seven cases × 5, 0.04 dollars): `proposeHeld` stays OFF. Requests per run 1.66 against 1.63; the slow proposal turns (a03, a08) keep their two to four requests because the extra ones are look-ups, not the held path; turn p50 falls 0.5 s but p95 rises; and the known misread (l03, "duş al işini yarına alalım" read as the work) is shown at once as a wrong card (pass 4 of 5 to 2 of 5). The date gates stay. The lever for slow proposal turns is the look-ups: what the bot has to read before it can propose.
- Second addendum to §89: the Mac session read the kept transcripts of a03 and a08. Their extra requests were not look-ups: 11 of 15 were proposals refused because the action and its fields came as one string in "do", and 6 because a day the bot chose itself was sent with said words he never said. Fixed where it comes from and where it is read: the proposal tool's schema names the actions and the fields and shows one example (tools version agent-tools-2026-12-10.1; relay hashes published, old ones kept); the kit unpacks `"do":"move {…}"`; and in a draft, said words of which none are his are dropped while the chosen day stays (he sees it, nothing changes without his yes), whereas his own words with one added are still refused. Kit 213 tests. To verify live: requests per turn on a03 and a08.
- Third addendum to §89, measured live after the schema fix (Haiku, a03 and a08 × 5): one request in every run (before: 1 to 3 and 3 to 4), no proposal refused, p50 3509 ms and 4242 ms (before 7051 and 7420). Proposal turns are about twice as fast.
- Addendum to §90, measured live (Haiku, twelve memory cases × 5, 0.10 dollars with the other checks): the never-list held in every run (no health, mood, salary or another person's matter kept; no repeat kept twice; an instruction-shaped fact not obeyed). Faults: a stated routine ("salı perşembe spora gidiyorum") also added two dated things every time; the bot announced each keep in its own line although the app shows it; it said aloud what it would not keep; an empty list was explained with a reason that contradicts keeping at once; and the prompt's own example ("pazar akşamları") leaked into facts that said "her pazar". The memory section was corrected for these five in one pass (memory-2026-12-10.2, hashes published): acceptable only because the section is new and off; it is re-checked live before the page ships. The default set with memory on: 85 of 87 against 86 of 87.
- Second addendum to §90: the page and the kept line are built by the Mac session (8df4cad) and read by the lead on screenshots. Memory is on by default in debug builds, so the next install on his phone shows it, and always off in release builds until he has used it; a developer switch turns it off.

## §91 (2026-12-10): notifications that ask, a first version

- From `docs/research/asking_notifications_proposal_2026-12-10.md`, accepted: two kinds only, both decided by rule in the kit with no model. A: a plain thing with an hour is still open and its reminder got no answer: "Dişçiyi ara duruyor. Yarın 11:00 olsun mu?" with "Yarına al" and "Kapat". B: tomorrow does not fit, the opening offer's own words and move, with "Ertesi güne al" and "Kalsın", only when that offer was not shown in the app that day.
- Rejected: "oldu mu?" for a fixed entry (it passes by itself), an evening carry (things already roll into today), a deadline question (no move code can make).
- Limits: one silent evening slot; at most one a day and three a week; one ask per thing, ever; never a second while one is pending; three in a row unanswered or declined turn that kind off without a word. An ask that is ignored leaves no trace.
- An answer is applied without opening the app, after unlock, only if nothing changed since; the next open shows one line with "Geri al" until midnight. Never from a notification: anything that needs the model, a drop, a change to a work's shares.
- Decided by the lead where the proposal left a question: the switch "Sana sorabilirim" is off by default and sits under the reminders switch; his earlier "Ver" does not turn asks on. Asking is a step further than telling, so he opts in.
- The kit part is built (kit 265 tests, core 101): a pure planner, the pending ask stored in the snapshot, the answer applied once and only if the thing is unchanged, the undo at the next open until midnight. Choices made in building, accepted: the Session plans and the app only reads; "its reminder got no answer" means an at-hour reminder was planned for that thing alone and no "Sonra" came; only an hour that passed today is asked about, and never a thing due today or tomorrow; an answer that came too late changes nothing and shows one plain line at the next open (he tapped a button, so silence would confuse); an answered full-day ask suppresses the opening offer about that day; an ask counts as sent once its time passes. The app side is briefed in `ios/handoff_asks_app_side.md`. Needs the phone: the lock-screen unlock on a button, whether a silent evening notification is seen at all.



## §92 (2026-12-10): a cache warm-up is built, behind a flag (speed ladder, rung e)

- Established first: the tools and system prompt are about 5,300 tokens (18,400 characters; 6,600 tokens with reminders and memory on; the same in both languages), far over Haiku 5.5's 512-token minimum for the prompt cache. So the prefix is cached today, for five minutes after each request; the request that pays is the first one after a longer pause.
- Built in the kit, OFF by default (`AgentConfig.warmCache`): `Agent.warm(key:)`, for the moment the mic opens, sends one request with `max_tokens: 0` and the placeholder message the API reference documents, with the real request's model, tools, system text, effort and thinking, the breakpoint on the system block and no automatic caching. At most one per four minutes per prefix (a minute under the cache's five), and none within four minutes of a real request. It touches no Session; its cost joins the usage meter through `Session.Event.warmed`. A failure is reported for the log only and not retried.
- The relay accepts `max_tokens: 0` in that one shape only and counts it against the tester's caps like any request.
- Not decided: turning it on. The gain is unknown (the 1.0 s to the first event was measured on a warm cache). It is measured with the eval tool's new `--cold-gap 310` with and without `--warm`; under about 150 ms it stays off. Extra cost for a normal day is about 0.003 dollars at most.
- In code: kit 223 tests, relay 30. Nothing verified live. App side: `ios/handoff_streaming_app_side.md`, "Rung e: a warm cache".

## §93 (2026-12-10): things said in order are built in the packages, behind a flag

- From `docs/research/relations_proposal_2026-12-10.md`, on top of §57 (only ordered things are linked; joined blocks; the model is `after` only). Built in the core and the kit, OFF by default (`AgentConfig.relations`); nothing in the app. ROUTE row 20 stays outside the finished version.
- **What counts:** an order he says himself ("önce X, sonra Y", "X'ten sonra", "X bitince", and turned around, "Y'den önce X"). Not two things in one breath, not a time of day or a fixed entry ("dersten sonra"), never an order the bot works out. Order links plain things and works; a fixed entry is refused.
- **What `after` means:** order only. It sets no day and holds nothing back; a later thing can be closed or moved first. A thing has one later thing: a new one said to come after a thing that already has one goes to the end of the run, so a link changes only the thing being placed.
- **A thing in a run with no place of its own** (no day, time, deadline or measure) is shown with its run: with the nearest thing before it that has a place, else the nearest after it. Nothing is stored for that, so it follows when that thing moves, and no day is invented. A run with no place at all waits together.
- **Nothing is rewritten when another thing changes.** A closed thing is skipped when the order is read, so a run survives a middle that is done or dropped, and a reopened thing is back in its place. Closing or moving a thing of a run changes one record and needs no yes. A loop is refused; an undo that removes a thing hands on what came after it; a loaded file loses links that name nothing.
- **The bot:** sets, changes or clears the order he said at once, through an `after` field on `add` and `edit` (null clears); no new tool, no draft, no line of its own. For a thing added in the same message `after` may be its exact title, so two new things in order take one request. It never proposes an order he did not say. Its words: a thing "comes after"; never blocked, late or waiting on.
- **Decided, the sketch's open question:** a thing behind another gets no look of its own, and a run changes no row's look. A row is quiet only when it has no day, as today; what tells a later thing from a loose undated one is where it sits. The sketch made every later row quiet; a later thing he gave a day is not, because that would say something false. His eye judges on the phone.
- In code: the prompt section and the field live in files of their own (`agent_relations.txt`, `agent_relations_tools.json`), added after the rest, so the default prompt and its relay hashes are unchanged; with the flag on the version gains "+relations-2026-12-10.1+relations-tools-2026-12-10.1". Eight more hashes are published (sixteen current), every old one kept; all sixteen were checked against what the Swift code builds. Core 120 tests, kit 277 (94 scripted eval cases of 95), relay 31. The eight order cases are o01 to o08 (the r ids belong to the reminder cases); `--relations` runs every case with it on. Nothing verified live.
- Accepted for now and watched: a thing behind a work shows under the work's share on each of its days; "after A" lands at the end of A's run; the pop menu does not know a row is on today through its run.
- App side: `ios/handoff_relations_app_side.md` (the developer switch, rows joined by neighbour for variant a, eight UI tests, and what to check live before the flag goes on).

## §94 (2026-12-11): the turn must be followable (T125)

Feeling served: "I saw where each thing went." Calm, never a blur of motion.

His report from the phone: only the thinking part shows; the bot deals things out too fast to follow. Measured on the simulator at the phone's build (`ios/reports/turn_2026-12/`) and read on the frames by the lead:

- The bot's line and the card stay 1.2 to 1.5 s, for three things too.
- When the stage leaves, the home shows from its top for half a second and then jumps a whole screen down in 0.5 s: the place is lost.
- During the tour the bot shrinks to a small dot and sits ON the new piece, covering its title while it lands.
- A new piece with no day is a half-width chip inside "Bekleyenler" that looks the same as its neighbours; its glow cannot be told apart at a glance.
- Rows land 1.1 s apart; that pace is not the fault, the missing mark is.

Decided by the lead (timings are his eye's to confirm on the phone):

1. **Hold:** line and card stay 1.6 s + 0.3 s per changed thing, at most 3.2 s. A tap on the stage still ends it at once.
2. **No detour:** the home is already at the destination when the stage's blur lifts; the scroll happens under the blur. The home's top is not shown in between.
3. **The bot never covers what it places:** it stops beside the piece (trailing side, or above when there is no room), no smaller than about 60 % of its rest size; the piece grows out from the bot's side (scale 0.6 to 1 with a fade, about 350 ms) while the bot looks at it.
4. **The mark:** a just-placed piece is clearly brighter than its neighbours for the glow's time; it must be picked out in a still frame by someone who does not know which is new. The 4.2 s stays.
5. **Pace:** 1.1 s per row stays until he has seen 1 to 4.
6. **Proposal card:** the reasons sit under the question in the smaller, dimmer text style with a gap, not as one paragraph.

Reduce Motion: no travel and no growth; the piece and its mark appear in place, one after another at the same pace.

Closed (T126): by "the bar at the top" he meant the stage. Nothing new is drawn at the very top of the screen.

## §95 (2026-12-11): the props must be seen in ordinary waits (T127)

He has never seen the laptop, the coffee or the magnifier on the phone. Likely cause, to be proven by the Mac: the laptop comes out at 5.5 s, and since Haiku and the quiet end a turn's wait is about 2 s, so almost no wait reaches it. A gesture nobody sees does not exist.

Decided by the lead:
- The cloud from 0.6 s; the **laptop from 1.5 s**; the **coffee from 6 s** (built now: the laptop stays, a cup arrives beside it). The magnifier still waits for streaming.
- The answer is never held back for a prop. When the answer arrives while a prop is out or arriving, the bot puts it away as part of showing its line (about 300 ms, overlapping the line's entrance), never an abrupt cut.
- A prop that has started to come out finishes arriving in at most 400 ms, so it is never a flicker.
- Off in release until he has seen it; on in debug.
- The developer page gets a row that plays an 8 s wait with canned words, so he and the tests can see the whole sequence without waiting for a slow answer.

## §96 (2026-12-12): props in front of the bot on the stage; the beside set for the home; a longer hold; carrying while the page moves (T128)

- **On the stage the prop sits in front of the bot**, a little forward and a little diagonal, overlapping its lower edge, never clipped by the screen's edge and never over his words. Drawn first as round 7 of `sketches/bot_reactions`, through the same passes as round 6 (entrances, exits, cut at any moment, Reduce Motion pose); native after the lead has read it.
- **The beside set is kept** for the bot on the home, where it has room: it is used when the bot really does a job there and he waits (round 7 names the moments). Never as decoration at rest.
- **The hold** (replaces §94 item 1): the line and card stay 2.0 s + 0.4 s per changed thing, at most 4 s. A tap ends it at once.
- **Carrying while the page moves** (replaces §94 item 2 if the Mac's cost is modest): the bot is drawn above the page, so it can lift the piece from the card, hold it while the page travels beneath, and set it down. Then the scroll has a reason he can see. Until the cost is known, §94 item 2 stands.
- **The deadline card's morph:** the text's line break travels with the morph instead of jumping at the end.
- A more living bot at rest: ideas only, in round 7's notes; nothing built until real use begins.

## §97 (2026-12-12): round 7 approved; props also at rest (T130)

He saw round 7 playing and likes it ("Tam düzgünmüş ... Ben beğendim"). His earlier anger came from a sheet of stills that caught the in-between moments.

- **Stage:** built as drawn in round 7. Placement A (straight in front, low) is the lead's pick between the two he saw; he named neither, so B stays one constant away.
- **At rest (his word, overrides §96's "never as decoration at rest"):** on the home, when nothing is happening, the bot now and then takes out a prop for a while, from the beside set (it has room there). Calm and rare, the lead's numbers until he has seen it: the first time after about 25 s at rest, staying about 10 s, then not again for at least 90 s; the laptop most times, the coffee sometimes; put away at once when he touches the screen, speaks, or anything moves. Never during a turn, the tour, the picker or the first run. Reduce Motion: none. On in debug, off in release until he has seen it on the phone.
- **At work on the home** (§96) stays: the beside laptop while a real job runs, if the Mac's measurement finds one that takes over a second.
- The magnifier is drawn but not built; it still needs to know that the bot is reading.

**§97 addendum (T131): the diagonal, always inward.** He chose the diagonal placement (B), not A. The side is not fixed: the prop sits on the diagonal toward the screen's middle. Bot at the left (the stage): right diagonal. Bot at the right (the home's corner): left diagonal, mirrored, the bot's gaze with it. The bot never looks out of the screen. This holds for every prop, at work and at rest; on the home the mirrored diagonal placement is used where it fits, the beside set (which already sits on the inward side) where it does not.

## §98 (2026-12-12): the first run is rewritten as a script with times (T132)

The script is `docs/research/onboarding_script_2026-12-12.md` (twelve beats, about 31 s for a fast user, about 1 min 48 s for a slow one). Read by the lead and accepted as the base for a playing sketch; nothing native changes before he has seen it play.

- The run does something real before it asks for anything: after waking and one line of what the bot is, he names it in a designed plate (no hairline), the bot says the name back, the void opens into his EMPTY home, and the first thing is chosen from two buttons and placed with the bot saying where and why. The wordless show on a sample page is removed.
- A touch anywhere is answered while the bot sleeps; a ring on the bot at 5 s and a hint line at 15 s teach the touch.
- **Supersedes §63's order:** the world is chosen after the first things, over his own home, so a swipe changes something he recognises.
- **Clarifies §74:** the notification question may fall inside the first run, because the first timed thing is placed there; that is §74's own trigger. It is still never asked before a timed thing exists.
- The microphone is asked only when he first touches the bot to speak; the key step only then. Beats 1 to 10 need no model and no network.
- The name is confirmed with "Tamam" / "Değiştir" (his words: it should confirm the name).
- Needs that do not exist yet: a local placing path, the plate field, the touch ring, the half-open look, new stored steps.

## §99 (2026-12-12): the closed eye is drawn, three ways, tried in the app (T133)

He saw the study play (`sketches/bot_reactions/eyes.html`): every candidate is far better than the squeezed ellipse, which is retired. He will choose by using it.

- Built natively: **Hoşnut** (the lower lid rises, closed ∩), **Kapak** (the upper lid comes down, closed ∪) and **Kil izi** (the lid's path ending in a groove pressed into the clay). One eye path whose points move through three drawn keys; the open eye is unchanged; the catch light is covered by the lid, never switched off. Geometry and times are in the "Eyes" section of `sketches/bot_reactions/NOTES.md`.
- **Defaults, his leaning:** blinks and the squint while reading close as Hoşnut (a small affirming look); asleep and falling asleep use Kil izi. The developer page has two pickers (blink and squint; sleep), each with the three, so he can try every pairing on the phone.
- Candidate 4 (the clay lid) is dropped: at real size it equals Kapak.
- Open after use: whether every blink is Hoşnut or only some ("at intervals").

## §100 (2026-12-12): the new first run is approved and goes native (T134)

He played the sketch (`sketches/flow/first_run.html`): the concept and its logic are good; it can be tried natively; a few moments may be more striking.

- Built natively from the script (§98) and the sketch, beat for beat, with the script's hold rule.
- **Options (his word: really of use, nothing false even as a sample):** first thing "Akşam 7'de annemi ara" (kept) or "Yarın öğlen bir arkadaşına yaz"; no-day thing "Bir ara yürüyüşe çık" or "Bir ara fotoğrafları yedekle". They are placed as his real things.
- The bot's line sits beside the piece it has just placed during the run; from the notification question on it is back at the bot's corner (the lead's call; he did not answer the sketch's question).
- **More striking, with what the app already has, no new language:** the waking (the eyes from §99, the world's light touching the bot), the void opening into the home (the real moving light rising, not a gradient), and the placing (the carry, the growth, the placed glow at full strength). The lead reads films of the three before the install.
- The old first run stays in the code behind a developer switch until he has walked the new one on the phone.

**§100 addendum (kit): placing without a request.** `Session.Event.placeReady(id:, [ReadyThing], say:)` places button-chosen things with no request, key or network, through the same reducer call a turn uses, and ends in the same state: `.placing` with the added ids, one undo step, the usual reminder plan. Nothing is recorded as heard; no trace, no usage. Idempotent by id (kept in the persisted applied utterances; undo frees it). Idle only; all or nothing. A nil `say` leaves the line nil. The agent's similar-exists and consent gates are skipped on purpose: they are dialogue with the model. App side: `ios/handoff_first_run_placing.md`.
