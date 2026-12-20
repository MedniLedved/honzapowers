#!/usr/bin/env bash
# Tests for hooks/auto-handover and hooks/lib/auto-handover.sh.
# Run: bash tests/test-auto-handover.sh
set -uo pipefail

. "$(dirname "$0")/lib.sh"
HOOK="$REPO_ROOT/hooks/auto-handover"
WRAPPER="$REPO_ROOT/hooks/run-hook.cmd"
SENTINEL="SECRET_SENTINEL"
export CLAUDE_PLUGIN_DATA="$TEST_ROOT/data"
unset CLAUDE_CODE_REMOTE HONZAPOWERS_AUTO_HANDOVER HONZAPOWERS_AUTO_HANDOVER_TOKENS \
  HONZAPOWERS_AUTO_HANDOVER_MIN HONZAPOWERS_AUTO_HANDOVER_SECS HONZAPOWERS_AUTO_HANDOVER_POLL

# shellcheck disable=SC1091
. "$REPO_ROOT/hooks/lib/common.sh"
. "$REPO_ROOT/hooks/lib/usage.sh"
. "$REPO_ROOT/hooks/lib/auto-handover.sh" 2>/dev/null

# --- transcript fixtures (real transcript shapes) -----------------------------
user_line() { # <content-json-string-body>
  printf '{"type":"user","message":{"role":"user","content":"%s"}}\n' "$1"
}
asst_line() { # <total tokens> <ttl: 1h|5m|zero|none>
  local t="$1" cc=""
  case "$2" in
    1h) cc=',"cache_creation":{"ephemeral_5m_input_tokens":0,"ephemeral_1h_input_tokens":500}' ;;
    5m) cc=',"cache_creation":{"ephemeral_5m_input_tokens":500,"ephemeral_1h_input_tokens":0}' ;;
    zero) cc=',"cache_creation":{"ephemeral_5m_input_tokens":0,"ephemeral_1h_input_tokens":0}' ;;
  esac
  printf '{"type":"assistant","message":{"role":"assistant","usage":{"input_tokens":1,"cache_creation_input_tokens":500,"cache_read_input_tokens":%s%s}}}\n' \
    "$((t - 501))" "$cc"
}
# mk_transcript <path> <tokens> <ttl> <first-prompt> <last-prompt>
mk_transcript() {
  { user_line "$4"; asst_line "$2" "$3"; [ -n "$5" ] && user_line "$5"; } >"$1"
}

echo "lib: last_cache_ttl"
T="$TEST_ROOT/t1.jsonl"
mk_transcript "$T" 130000 1h "ahoj" ""; assert_eq "ttl: 1h" "1h" "$(last_cache_ttl "$T")"
mk_transcript "$T" 130000 5m "ahoj" ""; assert_eq "ttl: 5m" "5m" "$(last_cache_ttl "$T")"
mk_transcript "$T" 130000 none "ahoj" ""; assert_eq "ttl: none" "" "$(last_cache_ttl "$T")"
{ user_line ahoj; asst_line 130000 1h; asst_line 130000 zero; } >"$T"
assert_eq "ttl: newest nonzero wins" "1h" "$(last_cache_ttl "$T")"
assert_eq "ttl: missing file" "" "$(last_cache_ttl "$TEST_ROOT/nope.jsonl")"

echo "lib: ah_last_prompt_kind"
kind() { mk_transcript "$T" 130000 1h "ahoj" "$1"; ah_last_prompt_kind "$T"; }
assert_eq "kind: user" "user" "$(kind 'pokracuj')"
assert_eq "kind: wake (task-notification)" "wake" "$(kind '<task-notification>Stop hook feedback: [honzapowers auto-handover] cache</task-notification>')"
assert_eq "kind: wake (plain marker)" "wake" "$(kind '[honzapowers auto-handover] wake: run bash x')"
assert_eq "kind: wake (queued-remote)" "wake" "$(kind '<task-notification><type>queued-remote-notifications</type></task-notification>')"
assert_eq "kind: wake (stop hook feedback)" "wake" "$(kind 'Stop hook feedback: [honzapowers auto-handover] At the end')"
assert_eq "kind: other" "other" "$(kind '<task-notification>build done</task-notification>')"
{ user_line "pokracuj"; asst_line 130000 1h
  printf '{"type":"user","message":{"role":"user","content":[{"type":"tool_result","content":"x"}]}}\n'; } >"$T"
assert_eq "kind: tool_result skipped" "user" "$(ah_last_prompt_kind "$T")"
printf '{"type":"assistant"}\n' >"$T"
assert_eq "kind: none" "" "$(ah_last_prompt_kind "$T")"

echo "lib: ah_night_session"
SD="$TEST_ROOT/nightstate"; mkdir -p "$SD"
mk_transcript "$T" 130000 1h "run honzapowers:nocni-beh now" "pozdeji"
ah_night_session "$T" "$SD" k1 && pass "night: yes" || fail "night: yes"
mk_transcript "$T" 130000 1h "ahoj" "honzapowers:nocni-beh pozdeji"
ah_night_session "$T" "$SD" k2 && fail "night: no" || pass "night: no (only in a later prompt)"
mk_transcript "$T" 130000 1h "run honzapowers:nocni-beh now" ""
ah_night_session "$T" "$SD" k3 >/dev/null
rm -f "$T"
ah_night_session "$T" "$SD" k3 && pass "night: cached" || fail "night: cached"

echo "lib: ah_eligible"
SD="$TEST_ROOT/elig"; mkdir -p "$SD"
mk_transcript "$T" 130000 1h "ahoj" ""; ah_eligible "$T" "$SD" e1 && pass "eligible: 130k 1h" || fail "eligible: 130k 1h"
mk_transcript "$T" 119000 1h "ahoj" ""; ah_eligible "$T" "$SD" e2 && fail "eligible: 119k" || pass "eligible: 119k no"
mk_transcript "$T" 130000 5m "ahoj" ""; ah_eligible "$T" "$SD" e3 && fail "eligible: 5m" || pass "eligible: 5m no"
mk_transcript "$T" 130000 1h "ahoj" ""
HONZAPOWERS_AUTO_HANDOVER=0 ah_eligible "$T" "$SD" e4 && fail "eligible: disabled" || pass "eligible: disabled no"
mk_transcript "$T" 130000 1h "honzapowers:nocni-beh" ""; ah_eligible "$T" "$SD" e5 && fail "eligible: night" || pass "eligible: night no"

echo "lib: texts"
ah_config
assert_eq "config: defaults" "120000 55 3300 60" "$AH_TOKENS $AH_MIN $AH_SECS $AH_POLL"
case "$(ah_handover_text)" in "[honzapowers auto-handover] The prompt cache expires"*"away for 55 minutes"*"honzapowers:handover"*) pass "text: handover" ;; *) fail "text: handover" ;; esac
case "$(ah_wake_message k /s)" in "[honzapowers auto-handover] wake: run bash \"\$(ls -d '"*"/hooks/auto-handover' "*"| sort -V | tail -n 1)\" check 'k' '/s' and do exactly what it prints.") pass "text: wake message" ;; *) fail "text: wake message: $(ah_wake_message k /s)" ;; esac
# the wake-up still finds the script after the plugin folder was renamed (sync -> honzapowers~g2, ~g10)
WK="$TEST_ROOT/wk"; mkdir -p "$WK/honzapowers/hooks/lib"
cp "$REPO_ROOT/hooks/lib/auto-handover.sh" "$WK/honzapowers/hooks/lib/"
printf '#!/usr/bin/env bash\necho "ran:old $*"\n' >"$WK/honzapowers/hooks/auto-handover"
WMSG="$(AH_LIB_DIR='' bash -c ". '$WK/honzapowers/hooks/lib/auto-handover.sh'; ah_wake_message k '/s t'")"
WCMD="${WMSG#*wake: run }"; WCMD="${WCMD% and do exactly what it prints.}"
assert_eq "wake: runs from original folder" "ran:old check k /s t" "$(eval "$WCMD" 2>&1)"
mv "$WK/honzapowers" "$WK/honzapowers~g2"
printf '#!/usr/bin/env bash\necho "ran:g2 $*"\n' >"$WK/honzapowers~g2/hooks/auto-handover"
assert_eq "wake: finds renamed folder ~g2" "ran:g2 check k /s t" "$(eval "$WCMD" 2>&1)"
mkdir -p "$WK/honzapowers~g10/hooks"; printf '#!/usr/bin/env bash\necho "ran:g10 $*"\n' >"$WK/honzapowers~g10/hooks/auto-handover"
assert_eq "wake: picks the newest generation (~g10 over ~g2)" "ran:g10 check k /s t" "$(eval "$WCMD" 2>&1)"

# --- stop mode ---------------------------------------------------------------
SDATA="$CLAUDE_PLUGIN_DATA"
mk_input() { # <session> <transcript>
  local f="$TEST_ROOT/in-$RANDOM$RANDOM.json"
  printf '{"session_id":"%s","transcript_path":"%s","hook_event_name":"Stop"}' \
    "$1" "$(json_escape_path "$(native_path "$2")")" >"$f"
  printf '%s' "$f"
}
# run_stop <input-file> [runner...]; sets CODE, ERR, SECS_TAKEN
run_stop() {
  local in="$1" s e
  shift
  s="$(now_ms)"
  ERR="$(env HONZAPOWERS_AUTO_HANDOVER_SECS=2 HONZAPOWERS_AUTO_HANDOVER_POLL=1 "${@:-bash}" "$HOOK" stop <"$in" 2>&1 >/dev/null)"
  CODE=$?
  e="$(now_ms)"
  SECS_TAKEN=$(((e - s) / 1000))
}
st() { printf '%s/%s-%s' "$SDATA" "$1" "$2"; } # state file path: st ah-last key

echo "stop: eligible wakes"
T="$TEST_ROOT/s1.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
run_stop "$(mk_input s1 "$T")"
assert_eq "stop: eligible wakes: exit" 2 "$CODE"
case "$ERR" in *"[honzapowers auto-handover]"*"honzapowers:handover"*) pass "stop: stderr text" ;; *) fail "stop: stderr text: $ERR" ;; esac
[ -f "$(st ah-fired s1)" ] && pass "stop: ah-fired written" || fail "stop: ah-fired written"
[ -f "$(st ah-last s1)" ] && [ -f "$(st ah-path s1)" ] && pass "stop: ah-last, ah-path written" || fail "stop: ah-last, ah-path written"
T="$TEST_ROOT/s1w.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
env HONZAPOWERS_AUTO_HANDOVER_SECS=2 HONZAPOWERS_AUTO_HANDOVER_POLL=1 bash "$WRAPPER" auto-handover stop <"$(mk_input s1x "$T")" >/dev/null 2>&1
assert_eq "stop: wrapper passes exit 2" 2 "$?"

echo "stop: below threshold / 5m / disabled / night / cloud"
T="$TEST_ROOT/s2.jsonl"; mk_transcript "$T" 119000 1h "ahoj" "pokracuj"
run_stop "$(mk_input s2 "$T")"
assert_eq "stop: below threshold: exit" 0 "$CODE"; assert_eq "stop: below threshold: stderr" "" "$ERR"
[ -f "$(st ah-last s2)" ] && [ -f "$(st ah-path s2)" ] && pass "stop: below threshold writes ah-last/ah-path" || fail "stop: below threshold writes ah-last/ah-path"
T="$TEST_ROOT/s3.jsonl"; mk_transcript "$T" 130000 5m "ahoj" "pokracuj"
run_stop "$(mk_input s3 "$T")"; assert_eq "stop: 5m ttl no wake" 0 "$CODE"
T="$TEST_ROOT/s4.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
run_stop "$(mk_input s4 "$T")" env HONZAPOWERS_AUTO_HANDOVER=0 bash
assert_eq "stop: disabled: exit" 0 "$CODE"
[ ! -e "$(st ah-last s4)" ] && pass "stop: disabled writes nothing" || fail "stop: disabled writes nothing"
T="$TEST_ROOT/s5.jsonl"; mk_transcript "$T" 130000 1h "honzapowers:nocni-beh" "pokracuj"
run_stop "$(mk_input s5 "$T")"; assert_eq "stop: night session: exit" 0 "$CODE"
[ "$SECS_TAKEN" -lt 2 ] && pass "stop: night returns at once" || fail "stop: night took ${SECS_TAKEN}s"
T="$TEST_ROOT/s6.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
run_stop "$(mk_input s6 "$T")" env CLAUDE_CODE_REMOTE=true bash
assert_eq "stop: cloud returns at once: exit" 0 "$CODE"
[ "$SECS_TAKEN" -lt 2 ] && [ -f "$(st ah-last s6)" ] && pass "stop: cloud at once, ah-last written" || fail "stop: cloud (${SECS_TAKEN}s)"

echo "stop: wake turns and fired state"
T="$TEST_ROOT/s7.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "[honzapowers auto-handover] wake text"
mkdir -p "$SDATA"; echo "123 4" >"$(st ah-last s7)"; echo "1" >"$(st ah-fired s7)"
run_stop "$(mk_input s7 "$T")"
assert_eq "stop: local wake text keeps ah-fired: exit" 0 "$CODE"
[ -f "$(st ah-fired s7)" ] && pass "stop: local wake text keeps ah-fired" || fail "stop: ah-fired deleted"
assert_eq "stop: wake turn keeps ah-last" "123 4" "$(cat "$(st ah-last s7)")"
T="$TEST_ROOT/s8.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "<task-notification>done</task-notification>"
echo "1" >"$(st ah-fired s8)"
run_stop "$(mk_input s8 "$T")"
assert_eq "stop: fired blocks second: exit" 0 "$CODE"
[ "$SECS_TAKEN" -lt 2 ] && pass "stop: fired blocks second at once" || fail "stop: fired took ${SECS_TAKEN}s"
T="$TEST_ROOT/s9.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
echo "1" >"$(st ah-fired s9)"
run_stop "$(mk_input s9 "$T")"
assert_eq "stop: user prompt clears fired: exit" 2 "$CODE"
[ "$(cat "$(st ah-fired s9)")" != 1 ] && pass "stop: user prompt clears fired (rewritten)" || fail "stop: ah-fired still old"

wait_for() { # <file> [tries x 50 ms]; succeeds once the file exists
  local n=0
  while [ ! -e "$1" ] && [ "$n" -lt "${2:-400}" ]; do sleep 0.05; n=$((n + 1)); done
  [ -e "$1" ]
}
echo "stop: superseded sleeper and transcript growth"
T="$TEST_ROOT/s10.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
IN="$(mk_input s10 "$T")"
( env HONZAPOWERS_AUTO_HANDOVER_SECS=4 HONZAPOWERS_AUTO_HANDOVER_POLL=1 bash "$HOOK" stop <"$IN" >/dev/null 2>&1; echo $? >"$TEST_ROOT/c10a" ) &
wait_for "$(st ah-arm s10)" || fail "stop: first sleeper never armed"
env HONZAPOWERS_AUTO_HANDOVER_SECS=4 HONZAPOWERS_AUTO_HANDOVER_POLL=1 bash "$HOOK" stop <"$IN" >/dev/null 2>&1
assert_eq "stop: superseded sleeper: second" 2 "$?"
wait
assert_eq "stop: superseded sleeper exits 0" 0 "$(cat "$TEST_ROOT/c10a")"
T="$TEST_ROOT/s11.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
IN="$(mk_input s11 "$T")"
( env HONZAPOWERS_AUTO_HANDOVER_SECS=8 HONZAPOWERS_AUTO_HANDOVER_POLL=1 bash "$HOOK" stop <"$IN" >/dev/null 2>&1; echo $? >"$TEST_ROOT/c11" ) &
wait_for "$(st ah-base s11)" || fail "stop: first round never recorded its baseline"
printf '{"type":"assistant","message":{"usage":{"input_tokens":1}}}\n' >>"$T"
wait
assert_eq "stop: transcript growth cancels" 0 "$(cat "$TEST_ROOT/c11")"
T="$TEST_ROOT/s12.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
IN="$(mk_input s12 "$T")"
( env HONZAPOWERS_AUTO_HANDOVER_SECS=4 HONZAPOWERS_AUTO_HANDOVER_POLL=3 bash "$HOOK" stop <"$IN" >/dev/null 2>&1; echo $? >"$TEST_ROOT/c12" ) &
wait_for "$(st ah-arm s12)" || fail "stop: hook never armed"
printf '{"type":"assistant","message":{"content":"late write without usage"}}\n' >>"$T"
wait
assert_eq "stop: no self-cancel after late transcript write" 2 "$(cat "$TEST_ROOT/c12")"

# --- prompt mode (cloud) -------------------------------------------------------
# run_prompt <session> <transcript> <prompt-text> [env VAR=val ...]; sets OUT, CODE, CTX, JSON_OK
run_prompt() {
  local f="$TEST_ROOT/pin-$RANDOM$RANDOM.json" sess="$1" tr="$2" pr="$3"
  shift 3
  printf '{"session_id":"%s","transcript_path":"%s","hook_event_name":"UserPromptSubmit","prompt":"%s"}' \
    "$sess" "$(json_escape_path "$(native_path "$tr")")" "$pr" >"$f"
  OUT="$(env CLAUDE_CODE_REMOTE=true "$@" bash "$HOOK" prompt <"$f" 2>/dev/null)"
  CODE=$?
  CTX=""; JSON_OK=1
  [ -z "$OUT" ] && return
  CTX="$(printf '%s' "$OUT" | node -e '
    let s = "";
    process.stdin.on("data", d => (s += d)).on("end", () => {
      try {
        const h = JSON.parse(s).hookSpecificOutput;
        if (!h || h.hookEventName !== "UserPromptSubmit" || typeof h.additionalContext !== "string") process.exit(2);
        process.stdout.write(h.additionalContext);
      } catch (e) { process.exit(3); }
    });' 2>/dev/null)"
  JSON_OK=$?
}
silent_prompt() { [ "$CODE" -eq 0 ] && [ -z "$OUT" ] && pass "$1" || fail "$1: code $CODE out ${OUT:0:120}"; }
now_s() { date +%s; }

echo "prompt: cloud schedules"
T="$TEST_ROOT/p1.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "x"
run_prompt p1 "$T" "hi $SENTINEL"
[ "$JSON_OK" -eq 0 ] && pass "prompt: json valid" || fail "prompt: json ($JSON_OK): ${OUT:0:200}"
for needle in "send_later" "delay_minutes 55" "check 'p1'" "[honzapowers auto-handover]"; do
  case "$CTX" in *"$needle"*) pass "prompt: context has '$needle'" ;; *) fail "prompt: context lacks '$needle': $CTX" ;; esac
done
[ -f "$(st ah-pending p1)" ] && pass "prompt: ah-pending written" || fail "prompt: ah-pending"
run_prompt p1 "$T" "again"; silent_prompt "prompt: pending blocks"
echo $(($(now_s) - 700)) >"$(st ah-pending p1)"
run_prompt p1 "$T" "again"
[ "$JSON_OK" -eq 0 ] && [ "$(cat "$(st ah-pending p1)")" -gt "$(now_s)" ] && pass "prompt: stale pending reschedules" || fail "prompt: stale pending"
if grep -rq "$SENTINEL" "$SDATA/ah-pending-p1" "$SDATA/ah-last-p1" 2>/dev/null || [[ "$OUT" == *"$SENTINEL"* ]]; then fail "prompt: sentinel leak"; else pass "prompt: no sentinel leak"; fi
grep -rq "$SENTINEL" "$SDATA" 2>/dev/null && fail "prompt: sentinel in state dir" || pass "prompt: no sentinel in state dir"

echo "prompt: silent cases"
T="$TEST_ROOT/p2.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "x"
OUT="$(printf '{"session_id":"p2","transcript_path":"%s","prompt":"hi"}' "$T" | env -u CLAUDE_CODE_REMOTE bash "$HOOK" prompt 2>/dev/null)"
[ -z "$OUT" ] && pass "prompt: local silent" || fail "prompt: local silent"
run_prompt p3 "$T" "<task-notification>x</task-notification>"; silent_prompt "prompt: notification silent"
run_prompt p3b "$T" "[honzapowers auto-handover] wake"; silent_prompt "prompt: marker silent"
T="$TEST_ROOT/p4.jsonl"; mk_transcript "$T" 100000 1h "ahoj" "x"
run_prompt p4 "$T" "hi"; silent_prompt "prompt: below threshold silent"
T="$TEST_ROOT/p5.jsonl"; mk_transcript "$T" 130000 5m "ahoj" "x"
run_prompt p5 "$T" "hi"; silent_prompt "prompt: 5m ttl silent"

echo "prompt: cloud without a local transcript"
NT="$TEST_ROOT/missing-transcript.jsonl"
run_prompt r1 "$NT" "hi $SENTINEL"
[ "$JSON_OK" -eq 0 ] && pass "remote: json valid" || fail "remote: json ($JSON_OK): ${OUT:0:200}"
for needle in "get_session" "used_tokens" "120000" "send_later" "delay_minutes 55" "delete_trigger" "wake (no transcript)" "honzapowers:handover" "<<<" ">>>" "If the user wrote after" "nocni-beh"; do
  case "$CTX" in *"$needle"*) pass "remote: context has '$needle'" ;; *) fail "remote: context lacks '$needle': $CTX" ;; esac
done
case "$CTX" in *" check '"*) fail "remote: must not point to the stateful check" ;; *) pass "remote: no stateful check" ;; esac
[[ "$OUT" == *"$SENTINEL"* ]] && fail "remote: sentinel leak" || pass "remote: no sentinel leak"
[ -e "$(st ah-pending r1)" ] && fail "remote: wrote state" || pass "remote: no state written"
run_prompt r2 "$NT" "hi" HONZAPOWERS_AUTO_HANDOVER_TOKENS=90000 HONZAPOWERS_AUTO_HANDOVER_MIN=40
case "$CTX" in *"90000"*"delay_minutes 40"*) pass "remote: env thresholds" ;; *) fail "remote: env thresholds: $CTX" ;; esac
run_prompt r3 "$NT" "hi" HONZAPOWERS_AUTO_HANDOVER=0; silent_prompt "remote: disabled silent"
run_prompt r4 "$NT" "[honzapowers auto-handover] wake (no transcript): x"; silent_prompt "remote: own wake silent"
run_prompt r5 "$NT" "spust honzapowers:nocni-beh docs/noc.md"; silent_prompt "remote: night run silent"
OUT="$(printf '{"session_id":"r6","transcript_path":"%s","prompt":"hi"}' "$NT" | env -u CLAUDE_CODE_REMOTE bash "$HOOK" prompt 2>/dev/null)"
[ -z "$OUT" ] && pass "remote: local without transcript silent" || fail "remote: local silent"
CHAT="$TEST_ROOT/chat-r7"; mkdir -p "$CHAT"
OUT="$(cd "$CHAT" && printf '{"session_id":"r7","transcript_path":"%s","prompt":"hi"}' "$NT" | env CLAUDE_CODE_REMOTE=true CLAUDE_CODE_PROJECTS_SESSION=1 bash "$HOOK" prompt 2>/dev/null)"
[ -z "$OUT" ] && pass "remote: project chat (no repo) silent" || fail "remote: project chat silent: ${OUT:0:120}"
THR="$TEST_ROOT/thread-r8"; mkdir -p "$THR/repo"; git -C "$THR/repo" init -q
OUT="$(cd "$THR" && printf '{"session_id":"r8","transcript_path":"%s","prompt":"hi"}' "$NT" | env CLAUDE_CODE_REMOTE=true CLAUDE_CODE_PROJECTS_SESSION=1 bash "$HOOK" prompt 2>/dev/null)"
case "$OUT" in *get_session*) pass "remote: project thread (repo below) asks" ;; *) fail "remote: project thread: ${OUT:0:120}" ;; esac

# --- check mode --------------------------------------------------------------
# run_check <key> [env...]; sets OUT, CODE
run_check() {
  local k="$1"; shift
  OUT="$(env "$@" bash "$HOOK" check "$k" "$SDATA" 2>/dev/null)"; CODE=$?
}
seed() { # <key> <age-seconds> <transcript>
  mkdir -p "$SDATA"
  echo "$(($(now_s) - $2)) 9" >"$(st ah-last "$1")"
  printf '%s\n' "$3" >"$(st ah-path "$1")"
  echo "$(now_s)" >"$(st ah-pending "$1")"
}
NOTHING="[honzapowers auto-handover] Nothing to do. Reply with only this Czech sentence and do nothing else: Automatický handover (plugin honzapowers) se nespustil, protože není potřeba: handover už proběhl, kontext je malý, nebo je funkce vypnutá."
echo "check"
T="$TEST_ROOT/c1.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "x"
seed c1 3300 "$T"; run_check c1
case "$OUT" in "[honzapowers auto-handover] The prompt cache expires"*"honzapowers:handover"*) pass "check: due -> handover" ;; *) fail "check: due: $OUT" ;; esac
[ -f "$(st ah-fired c1)" ] && [ ! -e "$(st ah-pending c1)" ] && pass "check: due sets fired, clears pending" || fail "check: due state"
seed c2 1200 "$T"; run_check c2
case "$OUT" in *"Not due yet"*"delay_minutes 35"*'name "auto-handover"'*"check 'c2'"*"je odložený"*"za 35 min"*) pass "check: reschedule at 20 min" ;; *) fail "check: reschedule: $OUT" ;; esac
[ -f "$(st ah-pending c2)" ] && [ ! -e "$(st ah-fired c2)" ] && pass "check: reschedule writes pending, no fired" || fail "check: reschedule state"
seed c3 3300 "$T"; echo 1 >"$(st ah-fired c3)"; run_check c3; assert_eq "check: fired -> nothing" "$NOTHING" "$OUT"
seed c4 3300 "$T"; run_check c4 HONZAPOWERS_AUTO_HANDOVER=0; assert_eq "check: disabled -> nothing" "$NOTHING" "$OUT"
run_check c5-missing; assert_eq "check: missing state -> nothing" "$NOTHING" "$OUT"
T6="$TEST_ROOT/c6.jsonl"; mk_transcript "$T6" 100000 1h "ahoj" "x"
seed c6 3300 "$T6"; run_check c6; assert_eq "check: below threshold -> nothing" "$NOTHING" "$OUT"
# a wake turn must not move ah-last
seed c7 3300 "$T"; run_check c7
before="$(cat "$(st ah-last c7)")"
T7="$TEST_ROOT/c7.jsonl"; mk_transcript "$T7" 130000 1h "ahoj" "[honzapowers auto-handover] wake: run bash x"
run_stop "$(mk_input c7 "$T7")"
assert_eq "check: stale wake does not move ah-last" "$before" "$(cat "$(st ah-last c7)")"

# --- pre-done review fixes -----------------------------------------------------
echo "review: marker pasted mid-text is a user prompt"
assert_eq "kind: marker mid-text is user" "user" "$(kind 'viz [honzapowers auto-handover] v textu')"
echo "review: wake text outside the tail window"
T="$TEST_ROOT/w1.jsonl"
{ user_line "ahoj"; asst_line 130000 1h; user_line "<task-notification>Stop hook feedback: [honzapowers auto-handover] x</task-notification>"
  for i in 1 2 3 4 5 6 7 8; do printf '{"type":"assistant","message":{"content":"%080d"}}\n' 0; done; } >"$T"
assert_eq "kind: wake beyond tail window" "wake" "$(USAGE_TAIL_BYTES=300 ah_last_prompt_kind "$T")"
echo "review: wall clock decides, not summed sleeps"
SHIM="$TEST_ROOT/shim"; mkdir -p "$SHIM"
REALDATE="$(command -v date)"
cat >"$SHIM/date" <<SH
#!/usr/bin/env bash
if [ "\${1:-}" = "+%s" ] && [ -f "$TEST_ROOT/jump" ]; then echo \$(( \$($REALDATE +%s) + 3600 )); else exec $REALDATE "\$@"; fi
SH
chmod +x "$SHIM/date"
T="$TEST_ROOT/j1.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "pokracuj"
IN="$(mk_input j1 "$T")"
( wait_for "$(st ah-arm j1)"; : >"$TEST_ROOT/jump" ) &
s0="$(now_ms)"
env PATH="$SHIM:$PATH" HONZAPOWERS_AUTO_HANDOVER_SECS=12 HONZAPOWERS_AUTO_HANDOVER_POLL=1 bash "$HOOK" stop <"$IN" >/dev/null 2>&1
jc=$?; js=$((($(now_ms) - s0) / 1000))
wait
rm -f "$TEST_ROOT/jump"
assert_eq "stop: clock jump fires: exit" 2 "$jc"
[ "$js" -lt 9 ] && pass "stop: clock jump fires early (${js}s)" || fail "stop: clock jump ignored (${js}s)"

# --- cloud: the Stop hook arms the wake-up (a single long turn crosses the threshold) ---
# run_stop_cloud <session> <transcript> [env VAR=val ...]; sets OUT (stdout), CODE, DEC (decision), REASON
run_stop_cloud() {
  local sess="$1" tr="$2" in
  shift 2
  in="$(mk_input "$sess" "$tr")"
  OUT="$(env CLAUDE_CODE_REMOTE=true "$@" bash "$HOOK" stop-cloud <"$in" 2>/dev/null)"
  CODE=$?
  DEC=""; REASON=""
  [ -z "$OUT" ] && return
  REASON="$(printf '%s' "$OUT" | node -e '
    let s = "";
    process.stdin.on("data", d => (s += d)).on("end", () => {
      try { const j = JSON.parse(s); if (j.decision !== "block") process.exit(2); process.stdout.write(j.reason); }
      catch (e) { process.exit(3); }
    });' 2>/dev/null)"
  DEC=$?
}
echo "stop cloud: a project's chat session (no repo here or below) never arms"
CH="$TEST_ROOT/chat-dir"; mkdir -p "$CH"
T="$TEST_ROOT/kc.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "udelej audit"
OUT="$(cd "$CH" && env CLAUDE_CODE_REMOTE=true CLAUDE_CODE_PROJECTS_SESSION=1 bash "$HOOK" stop-cloud <"$(mk_input kc "$T")" 2>/dev/null)"
[ -z "$OUT" ] && [ ! -e "$(st ah-pending kc)" ] && pass "stop cloud: project chat silent" || fail "stop cloud: project chat: $OUT"
echo "stop cloud: arms the wake-up when eligible"
T="$TEST_ROOT/k1.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "udelej audit"
run_stop_cloud k1 "$T"
assert_eq "stop cloud: exit" 0 "$CODE"
assert_eq "stop cloud: block decision (0 = valid block json)" 0 "$DEC"
for needle in "send_later" "delay_minutes 55" "check 'k1'" "[honzapowers auto-handover]"; do
  case "$REASON" in *"$needle"*) pass "stop cloud: reason has '$needle'" ;; *) fail "stop cloud: reason lacks '$needle': $REASON" ;; esac
done
[ -f "$(st ah-pending k1)" ] && pass "stop cloud: ah-pending written" || fail "stop cloud: state"
run_stop_cloud k1 "$T"; [ -z "$OUT" ] && [ "$CODE" -eq 0 ] && pass "stop cloud: pending blocks a second arming" || fail "stop cloud: second arming: ${OUT:0:100}"
echo $(($(now_s) - 700)) >"$(st ah-pending k1)"
run_stop_cloud k1 "$T"; assert_eq "stop cloud: stale pending re-arms" 0 "$DEC"
echo "stop cloud: silent cases"
T="$TEST_ROOT/k2.jsonl"; mk_transcript "$T" 100000 1h "ahoj" "x"
run_stop_cloud k2 "$T"; [ -z "$OUT" ] && pass "stop cloud: below threshold silent" || fail "stop cloud: below threshold: $OUT"
T="$TEST_ROOT/k3.jsonl"; mk_transcript "$T" 130000 5m "ahoj" "x"
run_stop_cloud k3 "$T"; [ -z "$OUT" ] && pass "stop cloud: 5m ttl silent" || fail "stop cloud: 5m ttl: $OUT"
T="$TEST_ROOT/k4.jsonl"; mk_transcript "$T" 130000 1h "honzapowers:nocni-beh" "x"
run_stop_cloud k4 "$T"; [ -z "$OUT" ] && pass "stop cloud: night silent" || fail "stop cloud: night: $OUT"
T="$TEST_ROOT/k5.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "x"
run_stop_cloud k5 "$T" HONZAPOWERS_AUTO_HANDOVER=0; [ -z "$OUT" ] && pass "stop cloud: disabled silent" || fail "stop cloud: disabled: $OUT"
T="$TEST_ROOT/k6.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "<task-notification>done</task-notification>"
echo 1 >"$(st ah-fired k6)"
run_stop_cloud k6 "$T"; [ -z "$OUT" ] && pass "stop cloud: fired silent" || fail "stop cloud: fired: $OUT"
T="$TEST_ROOT/k7.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "[honzapowers auto-handover] wake: run bash x"
run_stop_cloud k7 "$T"; [ -z "$OUT" ] && [ ! -e "$(st ah-pending k7)" ] && pass "stop cloud: wake turn silent, no arming" || fail "stop cloud: wake turn: $OUT"
T="$TEST_ROOT/k8.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "Stop hook feedback: [honzapowers auto-handover] At the end of this turn"
run_stop_cloud k8 "$T"; [ -z "$OUT" ] && pass "stop cloud: own feedback turn does not re-arm" || fail "stop cloud: feedback turn: $OUT"

echo "stop-cloud: only in the cloud; the async stop hook never blocks"
T="$TEST_ROOT/k9.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "x"
OUT="$(env -u CLAUDE_CODE_REMOTE bash "$HOOK" stop-cloud <"$(mk_input k9 "$T")" 2>/dev/null)"
[ -z "$OUT" ] && [ ! -e "$(st ah-pending k9)" ] && pass "stop-cloud: local silent" || fail "stop-cloud: local: $OUT"
T="$TEST_ROOT/k10.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "x"
OUT="$(env CLAUDE_CODE_REMOTE=true bash "$HOOK" stop <"$(mk_input k10 "$T")" 2>/dev/null)"
[ -z "$OUT" ] && [ ! -e "$(st ah-pending k10)" ] && pass "stop (async) in the cloud never blocks or arms" || fail "stop (async) cloud: $OUT"
echo "hooks.json: the blocking Stop hook is synchronous"
node -e '
  const h = JSON.parse(require("fs").readFileSync(process.argv[1])).hooks.Stop.flatMap(x => x.hooks);
  const a = h.find(x => / stop$/.test(x.command)), c = h.find(x => /stop-cloud$/.test(x.command));
  if (!a || !a.asyncRewake || a.timeout !== 3600) process.exit(2);
  if (!c || c.asyncRewake || !(c.timeout <= 10)) process.exit(3);' "$REPO_ROOT/hooks/hooks.json"
assert_eq "hooks.json: async stop + synchronous stop-cloud" 0 "$?"

# --- a handover already written in this session (0.10.3) ----------------------
skill_line() { printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"t1","name":"Skill","input":{"skill":"%s"}}]}}\n' "$1"; }
echo "handover done: not eligible"
SD="$TEST_ROOT/hd"; mkdir -p "$SD"
hd() { # <name> <expected: yes|no> <lines...>: transcript = user, usage, then the given lines; "yes" = eligible
  local name="$1" want="$2" got=no
  shift 2
  mk_transcript "$T" 130000 1h "ahoj" ""
  [ "$#" -gt 0 ] && printf '%s\n' "$@" >>"$T"
  rm -f "$SD"/ah-night-*
  ah_eligible "$T" "$SD" "hd$RANDOM" && got=yes
  assert_eq "$name" "$want" "$got"
}
T="$TEST_ROOT/hd.jsonl"
SK="$(skill_line honzapowers:handover)"
hd "handover: no skill call -> eligible" yes "$(user_line 'pokracuj')"
hd "handover: skill after last prompt -> not eligible" no "$(user_line 'udelej handover')" "$SK"
hd "handover: only an other skill -> eligible" yes "$(user_line 'x')" "$(skill_line honzapowers:pre-done)"
hd "handover: new prompt after the handover -> eligible" yes "$(user_line 'handover')" "$SK" "$(user_line 'jeste jedna vec')"
hd "handover: task-notification after it does not count as a prompt" no "$(user_line 'handover')" "$SK" "$(user_line '<task-notification>CI done</task-notification>')"
hd "handover: stop hook feedback after it does not count" no "$(user_line 'handover')" "$SK" "$(user_line 'Stop hook feedback:\n[command hook 1]: commit')"
hd "handover: wake text after it does not count" no "$(user_line 'handover')" "$SK" "$(user_line '[honzapowers auto-handover] wake: run bash x')"
hd "handover: slash command is the prompt itself" no "$(user_line '<command-message>handover</command-message>\n<command-name>/handover</command-name>')"
hd "handover: plugin-qualified slash command" no "$(user_line '<command-message>honzapowers:handover</command-message>\n<command-name>/honzapowers:handover</command-name>')"
echo "handover done: check and stop"
T="$TEST_ROOT/hd2.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "udelej handover"; skill_line honzapowers:handover >>"$T"
seed hd2 3300 "$T"; run_check hd2; assert_eq "check: handover already done -> nothing" "$NOTHING" "$OUT"
T="$TEST_ROOT/hd3.jsonl"; mk_transcript "$T" 130000 1h "ahoj" "udelej handover"; skill_line honzapowers:handover >>"$T"
run_stop "$(mk_input hd3 "$T")"
assert_eq "stop: handover already done: exit" 0 "$CODE"
[ "$SECS_TAKEN" -lt 2 ] && pass "stop: handover already done returns at once" || fail "stop: waited ${SECS_TAKEN}s"
run_stop_cloud hd3 "$T"; [ -z "$OUT" ] && pass "stop cloud: handover already done is silent" || fail "stop cloud: $OUT"

summary test-auto-handover
