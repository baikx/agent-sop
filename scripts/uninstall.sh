#!/usr/bin/env bash
# Remove the agent-sop skill links and global gate blocks for pi, Claude Code and Codex.
set -uo pipefail
for d in "$HOME/.agents/skills/agent-sop" "$HOME/.pi/agent/skills/agent-sop" "$HOME/.claude/skills/agent-sop" "$HOME/.codex/skills/agent-sop"; do
  [ -L "$d" ] || [ -e "$d" ] || continue
  rm -rf "$d"
  echo "removed $d"
done

strip_gate() {
  [ -f "$1" ] || return
  grep -q 'agent-sop:begin' "$1" || return
  awk '/<!-- agent-sop:begin -->/{s=1} !s{print} /<!-- agent-sop:end -->/{s=0}' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
  echo "gate removed from $1"
}
strip_gate "$HOME/.pi/agent/AGENTS.md"
strip_gate "$HOME/.claude/CLAUDE.md"
strip_gate "$HOME/.codex/AGENTS.md"
echo "done."
