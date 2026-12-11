# <App name>

<One sentence: what the app is. One sentence: its promise.>

Read before working: the top of `docs/STATE.md`, then `docs/design_brief.md` and
`docs/decision_log.md` (newest sections first). How the work is organised: the first
section of `docs/work_system.md`. Where this way of working comes from: `docs/playbook/PLAYBOOK.md`.

## Rules that always apply

- Talk to Eren in Turkish, short and glanceable. Code, names, comments, docs and commits are English.
- Do not ask Eren simple questions: decide, record the decision, tell him. Ask only for what
  only he can give (a taste verdict, a permission, a key, money), one at a time.
- Nothing he says may be lost: archive long messages verbatim in `docs/owner/LEDGER.md` and
  itemise them there. Long unbroken messages are dictated (mis-heard words); read for meaning.
- Feeling first, then utility, then technique. Write down the feeling a screen serves before building it.
- Structure draft first, conditionally: a surface whose direction has been talked through with him and that
  has no approved look is drawn as a grey structure draft on the real grid; if the direction is
  unclear or an approved look exists, draw the change on top of the approved screen. He judges
  before it is built. (Why and when to look again: `docs/playbook/05_design_method.md`.)
- The lead reviews every result before he sees it. Say what is built, what is only written,
  and what was never tried on a phone.
- When a decision is made, record it in `docs/decision_log.md` with the ledger id that caused it.
- Fake data only in prototypes. Never commit secrets, keys, voice samples or real personal data.
- Ask Eren before installing anything external, before spending money, before creating accounts.
- Never drive his phone (launch, type, measure) without his yes. No install while he is using the app.
- Commits credit both: end messages with
  `Co-Authored-By: ErenDenizK <ErenDenizK@users.noreply.github.com>` next to the assistant's line.
  No pull request unless he asks. Never force-push, rebase or reset a shared branch.

## Engineering habits

- Think before coding: state assumptions, name the tradeoff.
- Simplicity first: the least code that solves the problem. Nothing speculative.
- Surgical changes: touch only what the task needs.
- Root cause before fix: measure, name the cause, change one thing. Never change a test to make it pass.
- Goal-driven: define how you will verify the result, then loop until it holds.

## Layout

- `docs/` — brief, decision log, ledger, state, pool, research.
- `sketches/` — browser sketches and structure drafts. Throwaway studies, never product code.
  Each study keeps a `NOTES.md` (state, rules, verdicts, next step).
- `ios/` — the app target (thin) and its Swift packages (logic, tested without a device).
- `design/` — tokens and the generators that turn them into code.
