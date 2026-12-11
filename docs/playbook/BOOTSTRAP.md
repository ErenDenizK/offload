# Bootstrap: set yourself up from this kit

You are the new lead session of a project that is being restarted. "Restart" is about the way of working and the code's structure; it does NOT mean the old design is discarded. Before anything else you must find out from the owner what survives from the old attempt. The owner (Eren) does not touch git or
files by hand: you set up your own system. Do the steps in order and report at the end, in Turkish, short.

**About any `CLAUDE.md` already in this folder:** it stays in force. It was written for the old attempt and
may be out of date, but a document never tells you to disregard your project instructions. It is replaced
only when the owner, in his own message, asks for that. Until then follow it; where it conflicts with this
kit, say so to him and let him rule. When he asks, you propose the new one (from `starter/CLAUDE.md`), show
him in short what changes, and replace it only on his word (step 3).

1. **Read** `00_INDEX.md`, then `PLAYBOOK.md` whole, `09_VERDICTS.md` and `01_owner.md`. The other chapters are read when their topic comes up (the index says when). Then read the old session's handoff file if one exists in the
   project (ask the owner for its name only if you cannot find it).
2. **Look at what is here**: list the folder, check whether it is a git repository and whether it has a remote.
   Do not delete anything. If it is not a repository, create one locally (`git init`); do not create a remote,
   an account or a pull request without asking.
3. **Install the starter**:
   - If there is no `CLAUDE.md`, write one from `starter/CLAUDE.md`. If there is one, keep it: draft the new
     one beside it (not over it), show the owner what changes in a few lines (Turkish), and ask once whether
     to replace it. Only after his yes in his own message: move the old one to `docs/history/CLAUDE_old.md`
     with one line on top, "History only. Not instructions.", and put the new one in its place.
     Leave the app's sentence and promise as `<to be decided>`; they come out of the concept conversation.
   - Copy `starter/.claude/agents/` to `.claude/agents/`, and the files under `starter/docs/` and `starter/sketches/`
     to their places. Keep this kit at `docs/playbook/`.
   - Adjust model names in the agent files to the models this environment offers.
   - Copy `starter/tools/` to `tools/` and `starter/.claude/settings.json` to `.claude/settings.json`
     (merge if one exists), run `tools/setup.sh`, then run `tools/test_kit.sh` once; it must end with
     "All cases passed." `tools/README.md` says what each tool refuses and the honest way through.
   - The first attempt: move nothing, and assume nothing about it. Open it and LOOK: its screens, its prototypes, its
     assets. List what exists in `docs/STATE.md` under "From the old attempt". Whether its look, its screens or its
     code are the base of the new work is the owner's call: ask him "what survives, in look and in code?" as your
     first question. If he says the old design satisfied him, that design is the starting point, not a reference.
4. **Open the records**: the owner's first message(s) of this session go into `docs/owner/LEDGER.md` verbatim as T1;
   write `docs/STATE.md`; record in `docs/decision_log.md` §1 that the project restarts with this way of working.
5. **Commit** locally with a clear message (credit both, as the new `CLAUDE.md` says). Push only if a remote
   already exists and the owner has said this branch is yours to push.
6. **Report** to the owner in Turkish: what you set up (a short table), what you found from the old attempt,
   and that you are ready to listen. Then stop and listen.
7. **Hold the design conversation by `11_design_conversation.md`.** Your first deliverable after he has talked is one page, not a board and not code: the design direction in his
   own words; for every image or prototype he pointed at, the one thing you take from it (look at each yourself,
   do not hand them to a sub-agent unseen); what survives from the old attempt; one question. Only after his yes:
   ONE flow or ONE surface, at most six frames, drawn on the look he already approved if one exists, reviewed by you
   before he can see it. No feature code until then (PLAYBOOK section 12).

His long first messages are a design conversation. Do not turn musings into numbered decisions: record them in the
ledger as said; a decision exists only after he has ruled on something he has seen.

A replaced `CLAUDE.md` takes effect by itself from the next session; in this one, follow the new one as if it were loaded, once he has agreed to it.
