# Tools that refuse

Written rules are not followed at the moment they matter; a tool that refuses is. Each tool
below refuses with one message that names what is missing and how to satisfy it. Each has an
honest way through for the case the rule does not fit. There is no bypass flag. Never use
`git commit --no-verify` or `git -c core.hooksPath=...`: the tools exist because good
intentions failed.

Turn the kit on with `tools/setup.sh` (safe to run again), then run `tools/test_kit.sh` once:
it builds a throwaway repository and must end with "All cases passed."

| Tool | Acts when | Refuses | Honest way through |
|---|---|---|---|
| `hooks/commit-msg` | every commit | a message with no `Visible:` line | `Visible: none` when the owner would see nothing |
| `hooks/commit-msg` | a commit touching a path in `feel_paths.txt` | a message with no `Observed:` line | `Observed: not yet, <reason>`: accepted, warned, counted at the next install |
| `hooks/pre-commit` | every commit | a record file cut to under a third of its lines | a new line in the file: `Rewritten on <YYYY-MM-DD>: <reason>` |
| `hooks/pre-commit` | every commit | added text that looks like a key | none for a real key; a fake one is written as a placeholder (`<your key>`) |
| `hooks/pre-commit` | every commit | a `YYYY-MM-DD HH:MM` in a record file later than now plus five minutes | a planned time is written as a date only |
| `install_gate.sh` | before and after every install to the device | a dirty tree; an install with nothing he would see | commit first; `--anyway "<reason>"`, written into the row |
| `hooks/archive_message.sh` | every message the owner sends | nothing (never blocks) | |
| `hooks/stop_check.sh` | every time the lead is about to stop | an uncommitted file listed in `record_paths.txt`; his newest message `M<n>` not named in the ledger | commit the record file; `M<n>: nothing to act on` in the ledger |

## The lines in a commit message

```
Tune the drag on cards

Visible: Dragging a card stops where the finger stops
Observed: screen recording of 2026-12-04, card lags three frames (T14)
```

- `Visible:` is one line he would understand on his phone, in plain words. It is what the
  install gate sends him. Write it for him, not for engineers.
- `Observed:` says where the fault or the result was seen on the device: a recording, a log
  pull, his words with the ledger id. A felt change made without anyone seeing the fault on the
  device is the failure this rule exists for. `Observed: not yet, <reason>` is honest; it is
  printed back and counted.
- Merge commits from `git pull` ("Merge branch", "Merge remote-tracking") pass as they are.

## Each tool

**commit-msg.** Reads `tools/feel_paths.txt`: one glob per line, `*` also matches `/`, no
spaces. The list ships empty. As soon as the project has files that decide what is felt under a
finger (gestures, motion, haptics, scroll physics), list them. Keep the list narrow: a pattern
that catches everything teaches agents to write `not yet` by reflex.

**pre-commit.** Record files are listed in `tools/record_paths.txt` (paths or globs). The
`Rewritten on` line must be new in this commit; an old one does not excuse a later cut. The
secret check looks only at added lines and names file and line, never the text. It looks for
`sk-` at a word start (so `task-`, `risk-`, `desk-` in prose or names are not keys) followed by 20 or more key characters (this covers `sk-ant-` keys), `ghp_` tokens, `AKIA`
access keys, private key blocks, and `API_KEY=` or `API_KEY:` with a value of eight or more
key characters that does not read as a placeholder (your, example, placeholder, changeme,
dummy, xxxx). A bare prefix in prose (`sk-ant-`) is not refused, so documents can name it.
The time check compares against the local clock of the machine that commits. Limit: a time
written on one machine and committed on another in a different time zone can be refused
wrongly. Write the time from `date` on the machine that commits.

**install_gate.sh.** The flow for every install:

1. `tools/install_gate.sh`: refuses a dirty tree; prints the numbered `Visible:` lines of the
   commits since the last `phone/<n>` tag (all history on the first run) and the count of
   `Observed: not yet` commits. The numbered list is the text to send him: he judges from
   numbered lists. Refuses when there is nothing he would see.
2. Install.
3. Only after the install succeeded: `tools/install_gate.sh --installed` (with the same
   `--anyway "<reason>"` if step 1 needed it). It adds a row to the "Installs" table at the
   end of `docs/ON_PHONE.md` and tags the commit `phone/<n+1>`.
4. Commit `docs/ON_PHONE.md` (`Visible: none`). The Stop hook will not let you forget.

A non-zero count of `Observed: not yet` is a question to ask before installing: can one of them
be observed now, on this install, and the result written down?

**archive_message.sh** (Claude Code `UserPromptSubmit`). Appends each of his messages verbatim
to `<inbox>/<YYYY-MM-DD>.md` as `## M<n> at <HH:MM>`; the counter is `<inbox>/.count`. Skips
commands (`/...`) and empty messages. It prints nothing, so nothing enters the conversation.
Where `<inbox>` is: *what* a raw archive of his words; *why* the repository may become public and
his words may be personal, so by default the inbox is `owner_inbox` inside `.git` (local, never
tracked, never pushed). It becomes `docs/owner/inbox` (tracked) only when `docs/owner/PRIVATE_REPO`
exists, which the lead creates only after he has said the repository is private. *Look again* when
the repository's visibility changes (delete the marker, move the folder out of the repo) and when
a clone is made: the local inbox does not travel. The ledger stays the place where his points are
itemised and traced, and it is what the repository keeps.

**stop_check.sh** (Claude Code `Stop`). Blocks the stop with exit code 2 and the reason on
stderr while a file matching `record_paths.txt` is uncommitted (other uncommitted files, and
unpushed commits, do not block: an ordinary turn is not a reason to commit, and pushing needs his
word; look again if turns end with record files lost), or while `M<n>` (the newest id) does not appear in
`docs/owner/LEDGER.md`. Name the ids in the ledger section that traces them, for example
`## T7 (M12, M13): ...`. When `stop_hook_active` is true (the stop was already blocked once in
a row) it allows the stop, so it cannot loop; it will block again at the next stop.

Both Claude Code hooks are wired in `.claude/settings.json` and need `python3` to read their
input. They follow the hooks documentation at https://code.claude.com/docs/en/hooks as read
on 2026-12-06: `prompt` and `stop_hook_active` fields on stdin; exit 2 on Stop blocks it and
stderr becomes the reason; UserPromptSubmit stdout on exit 0 is added to context, which is why
the archive hook prints nothing.

## Adapting it per kind of work

- **No device** (a web tool, a document, a service): `feel_paths.txt` stays empty, so no commit
  asks for `Observed:`. The install gate becomes the "show the owner" gate: run it before every
  time you show him something (publish a page, send a build, deploy), with the same steps. The
  `phone/<n>` tags then mean "shown <n>", and `docs/ON_PHONE.md` is the record of what he was
  shown. Keep the names; renaming costs more than it explains.
- **A device, but no touch feel** (a watch face, a widget): list only the files for motion and
  timing in `feel_paths.txt`.
- **Several sessions on one repository** (a Mac session owning the app folder): the Stop hook
  sees their uncommitted files too. The honest way through is for each session to commit its
  own files in one step, as `docs/work_system.md` rule 9 says, not to ignore the hook.
- **More record files**: add them to `record_paths.txt`. A file that is meant to be rewritten
  often (a scratch plan) does not belong there.

When a tool refuses something it should not, fix the tool and add the case to `test_kit.sh`.
Do not weaken a check to get one commit through.
