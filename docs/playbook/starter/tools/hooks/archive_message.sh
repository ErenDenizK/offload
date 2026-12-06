#!/usr/bin/env bash
# Claude Code UserPromptSubmit hook. Appends the owner's message verbatim to
# docs/owner/inbox/<YYYY-MM-DD>.md under "## M<n> at <HH:MM>". Never blocks the prompt,
# never prints, always exits 0.

{
  dir="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}/docs/owner/inbox"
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
