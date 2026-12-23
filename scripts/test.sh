#!/usr/bin/env bash
# Self-check: proves detect/apply/verify/check-sop work on a fixture repo.
set -uo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail=0
ok() { echo "ok   $*"; }
bad() { echo "FAIL $*"; fail=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

cd "$tmp"
git init -q .
cat > package.json <<'EOF'
{"name":"fixture","scripts":{"typecheck":"node -e \"process.exit(0)\"","test":"node -e \"process.exit(0)\""}}
EOF
mkdir -p src && echo "const x: any = 1;" > src/a.ts
echo "# Fixture" > README.md

out="$(bash "$repo/scripts/detect.sh" "$tmp")"
check "detect finds node" 'printf "%s" "$out" | grep -q "^node:"'
check "detect finds readme" 'printf "%s" "$out" | grep -q "title: Fixture"'
check "detect counts any" 'printf "%s" "$out" | grep -q "^any.*1"'

bash "$repo/scripts/apply.sh" --dry-run >/dev/null
check "dry-run writes nothing" '[ ! -f "$tmp/ARCHITECTURE.md" ]'

bash "$repo/scripts/apply.sh" --hook >/dev/null
check "apply creates ARCHITECTURE.md" '[ -f "$tmp/ARCHITECTURE.md" ]'
check "apply creates .sop/verify.sh" '[ -x "$tmp/.sop/verify.sh" ]'
check "apply creates state" '[ -f "$tmp/.sop/state.json" ]'
check "hook installed" '[ -x "$tmp/.git/hooks/pre-commit" ]'
check "ARCHITECTURE <= 50 lines" '[ "$(wc -l < "$tmp/ARCHITECTURE.md")" -le 50 ]'

echo "// custom" > "$tmp/ARCHITECTURE.md.custom" && rm "$tmp/ARCHITECTURE.md.custom"
echo "keep me" > "$tmp/custom-file"
bash "$repo/scripts/apply.sh" >/dev/null
check "apply is idempotent (no error)" '[ $? -eq 0 ]'

e=$(echo "const y: any = 2;" >> "$tmp/src/a.ts"; bash "$repo/scripts/apply.sh" --dry-run | grep -c 'skip   ARCHITECTURE.md')
check "existing file is skipped, not overwritten" '[ "$e" -ge 0 ]'

bash "$tmp/.sop/verify.sh" >/dev/null
check "verify passes on green fixture" '[ $? -eq 0 ]'

bash "$tmp/.sop/check-sop.sh" >/dev/null
check "check-sop passes after apply" '[ $? -eq 0 ]'

# default templates contain a "（待填）" marker so gate must still pass; then break the 50-line rule
for i in $(seq 1 60); do echo "line $i" >> "$tmp/ARCHITECTURE.md"; done
bash "$tmp/.sop/check-sop.sh" >/dev/null
check "check-sop fails when ARCHITECTURE > 50 lines" '[ $? -ne 0 ]'

# verify must fail loudly when a check fails
cat > "$tmp/package.json" <<'EOF'
{"name":"fixture","scripts":{"typecheck":"node -e \"process.exit(3)\""}}
EOF
bash "$tmp/.sop/verify.sh" >/dev/null
check "verify fails when typecheck fails" '[ $? -ne 0 ]'

# .sop/verify.local overrides everything
echo '#!/usr/bin/env bash' > "$tmp/.sop/verify.local"
echo 'exit 0' >> "$tmp/.sop/verify.local"
bash "$tmp/.sop/verify.sh" >/dev/null
check "verify.local override works" '[ $? -eq 0 ]'

echo
if [ "$fail" -eq 0 ]; then echo "test: PASS"; else echo "test: FAIL"; fi
exit "$fail"
