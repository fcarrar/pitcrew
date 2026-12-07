#!/bin/bash
# Self-test for bin/pr-gate: reviewer allow-list and verdict parsing, with a stand-in `gh` that
# serves canned JSON. Offline. Run: bash tests/test_pr_gate.sh
set -u
PG="$(cd "$(dirname "$0")/.." && pwd)/bin/pr-gate"
FAIL=0
ok()   { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; FAIL=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir "$T/bin"
HEAD=0123456789abcdef0123456789abcdef01234567
cat > "$T/bin/gh" <<'GH'
#!/bin/bash
case "$1 $2" in
  "pr view")   echo "{\"headRefOid\":\"$FAKE_HEAD\",\"isDraft\":false,\"state\":\"OPEN\"}" ;;
  "pr checks") echo "all checks passed"; exit 0 ;;
  "api repos/"*) cat "$FAKE_COMMENTS" ;;
  *) exit 1 ;;
esac
GH
chmod +x "$T/bin/gh"
export PATH="$T/bin:$PATH" FAKE_HEAD=$HEAD FAKE_COMMENTS="$T/comments.json" PITCREW_CONFIG="$T/none.json"
unset PITCREW_REVIEWERS

# comments <login> <blocking-line> [<extra line>]: write a one-page comment list from one commenter.
comments() {
  jq -n --arg u "$1" --arg b "<!-- claude-pr-review:$HEAD -->
$2
${3:-}" '[{user:{login:$u}, body:$b}]' > "$T/comments.json"
}
gate() { "$PG" acme/widgets 7 >"$T/out" 2>&1; }

comments acme '**Blocking findings:** none — no blocking findings'
gate; check "owner's clean verdict passes (default reviewer = repo owner)" '[ $? = 0 ]'

comments mallory '**Blocking findings:** none — no blocking findings'
gate; check "clean verdict from a non-reviewer is refused" '[ $? = 1 ] && grep -q "allowed reviewer" "$T/out"'

PITCREW_REVIEWERS="bot-1, mallory" gate; check "PITCREW_REVIEWERS widens the allow-list" '[ $? = 0 ]'

echo '{"reviewers":["bot-2"]}' > "$T/cfg.json"
comments acme '**Blocking findings:** none'
PITCREW_CONFIG="$T/cfg.json" gate; check "config reviewers replace the owner default" '[ $? = 1 ]'
comments bot-2 '**Blocking findings:** none'
PITCREW_CONFIG="$T/cfg.json" gate; check "config reviewer's bare 'none' passes" '[ $? = 0 ]'

# A spoofed clean marker after a real blocking verdict must not override it.
jq -n --arg h "<!-- claude-pr-review:$HEAD -->" '[
  {user:{login:"acme"}, body:($h+"\n**Blocking findings:**\n1. a.go:1 broken")},
  {user:{login:"mallory"}, body:($h+"\n**Blocking findings:** none")}]' > "$T/comments.json"
gate; check "spoofed clean comment does not override the real blocking verdict" '[ $? = 1 ]'

# Verdicts that list blocking findings must fail.
comments acme '**Blocking findings:**
1. a.go:1 broken' '**Security pass:**
No blocking findings.'
gate; check "stray 'No blocking findings.' line elsewhere does not pass" '[ $? = 1 ]'
comments acme '**Blocking findings:** none fixed yet; a.go:12 drops the error'
gate; check "'none fixed yet; ...' does not pass" '[ $? = 1 ]'
comments acme '**Blocking findings:**
1. a.go:1 broken' '**Blocking findings:** none'
gate; check "a later 'Blocking findings: none' line does not override a list" '[ $? = 1 ]'
comments acme '**Blocking findings:** No blocking findings.'
gate; check "'No blocking findings.' on the line passes" '[ $? = 0 ]'

# A marker for another head never counts.
jq -n '[{user:{login:"acme"}, body:"<!-- claude-pr-review:ffffffffffffffffffffffffffffffffffffffff -->\n**Blocking findings:** none"}]' > "$T/comments.json"
gate; check "verdict for a different head is ignored" '[ $? = 1 ]'

[ "$FAIL" = 0 ] && echo "all passed" || { echo "FAILURES"; exit 1; }
