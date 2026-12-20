# Helpers for hooks/auto-handover. Sourced after common.sh and usage.sh. No jq.

AH_MARKER='[honzapowers auto-handover]'
AH_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"

ah_num() { # <value> <default>; prints value when a positive integer
  case "$1" in '' | *[!0-9]* | 0) printf '%s' "$2" ;; *) printf '%s' "$1" ;; esac
}

ah_config() {
  AH_TOKENS="$(ah_num "${HONZAPOWERS_AUTO_HANDOVER_TOKENS:-}" 120000)"
  AH_MIN="$(ah_num "${HONZAPOWERS_AUTO_HANDOVER_MIN:-}" 55)"
  AH_SECS="$(ah_num "${HONZAPOWERS_AUTO_HANDOVER_SECS:-}" $((AH_MIN * 60)))"
  AH_POLL="$(ah_num "${HONZAPOWERS_AUTO_HANDOVER_POLL:-}" 60)"
}

ah_last_prompt_kind() { # $1 = transcript; prints wake | other | user | nothing
  local f="$1" line
  [ -f "$f" ] || return 0
  # Text prompts only: message content is a string (tool results use an array).
  line="$(tail -c "$USAGE_TAIL_BYTES" "$f" 2>/dev/null | grep '"type":"user"' \
    | grep '"role":"user","content":"' | tail -n 1)"
  # Nothing in the tail (a long turn pushed the last prompt out): look once in the whole file.
  [ -n "$line" ] || line="$(grep '"type":"user"' "$f" 2>/dev/null | grep '"role":"user","content":"' | tail -n 1)"
  [ -n "$line" ] || return 0
  line="${line#*\"role\":\"user\",\"content\":\"}"
  case "$line" in
    "<task-notification>"*)
      case "$line" in
        *"$AH_MARKER"* | *queued-remote-notifications*) printf wake ;;
        *) printf other ;;
      esac ;;
    "$AH_MARKER"*) printf wake ;;
    "Stop hook feedback"*"$AH_MARKER"*) printf wake ;; # our own cloud arming turn
    *) printf user ;;
  esac
}

ah_night_session() { # <transcript> <state_dir> <key>; succeeds for a nocni-beh night run
  local f="$1" dir="$2" key="$3" cache="$2/ah-night-$3" first v
  if [ -f "$cache" ]; then
    v="$(head -c 4 "$cache" 2>/dev/null)"
    [ "$v" = yes ]
    return
  fi
  [ -f "$f" ] || return 1
  first="$(head -c 200000 "$f" 2>/dev/null | grep '"type":"user"' \
    | grep -m 1 '"role":"user","content":"')"
  case "$first" in *honzapowers:nocni-beh*) v=yes ;; *) v=no ;; esac
  mkdir -p "$dir" 2>/dev/null && printf '%s\n' "$v" >"$cache" 2>/dev/null
  [ "$v" = yes ]
}

ah_eligible() { # <transcript> <state_dir> <key>; cheapest checks first
  ah_config
  [ "${HONZAPOWERS_AUTO_HANDOVER:-1}" = 0 ] && return 1
  ah_night_session "$1" "$2" "$3" && return 1
  # A project's chat session needs no handover: the platform summarizes it.
  local c
  c="$(to_bash_path "$(json_string cwd)")"
  project_chat_session "${c:-$PWD}" && return 1
  local tokens USAGE_FULL_SCAN=0
  tokens="$(last_context_tokens "$1")" || return 1
  case "$tokens" in '' | *[!0-9]*) return 1 ;; esac
  [ "$tokens" -ge "$AH_TOKENS" ] || return 1
  [ "$(last_cache_ttl "$1")" = 1h ] || return 1
  ah_handover_done "$1" && return 1
  return 0
}

ah_handover_done() { # <transcript>; succeeds when the handover skill ran after the last real user prompt
  # A session whose handover is written and whose work continued elsewhere needs no
  # second one. Task notifications, hook feedback and our own wake texts are not prompts.
  local f="$1" h p
  [ -f "$f" ] || return 1
  h="$(grep -n -E '"name":"Skill","input":\{"skill":"honzapowers:handover"|"role":"user","content":"<command-message>[^"]*<command-name>/(honzapowers:)?handover</command-name>' "$f" 2>/dev/null | tail -n 1)"
  h="${h%%:*}"
  [ -n "$h" ] || return 1
  p="$(grep -n '"role":"user","content":"' "$f" 2>/dev/null \
    | grep -v -F -e '"content":"<task-notification>' -e '"content":"Stop hook feedback' -e "\"content\":\"$AH_MARKER" | tail -n 1)"
  p="${p%%:*}"
  [ -z "$p" ] || [ "$h" -ge "$p" ]
}

ah_handover_text() {
  ah_config
  printf '%s' "$AH_MARKER The prompt cache expires in about 5 minutes and the user has been away for $AH_MIN minutes. Unless this session is a nocni-beh night run (then reply one line and do nothing), run the honzapowers:handover skill now in auto mode: ask nothing, run no pre-done (record code changed since the last pre-done as unfinished, pre-done pending), schedule nothing. End with one Czech line naming the handover file, then the ready sentence for the new session alone in a fenced code block."
}

ah_wake_message() { # <key> <state_dir>
  # The plugin folder can be renamed (honzapowers -> honzapowers~g2) by a sync while the wake-up waits,
  # so the script is looked up when the wake-up fires: newest of <base> and <base>~gN.
  local root="${AH_LIB_DIR%/hooks/lib}" base parent
  base="${root##*/}"; base="${base%%~g[0-9]*}"; parent="${root%/*}"
  printf '%s' "$AH_MARKER wake: run bash \"\$(ls -d '$parent/$base/hooks/auto-handover' '$parent/$base~g'*'/hooks/auto-handover' 2>/dev/null | sort -V | tail -n 1)\" check '$1' '$2' and do exactly what it prints."
}

ah_pending_fresh() { # <state_dir> <key>; succeeds while a wake-up is expected (not overdue by 10 min)
  local p=0 now
  [ -f "$1/ah-pending-$2" ] && p="$(head -c 20 "$1/ah-pending-$2" 2>/dev/null)"
  case "$p" in '' | *[!0-9]*) p=0 ;; esac
  now="$(date +%s)"
  [ "$p" -gt 0 ] && [ "$p" -ge $((now - 600)) ]
}

ah_schedule_text() { # <key> <state_dir>; the instruction to schedule the single cloud wake-up
  printf '%s' "$AH_MARKER At the end of this turn, after your answer, call send_later once with delay_minutes $AH_MIN, name \"auto-handover\", and exactly this message: $(ah_wake_message "$1" "$2") Do not mention it to the user."
}

ah_arm_pending() { # <state_dir> <key>; records when the wake-up should arrive
  mkdir -p "$1" 2>/dev/null || return 1
  printf '%s\n' $(($(date +%s) + AH_MIN * 60)) >"$1/ah-pending-$2" 2>/dev/null
}

# --- cloud sessions without a local transcript -----------------------------------
# In cloud and project sessions the hooks run in the tool container; the transcript
# lives with the agent loop elsewhere, and the container (with CLAUDE_PLUGIN_DATA) is
# recreated after a break. So this path keeps no state and reads no transcript: the
# model measures the context with get_session and the wake-up carries its own rules.

ah_remote_wake_message() {
  ah_config
  printf '%s' "$AH_MARKER wake (no transcript): If you scheduled a newer auto-handover wake-up after the one that delivered this message, or a handover already ran since the user's last message, end the turn silently. If a real user message (not an $AH_MARKER text) arrived after the turn that scheduled this wake-up, call send_later again with delay_minutes $AH_MIN, initiation own_followup, name \"auto-handover\" and this same message, then end silently. Otherwise call get_session (claude-code-remote) without arguments; if external_metadata.context_usage.used_tokens is below $AH_TOKENS, end silently. Otherwise: $(ah_handover_text)"
}

ah_remote_measure_text() {
  ah_config
  printf '%s' "$AH_MARKER Skip this in a nocni-beh night run. At the end of this turn, after your answer, call get_session (claude-code-remote) without arguments. If external_metadata.context_usage.used_tokens is at least $AH_TOKENS: cancel the auto-handover wake-up you scheduled earlier in this session, if one has not fired yet (delete_trigger with its trigger_id), then call send_later once with delay_minutes $AH_MIN, initiation own_followup, name \"auto-handover\", and as the message exactly the text between <<< and >>>: <<<$(ah_remote_wake_message)>>> Below $AH_TOKENS do nothing more. Do not mention any of this to the user."
}
