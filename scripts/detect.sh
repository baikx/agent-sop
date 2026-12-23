#!/usr/bin/env bash
# Read-only repo probe. Prints key: value facts so the agent can reason without crawling the repo.
set -uo pipefail
root="${1:-$PWD}"
cd "$root" || exit 1

has() { [ -e "$1" ]; }
emit() { printf '%-22s %s\n' "$1:" "$2"; }

echo "# agent-sop detect ($PWD)"
echo
echo "## stack"
if has package.json; then emit node "$(node -v 2>/dev/null || echo 'node not installed')"; fi
if has pyproject.toml; then emit python "pyproject.toml"; fi
if has requirements.txt; then emit python "requirements.txt"; fi
if has go.mod; then emit go "go.mod"; fi
if has Cargo.toml; then emit rust "Cargo.toml"; fi
if has Makefile; then emit make "Makefile"; fi
if [ -f pnpm-lock.yaml ]; then emit pkg_manager pnpm
elif [ -f yarn.lock ]; then emit pkg_manager yarn
elif [ -f bun.lockb ] || [ -f bun.lock ]; then emit pkg_manager bun
elif [ -f package-lock.json ]; then emit pkg_manager npm
fi

if has package.json; then
  emit node_scripts "$(node -e 'const s=require("./package.json").scripts||{};console.log(Object.keys(s).join(", ")||"-")' 2>/dev/null || echo '?')"
  if has tsconfig.json; then
    flags=""
    for f in strict noUncheckedIndexedAccess exactOptionalPropertyTypes; do
      grep -Eq "\"$f\"[[:space:]]*:[[:space:]]*true" tsconfig.json && flags="$flags $f=on" || flags="$flags $f=off"
    done
    emit tsconfig "$flags"
  fi
  for f in eslint.config.js eslint.config.mjs eslint.config.cjs .eslintrc.js .eslintrc.json .eslintrc .eslintrc.yml prettier.config.js .prettierrc vitest.config.ts vitest.config.js jest.config.js jest.config.ts biome.json; do
    has "$f" && emit config "$f"
  done
fi
if has pyproject.toml; then
  grep -q '\[tool.ruff\]' pyproject.toml 2>/dev/null && emit config "pyproject [tool.ruff]"
  grep -q '\[tool.mypy\]' pyproject.toml 2>/dev/null && emit config "pyproject [tool.mypy]"
  grep -q '\[tool.pytest' pyproject.toml 2>/dev/null && emit config "pyproject [tool.pytest]"
fi
for f in ruff.toml .ruff.toml mypy.ini pytest.ini setup.cfg; do has "$f" && emit config "$f"; done

echo
echo "## gate (existing checks)"
for f in .husky lefthook.yml .lefthook.yml .pre-commit-config.yaml; do has "$f" && emit hook_system "$f"; done
if [ -f .git/hooks/pre-commit ]; then
  grep -q 'agent-sop\|\.sop/verify' .git/hooks/pre-commit 2>/dev/null && emit git_hook "agent-sop pre-commit installed" || emit git_hook "custom pre-commit present"
else
  emit git_hook "none"
fi
if [ -d .github/workflows ]; then
  emit ci "$(ls .github/workflows | tr '\n' ' ')"
  grep -rq 'verify\|check-sop' .github/workflows 2>/dev/null && emit ci_verify "yes" || emit ci_verify "no"
else
  emit ci "none"
fi

echo
echo "## docs"
for f in ARCHITECTURE.md AGENTS.md CLAUDE.md CONTRIBUTING.md; do
  if [ -f "$f" ]; then emit doc "$f ($(wc -l < "$f" | tr -d ' ') lines)"; fi
done
if [ -f README.md ]; then
  emit readme "title: $(grep -m1 '^#' README.md | sed 's/^#* *//' || echo '-') ($(wc -l < README.md | tr -d ' ') lines)"
else
  emit readme none
fi
[ -d docs ] && emit docs_dir "$(ls docs | head -10 | tr '\n' ' ')"

echo
echo "## sop"
if [ -f .sop/state.json ]; then emit state "installed: $(cat .sop/state.json | tr -d '\n' | cut -c1-120)"; else emit state "missing"; fi

echo
echo "## structure"
emit dirs "$(find . -maxdepth 2 -type d -not -path './.git*' -not -path './node_modules*' -not -path './.sop*' -not -path './venv*' -not -path './.venv*' 2>/dev/null | sed 's|^\./||' | sort | head -30 | tr '\n' ' ')"
emit top_files "$(ls -p 2>/dev/null | grep -v / | grep -v '^\.' | head -20 | tr '\n' ' ')"

echo
echo "## rule candidates (counts in source)"
src="."
[ -d src ] && src="src"
count() { grep -rIo "$1" "$src" 2>/dev/null | wc -l | tr -d ' '; }
emit any "$(count '\bany\b')"
emit ts_ignore "$(count '@ts-ignore')"
emit eslint_disable "$(count 'eslint-disable')"
emit todo "$(count 'TODO')"
emit todo_none "$(count 'FIXME')"
echo
echo "## end"
