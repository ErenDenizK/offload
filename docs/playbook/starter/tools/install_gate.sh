#!/usr/bin/env bash
# Run before every install to the owner's device, and again with --installed after it succeeded.
#   tools/install_gate.sh                      check, and print the numbered list to send the owner
#   tools/install_gate.sh --installed          after a successful install: add the row to
#                                              docs/ON_PHONE.md and tag the commit phone/<n>
#   ... --anyway "<reason>"                    install although he would see nothing; the reason
#                                              is written into the row

installed=""; anyway=""
while [ $# -gt 0 ]; do
  case "$1" in
    --installed) installed=1 ;;
    --anyway) shift; anyway="$1"
      [ -n "$anyway" ] || { echo "Refused: --anyway needs a reason, as in --anyway \"<why install now>\"." >&2; exit 1; } ;;
    *) echo "Refused: unknown argument $1. Use: tools/install_gate.sh [--installed] [--anyway \"<reason>\"]" >&2; exit 1 ;;
  esac
  shift
done

top=$(git rev-parse --show-toplevel) || exit 1
cd "$top" || exit 1

if [ -n "$(git status --porcelain)" ]; then
  echo "Refused: the working tree has uncommitted or untracked files, so the install would not match any commit. Commit them (or add them to .gitignore if they never belong in the repository), then run this again." >&2
  exit 1
fi

last=$(git tag -l 'phone/*' | sed 's#^phone/##' | grep -E '^[0-9]+$' | sort -n | tail -n 1)
if [ -n "$last" ]; then range="phone/$last..HEAD"; since="since phone/$last"; next=$((last + 1))
else range="HEAD"; since="since the start (first install)"; next=1; fi

items=$(git log --reverse --format=%B "$range" | sed -n 's/^Visible: *//p' | grep -viE '^none[[:space:]]*$' | awk '{ print NR ". " $0 }')
notyet=$(git log --format=%B "$range" | grep -c '^Observed: not yet')
commit=$(git rev-parse --short HEAD)

if [ -z "$items" ] && [ -z "$anyway" ]; then
  echo "Refused: nothing he would see $since: do not install to prove activity. If an install is still needed (a crash fix he cannot see, a build that expired), run again with --anyway \"<reason>\"." >&2
  exit 1
fi

echo "Commit $commit, $since."
echo "Felt changes not yet observed on the device: $notyet"
echo
if [ -n "$items" ]; then
  echo "Text to send the owner:"
  echo "$items"
else
  echo "Nothing he would see. Installed anyway: $anyway"
fi

[ -n "$installed" ] || { echo; echo "After the install succeeded, run: tools/install_gate.sh --installed${anyway:+ --anyway \"$anyway\"}"; exit 0; }

file=docs/ON_PHONE.md
grep -q '^## Installs' "$file" 2>/dev/null || printf '\n## Installs\n\n| When | Commit | What he would see |\n|---|---|---|\n' >> "$file"
row=$(printf '%s' "$items" | sed 's/|/\\|/g' | awk 'NR > 1 { printf " " } { printf "%s", $0 }')
[ -n "$anyway" ] && row="${row:+$row }(installed anyway: $(printf '%s' "$anyway" | sed 's/|/\\|/g'))"
printf '| %s | %s | %s |\n' "$(date '+%Y-%m-%d %H:%M')" "$commit" "$row" >> "$file"
git tag "phone/$next" HEAD
echo
echo "Tagged phone/$next at $commit and added the row to $file. Commit $file now (Visible: none)."
