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
case "$(ah_wake_message k /s)" in "[honzapowers auto-handover] wake: run bash '"*"/hooks/auto-handover' check 'k' '/s' and do exactly what it prints.") pass "text: wake message" ;; *) fail "text: wake message: $(ah_wake_message k /s)" ;; esac

summary test-auto-handover
