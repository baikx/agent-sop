#!/usr/bin/env bash
# Install the agent-sop skill for pi, Claude Code and Codex. Idempotent.
set -uo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

link_skill() {
  mkdir -p "$1"
  ln -sfn "$repo" "$1/agent-sop"
  echo "skill  $1/agent-sop -> $repo"
}

gate() {
  mkdir -p "$(dirname "$1")"
  touch "$1"
  if grep -q 'agent-sop:begin' "$1"; then
    echo "gate   already in $1"
    return
  fi
  cat >> "$1" <<'EOF'

<!-- agent-sop:begin -->
## agent-sop gate
At the start of a session in a project directory (contains .git, package.json, pyproject.toml, go.mod or Cargo.toml), if `.sop/state.json` does not exist, load the `agent-sop` skill and follow its initialization flow before other work. Ask the user before writing any file.
<!-- agent-sop:end -->
EOF
  echo "gate   added to $1"
}

link_skill "$HOME/.agents/skills"
link_skill "$HOME/.pi/agent/skills"
link_skill "$HOME/.claude/skills"
link_skill "$HOME/.codex/skills"
gate "$HOME/.pi/agent/AGENTS.md"
gate "$HOME/.claude/CLAUDE.md"
gate "$HOME/.codex/AGENTS.md"
echo "done. new sessions in pi / Claude Code / Codex will see the skill."
