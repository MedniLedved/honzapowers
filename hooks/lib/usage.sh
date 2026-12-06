# Transcript usage parser shared by hooks/user-prompt-submit and
# scripts/session-metrics. Sourced, not executed. No jq.
#
# The transcript JSONL (undocumented format) records per response:
#   "usage":{"input_tokens":N,"cache_creation_input_tokens":N,"cache_read_input_tokens":N,...}
# Their sum is the context size at that response. Several lines of one response
# repeat the same usage; zero sums (API errors, synthetic messages) are skipped.

USAGE_TAIL_BYTES="${USAGE_TAIL_BYTES:-2000000}"

usage_input_sum() { # $1 = usage object text; sets USAGE_SUM (no subshells: forks are slow on Windows)
  local k re
  USAGE_SUM=0
  for k in input_tokens cache_creation_input_tokens cache_read_input_tokens; do
    re="\"$k\":[[:space:]]*([0-9]+)"
    [[ $1 =~ $re ]] && USAGE_SUM=$((USAGE_SUM + BASH_REMATCH[1]))
  done
}

last_context_tokens() { # $1 = transcript path; prints tokens; returns 1 (none), 2 (none, after a full scan)
  local f="$1" u last="" scanned=""
  [ -f "$f" ] || return 1
  # Each usage object up to its first '}' holds the three input keys
  # (nested objects come after them). The newest non-zero record wins.
  while IFS= read -r u; do
    usage_input_sum "$u"
    [ "$USAGE_SUM" -gt 0 ] && last="$USAGE_SUM"
  done < <(tail -c "$USAGE_TAIL_BYTES" "$f" 2>/dev/null | grep '"type":"assistant"' \
    | grep -o '"usage":{[^}]*' | tail -n 20)
  scanned=""
  if [ -z "$last" ] && [ "${USAGE_FULL_SCAN:-1}" = 1 ]; then
    scanned=1
    # Nothing in the tail (one huge line, e.g. a large tool result): scan the
    # whole file once before the caller falls back to a size estimate.
    while IFS= read -r u; do
      usage_input_sum "$u"
      [ "$USAGE_SUM" -gt 0 ] && last="$USAGE_SUM"
    done < <(grep '"type":"assistant"' "$f" 2>/dev/null | grep -o '"usage":{[^}]*' | tail -n 20)
  fi
  [ -n "$last" ] || { [ -n "$scanned" ] && return 2; return 1; }
  printf '%s' "$last"
}

file_size_tokens() { # $1 = transcript path; rough fallback: bytes / 6
  # Measured on 2.1.321 transcripts: ~5-6 bytes of JSONL per context token.
  local n
  n="$(wc -c <"$1" 2>/dev/null | tr -d ' ')"
  case "$n" in '' | *[!0-9]*) return 1 ;; esac
  printf '%s' "$((n / 6))"
}

last_cache_ttl() { # $1 = transcript path; prints 1h, 5m or nothing
  # Newest "cache_creation":{5m,1h} record with a non-zero sum wins (pure cache
  # reads write 0/0). Same tail window as last_context_tokens, no full scan.
  local f="$1" u re ttl="" a b
  [ -f "$f" ] || return 0
  while IFS= read -r u; do
    a=0 b=0
    re='"ephemeral_5m_input_tokens":[[:space:]]*([0-9]+)'
    [[ $u =~ $re ]] && a="${BASH_REMATCH[1]}"
    re='"ephemeral_1h_input_tokens":[[:space:]]*([0-9]+)'
    [[ $u =~ $re ]] && b="${BASH_REMATCH[1]}"
    if [ "$b" -gt 0 ]; then ttl=1h; elif [ "$a" -gt 0 ]; then ttl=5m; fi
  done < <(tail -c "$USAGE_TAIL_BYTES" "$f" 2>/dev/null | grep -o '"cache_creation":{[^}]*' | tail -n 20)
  [ -z "$ttl" ] || printf '%s' "$ttl"
}
