# How we work

**This section is the rule.** Change it only when something measured says it should, and write why.

1. **Phone first.** Anything Eren reports from the phone goes before any design study.
2. **At most two design studies are open for his verdict at any time.**
3. **No new round on a study until he has ruled on the last round.** His silence is not a verdict.
4. **Fresh agents, not resumed ones.** Each study keeps `NOTES.md`; a new round is a fresh agent that reads it.
5. **One brief, one deliverable.** A brief states the goal, what is ruled out, what to read, the output path,
   how to verify, and the report size (under 150 words; the long report goes to a file).
6. **Cheap by default.** A cheap model for audits, records, research notes and mechanical edits;
   the strong model for design making and judgment code. Records upkeep once per working day.
7. **Batches, not drips.** Changes are grouped; one install per batch; after it, one line per item:
   "on the phone since <commit>" or "not yet".
8. **The lead speaks to Eren when** something reached his phone, something needs him, or he asked.
   Short: a table of what changed, what is not there yet, what he must do.
9. **Git hygiene.** Agents work in their own worktree, or one at a time in the main checkout staging only
   their own files. Stage and commit in one step. Nothing that does not build is pushed.
10. **Structure before build, conditionally.** A grey structure draft only for a surface whose direction has been talked through with him and that has no approved look; otherwise draw the change on top of the approved screen. Then the build. Prove a look with one still before anything moves. (`docs/playbook/05_design_method.md`.)
11. **Nothing he says is lost.** Verbatim in the ledger, itemised, every open item with exactly one home.
12. **Product steps over small tests.** A verification run happens only when the next step depends on it.

13. **Built, seen, settled.** Every item carries three states; "installed" is never reported as "tested".
14. **A spoken "fine" is provisional** until he has used the thing. Build it reversible, behind a switch.
15. **Restate before building.** A central concept or a spatial instruction is restated in one line (or a small drawing) and confirmed; when he names an earlier artefact as the reference, open it first.
16. **Change the medium, not the variant.** Three rounds without convergence, or one failed procedural round on natural imagery, means a different tool (an asset, a photograph, a device test).
17. **Every message between sessions is logged** in `docs/SESSION_MESSAGES.md`; what this project learns about method goes to `docs/METHOD_NOTES.md` the same day.
18. **The lead audits itself on day two and then weekly:** what is open at once, tokens per agent, stale files, items without a home.

## One source for each thing

| Question | The one file |
|---|---|
| What did Eren say, and where did each point go? | `docs/owner/LEDGER.md` |
| What was decided? | `docs/decision_log.md` |
| What is open? | `docs/POOL.md` |
| Where does the project stand (cold start)? | `docs/STATE.md`, top section |
| What is on the phone, item by item? | `docs/ON_PHONE.md` |
| Per study: state, rules, verdicts, next | `sketches/<study>/NOTES.md` |
| His taste, written as tests | `docs/owner/EYE.md` |
| What sessions told each other | `docs/SESSION_MESSAGES.md` |
| What we learned about method | `docs/METHOD_NOTES.md` |
