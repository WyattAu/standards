#!/usr/bin/env bash
# Seeded-violation tests for scripts/voice-lint.py: a gate that cannot fail is
# not a gate. Fixtures live in a temp dir; nothing here is scanned by the gate.
# Usage: bash scripts/tests/test-voice-lint.sh
set -u
REPO=$(cd "$(dirname "$0")/../.." && pwd)
VL="$REPO/scripts/voice-lint.py"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
PASS=0 FAILS=0
D=""

ok()  { PASS=$((PASS + 1)); }
bad() { FAILS=$((FAILS + 1)); echo "FAIL: $*"; }

new_case() { D="$TMP/$1"; mkdir -p "$D"; }

# run_case name want_rc pattern -- args...
# Asserts the exit code and that pattern appears in the output.
run_case() {
  local name=$1 want=${2:-} pat=${3:-}; shift 3
  local out rc
  out=$(python3 "$VL" "$@" 2>&1); rc=$?
  if [ -n "$want" ] && [ "$rc" -ne "$want" ]; then
    bad "$name: exit $rc, want $want. Output: $(printf '%s' "$out" | tail -2 | tr '\n' ' ')"
    return
  fi
  if [ -n "$pat" ] && ! printf '%s' "$out" | grep -qF "$pat"; then
    bad "$name: missing '$pat'. Output: $(printf '%s' "$out" | tail -2 | tr '\n' ' ')"
    return
  fi
  ok
}

# run_absent name want_rc pattern -- args...
# Asserts the exit code and that pattern does NOT appear.
run_absent() {
  local name=$1 want=${2:-} pat=${3:-}; shift 3
  local out rc
  out=$(python3 "$VL" "$@" 2>&1); rc=$?
  if [ -n "$want" ] && [ "$rc" -ne "$want" ]; then
    bad "$name: exit $rc, want $want. Output: $(printf '%s' "$out" | tail -2 | tr '\n' ' ')"
    return
  fi
  if printf '%s' "$out" | grep -qF "$pat"; then
    bad "$name: unexpected '$pat'. Output: $(printf '%s' "$out" | tail -2 | tr '\n' ' ')"
    return
  fi
  ok
}

EM=$(printf '\342\200\224')      # the em-dash character
ROCKET=$(printf '\360\237\232\200')

# 1 clean prose passes
new_case clean; printf '# Title\n\nA plain sentence with a number: 3.\n' > "$D/clean.md"
run_case clean 0 "voice-lint: PASS (0 finding(s)" -- "$D/clean.md"

# 2 filler is reported (advisory exit 0)
new_case filler; printf 'In order to ship, we test.\n' > "$D/filler.md"
run_case filler 0 "filler (PRESENT PR-6)" -- "$D/filler.md"

# 3 the same finding blocks under --strict
run_case filler-strict 1 "voice-lint: FAIL" -- --strict "$D/filler.md"

# 4 hedge is reported
new_case hedge; printf 'Perhaps the cache is warm.\n' > "$D/hedge.md"
run_case hedge 0 "hedge (AGENTSPEAK AS-4)" -- "$D/hedge.md"

# 5 em-dash is reported
new_case emdash; printf 'Text %s more.\n' "$EM" > "$D/emdash.md"
run_case emdash 0 "em-dash (DOC-STYLE 1)" -- "$D/emdash.md"

# 6 emoji decoration is reported
new_case emoji; printf '# Ship it %s\n' "$ROCKET" > "$D/emoji.md"
run_case emoji 0 "decoration (AGENTSPEAK AS-7)" -- "$D/emoji.md"

# 7 a fenced code block is exempt
new_case fence; printf '# F\n\n```text\nText %s more.\n```\n' "$EM" > "$D/fence.md"
run_absent fence 0 "em-dash (DOC-STYLE 1)" -- "$D/fence.md"

# 8 an inline code span is exempt
new_case span; printf '# S\n\nA `%s` in backticks is a definition.\n' "$EM" > "$D/span.md"
run_absent span 0 "em-dash (DOC-STYLE 1)" -- "$D/span.md"

# 9 directory scan recurses and skips vendored trees
new_case tree; mkdir -p "$D/sub" "$D/node_modules"
printf 'Needless to say, it works.\n' > "$D/sub/more.md"
printf 'Needless to say, vendored.\n' > "$D/node_modules/vendor.md"
run_case tree 0 "sub/more.md" -- "$D"
run_absent tree 0 "node_modules" -- "$D"

# 10 no targets is a usage error
run_case usage 2 "usage: voice-lint.py"

echo "test-voice-lint: $PASS passed, $FAILS failed"
[ "$FAILS" -eq 0 ]
