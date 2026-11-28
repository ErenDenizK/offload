# Offload

Native iOS 26 app (SwiftUI, dark only). You speak what is in your head; the app
turns it into a calm, clear picture and holds it for you.
Promise: "Say it, forget it, I'm holding it."

Read before working: `docs/fable_brief.md`, `docs/design_brief.md`,
`docs/prototype_0.md`, `docs/decision_log.md`. How the work is organized:
`docs/work_system.md`.

## Rules that always apply

- Talk to Eren in Turkish. Code, names, comments, docs and commits are English.
- Ask Eren one question at a time and say why you ask.
- Feeling first, then utility, then technique. Before building any screen or
  motion, write down the feeling it serves. A feature is done only when it
  feels right.
- No guilt mechanics anywhere: no red "overdue", no streaks, no praise,
  no confetti, no exclamation marks in app copy.
- Fake data only in prototypes. Never commit secrets, API keys, voice samples
  or real personal tasks. The repo may become public.
- Ask Eren before installing anything external (non-Apple package, skill,
  plugin, MCP server), before spending money, and before creating accounts.
- When a decision is made, record it in `docs/decision_log.md`.
- Follow the round protocol and budget rules in `docs/work_system.md`
  (at most four Opus runs at once). Decisions that are Eren's wait in
  `docs/OPEN_FOR_EREN.md`; ask one at a time.
- Commits credit both: end messages with
  `Co-Authored-By: ErenDenizK <ErenDenizK@users.noreply.github.com>` next
  to the assistant's line. Pull requests at big steps; no version numbers.
- References are single hints, never a starting point. Do not borrow a
  reference's palette, type or layout. The visual language comes from the
  feelings in `docs/design_brief.md`.
- Long unbroken messages from Eren are dictated (speech-to-text, with
  mis-heard words); messages with paragraphs are typed. Read for meaning, and keep `docs/eren/LEDGER.md` current: nothing he says
  may end without a trace.
- Archive every long dictation from Eren verbatim in `docs/eren/` and re-read
  it against the decision log before starting the next round.
- Every sketch artifact includes a notes view in Turkish: what is tried, what
  works and what does not, the lead's own ideas, and one question for Eren.

## Engineering habits

- Think before coding: state assumptions, name the tradeoff, ask if unclear.
- Simplicity first: the least code that solves the problem. Nothing speculative.
- Surgical changes: touch only what the task needs. Match the existing style.
- Goal-driven: define how you will verify the result, then loop until it holds.

## Layout

- `docs/` — briefs, decision log, research notes, ADRs, references.
- `sketches/` — browser sketches. Throwaway design studies, never product code.
  Each sketch is one self-contained HTML file with a short rationale page.
- `ios/` — the SwiftUI app and prototypes (not created yet).
