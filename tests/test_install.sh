#!/bin/bash
# Self-test for bin/install.sh: it replaces only links that point into this clone.
# Offline, temp dirs. Run: bash tests/test_install.sh
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
FAIL=0
ok()   { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; FAIL=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export CLAUDE_CONFIG_DIR="$T/claude" PITCREW_BIN="$T/bin"
mkdir -p "$CLAUDE_CONFIG_DIR/skills" "$PITCREW_BIN" "$T/mine"
echo mine > "$T/mine/pr-gate"
ln -s "$T/mine" "$CLAUDE_CONFIG_DIR/skills/goal"      # a user's own link
ln -s "$T/mine/pr-gate" "$PITCREW_BIN/pr-gate"        # a user's own link
ln -s "$HERE/skills/plan-goal" "$CLAUDE_CONFIG_DIR/skills/review-goal"   # ours, stale target

out=$(bash "$HERE/bin/install.sh" 2>&1)
check "foreign skill link is kept" '[ "$(readlink "$CLAUDE_CONFIG_DIR/skills/goal")" = "$T/mine" ]'
check "foreign bin link is kept" '[ "$(readlink "$PITCREW_BIN/pr-gate")" = "$T/mine/pr-gate" ]'
check "skip message printed for foreign links" 'grep -c "^skip " <<<"$out" | grep -q "^2$"'
check "link into this clone is repointed" '[ "$(readlink "$CLAUDE_CONFIG_DIR/skills/review-goal")" = "$HERE/skills/review-goal" ]'
check "missing links are created" '[ -L "$PITCREW_BIN/heavy-run" ] && [ -L "$CLAUDE_CONFIG_DIR/skills/plan-goal" ]'

[ "$FAIL" = 0 ] && echo "all passed" || { echo "FAILURES"; exit 1; }
