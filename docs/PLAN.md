# Plan for the next hours (written 2026-11-29, before compaction)

Eren is away and will review everything together on return. Execute in
order, without asking him anything. Each step ends with: verify, publish
where it applies, add to `docs/JOURNEY.md`, log in `docs/runs.csv`,
update `docs/STATE.md`, commit and push.

Standing rules (details in `docs/work_system.md`):
- Read `docs/eren/POOL.md` and `docs/eren/EYE.md` before briefing anyone.
- One writer at a time on `sketches/iskelet/` (maker a3be4f89ea2608ab7,
  resume it, never re-brief from zero). At most two Opus at once.
- Nothing is hidden from Eren: all options shown, in three visible tiers
  ("önce buna bak", "benzeri", "muhtemelen değil"). Questions only when
  the answer changes the build; one per page.
- Before publishing a file the lead did not write: read it fully.
- Never guess an artifact URL; copy it from the publish result.
- The artifact webhook limit (10) is reached: new pages are not watched.
- No PR (there is no `main`; question still open). No installs.

## Running now
A. Core pass 5 (iskelet maker): the one skin "Kil" (Erik ve kayısı,
   Rafine marks, calendar leaf, sea-floor light on surface 6), groups by
   rule 1+4 with morphs and keyed patching, work = share in front
   opening to the week graph, deadlines = Sıra strip + blurred overview,
   one animation language. → `reports/core_pass5.md`, `.shots/core_pass5.jpg`.
B. Bot study (maker a2b03f2d6ea8fc5b3) → `sketches/bot/`.
C. Sonnet auditor (a77889dec0a51e7c6) → POOL.md through dictation 19 and
   `docs/eren/GAPS.md` (what he asked that is built / in study / not
   started / lost).

## Steps
1. **Core pass 5 returns.** Read the report and the sheet; run
   `python3 build.py` and `node shoot.js`; publish
   `sketches/iskelet/dist/index.html` (same path, same link).
2. **GAPS returns.** Read "The ten biggest gaps". Anything Lost goes into
   the ledger and the pool at once. Order the gaps into steps 4–6 below;
   whatever does not fit goes to a "Later" list at the end of this file.
3. **Bot study returns.** Review the sheet, read the file, publish.
4. **Core pass 6: bring the studies in** (same iskelet maker):
   - the bot: behaviour layers, reactions, activities and the situation
     table from `sketches/bot/` on the existing rig; customization
     controls in the shell's tool strip; Kil's bot as default;
   - the day line: collapsed sentence line and the morph into the
     vertical schedule (`sketches/material3/`, design A, B as option);
   - the highlight: A by default, B and E switchable from the tool strip
     until Eren answers;
   - the pile "Dengeli üçlü"; no chevrons anywhere.
5. **QA sweep (Sonnet)** of the new skeleton, aimed at motion: every
   open/close/morph interrupted at three points, rapid taps, scroll
   during motion, 360/390/430 widths, reduced motion, full and light
   day, 0/1/8 deadlines, groups of 2/4/9/12. → `sketches/iskelet/QA2.md`.
6. **Core pass 7: filing down** (same maker): QA2 blockers and majors;
   fluidity (per-frame logs for any jump or stall); the interrupt suite
   extended to every new motion. Optionally one Opus critic pass against
   EYE.md, blocking items only, then the same maker fixes (max two passes).
7. **Bookkeeping (Sonnet):** rebuild POOL.md through the newest
   dictation; fix the stale ledger rows it lists; add ledger rows for
   dictations 7–9 (they exist only in the archive and DL §28–§30).
8. **The review hub** (the lead writes it): `sketches/review/index.html`,
   one page for Eren's batch review: for each item what it is, the link,
   "neye bak" in one line, and its question if it has one; newest first;
   the skeleton on top; then GAPS in ten lines; then what the lead
   decided without asking (DL §38) so he can overrule. Publish it and
   give him that single link.
9. **Report to Eren** in Turkish, short: what was done, what is weak,
   the hub link, token total for the day.

## When idle (from dictation 20)
Look in POOL.md "Open / waiting" and GAPS.md for the next thing that
needs no decision from him; otherwise polish motion edge cases in the
skeleton; otherwise assess the day's work and improve `work_system.md`.

## Waiting for Eren (do not block on these)
- Highlight A / B / E (https://claude.ai/artifact/3KJeHccENPnU17tNYtqtK1).
- May the lead create `main` for pull requests.
- OPEN_FOR_EREN items 12–18 (explain with pictures on the hub).
- How the clay texture should "feel a bit different" (he said he would
  return to it).

## Later
(filled from GAPS.md)
