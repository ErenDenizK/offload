#!/usr/bin/env bash
# Exercises every refusal and every way through of the kit in a throwaway repository.
# Prints PASS or FAIL per case; exits non-zero if any case fails.

kit=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
repo="$work/repo"
failed=0

result() { # result <0 if the case holds> <name>
  if [ "$1" -eq 0 ]; then echo "PASS  $2"
  else echo "FAIL  $2"; failed=1; printf '%s\n' "$out" | sed 's/^/        /'; fi
}
run() { out=$("$@" 2>&1); rc=$?; }
has() { printf '%s\n' "$out" | grep -qF -- "$1"; }
refused() { [ "$rc" -ne 0 ]; }
passed() { [ "$rc" -eq 0 ]; }
change() { echo "$RANDOM" >> "$1"; git add "$1"; }
commit() { git commit -q -m "$1"; }
clean() { git reset -q --hard; git clean -qfd; }

mkdir -p "$repo" && cd "$repo" || exit 1
git init -q
git config user.name Test; git config user.email test@example.invalid
git config commit.gpgsign false; git config tag.gpgsign false
mkdir -p .claude docs/owner app
cp -R "$kit/tools" .
cp "$kit/.claude/settings.json" .claude/
printf '# Ledger\n' > docs/owner/LEDGER.md
printf '# On the phone\n' > docs/ON_PHONE.md
printf 'line\n' > app/main.txt

run tools/setup.sh;  result $(passed && has "core.hooksPath = tools/hooks"; echo $?) "setup: sets the hooks path"
run tools/setup.sh;  result $(passed && [ "$(git config core.hooksPath)" = tools/hooks ]; echo $?) "setup: runs again without harm"

# 1. commit-msg: Visible line
git add -A
run commit "Install the kit";                  result $(refused && has "Visible:"; echo $?) "commit-msg: refuses a message with no Visible line"
run commit "Install the kit

Visible: none";                                result $(passed; echo $?) "commit-msg: accepts Visible: none"
change app/main.txt
run commit "Change text

Visible: The greeting on the first screen is shorter";  result $(passed; echo $?) "commit-msg: accepts a Visible line"
change app/main.txt
run commit "Change text

Visible:";                                     result $(refused; echo $?) "commit-msg: refuses an empty Visible line"
clean
printf 'Merge branch '\''main'\'' of origin\n' > "$work/merge_msg"
run tools/hooks/commit-msg "$work/merge_msg";  result $(passed; echo $?) "commit-msg: lets a merge made by git pull through"

# 2. commit-msg: Observed line on feel paths
printf 'app/gestures/*\n' >> tools/feel_paths.txt
git add tools/feel_paths.txt; commit "List feel paths

Visible: none"
mkdir -p app/gestures; change app/gestures/drag.txt
run commit "Tune drag

Visible: Dragging a card follows the finger";  result $(refused && has "Observed:"; echo $?) "commit-msg: refuses a felt change with no Observed line"
run commit "Tune drag

Visible: Dragging a card follows the finger
Observed: not yet";                            result $(refused && has "reason"; echo $?) "commit-msg: refuses Observed: not yet without a reason"
run commit "Tune drag

Visible: Dragging a card follows the finger
Observed: screen recording 2026-12-01, card lags 3 frames (T4)";  result $(passed && ! has "Warning"; echo $?) "commit-msg: accepts a felt change with Observed"
change app/gestures/drag.txt
run commit "Tune drag again

Visible: Dragging a card stops where the finger stops
Observed: not yet, the phone is with him today";  result $(passed && has "Warning"; echo $?) "commit-msg: accepts Observed: not yet, <reason> and warns"
change app/main.txt
run commit "Plain change

Visible: none";                                result $(passed; echo $?) "commit-msg: no Observed needed outside feel paths"

# 3a. pre-commit: record files shrinking
seq 1 30 > docs/decision_log.md; git add -A; commit "Decisions

Visible: none"
printf 'short\n' > docs/decision_log.md; git add docs/decision_log.md
run commit "Cut log

Visible: none";                                result $(refused && has "Rewritten on"; echo $?) "pre-commit: refuses a record cut to under a third"
printf 'short\nRewritten on 2026-12-06: merged into one summary\n' > docs/decision_log.md; git add docs/decision_log.md
run commit "Rewrite log

Visible: none";                                result $(passed; echo $?) "pre-commit: accepts a cut with a new Rewritten on line"
seq 1 30 >> docs/decision_log.md; git add -A; commit "Grow log

Visible: none"
printf 'Rewritten on 2026-12-06: merged into one summary\n' > docs/decision_log.md; git add docs/decision_log.md
run commit "Cut again

Visible: none";                                result $(refused; echo $?) "pre-commit: an old Rewritten on line does not excuse a new cut"
clean
seq 1 12 > docs/decision_log.md; git add -A
run commit "Shrink by half

Visible: none";                                result $(passed; echo $?) "pre-commit: a record may shrink by less than two thirds"

# 3b. pre-commit: secrets (built at run time so this file holds none)
for s in "sk-""ant-api03-abcdefghijklmnopqrstuvwxyz0123" "sk-""abcdefghijklmnopqrstuvwxyz" \
         "ghp_""abcdefghijklmnopqrstuvwxyz0123456789" "AKIA""ABCDEFGHIJKLMNOP" \
         "-----BEGIN RSA ""PRIVATE KEY-----" "API_KEY=""q8Zr4tYp2LmN7vXc"; do
  printf 'ok line\nvalue %s\n' "$s" > app/config.txt; git add app/config.txt
  run commit "Config

Visible: none"
  result $(refused && has "app/config.txt line 2" && ! has "$s"; echo $?) "pre-commit: refuses ${s:0:6}... and names file and line, not the text"
done
clean
printf 'API_KEY=<your key>\nOPENAI_API_KEY=your-key-here\nnote: keys start with sk-ant-\n' > app/config.txt; git add app/config.txt
run commit "Config template

Visible: none";                                result $(passed; echo $?) "pre-commit: accepts placeholders and a bare key prefix"

# 3b2. pre-commit: sk- inside ordinary words is not a key; a real key shape is (built by concatenation)
printf 'See the task-list and risk-assessment-of-the-desk-organiser-module and disk-usage-monitoring-report\n' > app/notes.txt; git add app/notes.txt
run commit "Notes

Visible: none";                                result $(passed; echo $?) "pre-commit: task-list, risk-..., desk-... are not keys"
fake="sk-""ant-""$(printf 'x%.0s' $(seq 1 40))"
printf 'token = %s\n' "$fake" > app/notes.txt; git add app/notes.txt
run commit "Notes

Visible: none";                                result $(refused && has "app/notes.txt line 1" && ! has "$fake"; echo $?) "pre-commit: refuses sk-ant- plus 40 characters"
clean

# 3c. pre-commit: date-times in records
future=$(date -r $(( $(date +%s) + 7200 )) '+%Y-%m-%d %H:%M' 2>/dev/null || date -d '+2 hours' '+%Y-%m-%d %H:%M')
past=$(date -r $(( $(date +%s) - 7200 )) '+%Y-%m-%d %H:%M' 2>/dev/null || date -d '-2 hours' '+%Y-%m-%d %H:%M')
printf '## T2 (%s): later\n' "$future" >> docs/owner/LEDGER.md; git add docs/owner/LEDGER.md
run commit "Ledger

Visible: none";                                result $(refused && has "has not happened yet"; echo $?) "pre-commit: refuses a future date-time in a record"
clean
printf '## T2 (%s): earlier\n' "$past" >> docs/owner/LEDGER.md; git add docs/owner/LEDGER.md
run commit "Ledger

Visible: none";                                result $(passed; echo $?) "pre-commit: accepts a past date-time in a record"
printf 'Deadline %s\n' "$future" >> app/main.txt; git add app/main.txt
run commit "Not a record

Visible: none";                                result $(passed; echo $?) "pre-commit: ignores future date-times outside records"

# 4. install gate
echo dirty > app/untracked.txt
run tools/install_gate.sh;                     result $(refused && has "working tree"; echo $?) "install gate: refuses a dirty tree"
rm app/untracked.txt
run tools/install_gate.sh;                     result $(passed && has "1. The greeting on the first screen is shorter" && has "not yet observed on the device: 1" && ! has "none"; echo $?) "install gate: first run lists Visible lines numbered and counts Observed: not yet"
[ -z "$(git tag -l 'phone/*')" ];              result $? "install gate: no tag without --installed"
run tools/install_gate.sh --installed;         result $(passed && [ "$(git tag -l 'phone/*')" = phone/1 ] && grep -q "| 1. The greeting" docs/ON_PHONE.md; echo $?) "install gate: --installed tags phone/1 and adds the row"
git add -A; commit "Record install

Visible: none"
run tools/install_gate.sh;                     result $(refused && has "do not install to prove activity"; echo $?) "install gate: refuses when he would see nothing"
run tools/install_gate.sh --anyway;            result $(refused; echo $?) "install gate: --anyway needs a reason"
run tools/install_gate.sh --installed --anyway "build expired on the phone"
result $(passed && [ -n "$(git tag -l phone/2)" ] && grep -q "installed anyway: build expired" docs/ON_PHONE.md; echo $?) "install gate: --anyway with a reason installs and writes the reason"
git add -A; commit "Record install

Visible: none"
change app/main.txt; commit "Text

Visible: The list | the card"
run tools/install_gate.sh;                     result $(passed && has "1. The list | the card" && ! has "The greeting"; echo $?) "install gate: lists only commits since the last phone tag"

# 5. UserPromptSubmit archive hook
export CLAUDE_PROJECT_DIR="$repo"
day=$(date '+%Y-%m-%d')
inbox="$repo/.git/owner_inbox"
feed() { printf '%s' "$2" > "$work/input.json"; out=$("$1" < "$work/input.json" 2>&1); rc=$?; }
feed tools/hooks/archive_message.sh '{"hook_event_name": "UserPromptSubmit", "prompt": "Kartlar \u00e7ok h\u0131zl\u0131 kay\u0131yor\nikinci sat\u0131r"}'
result $(passed && [ -z "$out" ] && grep -q '^## M1 at ' "$inbox/$day.md" && grep -q 'ikinci satır' "$inbox/$day.md"; echo $?) "archive: appends the message verbatim as M1 (inside .git), prints nothing"
[ ! -e docs/owner/inbox ] && [ -z "$(git status --porcelain)" ]; result $? "archive: by default writes to no tracked path"
feed tools/hooks/archive_message.sh '{"prompt": "/clear"}'
result $(passed && [ -z "$out" ] && [ "$(cat "$inbox/.count")" = 1 ]; echo $?) "archive: skips a command"
feed tools/hooks/archive_message.sh '{"prompt": "  "}'
result $(passed && [ -z "$out" ] && [ "$(cat "$inbox/.count")" = 1 ]; echo $?) "archive: skips an empty message"
feed tools/hooks/archive_message.sh 'not json'
result $(passed && [ -z "$out" ]; echo $?) "archive: exits 0 silently on broken input"
feed tools/hooks/archive_message.sh '{"prompt": "second"}'
result $(passed && [ "$(cat "$inbox/.count")" = 2 ] && grep -q '^## M2 at ' "$inbox/$day.md"; echo $?) "archive: counts on to M2"

# 6. Stop hook
stop() { feed tools/hooks/stop_check.sh "{\"hook_event_name\": \"Stop\", \"stop_hook_active\": $1}"; }
printf '\n## scratch\n' >> docs/owner/LEDGER.md
stop false;                                result $(refused && [ "$rc" -eq 2 ] && has "not committed" && has "M2"; echo $?) "stop: blocks with an uncommitted record file and an untraced message"
stop true;                                 result $(passed; echo $?) "stop: allows the stop when stop_hook_active is true"
git add -A; commit "Inbox

Visible: none"
stop false;                                result $(refused && [ "$rc" -eq 2 ] && has "M2" && ! has "not committed"; echo $?) "stop: blocks while the newest message is not in the ledger"
printf '\n## M1, M2 (%s)\nM2: nothing to act on\n' "$past" >> docs/owner/LEDGER.md
stop false;                                result $(refused && has "not committed" && ! has "M2 (the inbox"; echo $?) "stop: a traced message no longer blocks"
git add -A; commit "Trace M1 M2

Visible: none"
stop false;                                result $(passed; echo $?) "stop: allows the stop when all is committed and traced"
echo more >> app/main.txt; echo new > app/scratch.txt
stop false;                                result $(passed; echo $?) "stop: a turn with no record changes is not stopped (edited and untracked non-record files)"
clean
printf '\n## M12\n' >> docs/owner/LEDGER.md; git add -A; commit "Other id

Visible: none"
echo 1 > "$inbox/.count"
stop false;                                result $(passed; echo $?) "stop: M1 is found in the ledger"
echo 3 > "$inbox/.count"
printf '\n## M30\n' >> docs/owner/LEDGER.md; git add -A; commit "Other id

Visible: none"
stop false;                                result $(refused && has "M3"; echo $?) "stop: M30 in the ledger does not count as M3"

# 7. Opt-in: only the owner's marker moves the archive into the tracked tree
mkdir -p docs/owner; : > docs/owner/PRIVATE_REPO
feed tools/hooks/archive_message.sh '{"prompt": "private repo message"}'
result $(passed && grep -q 'private repo message' "docs/owner/inbox/$day.md"; echo $?) "archive: with docs/owner/PRIVATE_REPO the inbox is docs/owner/inbox"

echo
if [ "$failed" -eq 0 ]; then echo "All cases passed."; else echo "Some cases failed."; fi
exit "$failed"
