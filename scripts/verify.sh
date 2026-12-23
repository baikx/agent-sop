#!/usr/bin/env bash
# Single check entry: typecheck -> lint -> test. Never exits with success on any failure.
# Override everything with a project-owned .sop/verify.local (bash script, same contract).
set -uo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1
if [ -f .sop/verify.local ]; then exec bash .sop/verify.local; fi

fail=0
say() { printf '\n▸ %s\n' "$*"; }
run() { say "$*"; "$@" || fail=1; }
skip() { say "skip: $*"; }
need() { command -v "$1" >/dev/null 2>&1; }

# --- node ---
if [ -f package.json ] && need node; then
  pm="npm"
  [ -f pnpm-lock.yaml ] && pm="pnpm"
  [ -f yarn.lock ] && pm="yarn"
  { [ -f bun.lockb ] || [ -f bun.lock ]; } && pm="bun"
  script_has() { node -e 'const s=require("./package.json").scripts||{}; process.exit(s[process.argv[1]]?0:1)' "$1" 2>/dev/null; }

  if script_has typecheck; then run "$pm" run typecheck
  elif [ -f tsconfig.json ] && [ -x node_modules/.bin/tsc ]; then run node_modules/.bin/tsc --noEmit
  else skip "typecheck"; fi

  if script_has lint; then run "$pm" run lint
  elif [ -x node_modules/.bin/eslint ] && ls eslint.config.* .eslintrc* >/dev/null 2>&1; then run node_modules/.bin/eslint .
  elif [ -x node_modules/.bin/biome ] && [ -f biome.json ]; then run node_modules/.bin/biome check .
  else skip "lint"; fi

  if [ -x node_modules/.bin/vitest ]; then run node_modules/.bin/vitest run --passWithNoTests
  elif [ -x node_modules/.bin/jest ]; then run node_modules/.bin/jest --ci --passWithNoTests
  elif script_has test; then run "$pm" test
  else skip "test"; fi
fi

# --- python ---
if { [ -f pyproject.toml ] || [ -f requirements.txt ]; } && need python3; then
  if [ -f ruff.toml ] || [ -f .ruff.toml ] || { [ -f pyproject.toml ] && grep -q '\[tool.ruff\]' pyproject.toml; }; then
    if need ruff; then run ruff check .; else skip "ruff"; fi
  fi
  if [ -f mypy.ini ] || { [ -f pyproject.toml ] && grep -q '\[tool.mypy\]' pyproject.toml; }; then
    if need mypy; then run mypy .; else skip "mypy"; fi
  fi
  if need pytest; then run pytest -q; else skip "pytest"; fi
fi

# --- go ---
if [ -f go.mod ] && need go; then
  run go vet ./...
  run go test ./...
fi

# --- rust ---
if [ -f Cargo.toml ] && need cargo; then
  run cargo check --quiet
  run cargo test --quiet
fi

echo
if [ "$fail" -eq 0 ]; then echo "verify: PASS"; else echo "verify: FAIL"; fi
exit "$fail"
