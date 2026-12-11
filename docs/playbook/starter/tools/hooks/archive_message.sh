#!/usr/bin/env bash
# Claude Code UserPromptSubmit hook. Appends the owner's message verbatim to
# <inbox>/<YYYY-MM-DD>.md under "## M<n> at <HH:MM>". Never blocks the prompt, never prints,
# always exits 0.
# Where <inbox> is: his words may be personal and the repository may become public, so by
# default the inbox is <git common dir>/owner_inbox (inside .git: local, never tracked, never
# pushed). It is docs/owner/inbox (tracked) only when the file docs/owner/PRIVATE_REPO exists:
# the owner's explicit statement that this repository is private. Look again when the
# repository's visibility changes: delete the marker and move the folder out of the repo.

{
  top="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}"
  if [ -f "$top/docs/owner/PRIVATE_REPO" ]; then dir="$top/docs/owner/inbox"
  else dir="$(cd "$top" && cd "$(git rev-parse --git-common-dir)" && pwd)/owner_inbox"; fi
  prompt=$(python3 -c 'import sys, json; sys.stdout.write(json.load(sys.stdin).get("prompt") or "")')
  case "$prompt" in /*) exit 0 ;; esac
  [ -n "$(printf '%s' "$prompt" | tr -d '[:space:]')" ] || exit 0
  mkdir -p "$dir"
  n=$(cat "$dir/.count" 2>/dev/null)
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  n=$((n + 1))
  printf '\n## M%s at %s\n\n%s\n' "$n" "$(date '+%H:%M')" "$prompt" >> "$dir/$(date '+%Y-%m-%d').md" &&
    echo "$n" > "$dir/.count"
} >/dev/null 2>&1
exit 0
