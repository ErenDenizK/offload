#!/usr/bin/env bash
# Claude Code Stop hook. Blocks the stop (exit 2, reason on stderr) while a RECORD file
# (tools/record_paths.txt) is uncommitted, or while the owner's newest message (M<n> in the
# inbox .count, see archive_message.sh) is not named in docs/owner/LEDGER.md. Other
# uncommitted files do not block: an ordinary turn is not a reason to commit. Unpushed
# commits are not checked: pushing needs the owner's word (CLAUDE.md).
# A stop that a stop hook already blocked once (stop_hook_active true) is allowed, so this
# cannot loop.

active=$(python3 -c 'import sys, json; print(str(json.load(sys.stdin).get("stop_hook_active", False)).lower())' 2>/dev/null)
[ "$active" = "true" ] && exit 0

top="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null)}"
cd "$top" 2>/dev/null && git rev-parse --git-dir >/dev/null 2>&1 || exit 0

reasons=""
dirty=""
if [ -f tools/record_paths.txt ]; then
  set -f  # patterns are matched by case, never expanded against files
  patterns=$(sed -e 's/#.*//' -e '/^[[:space:]]*$/d' tools/record_paths.txt)
  status=$(git status --porcelain --untracked-files=all)
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    path="${line:3}"; path="${path##* -> }"
    for p in $patterns; do
      case "$path" in $p) dirty="$dirty$line
"; break ;; esac
    done
  done <<< "$status"
  set +f
  dirty=$(printf '%s' "$dirty" | head -n 5)
fi
if [ -n "$dirty" ]; then
  reasons="$reasons
- Record files are not committed:
$dirty
  Commit them (with a Visible: line)."
fi

if [ -f docs/owner/PRIVATE_REPO ]; then inbox=docs/owner/inbox
else inbox="$(cd "$(git rev-parse --git-common-dir)" && pwd)/owner_inbox"; fi
n=$(cat "$inbox/.count" 2>/dev/null)
case "$n" in ''|*[!0-9]*) n="" ;; esac
if [ -n "$n" ] && ! grep -qE "(^|[^A-Za-z0-9])M$n([^0-9]|\$)" docs/owner/LEDGER.md 2>/dev/null; then
  reasons="$reasons
- The owner's message M$n (the inbox) is not in docs/owner/LEDGER.md. Trace it there,
  naming M$n: each point and where it went, or \"M$n: nothing to act on\" when it holds nothing."
fi

[ -z "$reasons" ] && exit 0
echo "Do not stop yet:$reasons" >&2
exit 2
