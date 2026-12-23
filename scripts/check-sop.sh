#!/usr/bin/env bash
# SOP compliance self-check. Safe to run in CI.
set -uo pipefail
cd "${1:-.}" || exit 1
fail=0
ok() { printf '  ok   %s\n' "$*"; }
bad() { printf '  FAIL %s\n' "$*"; fail=1; }

echo "agent-sop check ($PWD)"

[ -f .sop/state.json ] && ok ".sop/state.json" || bad ".sop/state.json missing"

if [ -f ARCHITECTURE.md ]; then
  n=$(wc -l < ARCHITECTURE.md | tr -d ' ')
  if [ "$n" -le 50 ]; then ok "ARCHITECTURE.md ($n lines <= 50)"; else bad "ARCHITECTURE.md is $n lines (limit 50)"; fi
else
  bad "ARCHITECTURE.md missing"
fi

if [ -f AGENTS.md ]; then
  grep -q 'ARCHITECTURE.md' AGENTS.md && ok "AGENTS.md references ARCHITECTURE.md" || bad "AGENTS.md does not reference ARCHITECTURE.md"
  grep -q 'verify' AGENTS.md && ok "AGENTS.md references verify" || bad "AGENTS.md does not reference verify"
else
  bad "AGENTS.md missing"
fi

if [ -f ERRORS.md ]; then
  rows=$(grep -c '^|' ERRORS.md 2>/dev/null || true)
  ok "ERRORS.md ($rows table rows)"
else
  bad "ERRORS.md missing"
fi

[ -f .sop/verify.sh ] && ok ".sop/verify.sh" || bad ".sop/verify.sh missing"
[ -f .sop/hooks/pre-commit ] && ok ".sop/hooks/pre-commit" || bad ".sop/hooks/pre-commit missing"

echo
if [ "$fail" -eq 0 ]; then echo "check-sop: PASS"; else echo "check-sop: FAIL"; fi
exit "$fail"
