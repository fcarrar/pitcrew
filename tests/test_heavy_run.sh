#!/bin/bash
# Self-test for bin/heavy-run: exit codes, the slot limit, stale-slot reclaim (dead pid,
# reused pid), release on SIGTERM, GOFLAGS, nice level, --status. Offline, temp state dir.
# Run: bash tests/test_heavy_run.sh
set -u
HR="$(cd "$(dirname "$0")/.." && pwd)/bin/heavy-run"
FAIL=0
ok()   { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; FAIL=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

T=$(mktemp -d); trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$T"' EXIT
export HEAVY_RUN_DIR="$T/state" HEAVY_RUN_POLL=0.2 HEAVY_RUN_SLOTS=2
unset GOFLAGS
# tmo <secs> <cmd...>: run with a time limit; rc 124 on timeout, so a hang fails instead of blocking.
tmo() { local t=$1 p w rc; shift; "$@" & p=$!; ( sleep "$t"; kill -9 $p 2>/dev/null ) & w=$!
  wait $p 2>/dev/null; rc=$?; if kill -0 $w 2>/dev/null; then kill $w 2>/dev/null; wait $w 2>/dev/null; return $rc; fi; return 124; }
slots() { ls -d "$HEAVY_RUN_DIR"/slot-* 2>/dev/null | wc -l | tr -d ' '; }
fake_owner() {  # fake_owner <slot> <pid> <lstart>
  mkdir -p "$HEAVY_RUN_DIR/slot-$1"; printf '%s\n%s\n/tmp\nfake\n' "$2" "$3" > "$HEAVY_RUN_DIR/slot-$1/owner"; }

# 1. Exit codes pass through; a missing command gives 127.
"$HR" sh -c 'exit 7'; check "exit status 7 passes through" '[ $? = 7 ]'
"$HR" true;           check "true exits 0" '[ $? = 0 ]'
"$HR" /no/such/cmd 2>/dev/null; check "missing command exits 127" '[ $? = 127 ]'
check "no slot left after those runs" '[ "$(slots)" = 0 ]'

# 2. Three concurrent 2 s runs with 2 slots: the third waits for one of the others.
for i in 1 2 3; do
  ( "$HR" sh -c "python3 -c 'import time;print(time.time())' > $T/start$i; sleep 2; python3 -c 'import time;print(time.time())' > $T/end$i" 2> "$T/err$i" ) &
  sleep 0.3
done
wait
first_end=$(sort -n "$T"/end1 "$T"/end2 | head -1)
check "third run started after the earliest end of the first two" \
  "python3 -c 'import sys;sys.exit(0 if float(open(\"$T/start3\").read())>=float(\"$first_end\")-0.05 else 1)'"
check "third run printed the waiting line" 'grep -q "heavy-run: waiting for a free slot (2 in use" "$T/err3"'
check "third run printed got slot" 'grep -q "heavy-run: got slot" "$T/err3"'
check "first run did not wait" '! grep -q waiting "$T/err1"'
check "slots released after concurrent runs" '[ "$(slots)" = 0 ]'

# 3. Stale slots (dead pid) are reclaimed quickly.
sleep 0 & dead=$!; wait $dead
fake_owner 1 $dead "Mon Jan  1 00:00:00 2001"; fake_owner 2 $dead "Mon Jan  1 00:00:00 2001"
s=$(date +%s); tmo 8 "$HR" true 2>"$T/err"; rc=$?
check "dead-pid slots reclaimed (rc 0, under 3 s, no waiting)" '[ $rc = 0 ] && [ $(( $(date +%s) - s )) -lt 3 ] && ! grep -q waiting "$T/err"'

# 4. A live pid whose start time does not match is stale (pid reuse).
rm -rf "$HEAVY_RUN_DIR"/slot-*
fake_owner 1 $$ "Mon Jan  1 00:00:00 2001"; fake_owner 2 $$ "Mon Jan  1 00:00:00 2001"
s=$(date +%s); tmo 8 "$HR" true 2>"$T/err"; rc=$?
check "reused-pid slots reclaimed" '[ $rc = 0 ] && [ $(( $(date +%s) - s )) -lt 3 ] && ! grep -q waiting "$T/err"'
# an ownerless slot older than 10 s is stale; a fresh one is not
rm -rf "$HEAVY_RUN_DIR"/slot-*; mkdir "$HEAVY_RUN_DIR/slot-1" "$HEAVY_RUN_DIR/slot-2"
touch -t 200101010000 "$HEAVY_RUN_DIR/slot-1" "$HEAVY_RUN_DIR/slot-2"
tmo 8 "$HR" true 2>/dev/null; check "old ownerless slots reclaimed" '[ $? = 0 ]'
# a fresh ownerless slot (a holder between mkdir and writing owner) is kept: a waiter must not take it
rm -rf "$HEAVY_RUN_DIR"/slot-*; mkdir "$HEAVY_RUN_DIR/slot-1" "$HEAVY_RUN_DIR/slot-2"
HEAVY_RUN_SLOTS=2 tmo 1.5 "$HR" true 2>/dev/null; rc=$?
check "fresh ownerless slots kept (waiter still blocked after 1.5 s)" '[ $rc = 124 ] && [ "$(slots)" = 2 ]'
rm -rf "$HEAVY_RUN_DIR"/slot-*

# 5. Release on SIGTERM: the child is stopped and the slot freed promptly.
rm -rf "$HEAVY_RUN_DIR"/slot-*
"$HR" sleep 5 & w=$!; sleep 0.5
check "slot held while running" '[ "$(slots)" = 1 ]'
# 8a. --status lists it
"$HR" --status > "$T/status"; rc=$?
check "--status exits 0 and shows the held slot's command" '[ $rc = 0 ] && grep -q "cmd sleep 5" "$T/status" && grep -q "slot 2: free" "$T/status"'
kill -TERM $w; s=$(date +%s); wait $w 2>/dev/null
check "wrapper exits within 3 s of SIGTERM" '[ $(( $(date +%s) - s )) -lt 3 ]'
check "slot released after SIGTERM" '[ "$(slots)" = 0 ]'

# 6. GOFLAGS.
check "GOFLAGS gets -p=2" '[ "$("$HR" sh -c "echo \"\$GOFLAGS\"")" = "-p=2" ]'
check "existing GOFLAGS kept" '[ "$(GOFLAGS=-mod=vendor "$HR" sh -c "echo \"\$GOFLAGS\"")" = "-mod=vendor -p=2" ]'
check "existing -p= left alone" '[ "$(GOFLAGS="-p=8 -v" "$HR" sh -c "echo \"\$GOFLAGS\"")" = "-p=8 -v" ]'

# 7. nice 15.
check "command runs at nice 15" '[ "$("$HR" sh -c "ps -o nice= -p \$\$" | tr -d " ")" = 15 ]'

# 9. stdin reaches the command; a script on stdin runs and its exit code passes through.
check "piped input reaches the command" '[ "$(printf "x\n" | "$HR" cat)" = x ]'
printf 'echo ran\nexit 3\n' > "$T/script.sh"
out=$("$HR" bash < "$T/script.sh"); rc=$?
check "heavy-run bash < file runs it and returns its exit 3" '[ $rc = 3 ] && [ "$out" = ran ]'
check "xargs gets its input" '[ "$(printf "a b\n" | "$HR" xargs echo go)" = "go a b" ]'

# 10. Nesting: an inner heavy-run under a holder takes no slot (no deadlock) and passes the exit code.
rm -rf "$HEAVY_RUN_DIR"/slot-*
out=$(tmo 8 "$HR" sh -c "[ \"\$HEAVY_RUN_HELD\" != 1 ] && echo held; ls -d $HEAVY_RUN_DIR/slot-* | wc -l | tr -d ' '; $HR sh -c 'ls -d $HEAVY_RUN_DIR/slot-* | wc -l | tr -d \" \"; exit 5'"); rc=$?
check "nested heavy-run runs without a second slot, exit code passes" '[ $rc = 5 ] && [ "$out" = "$(printf "held\n1\n1")" ]'
# both slots held by others: a nested call still runs at once
fake_owner 1 $$ "$(LC_ALL=C TZ=UTC0 ps -o lstart= -p $$ | sed "s/^ *//;s/ *$//")"; fake_owner 2 $$ "$(LC_ALL=C TZ=UTC0 ps -o lstart= -p $$ | sed "s/^ *//;s/ *$//")"
HEAVY_RUN_HELD=1 tmo 5 "$HR" true; check "HEAVY_RUN_HELD=1 (manual override): runs with all slots busy" '[ $? = 0 ]'
HEAVY_RUN_HELD=$$ tmo 5 "$HR" true; check "HEAVY_RUN_HELD naming a live pid: runs with all slots busy" '[ $? = 0 ]'
sleep 0.1 & dead=$!; wait $dead
HEAVY_RUN_HELD=$dead tmo 2 "$HR" true 2>/dev/null; check "HEAVY_RUN_HELD naming a dead pid: queues as normal (blocked, slots busy)" '[ $? = 124 ]'
rm -rf "$HEAVY_RUN_DIR"/slot-*
HEAVY_RUN_HELD=$dead tmo 5 "$HR" sh -c 'ls -d '"$HEAVY_RUN_DIR"'/slot-* | wc -l | tr -d " "' > "$T/deadout"
check "dead-pid marker takes a slot, then exports its own pid" '[ "$(cat "$T/deadout")" = 1 ]'
rm -rf "$HEAVY_RUN_DIR"/slot-*

# 11. A live slot is recognised across locales and time zones (lstart is read with LC_ALL=C TZ=UTC0).
"$HR" sleep 3 & w=$!; sleep 0.5
LC_ALL=fr_FR.UTF-8 TZ=Asia/Tokyo "$HR" --status > "$T/status2"
check "slot held by a UTC/C-locale caller survives a Tokyo/fr caller's reclaim" 'grep -q "cmd sleep 3" "$T/status2"'
kill -TERM $w; wait $w 2>/dev/null

# 12. No busy loop: state dir deleted while waiting; the waiter recovers and still gets a slot.
rm -rf "$HEAVY_RUN_DIR"/slot-*
"$HR" sleep 2 & a=$!; "$HR" sleep 2 & b=$!; sleep 0.5
"$HR" true 2>/dev/null & c=$!; sleep 0.3
rm -rf "$HEAVY_RUN_DIR"
dl=$(( $(date +%s) + 8 )); while kill -0 $c 2>/dev/null && [ "$(date +%s)" -lt $dl ]; do sleep 0.2; done
if kill -0 $c 2>/dev/null; then kill -TERM $c 2>/dev/null; crc=timeout; else wait $c; crc=$?; fi
wait $a $b 2>/dev/null
check "waiter survives a deleted state dir (state dir recreated)" '[ -d "$HEAVY_RUN_DIR" ]'
check "waiter exits 0 within 8 s after the state dir was deleted" '[ "$crc" = 0 ]'

# 13. GNU stat (Linux, or coreutils first in PATH): `stat -f` means --file-system there. Stand-in
# `stat` mimics it; --status must still list the slot, and a waiter must run its command, not exit 0.
mkdir -p "$T/gnu"
cat > "$T/gnu/stat" <<'GNU'
#!/bin/bash
case "$1" in
  -c) [ "$2" = "%Y" ] || exit 1; exec /usr/bin/stat -f %m "$3" ;;
  -f) printf '  File: "%s"\n    ID: 0 Namelen: 255 Type: ext2/ext3\nBlock size: 4096\n' "${3:-$2}"; exit 1 ;;
  *) exit 1 ;;
esac
GNU
chmod +x "$T/gnu/stat"
[ -x /usr/bin/stat ] || sed -i.bak 's#exec /usr/bin/stat -f %m "$3"#exec /usr/bin/stat -c %Y "$3"#' "$T/gnu/stat"
rm -rf "$HEAVY_RUN_DIR"/slot-*
PATH="$T/gnu:$PATH" "$HR" sleep 3 & w=$!; sleep 0.5
st=$(PATH="$T/gnu:$PATH" "$HR" --status 2>&1)
check "GNU stat: --status lists the held slot" 'grep -q "^slot [12]: pid [0-9]* age [0-9]*s .*cmd sleep 3" <<<"$st"'
kill -TERM $w; wait $w 2>/dev/null
rm -rf "$HEAVY_RUN_DIR"/slot-*; mkdir "$HEAVY_RUN_DIR/slot-1" "$HEAVY_RUN_DIR/slot-2"
touch -t 200101010000 "$HEAVY_RUN_DIR/slot-1" "$HEAVY_RUN_DIR/slot-2"
rm -f "$T/ran"; PATH="$T/gnu:$PATH" tmo 8 "$HR" touch "$T/ran" 2>/dev/null; rc=$?
check "GNU stat: waiter over old ownerless slots runs its command (rc 0)" '[ $rc = 0 ] && [ -f "$T/ran" ]'
rm -rf "$HEAVY_RUN_DIR"/slot-*; mkdir "$HEAVY_RUN_DIR/slot-1" "$HEAVY_RUN_DIR/slot-2"
rm -f "$T/ran"; PATH="$T/gnu:$PATH" tmo 1.5 "$HR" touch "$T/ran" 2>/dev/null; rc=$?
check "GNU stat: waiter over fresh ownerless slots keeps waiting, never exits 0 unrun" '[ $rc = 124 ] && [ ! -f "$T/ran" ]'
rm -rf "$HEAVY_RUN_DIR"/slot-*

# 8. --status with free slots; no args and --help exit 2.
"$HR" --status | grep -q "slot 1: free"; check "--status shows free slots" '[ $? = 0 ]'
"$HR" 2>/dev/null; check "no args exits 2" '[ $? = 2 ]'
"$HR" --help 2>/dev/null; check "--help exits 2" '[ $? = 2 ]'

[ "$FAIL" = 0 ] && echo "all passed" || { echo "FAILURES"; exit 1; }
