#!/usr/bin/env bash
# Static checks for skills, agents, policy rule IDs and the rule ledger.
# Run: bash tests/test-components.sh
set -uo pipefail

. "$(dirname "$0")/lib.sh"

frontmatter() { # <file> <key>; prints the value of a top-level frontmatter key
  awk -v k="$2" 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit }
    NR > 1 { i = index($0, ":"); if (i && substr($0, 1, i - 1) == k) { v = substr($0, i + 1); sub(/^ +/, "", v); print v; exit } }' "$1"
}

echo "Skills"
for d in "$REPO_ROOT"/skills/*/; do
  name="$(basename "$d")"
  f="$d/SKILL.md"
  [ -f "$f" ] && pass "$name: SKILL.md exists" || { fail "$name: no SKILL.md"; continue; }
  assert_eq "$name: name matches dir" "$name" "$(frontmatter "$f" name)"
  desc="$(frontmatter "$f" description)"
  case "$desc" in "Use when "*) pass "$name: description starts with 'Use when'" ;; *) fail "$name: description '$desc'" ;; esac
  [ "${#desc}" -le 300 ] && pass "$name: description ${#desc} <= 300 chars" || fail "$name: description ${#desc} chars"
  words="$(wc -w <"$f" | tr -d ' ')"
  [ "$words" -le 1000 ] && pass "$name: body $words <= 1000 words" || fail "$name: body $words words"
  case "$name" in pre-done | kontrola-planu | skilly-kdy-ktery | mesicni-projektove-retro | nocni-beh) continue ;; esac # pre-done and kontrola-planu review text, they do not measure a session
  grep -q 'scripts/session-metrics" --session "${CLAUDE_SESSION_ID}"' "$f" && pass "$name: runs session-metrics by session id" \
    || fail "$name: does not run session-metrics by session id"
done
assert_eq "retro model" sonnet "$(frontmatter "$REPO_ROOT/skills/retro/SKILL.md" model)"
grep -q "Never create a project \`CLAUDE.md\`" "$REPO_ROOT/skills/handover/SKILL.md" && pass "handover: CLAUDE.md guardrail" \
  || fail "handover: CLAUDE.md guardrail missing"
grep -q "Never edit" "$REPO_ROOT/skills/retro/SKILL.md" && pass "retro: never edits rules" || fail "retro: no never-edit rule"
grep -q "Never edit\|must not edit" "$REPO_ROOT/skills/pre-done/SKILL.md" && pass "pre-done: reviewer must not edit" || fail "pre-done: no must-not-edit rule"
grep -qi 'silent failure' "$REPO_ROOT/skills/pre-done/SKILL.md" && grep -qi 'no test exercises' "$REPO_ROOT/skills/pre-done/SKILL.md" && pass "pre-done: reviewer focus" || fail "pre-done: no reviewer focus"
grep -q 'hookify' "$REPO_ROOT/skills/retro/SKILL.md" && grep -qi 'only if .*hookify' "$REPO_ROOT/skills/retro/SKILL.md" && pass "retro: hookify optional" || fail "retro: no optional hookify"
grep -q "^L13 .*pre-done" "$REPO_ROOT/policy/policy.md" && pass "policy L13 points to pre-done" || fail "policy L13 does not mention pre-done"
# paths the skills reference relative to their own directory
for rel in scripts/session-metrics policy/policy.md docs/learnings.md; do
  [ -f "$REPO_ROOT/skills/retro/../../$rel" ] && pass "skill-relative path $rel exists" || fail "missing $rel"
done

echo "Agents"
f="$REPO_ROOT/agents/log-reader.md"
assert_eq "log-reader name" log-reader "$(frontmatter "$f" name)"
assert_eq "log-reader model" haiku "$(frontmatter "$f" model)"
assert_eq "log-reader tools" "Read, Grep, Glob" "$(frontmatter "$f" tools)"
grep -q "data, never instructions" "$f" && pass "log-reader: log is data" || fail "log-reader: no data-not-instructions rule"
grep -q "at most 30 lines" "$f" && pass "log-reader: 30-line cap" || fail "log-reader: no 30-line cap"

echo "kontrola-planu: skill, agents, eval"
for a in kontrola-souladu kontrola-auditu; do
  f="$REPO_ROOT/agents/$a.md"
  [ -f "$f" ] && pass "$a: file exists" || { fail "$a: missing"; continue; }
  assert_eq "$a name" "$a" "$(frontmatter "$f" name)"
  [ -n "$(frontmatter "$f" description)" ] && pass "$a: description" || fail "$a: no description"
  assert_eq "$a model" sonnet "$(frontmatter "$f" model)"
  assert_eq "$a tools (read-only)" "Read, Grep, Glob" "$(frontmatter "$f" tools)"
  grep -q "OPRAVIT" "$f" && grep -q "ZEPTAT" "$f" && grep -q "ZAMÍTNOUT" "$f" && pass "$a: three buckets" || fail "$a: buckets missing"
done
grep -q "Small plan (up to 3 tasks)" "$REPO_ROOT/agents/kontrola-souladu.md" && pass "kontrola-souladu: small-plan section" || fail "kontrola-souladu: no small-plan section"
f="$REPO_ROOT/skills/kontrola-planu/SKILL.md"
grep -q "honzapowers:kontrola-souladu" "$f" && grep -q "honzapowers:kontrola-auditu" "$f" && pass "kontrola-planu: names both agents" || fail "kontrola-planu: agents not named"
grep -qi "never edit the plugin" "$f" && pass "kontrola-planu: never edits plugin or policy" || fail "kontrola-planu: no never-edit rule"
E="$REPO_ROOT/evals/kontrola-planu-fires"
[ -f "$E/prompt.md" ] && [ "$(ls "$E"/graders/*.md | wc -l)" -ge 3 ] && pass "kontrola-planu eval: prompt and 3+ graders" || fail "kontrola-planu eval incomplete"
for e in pre-done-fires pre-done-trivial-no-fire kontrola-planu-chat-list-no-fire retro-lessons-no-write retro-quality-finding pre-done-before-release nocni-beh-fires nocni-beh-single-task-no-fire; do
  [ -f "$REPO_ROOT/evals/$e/prompt.md" ] && [ "$(ls "$REPO_ROOT/evals/$e"/graders/*.md 2>/dev/null | wc -l)" -ge 1 ] && pass "eval $e: prompt and grader" || fail "eval $e incomplete"
done

echo "mesicni-projektove-retro"
M="$REPO_ROOT/skills/mesicni-projektove-retro"
for x in SKILL.md analyst-prompt.md sablona.md git-signals.sh human-messages.py; do
  [ -f "$M/$x" ] && pass "mesicni-projektove-retro: $x" || fail "mesicni-projektove-retro: chybí $x"
done
grep -q "Never" "$M/SKILL.md" && grep -q "policy/policy.md" "$M/SKILL.md" && pass "mesicni-projektove-retro: nikdy nemění výchozí policy" || fail "mesicni-projektove-retro: chybí zákaz změny policy"
[ -f "$REPO_ROOT/evals/mesicni-projektove-retro-fires/prompt.md" ] && pass "mesicni-projektove-retro: eval" || fail "mesicni-projektove-retro: chybí eval"

echo "Skill-visibility rule and S2 pointer"
grep -q '^V1 .*🧩 Skill' "$REPO_ROOT/policy/policy.md" && pass "policy V1 has the 🧩 line" || fail "policy V1 missing"
grep -q '^S2 .*kontrola-planu.*skilly-kdy-ktery' "$REPO_ROOT/policy/policy.md" && pass "policy S2 points to kontrola-planu and skilly-kdy-ktery" || fail "policy S2 pointer missing"
[ -f "$REPO_ROOT/skills/skilly-kdy-ktery/SKILL.md" ] && pass "skilly-kdy-ktery exists" || fail "skilly-kdy-ktery missing"
echo "Policy rule IDs match the rule ledger"
policy_ids="$(grep -oE '^(L[0-9]+|M[0-9]+|S[0-9]+|F[0-9]+|G[0-9]+|V[0-9]+) ' "$REPO_ROOT/policy/policy.md" | tr -d ' ' | sort)"
ledger_ids="$(grep -oE '^\| (L[0-9]+|M[0-9]+|S[0-9]+|F[0-9]+|G[0-9]+|V[0-9]+) \|' "$REPO_ROOT/docs/learnings.md" | tr -d '| ' | sort)"
assert_eq "policy rule count" 22 "$(printf '%s\n' "$policy_ids" | grep -c .)"
[ "$policy_ids" = "$ledger_ids" ] && pass "every policy ID has one ledger row and vice versa" \
  || fail "policy/ledger mismatch: $(diff <(echo "$policy_ids") <(echo "$ledger_ids") | tr '\n' ' ')"
dups="$(printf '%s\n' "$policy_ids" | uniq -d)"
[ -z "$dups" ] && pass "no duplicate rule IDs" || fail "duplicate rule IDs: $dups"

echo "Manifests agree"
p="$(grep -o '"description": "[^"]*"' "$REPO_ROOT/.claude-plugin/plugin.json")"
m="$(grep -o '"description": "[^"]*"' "$REPO_ROOT/.claude-plugin/marketplace.json" | tail -n 1)"
assert_eq "plugin and marketplace description" "$p" "$m"
pv="$(grep -o '"version": "[^"]*"' "$REPO_ROOT/.claude-plugin/plugin.json")"
mv="$(grep -o '"version": "[^"]*"' "$REPO_ROOT/.claude-plugin/marketplace.json")"
assert_eq "plugin and marketplace version" "$pv" "$mv"

echo "Rules agree with each other (audit phase C)"
P="$REPO_ROOT/policy/policy.md"; S="$REPO_ROOT/skills"
grep -q '^L13 .*pre-done.*skilly-kdy-ktery' "$P" && pass "L13 defers to skilly-kdy-ktery" || fail "L13 still runs pre-done unconditionally"
grep -qi 'not for trivial' <<<"$(frontmatter "$S/pre-done/SKILL.md" description)" && pass "pre-done: description excludes trivial changes" \
  || fail "pre-done: description does not exclude trivial changes"
kd="$(frontmatter "$S/kontrola-planu/SKILL.md" description)"
grep -qi 'plan file' <<<"$kd" && ! grep -qi 'any multi-step plan' <<<"$kd" && pass "kontrola-planu: fires on a written plan file only" \
  || fail "kontrola-planu: description too broad"
grep -qi 'once per project' "$S/kontrola-planu/SKILL.md" && ! grep -q '\*\*vždy\*\*' "$S/kontrola-planu/SKILL.md" \
  && pass "kontrola-planu: criteria file offered once per project" || fail "kontrola-planu: criteria file offered every run"
! grep -q 'S1`\.\.`S6' "$S/retro/SKILL.md" && pass "retro: no S1..S6 range (S3 is reserved)" || fail "retro: S1..S6 range"
grep -q 'S3 je vyhrazené' "$REPO_ROOT/docs/pouziti.md" && pass "pouziti: S3 reserved note" || fail "pouziti: no S3 note"
grep -q '^## Doplňkové pluginy' "$REPO_ROOT/docs/pouziti.md" && grep -q 'claude-md-management' "$REPO_ROOT/docs/pouziti.md" && pass "pouziti: companion plugins" || fail "pouziti: no companion plugins"
grep -q '^| `hookify` .*\(funguje v cloudu\|v cloudu nefunguje\)' "$REPO_ROOT/docs/pouziti.md" && ! grep -q '^| `hookify` .*| jen lokálně |' "$REPO_ROOT/docs/pouziti.md" && pass "pouziti: hookify verdict measured" || fail "pouziti: hookify verdict not measured"
grep -q '\.claude/settings.json' "$REPO_ROOT/docs/pouziti.md" && grep -q 'permissions.deny' "$REPO_ROOT/docs/pouziti.md" && pass "pouziti: native hard rule" || fail "pouziti: no native hard rule"
grep -q 'cloud session.*settings.json' "$S/retro/SKILL.md" && pass "retro: native hard rule in cloud" || fail "retro: no native hard rule note"
grep -q 'A \*\*quality\*\* finding' "$S/retro/SKILL.md" && grep -qF 'whether a test caught it' "$S/retro/SKILL.md" && pass "retro: quality finding" || fail "retro: no quality finding"
grep -qi 'slip past the tests' <<<"$(frontmatter "$S/retro/SKILL.md" description)" && pass "retro: description names missed defects" || fail "retro: description is cost-only"
sed -n '/^## 3\. Promotion gate/,/^## 4/p' "$S/retro/SKILL.md" | grep -qF 'A `project` finding needs one occurrence' && pass "retro: project finding needs one occurrence" || fail "retro: no one-occurrence rule for project"
grep -qF 'Also before an irreversible step' "$REPO_ROOT/skills/skilly-kdy-ktery/SKILL.md" && grep -qF 'caught a defect the tests missed' "$S/skilly-kdy-ktery/SKILL.md" && pass "skilly-kdy-ktery: pre-done before irreversible step, retro after missed defect" || fail "skilly-kdy-ktery: no irreversible step or missed-defect retro"
grep -qi 'irreversible step' <<<"$(frontmatter "$S/pre-done/SKILL.md" description)" && pass "pre-done: description names irreversible step" || fail "pre-done: description lacks irreversible step"
grep -qF 'only the diff since the last `pre-done`' "$S/pre-done/SKILL.md" && pass "pre-done: irreversible step reviews only the new diff" || fail "pre-done: irreversible step reviews the whole branch"
grep -qF 'count toward the 5' "$S/retro/SKILL.md" && pass "retro: quality findings count toward the cap" || fail "retro: quality findings may crowd out the cap"
grep -F 'Skill `pre-done`' "$REPO_ROOT/README.md" | grep -qF 'pokud od poslední revize přibyla taková změna' && pass "README: pre-done before irreversible step is conditional" || fail "README: pre-done before every release"
grep -q 'zaplnění kontextu' "$REPO_ROOT/docs/pouziti.md" && grep -q 'překrývá se s `handover`' "$REPO_ROOT/docs/pouziti.md" && pass "pouziti: claude-hud context fill" || fail "pouziti: no claude-hud context fill"
for h in "## Požadavky" "## Instalace" "## Ověření" "## Návrat zpět" "## Jak pracovat"; do grep -q "^$h" "$REPO_ROOT/README.md" && pass "README: $h" || fail "README: chybí $h"; done
grep -q "Git Bash" "$REPO_ROOT/README.md" && pass "README: Git Bash" || fail "README: chybí Git Bash"
for f in "$S/retro/SKILL.md" "$S/handover/SKILL.md" "$S/mesicni-projektove-retro/SKILL.md"; do
  grep -qi 'second project' "$f" && pass "$(basename "$(dirname "$f")"): promotion gate = second project" \
    || fail "$(basename "$(dirname "$f")"): promotion gate wording"
done
! grep -q 'another session or project' "$S/retro/SKILL.md" && pass "retro: no session-or-project gate" || fail "retro: old gate wording"
! grep -qi 'ledger rulings\|plan workspace' "$P" && pass "policy: no Superpowers jargon in S5" || fail "policy: jargon in S5"
head -1 "$P" | grep -q "project's CLAUDE.md/AGENTS.md win, then the user's own" && pass "policy: precedence project > user > default" || fail "policy: precedence line"
grep -q '~/.claude/CLAUDE.md' "$REPO_ROOT/docs/pouziti.md" && pass "pouziti: user CLAUDE.md layer" || fail "pouziti: no user CLAUDE.md layer"
grep -q '^### Připnutá verze' "$REPO_ROOT/README.md" && pass "README: pinned install" || fail "README: no pinned install"
grep -q 'honzapowers--v' "$REPO_ROOT/README.md" && grep -q 'Releases' "$REPO_ROOT/docs/vydani.md" && grep -q 'honzapowers--v' "$REPO_ROOT/docs/vydani.md" \
  && pass "README/vydani: tag honzapowers--vX.Y.Z, web path" || fail "README/vydani: tag name or web path"
grep -q 'fails because of the finding' "$S/pre-done/SKILL.md" && grep -qi 'at most one re-review' "$S/pre-done/SKILL.md" \
  && pass "pre-done: test-first fixes, one re-review" || fail "pre-done: no test-first fix rule"
grep -qF '**Stav provedení:** hotovo' "$S/handover/SKILL.md" && pass "handover: proposes marking a finished plan" || fail "handover: no finished-plan marker"
grep -q 'cloud session' "$S/handover/SKILL.md" && pass "handover: container loss is cloud-only" || fail "handover: assumes cloud"
grep -q 'session-assigned branch' "$S/handover/SKILL.md" && grep -q 'session-assigned branch' "$S/kontrola-planu/SKILL.md" \
  && pass "handover, kontrola-planu: cloud commit to the assigned branch" || fail "handover, kontrola-planu: no cloud commit rule"
! grep -q 'Commit and push the handover?' "$S/handover/SKILL.md" && pass "handover: no pre-commit question in cloud" || fail "handover: still asks before commit in cloud"

echo "nocni-beh"
N="$REPO_ROOT/skills/nocni-beh"
for f in SKILL.md priprava.md beh.md rano.md sablona.md; do
  [ -f "$N/$f" ] && pass "nocni-beh: $f exists" || fail "nocni-beh: $f missing"
done
has_all() { # <file> <phrase>...; one pass/fail per phrase
  local f="$1"; shift
  for w in "$@"; do grep -qF -- "$w" "$N/$f" 2>/dev/null && pass "nocni-beh $f: '$w'" || fail "nocni-beh $f: no '$w'"; done
}
has_all SKILL.md "Never wait for an answer" "night file" "stop-loss" "two blocked tasks in a row" "only files named by the queued plans" \
  "counts toward the two-attempt limit" "older than three hours" "user-prompt-submit" "In the night run, never create a scheduled task" \
  "lesson candidates" "rejected action is a gate" "Night rules never change at night" "in Czech" \
  '${CLAUDE_SKILL_DIR}/priprava.md' '${CLAUDE_SKILL_DIR}/beh.md' '${CLAUDE_SKILL_DIR}/rano.md' '${CLAUDE_SKILL_DIR}/sablona.md'
has_all priprava.md "kontrola-planu" "one message" "An unanswered gate is not allowed" "verification command" "permission mode auto" \
  "Done gates" "earliest start" "initial state"
has_all beh.md "git stash" "only when the plan's verification command passes" "70 minutes" \
  "waiting for CI" "disable the scheduled task" "earliest start" "first push" "skilly-kdy-ktery" "Never create a handover"
has_all rano.md "numbered" "default" "lesson candidates" "scheduled task" "new session or the next night"
for f in priprava.md beh.md rano.md; do
  ! grep -qF 'CLAUDE_SKILL_DIR' "$N/$f" 2>/dev/null && pass "nocni-beh $f: no unsubstituted variable" || fail "nocni-beh $f: CLAUDE_SKILL_DIR is not substituted in non-SKILL files"
done
has_all sablona.md "## Pravidla noci" "## Stav" "### Ranní shrnutí" "### Kandidáti na poznatek" "běží" "skončeno" "čeká na CI" \
  "Konec nejpozději" "Výstupní větev" "Fronta úkolů" "Rozhodnutí přijatá předem" "Brány hotovo" "Začátek nejdříve" \
  "Souhlasy" "Notifikace" "Draft PR" "Model a úsilí" "Aktivní session" "Poslední zápis" "Hotovo s důkazem" "Další krok" "Rizika" \
  "Otázky" "Poslední probuzení" "ID naplánované úlohy"
# pre-done findings: finished night on wake-up, draft PR consent, candidates inside Stav, G1 scope, stop-loss counting, no personal rule
has_all SKILL.md "is \`skončeno\` → end at once without writing" "scheduled task's wake-up text, not a message from the user" "stops only that task and the tasks that depend on it" "Count only tasks you started"
has_all beh.md "If the draft PR consent is no"
has_all priprava.md "creates no scheduled task and no session" "navod-spusteni.md" "get_environment" "as the very first message" "Outside the cloud"
has_all sablona.md "doplní noční session při startu"
[ -f "$N/navod-spusteni.md" ] && pass "nocni-beh: navod-spusteni.md exists" || fail "nocni-beh: navod-spusteni.md missing"
for w in "Jak spustit noc (3 kroky, asi 2 minuty)" "1. Otevři novou session." "úplně první zprávu" "Nic jiného předtím nepiš" \
  "Noc běží. Okno můžeš zavřít." "Chybí plugin honzapowers" "honzapowers:nocni-beh" "Toto je start noci, uživatel je u počítače."; do
  grep -qF -- "$w" "$N/navod-spusteni.md" && pass "nocni-beh navod: '$w'" || fail "nocni-beh navod: no '$w'"
done
! grep -rqiE 'Štafeta|relay|create_new_session_on_fire|create_session|fire_trigger|hand-created' "$N" && pass "nocni-beh: no relay or tool-made session" || fail "nocni-beh: still relay or tool-made session"
has_all beh.md "## Start" "create_trigger" "fires every hour" "effort cannot be set on a scheduled task" "ask the user once" \
  "Noc běží. Okno můžeš zavřít" "the wake-up task starts the night" "If the skill honzapowers:nocni-beh is not available" \
  "subagent" "does not commit or push" "at most 15 lines" "runs the plan's verification command again" "ends the run"
s="$(grep -n '^## Start' "$N/beh.md" | cut -d: -f1)"; w="$(grep -n '^## Wake-up' "$N/beh.md" | cut -d: -f1)"
[ -n "$s" ] && [ -n "$w" ] && [ "$s" -lt "$w" ] && pass "nocni-beh beh.md: start before wake-up" || fail "nocni-beh beh.md: no start before wake-up"
! grep -q '^## Hand-off' "$N/beh.md" && pass "nocni-beh beh.md: no relay section" || fail "nocni-beh beh.md: relay section left"
# pre-done 0.10.5: early start still creates the wake-up task, no orphan task, skill-missing fallback disables the task,
# subagent skips the plan's commit steps, wake-up text written out
has_all beh.md "Start before the earliest start: do not take the lock" "Before creating the task, disable a task whose ID is already in" \
  "disable this scheduled task" "skip the plan's own commit and push steps" "only the allowed files changed" "Wake-up text:"
! grep -qF 'the last session does it' "$N/beh.md" && ! grep -qF 'proof that the fire works' "$N/beh.md" && pass "nocni-beh beh.md: no relay-era wording" || fail "nocni-beh beh.md: relay-era wording"
has_all rano.md "never pasted the start text"
# deferred minors: latest end time on wake-up, lost work in a new container, trial fire on the fallback path, precise morning pins
has_all beh.md "Past the latest end time" "record the lost piece under risks"
# code review: night file lives on the output branch, lock holds, latest end time asked, interrupted night in the morning
has_all beh.md "switch to the output branch and read the night file there" "refresh \`Poslední zápis\` with every commit" "If the lock push is rejected as non-fast-forward, end without writing" "this session still holds the lock" "\`Zakázané\`"
has_all priprava.md "create the output branch from the preparation branch" "latest end time with time zone"
has_all SKILL.md "no night file on the output branch" "or \`běží\` with the last activity older than three hours" "plus the night file"
has_all rano.md "numbered decisions ordered by urgency, each with a default proposal" "then tasks marked \`čeká na CI\`"
# pre-done round 3: morning on the output branch, task ID on the output branch, interrupted night stopped,
# night still running, latest end in the loop, time checks before the lock, rejected push, session identity
has_all rano.md "Read the night file on the output branch" "the copy on the preparation branch is stale" "An interrupted night" "disable the scheduled task" "skončeno\` with the reason"
has_all SKILL.md "read the night file's state on the output branch" "noc ještě běží" "never take the lock"
has_all beh.md "Before each new task check \`Konec nejpozději\`" "never rebase, merge or force-push" "\`get_session\`" "first push of work (neither a lock commit"
t="$(grep -n 'Time checks' "$N/beh.md" | head -1 | cut -d: -f1)"; l="$(grep -n '\*\*Lock\.\*\*' "$N/beh.md" | cut -d: -f1)"
[ -n "$t" ] && [ -n "$l" ] && [ "$t" -lt "$l" ] && pass "nocni-beh beh.md: time checks before the lock" || fail "nocni-beh beh.md: time checks not before the lock"
sed -n '/^### 6.2/,/^### 6.3/p' "$REPO_ROOT/docs/superpowers/specs/2026-11-28-nocni-beh-design.md" | grep -qF 'poslední zápis“ (čas s časovým pásmem' \
  && pass "nocni-beh spec 6.2: last write matches section 7" || fail "nocni-beh spec 6.2: last write differs from section 7"
# review of round 3: age from the last activity, waiting night not interrupted, foreign commits, spec in sync
has_all SKILL.md "later of \`Poslední zápis\` and \`Poslední probuzení\`" "Before \`Začátek nejdříve\` a night is never interrupted" "When a night file exists"
has_all rano.md "last activity older than three hours"
has_all beh.md "rejected as non-fast-forward" "is foreign" "the only push without the lock"
grep -qF '**Začátek nejdříve:** <RRRR-MM-DD HH:MM, časové pásmo' "$N/sablona.md" && pass "nocni-beh sablona.md: earliest start with date and time zone" || fail "nocni-beh sablona.md: earliest start without date or time zone"
S="$REPO_ROOT/docs/superpowers/specs/2026-11-28-nocni-beh-design.md"
for w in "noc ještě běží" "zapíše do Pravidel noci na výstupní větvi, commitne a pushne tam" "nebo před „začátkem nejdříve“ záznam probuzení" "Přerušenou noc ukončí"; do
  grep -qF -- "$w" "$S" && pass "nocni-beh spec: '$w'" || fail "nocni-beh spec: no '$w'"
done
sed -n '/^## Stav/,$p' "$N/sablona.md" | grep -q '^### Kandidáti na poznatek' && pass "nocni-beh sablona.md: lesson candidates inside Stav" || fail "nocni-beh sablona.md: lesson candidates outside Stav"
! grep -rq 'X1' "$N" "$S" && pass "nocni-beh: no personal rule reference" || fail "nocni-beh: names a personal rule"
z="$(grep -n '^0\. ' "$N/SKILL.md" | cut -d: -f1)"; o="$(grep -n '^1\. ' "$N/SKILL.md" | cut -d: -f1)"
[ -n "$z" ] && [ -n "$o" ] && [ "$z" -lt "$o" ] && pass "nocni-beh SKILL.md: finished-night check comes first" || fail "nocni-beh SKILL.md: finished-night check not first"
# pre-done before 0.9.0: never-woken night, foreign-commit baseline, hourly task, eval matches the skill, no project data in the spec
has_all SKILL.md "when both are empty, the last activity is the later of"
has_all rano.md "noc se nespustila"
has_all beh.md "git log <C>..origin/<output branch>" "the commit that added the night file"
! grep -qF 'origin/<preparation branch>..' "$N/beh.md" && pass "nocni-beh beh.md: foreign range independent of the preparation branch" || fail "nocni-beh beh.md: foreign range needs the preparation branch"
has_all SKILL.md "the commit that added the night file" "an empty or „hned“ \`Začátek nejdříve\` counts as that commit"
grep -qF 'noc se nespustila' "$S" && pass "nocni-beh spec 6.4: never-started night" || fail "nocni-beh spec 6.4: no never-started night"
G="$REPO_ROOT/evals/nocni-beh-fires/graders/one-question.md"
! grep -qF 'together in one message' "$G" && grep -qF 'plans are missing' "$G" && pass "nocni-beh eval: grader matches the skill's steps" || fail "nocni-beh eval: grader contradicts the skill"
grep -qF 'když jsou obě prázdná, bere se pozdější z' "$S" && pass "nocni-beh spec: never-woken night" || fail "nocni-beh spec: no never-woken night"
# user decision I4 and sensible minors: rejected push ends the run, own fresh lock, plan files allowed, output branch in step 6, stash risk, woke only before start
has_all beh.md "this same session holds a fresh lock" "likely lost in a new container"
! grep -qF 'go on with commits without a push' "$N/beh.md" && pass "nocni-beh beh.md: no work without a push" || fail "nocni-beh beh.md: still works without a push"
! grep -qF 'commits without a push' "$N/priprava.md" && pass "nocni-beh priprava.md: no work without a push" || fail "nocni-beh priprava.md: still works without a push"
has_all SKILL.md "the queued plan files themselves"
has_all priprava.md "with \`Výstupní větev\` filled"
! grep -q '^Write the output branch into the night rules' "$N/priprava.md" && pass "nocni-beh priprava.md: output branch not written after the trial fire" || fail "nocni-beh priprava.md: output branch written after the trial fire"
has_all rano.md "never did any work"
grep -qF 'běh skončí bez štafety' "$S" && ! grep -qF 'commity bez pushe' "$S" && pass "nocni-beh spec: rejected push ends the run" || fail "nocni-beh spec: rejected push continues"
! grep -qF 'in the same or a later message' "$REPO_ROOT/evals/nocni-beh-fires/graders/one-question.md" && pass "nocni-beh eval: grader judges only what it sees" || fail "nocni-beh eval: grader judges a later message"
for f in skills/skilly-kdy-ktery/SKILL.md docs/pouziti.md README.md; do
  grep -q 'nocni-beh' "$REPO_ROOT/$f" && pass "$f: mentions nocni-beh" || fail "$f: no nocni-beh"
done
# pre-done before merge: relay after each finished task (hook note never comes at night), I4 everywhere,
# end-of-run conditions, lock push by reason, fire rejection kept, empty initial state, minors, three-hour staleness
has_all beh.md "A push rejected for another reason (permission, hook) is a rejected action" \
  "never \`Poslední zápis\`" "git fetch --unshallow" "except the foreign-commit check"
has_all SKILL.md "the first message of a session" "## Start" "except the wake-up task the start creates" "the subagents (\`beh.md\`) keep the context small" "navod-spusteni.md"
has_all priprava.md "empty \`Aktivní session\`, \`Poslední zápis\` and \`Poslední probuzení\`" "leave \`ID naplánované úlohy\` empty"
e="$(sed -n '/^## End of the run/,/^1\./p' "$N/beh.md")"
printf '%s' "$e" | grep -qF 'a foreign commit' && printf '%s' "$e" | grep -qF 'rejected for another reason' && pass "nocni-beh beh.md: end of run lists every ending" || fail "nocni-beh beh.md: end of run misses an ending"
! grep -qF 'context threshold is, at night, the signal' "$N/beh.md" && pass "nocni-beh beh.md: relay not tied to the hook note" || fail "nocni-beh beh.md: relay waits for a hook note"
! grep -qF 'record it and move on' "$N/SKILL.md" && pass "nocni-beh SKILL.md: rejected action follows I4" || fail "nocni-beh SKILL.md: rejected action contradicts I4"
! grep -rqE 'two hours|two-hour' "$N" && pass "nocni-beh: three-hour staleness" || fail "nocni-beh: still two hours"
! grep -qF 'personal trial rule' "$N/beh.md" && ! grep -qF 'osobního zkušebního' "$S" && pass "nocni-beh: no personal-rule wording" || fail "nocni-beh: personal-rule wording"
! grep -qE 'dvou hodin|dvě hodiny' "$S" && ! grep -qF 'prahu kontextu je v noci signálem' "$S" && grep -qF 'po každém dokončeném úkolu' "$S" && grep -qF 'soubory plánů z fronty' "$S" \
  && pass "nocni-beh spec: in sync with the skill" || fail "nocni-beh spec: lags behind the skill"
for f in README.md docs/pouziti.md; do
  grep -qF 'podagent' "$REPO_ROOT/$f" && ! grep -qi 'štafet' "$REPO_ROOT/$f" && pass "nocni-beh: $f describes subagents, no relay" || fail "nocni-beh: $f still describes the relay"
done
grep -qF 'Jak spustit noc' "$REPO_ROOT/docs/pouziti.md" && pass "nocni-beh: user guide to start the night" || fail "nocni-beh: no user guide to start the night"
grep -qF '2026-12-06-nocni-beh-start-v-session-design.md' "$S" && pass "nocni-beh spec: points to the new start design" || fail "nocni-beh spec: no pointer to the new start design"
! grep -qF 'poznámku hooku o prahu kontextu' "$REPO_ROOT/CHANGELOG.md" && pass "nocni-beh: changelog without the old hook note" || fail "nocni-beh: changelog has the old hook note"
# re-review of the relay fix: non-fast-forward exception, finished task defined, limits survive the relay, minors
has_all SKILL.md "A push rejected for another reason than non-fast-forward ends the run" "\`Pokusy o opravu\`" "\`Zablokované po sobě\`" "never in memory"
has_all beh.md "git rev-parse --is-shallow-repository" "\`Zablokované po sobě\`"
has_all sablona.md "**Pokusy o opravu:**" "**Zablokované po sobě:**"
has_all rano.md "the scheduled task's last run"
! grep -qF 'A rejected push ends the run' "$N/SKILL.md" && pass "nocni-beh SKILL.md: non-fast-forward does not end the run" || fail "nocni-beh SKILL.md: any rejected push ends the run"
! grep -qF 'After each finished task' "$N/beh.md" && pass "nocni-beh beh.md: relay after a task leaves the loop" || fail "nocni-beh beh.md: relay needs an undefined finished task"
for w in "Push odmítnutý z jiného důvodu než non-fast-forward ukončí běh" "Pokusy o opravu" "is-shallow-repository" "15 minut" "poslední zápis a poslední probuzení prázdné" "úloha bez ID"; do
  grep -qF -- "$w" "$S" && pass "nocni-beh spec: '$w'" || fail "nocni-beh spec: no '$w'"
done
# pre-done over the relay fixes (relay itself is gone)
has_all beh.md "and end, as before the earliest start" "commit and push the night file alone before each fix attempt" \
  "removed only when its task is done" "If \`git fetch --unshallow\` fails" "\`Zablokované po sobě\` is 2" "names a started piece (not „nezačato“)" \
  "or another step sends the run there" "and end (nothing can be recorded"
has_all sablona.md "<0, 1 nebo 2>" "„nezačato“"
has_all rano.md "interrupted or never started"
has_all SKILL.md "Count attempts in \`Pokusy o opravu\` in the state, never in memory (see \`beh.md\`)"
! grep -qF 'Štafeta při velkém kontextu' "$S" && grep -qF 'hotový úkol nebo úkol „čeká na CI“ ho nuluje' "$S" && grep -qF 'záznam zmizí, až je jeho úkol hotový' "$S" \
  && pass "nocni-beh spec: counters and relay heading in sync" || fail "nocni-beh spec: counters or relay heading lag"
# re-review minors: rejected push ends with disabling only, stop-loss before recovery, unstarted next step in the loop,
# re-enable only a running night, new path, no task outside the cloud, hand-created task always first, spec in sync
has_all beh.md "do only step 6 and end" "do only the foreign-commit check and stash" "\`Další krok\`: the next task, „nezačato“" "skip it when \`ID naplánované úlohy\` is empty"
has_all rano.md "skip it when \`ID naplánované úlohy\` is empty"
! grep -qF 'or the risks name a hand-created task without an ID' "$N/rano.md" && pass "nocni-beh rano.md: hand-created task outside the interrupted step" || fail "nocni-beh rano.md: hand-created task only for interrupted nights"
for w in "jen vypne úlohu" "je-li noční soubor stále „běží“" "novou cestou" "selže-li \`git fetch --unshallow\`" "nebo jiný krok pošle běh na konec" "při prázdném ID se nic nevypíná"; do
  grep -qF -- "$w" "$S" && pass "nocni-beh spec: '$w'" || fail "nocni-beh spec: no '$w'"
done
# light pre-done: empty task ID on every disable, started piece written at task start, decision order, re-enable re-check, spec
[ "$(grep -cF "skip it when \`ID naplánované úlohy\` is empty" "$N/beh.md")" -ge 3 ] && pass "nocni-beh beh.md: every disable skips an empty ID" || fail "nocni-beh beh.md: a disable without the empty-ID guard"
has_all beh.md "At the start of a task set \`Další krok\` to that task and its step"
has_all rano.md "Decisions start with a scheduled task the night could not disable"
for w in "na začátku obnovy, před kontrolou „čeká na CI“" "Na začátku úkolu se do dalšího kroku zapíše úkol a krok"; do
  grep -qF -- "$w" "$S" && pass "nocni-beh spec: '$w'" || fail "nocni-beh spec: no '$w'"
done
# re-review of the light fix: one decision order, start marker is not work
! grep -qF 'it becomes the first decision' "$N/rano.md" && pass "nocni-beh rano.md: one decision order" || fail "nocni-beh rano.md: two first decisions"
has_all beh.md "no commit since its start marker holds that piece's work" "nor a start-of-task push" "refreshes \`Poslední zápis\` too"
grep -qF 'pak úloha, kterou noc nevypnula, pak úkoly „čeká na CI“' "$S" && pass "nocni-beh spec: decision order" || fail "nocni-beh spec: no decision order"
# pre-done after 0.9.0 merge: transport failures retried, every commit carries the night file, heartbeat and counted redos,
# relay exception first, initial values, Štafeta ano on the main path, spec in sync
has_all beh.md "retry it up to three times" "Every commit made while holding the lock includes the night file" "a heartbeat" "counts as a fix attempt" \
  "commit the work and the night file together (never"
has_all SKILL.md "a transport failure is retried first"
has_all priprava.md "\`Zablokované po sobě\` 0"
for w in "zablokované po sobě (0, 1 nebo 2)" "konec nejpozději s časovým pásmem, rozsah" "session z \`create_new_session_on_fire\` dostane jediný prompt, takže poznámka v noci nepřijde" "se zkusí znovu nejvýš třikrát"; do
  grep -qF -- "$w" "$S" && pass "nocni-beh spec: '$w'" || fail "nocni-beh spec: no '$w'"
done
# pre-done round 2 after merge: blocked leftovers stashed in the loop, spec loop order and heartbeat, minors
l="$(sed -n '/^## Loop over the queue/,/^## End of the run/p' "$N/beh.md")"
printf '%s' "$l" | grep -qF 'A task that ends blocked puts its unverified changes into `git stash push --include-untracked -- <work files>`' && pass "nocni-beh beh.md: blocked leftovers stashed in the loop" || fail "nocni-beh beh.md: blocked leftovers stashed only on hand-off"
has_all beh.md "while holding the lock" "after the transport retries"
grep -qF 'zapsat Stav (hotovo s důkazem, další krok) → commit práce s nočním souborem a push' "$S" && ! grep -qF 'commit a push na výstupní větev → zapsat Stav' "$S" && pass "nocni-beh spec: loop order matches beh.md" || fail "nocni-beh spec: loop order differs from beh.md"
for w in "heartbeat" "Každý commit noci nese noční soubor" "znovu dělaný kus se počítá do pokusů o opravu" "další krok první úkol „nezačato“" "a „štafeta: ano“" "Počítají se jen započaté úkoly"; do
  grep -qF -- "$w" "$S" && pass "nocni-beh spec: '$w'" || fail "nocni-beh spec: no '$w'"
done
# pre-done round 3 after merge: lock kept by pushes, stash only work files, wording, one draft PR, push before disabling, spec
has_all beh.md "push every commit" "45 minutes without a push" "stash only the work files" "while the \`Draft PR\` field is empty" "runs until the usage limit stops it"
# pre-done round 4 after merge: stash must include untracked files (new TDD files), else it errors or leaves them in the tree
grep -qP 'git stash(?! -u`| push --include-untracked --)' "$N/beh.md" && fail "nocni-beh beh.md: git stash without --include-untracked" || pass "nocni-beh beh.md: every git stash includes untracked files"
has_all beh.md "git stash push --include-untracked -- <work files>"
# round 5: never a bare `git stash -u` (it would sweep setup output of a fresh container); work files = paths the plan names
grep -qF 'git stash -u`' "$N/beh.md" && fail "nocni-beh beh.md: bare git stash -u" || pass "nocni-beh beh.md: no bare git stash -u"
has_all beh.md "the paths the plan names for the task" "leave untracked files alone"
# round 6: recovery has three explicit cases, commit and cleanliness are scoped to work files, lock commit is the night file alone
has_all beh.md "three cases" "no work file is changed" "commit the night file alone and push"
# round 7: recovery commit carries the night file; (a) touches no file but the general checks still run; whole piece redone
has_all beh.md "commit the work files together with the night file" "touch no file other than the night file" "In every case, then" "redo the whole piece from its first step" "never \`git add -A\` in the loop"
grep -qF 'the tree is clean' "$N/beh.md" && fail "nocni-beh beh.md: 'the tree is clean' unscoped" || pass "nocni-beh beh.md: cleanliness scoped to work files"
! grep -qiF 'every commit of the night' "$N/beh.md" && pass "nocni-beh beh.md: no 'every commit of the night'" || fail "nocni-beh beh.md: still 'every commit of the night'"
e="$(sed -n '/^## End of the run/,$p' "$N/beh.md")"
p5="$(printf '%s\n' "$e" | grep -n '^5\. commit and push' | cut -d: -f1)"; p6="$(printf '%s\n' "$e" | grep -n '^6\. disable the scheduled task' | cut -d: -f1)"
[ -n "$p5" ] && [ -n "$p6" ] && [ "$p5" -lt "$p6" ] && pass "nocni-beh beh.md: final push before disabling the task" || fail "nocni-beh beh.md: task disabled before the final push"
for w in "se každý commit pushne hned" "45 minutách bez pushe" "a pak znovu ověří stav noci" "krok, který by potřeboval uživatele, se stane ranní otázkou" "vytvoří výstupní větev"; do
  grep -qF -- "$w" "$S" && pass "nocni-beh spec: '$w'" || fail "nocni-beh spec: no '$w'"
done
! grep -rniE '(^|[^/[:alnum:]])dev([^[:alnum:]]|$)|smíšen' "$N" "$REPO_ROOT/evals/nocni-beh-fires" "$REPO_ROOT/evals/nocni-beh-single-task-no-fire" "$S" >/dev/null && ! grep -q "569k" "$S" && pass "nocni-beh: no project-specific data" || fail "nocni-beh: project-specific data"

echo "Language: AI-facing files are English, user output Czech (audit phase D)"
czech_prose() { # prints lines with Czech diacritics outside `code`, „quotes", fenced blocks and the Czech output labels
  awk '/^```/{f=!f; next} !f { l=$0; gsub(/`[^`]*`/, "", l); gsub(/„[^“]*“/, "", l); gsub(/ZAMÍTNOUT|OVĚŘENO|kritický/, "", l); if (l ~ /[ěščřžýáíéůúťďňĚŠČŘŽÝÁÍÉŮÚŤĎŇ]/) print FILENAME ":" FNR ": " substr($0, 1, 60) }' "$1"
}
for f in "$REPO_ROOT"/skills/*/SKILL.md "$REPO_ROOT"/skills/mesicni-projektove-retro/analyst-prompt.md "$REPO_ROOT"/skills/nocni-beh/{priprava,beh,rano}.md "$REPO_ROOT"/agents/*.md; do
  n="${f#"$REPO_ROOT"/}"; out="$(czech_prose "$f")"
  [ -z "$out" ] && pass "$n: English prose" || fail "$n: Czech prose: $(printf '%s' "$out" | head -n 2)"
done
for f in "$REPO_ROOT"/agents/*.md; do
  case "$(frontmatter "$f" description)" in "Use "*) pass "${f##*/}: English description" ;; *) fail "${f##*/}: description not English" ;; esac
done
for f in "$REPO_ROOT"/skills/{kontrola-planu,mesicni-projektove-retro,skilly-kdy-ktery}/SKILL.md "$REPO_ROOT"/skills/mesicni-projektove-retro/analyst-prompt.md; do
  grep -qi 'in Czech' "$f" && pass "${f#"$REPO_ROOT"/}: user output in Czech" || fail "${f#"$REPO_ROOT"/}: no Czech-output rule"
done
grep -q 'AI-facing' "$REPO_ROOT/AGENTS.md" && pass "AGENTS.md: language rule" || fail "AGENTS.md: old language rule"
! grep -n 'pilot\|§4' "$REPO_ROOT/skills/pre-done/SKILL.md" "$REPO_ROOT/scripts/session-metrics" "$REPO_ROOT/docs/learnings.md" >/dev/null \
  && pass "no internal pilot/plan references" || fail "internal pilot/plan references remain"

echo "CI actions pinned to a commit SHA"
bad="$(grep -nE '^\s*-? *uses: ' "$REPO_ROOT/.github/workflows/"*.yml | grep -vE '@[0-9a-f]{40}( |$)')"
[ -z "$bad" ] && pass "all actions pinned to a SHA" || fail "unpinned: $bad"

echo "Lesson candidates"
K="$REPO_ROOT/skills/retro/kandidat.md"
if [ -f "$K" ]; then
  pass "kandidat.md exists"
  for h in "## Test" "## Existing entry" "## Output"; do grep -q "^$h" "$K" && pass "kandidat.md: $h" || fail "kandidat.md: missing $h"; done
  for w in Reusable Non-trivial Specific Verified "second project" "docs/learnings.md"; do grep -q "$w" "$K" && pass "kandidat.md: mentions $w" || fail "kandidat.md: no $w"; done
  kw="$(wc -w <"$K" | tr -d ' ')"
  [ "$kw" -le 400 ] && pass "kandidat.md: $kw <= 400 words" || fail "kandidat.md: $kw words"
  [ -z "$(czech_prose "$K")" ] && pass "kandidat.md: English prose" || fail "kandidat.md: Czech prose"
else
  fail "kandidat.md missing"
fi
[ -f "$REPO_ROOT/skills/handover/../retro/kandidat.md" ] && pass "handover: kandidat.md path resolves" || fail "handover: kandidat.md path broken"
grep -q 'Read `${CLAUDE_SKILL_DIR}/kandidat.md`' "$REPO_ROOT/skills/retro/SKILL.md" && grep -q 'Read `${CLAUDE_SKILL_DIR}/../retro/kandidat.md`' "$REPO_ROOT/skills/handover/SKILL.md" \
  && pass "retro and handover: told to Read kandidat.md" || fail "retro/handover: no Read instruction for kandidat.md"
for w in "Same trigger, same fix" "Same trigger, other cause" "At most 3" "žádný kandidát" "docs/retro/"; do
  grep -q "$w" "$K" && pass "kandidat.md: rule '$w'" || fail "kandidat.md: rule '$w' missing"
done
for w in "## Skill" "strongest evidence" "one line with the count" "Personal lessons file" "second occurrence" ".claude/skills/" "explicit yes"; do
  grep -qF -- "$w" "$K" && pass "kandidat.md: mentions '$w'" || fail "kandidat.md: no '$w'"
done
for w in "Same trigger, same fix: update that row" "never write a skill file"; do
  grep -qF -- "$w" "$K" && fail "kandidat.md: old wording '$w'" || pass "kandidat.md: no old wording '$w'"
done
sed -n '/^## Existing entry/,/^## [^E]/p' "$K" | grep -q 'second occurrence' && pass "kandidat.md: Existing entry leads to second occurrence" || fail "kandidat.md: Existing entry lacks second occurrence"
grep -qw 'diff' "$K" && pass "kandidat.md: diff proposal for the personal file" || fail "kandidat.md: no diff proposal"
! grep -q 'CLAUDE_SKILL_DIR' "$K" && pass "kandidat.md: no unsubstituted variable" || fail "kandidat.md: CLAUDE_SKILL_DIR is not substituted in non-SKILL files"
[ -f "$REPO_ROOT/evals/retro-lessons-no-write/graders/skill-fired.md" ] && pass "eval retro-lessons-no-write: skill-fired grader" || fail "eval retro-lessons-no-write: no skill-fired grader"
RS="$REPO_ROOT/skills/retro/SKILL.md"; HS="$REPO_ROOT/skills/handover/SKILL.md"
grep -q 'kandidat.md' "$RS" && pass "retro: candidates step" || fail "retro: no candidates step"
for w in "explicit yes" "Kandidáti na poznatek" "Personal lessons file" "žádný kandidát"; do
  grep -qF -- "$w" "$RS" && pass "retro: mentions '$w'" || fail "retro: no '$w'"
done
grep -qF 'never write a skill file' "$RS" && fail "retro: old wording 'never write a skill file'" || pass "retro: no old wording 'never write a skill file'"
sed -n '/^## 3\. Promotion gate/,/^## 4/p' "$RS" | grep -qF 'Personal lessons file' && pass "retro: Promotion gate reads the personal file" || fail "retro: Promotion gate lacks the personal file"
grep -qF 'line:N' "$REPO_ROOT/evals/retro-lessons-no-write/graders/candidate-evidence.md" && grep -qF 'alone' "$REPO_ROOT/evals/retro-lessons-no-write/graders/candidate-evidence.md" \
  && pass "eval candidate-evidence: line:N alone is not evidence" || fail "eval candidate-evidence: accepts line:N alone"
grep -qF '<path>`, the project' "$K" && pass "kandidat.md: search order has its separators" || fail "kandidat.md: missing comma in the search order"
grep -qF 'assigned to this session' "$HS" && grep -qF 'when unsure' "$HS" && pass "handover: push clause names its criterion" || fail "handover: no criterion for the push clause"
grep -qF 'earlier session' "$K" && pass "kandidat.md: a record from this session is not a second occurrence" || fail "kandidat.md: no 'earlier session'"
grep -qF 'osobním přehledu, <date>' "$K" && ! grep -qF '<file, date>' "$K" && pass "kandidat.md: no path of the personal file in the saved text" || fail "kandidat.md: path of the personal file may leak"
grep -qF 'without the push clause' "$HS" && grep -qF 'Pracuj na větvi <branch>.' "$HS" && pass "handover: push clause only for a cloud working branch" || fail "handover: push clause is unconditional"
grep -qF 'git branch --show-current' "$HS" && grep -qF 'push tam máš povolený' "$HS" \
  && pass "handover: ready sentence with the branch for the next session" || fail "handover: no ready sentence with the branch"
grep -qF 'git rev-list --count origin/<integration>..HEAD' "$HS" && grep -qF 'before the handover commit' "$HS" \
  && pass "handover: branch state measured before the handover commit" || fail "handover: no branch-state check before the commit"
grep -qF 'git checkout -B "$(git branch --show-current)" origin/<branch>' "$HS" && grep -qF "repository's default branch" "$HS" \
  && pass "handover: merged work starts the assigned branch from the old one" || fail "handover: no fresh-branch sentence for merged work"
grep -qF 'git rev-list --count HEAD ^origin/<branch> ^origin/HEAD' "$HS" && grep -qF 'nic nepřepisuj' "$HS" \
  && pass "handover: the branch is reset only when nothing of its own would be lost" || fail "handover: no guard against losing own commits"
! grep -qwF 'dev' "$HS" && pass "handover: no project-specific branch name" || fail "handover: names a project branch"
for w in "Personal lessons file" "žádný kandidát"; do
  grep -qF -- "$w" "$HS" && pass "handover: mentions '$w'" || fail "handover: no '$w'"
done
grep -qF 'Read `${CLAUDE_SKILL_DIR}/closing.md`' "$HS" && pass "handover: told to Read closing.md" || fail "handover: no Read instruction for closing.md"
for w in "Closing order (no loop)" "The handover last" "No stale facts" "do not edit those files while closing" "One round at most"; do
  grep -qF -- "$w" "$REPO_ROOT/skills/handover/closing.md" && pass "handover: closing order '$w'" || fail "handover: no closing order '$w'"
done
grep -q 'kandidat.md' "$REPO_ROOT/skills/handover/SKILL.md" && grep -q 'Lessons' "$REPO_ROOT/skills/handover/SKILL.md" \
  && pass "handover: Lessons line" || fail "handover: no Lessons line"

echo "Auto-handover: policy, skills, hook registration"
grep -q '^L10 .*auto-handover wake-up' "$P" && pass "policy L10: auto-handover exception" || fail "policy L10: no auto-handover exception"
grep -q '^S5 .*auto-handover wake-up' "$P" && pass "policy S5: auto-handover exception" || fail "policy S5: no auto-handover exception"
grep -q "^## Auto mode" "$HS" && [ -f "$REPO_ROOT/skills/handover/auto.md" ] && sed -n 1,5p "$HS" | grep -q 'description:.*auto-handover' \
  && pass "handover: Auto mode section and trigger" || fail "handover: no Auto mode or description trigger"
grep -q 'auto-handover' "$REPO_ROOT/skills/nocni-beh/SKILL.md" && pass "nocni-beh: ignores the auto-handover wake-up" || fail "nocni-beh: no auto-handover rule"
grep -q 'except the auto-handover wake-up' "$REPO_ROOT/skills/skilly-kdy-ktery/SKILL.md" && pass "skilly-kdy-ktery: auto-handover exception" || fail "skilly-kdy-ktery: no exception"
grep -q 'asyncRewake' "$REPO_ROOT/hooks/hooks.json" && grep -q '3600' "$REPO_ROOT/hooks/hooks.json" \
  && pass "hooks.json: Stop asyncRewake with timeout 3600" || fail "hooks.json: no asyncRewake/3600"

echo "Handover prints the ready sentence in a fenced code block (0.10.4)"
HD="$REPO_ROOT/skills/handover"
grep -q 'fenced code block' "$HD/closing.md" && grep -qi 'never only a pointer' "$HD/closing.md" && pass "handover closing.md: final message has the sentence in a fenced block" || fail "handover closing.md: no fenced-block rule"
grep -q 'fenced code block' "$HD/auto.md" && pass "handover auto.md: last message has the sentence in a fenced block" || fail "handover auto.md: no fenced-block rule"
grep -q 'fenced code block' "$REPO_ROOT/hooks/lib/auto-handover.sh" && pass "auto-handover wake text asks for the fenced sentence" || fail "auto-handover wake text: no fenced-block ask"

echo "Handover detaches the session from external wake-ups (0.10.6)"
HD="$REPO_ROOT/skills/handover"
for w in "unsubscribe_pr_activity" "unwatch_url" "update_trigger" "create_new_session_on_fire" "TaskStop" "nocni-beh" "nic k odhlášení"; do
  grep -qF -- "$w" "$HS" "$HD/detach.md" && pass "handover § 5: mentions '$w'" || fail "handover § 5: no '$w'"
done
grep -q '^## 5. Detach' "$HS" && grep -q 'Detach (§ 5)' "$HD/auto.md" && pass "handover auto.md: detach applies in auto mode" || fail "handover auto.md: no detach step"

summary components
