#!/usr/bin/env bash
# Claude Code Stop hook. Blocks the stop (exit 2, reason on stderr) while files are
# uncommitted, or while the owner's newest message (M<n> in docs/owner/inbox/.count)
# is not named in docs/owner/LEDGER.md. A stop that a stop hook already blocked once
# (stop_hook_active true) is allowed, so this cannot loop.

active=$(python3 -c 'import sys, json; print(str(json.load(sys.stdin).get("stop_hook_active", False)).lower())' 2>/dev/null)
[ "$active" = "true" ] && exit 0

top="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null)}"
cd "$top" 2>/dev/null && git rev-parse --git-dir >/dev/null 2>&1 || exit 0

reasons=""
dirty=$(git status --porcelain | head -n 5)
if [ -n "$dirty" ]; then
  reasons="$reasons
- Files are not committed:
$dirty
  Commit them (with a Visible: line), or add them to .gitignore if they never belong in the repository."
fi

n=$(cat docs/owner/inbox/.count 2>/dev/null)
case "$n" in ''|*[!0-9]*) n="" ;; esac
if [ -n "$n" ] && ! grep -qE "(^|[^A-Za-z0-9])M$n([^0-9]|\$)" docs/owner/LEDGER.md 2>/dev/null; then
  reasons="$reasons
- The owner's message M$n (docs/owner/inbox/) is not in docs/owner/LEDGER.md. Trace it there,
  naming M$n: each point and where it went, or \"M$n: nothing to act on\" when it holds nothing."
fi

[ -z "$reasons" ] && exit 0
echo "Do not stop yet:$reasons" >&2
exit 2
