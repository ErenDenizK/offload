#!/usr/bin/env bash
# Turns the kit on in this repository. Safe to run again.
top=$(git rev-parse --show-toplevel) || { echo "Refused: not inside a git repository. Run git init first." >&2; exit 1; }
cd "$top" || exit 1

git config core.hooksPath tools/hooks
echo "git hooks: core.hooksPath = tools/hooks"

chmod +x tools/*.sh tools/hooks/*
echo "made executable: tools/*.sh tools/hooks/*"

echo "owner messages are archived inside .git (local only); to archive them in the repository the owner must say it is private: then create docs/owner/PRIVATE_REPO"

[ -f .claude/settings.json ] && grep -q stop_check.sh .claude/settings.json ||
  echo "Missing: .claude/settings.json does not wire the Claude Code hooks. Copy it from starter/.claude/settings.json."
command -v python3 >/dev/null || echo "Missing: python3. The Claude Code hooks need it to read their input."
exit 0
