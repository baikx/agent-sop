#!/usr/bin/env bash
# Write agent-sop files into the current project. Never overwrites existing files without --force.
# Usage: apply.sh [--dry-run] [--force] [--hook] [--root DIR]
set -uo pipefail
skill="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dry=0; force=0; hook=0; root="$PWD"
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --force) force=1 ;;
    --hook) hook=1 ;;
    --root) root="$2"; shift ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
  shift
done
cd "$root" || exit 1

plan=()
add() { plan+=("$1|$2"); }   # src|dst ; src "-" means generated
add "$skill/templates/ARCHITECTURE.md" "ARCHITECTURE.md"
add "$skill/templates/AGENTS.md" "AGENTS.md"
add "$skill/templates/ERRORS.md" "ERRORS.md"
add "$skill/templates/CLAUDE.md" "CLAUDE.md"
add "$skill/templates/task-card.md" "docs/task-card.md"
add "$skill/templates/handoff.md" "docs/handoff.md"
add "$skill/scripts/verify.sh" ".sop/verify.sh"
add "$skill/scripts/check-sop.sh" ".sop/check-sop.sh"
add "$skill/scripts/pre-commit" ".sop/hooks/pre-commit"
add "-" ".sop/state.json"

rc=0
for item in "${plan[@]}"; do
  src="${item%%|*}"; dst="${item#*|}"
  exists=0; [ -e "$dst" ] && exists=1
  if [ "$src" = "-" ]; then
    if [ "$exists" -eq 1 ]; then echo "skip   $dst (exists)"; continue; fi
    [ "$dry" -eq 1 ] && { echo "create $dst"; continue; }
    mkdir -p .sop
    printf '{\n  "sop_version": "0.1.0",\n  "created": "%s",\n  "stack": []\n}\n' "$(date +%F)" > "$dst"
    echo "create $dst"
    continue
  fi
  if [ "$exists" -eq 1 ] && [ "$force" -eq 0 ]; then
    if ! cmp -s "$src" "$dst"; then echo "skip   $dst (exists, differs — use --force to overwrite / merge by hand)"; fi
    continue
  fi
  if [ "$exists" -eq 1 ]; then
    echo "diff   $dst"
    diff -u "$dst" "$src" | head -40
  fi
  [ "$dry" -eq 1 ] && { echo "create $dst"; continue; }
  mkdir -p "$(dirname "$dst")"
  cp "$src" "$dst"
  case "$dst" in *.sh|*/pre-commit) chmod +x "$dst" ;; esac
  echo "create $dst"
done

if [ "$hook" -eq 1 ]; then
  gitdir="$(git rev-parse --git-dir 2>/dev/null || true)"
  if [ -z "$gitdir" ]; then
    echo "hook   skipped: not a git repo"
  elif [ -d .husky ] || [ -f lefthook.yml ] || [ -f .lefthook.yml ]; then
    echo "hook   hook manager detected (.husky/lefthook). Add '.sop/verify.sh' to it by hand; not touching it."
  elif [ -f "$gitdir/hooks/pre-commit" ] && ! grep -q '\.sop/verify' "$gitdir/hooks/pre-commit" 2>/dev/null; then
    echo "hook   custom pre-commit exists; not overwriting (add '.sop/verify.sh' to it by hand)"
  else
    if [ "$dry" -eq 1 ]; then echo "hook   would install $gitdir/hooks/pre-commit"
    else
      mkdir -p "$gitdir/hooks"
      cp "$skill/scripts/pre-commit" "$gitdir/hooks/pre-commit"
      chmod +x "$gitdir/hooks/pre-commit"
      echo "hook   installed $gitdir/hooks/pre-commit"
    fi
  fi
fi
exit "$rc"
