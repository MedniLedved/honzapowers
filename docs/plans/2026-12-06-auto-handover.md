# Automatický handover před vypršením cache – plán implementace

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Plugin sám spustí handover v 55. minutě nečinnosti (kontext ≥ 120k, TTL 1 h), lokálně přes `asyncRewake` hook `Stop`, v cloudu přes jedno `send_later` probuzení na pauzu.

**Architecture:** Jeden nový skript `hooks/auto-handover` se třemi režimy (`stop`, `prompt`, `check`) a knihovna `hooks/lib/auto-handover.sh`. `stop` po každém tahu zapíše aktivitu a lokálně čeká na pozadí; `prompt` v cloudu požádá model o naplánování probuzení; `check` (spouští model po cloudovém probuzení) rozhodne handover / přeplánovat / nic. Skill `handover` dostane automatický režim, policy L10 a S5 výjimku.

**Tech Stack:** bash bez jq (vzor `hooks/user-prompt-submit`, `hooks/lib/usage.sh`, `hooks/lib/common.sh`), testy `tests/*.sh` s `tests/lib.sh`.

**Stav:** kontrola 2026-12-06: 8 nálezů, opraveno 7, otázky 0, zamítnuto 1.
**Stav provedení:** hotovo (0.10.0–0.10.4 vydáno; cloud ověřen na 0.10.1, výsledek v spec § 10; ostrý test 0.10.3 a lokální cesta čekají)

**Spec:** `docs/superpowers/specs/2026-12-06-auto-handover-design.md` (§ 6, § 10 výsledky spiku, § 11 upřesnění – § 11 má přednost před § 6.1).

## Global Constraints
- Práh `HONZAPOWERS_AUTO_HANDOVER_TOKENS`, výchozí `120000`; minuty `HONZAPOWERS_AUTO_HANDOVER_MIN`, výchozí `55`; vypnutí `HONZAPOWERS_AUTO_HANDOVER=0`.
- Jen TTL 1 h (`ephemeral_1h_input_tokens > 0` v posledním záznamu s nenulovým `cache_creation`).
- Značka v každém textu automatiky: `[honzapowers auto-handover]`.
- Cloud = `CLAUDE_CODE_REMOTE=true`. Noční session = první textový prompt přepisu obsahuje `honzapowers:nocni-beh`.
- Hook `Stop` s `"asyncRewake": true` a `"timeout": 3600` (spike: timeout platí i pro async).
- Hooky: bez jq, bez sítě, nikdy netisknou obsah přepisu ani promptu, chyby končí tiše (`exit 0`), stav jen v `CLAUDE_PLUGIN_DATA` (fallback jako `user-prompt-submit`).
- Policy anglicky, ≤ 3 200 znaků; texty pro Claude anglicky, dokumentace česky (AGENTS.md).
- Verze `0.10.0` v `.claude-plugin/plugin.json` i `.claude-plugin/marketplace.json`.
- Před každým pushem `bash tests/run-tests.sh` ⇒ `ALL PASS`; při změně pluginu `claude plugin validate --strict .`.

## Review Focus
1. **Smyčka probuzení:** tah po probuzení nesmí zapsat aktivitu ani založit odpočet → testy `stop: wake turn keeps ah-last` (Task 2), `check: stale wake does not move ah-last` (Task 3).
2. **Uživatel pracuje pomalu (pauzy < 55 min):** žádný handover → `stop: superseded sleeper exits 0`, `check: reschedule at 20 min` (Tasky 2, 3).
3. **Dlouhý tah bez `Stop`:** čekající odpočet se zruší, když přepis roste → `stop: transcript growth cancels` (Task 2).
4. **Přepis bez usage nebo TTL 5 min:** nic se nestane → `stop: 5m ttl no wake`, `ttl: none` (Tasky 1, 2).
5. **Únik obsahu:** prompt se `SECRET_SENTINEL` se neobjeví ve výstupu ani stavu → `prompt: no sentinel leak` (Task 3).

---

### Task 1: Knihovna – TTL, druh poslední zprávy, noc, texty

**Files:**
- Modify: `hooks/lib/usage.sh` (nová funkce na konec)
- Create: `hooks/lib/auto-handover.sh`
- Create: `tests/test-auto-handover.sh` (sekce `lib`)

**Interfaces:**
- Produces (`usage.sh`): `last_cache_ttl <transcript>` → tiskne `1h`, `5m` nebo nic; z posledních 20 záznamů `"cache_creation":{...}` v okně `USAGE_TAIL_BYTES` bere nejnovější s nenulovým součtem.
- Produces (`auto-handover.sh`, sourcováno po `common.sh` a `usage.sh`):
  - `AH_MARKER='[honzapowers auto-handover]'`; `ah_config` nastaví `AH_TOKENS`, `AH_MIN`, `AH_SECS` (= `HONZAPOWERS_AUTO_HANDOVER_SECS` nebo `AH_MIN*60`), `AH_POLL` (= `HONZAPOWERS_AUTO_HANDOVER_POLL` nebo `60`).
  - `ah_last_prompt_kind <transcript>` → `wake` (textová zpráva obsahuje `[honzapowers auto-handover]` v jakémkoli obalu, nebo `queued-remote-notifications`), `other` (jiný `<task-notification>`), `user` (ostatní textové prompty), nic. Textová zpráva = řádek `"type":"user"` s `"content":"` (řetězec, ne pole). Lokální probuzení se v přepisu zapisuje jako `<task-notification>` se `Stop hook feedback` a stderr uvnitř (doloženo přepisem spiku).
  - `ah_night_session <transcript> <state_dir> <key>` → úspěch, když první textový prompt obsahuje `honzapowers:nocni-beh`; čte jen začátek přepisu (`head -c 200000`) a výsledek `yes|no` uloží do `ah-night-<key>` (další volání čtou jen ten soubor).
  - `ah_eligible <transcript> <state_dir> <key>` → úspěch, když není vypnuto, není noc, tokeny ≥ `AH_TOKENS` a TTL `1h`. Pořadí od nejlevnějšího (vypnuto, noc z cache, tokeny, TTL); `USAGE_FULL_SCAN=0` (bez usage v okně nic, žádný odhad z velikosti).
  - `ah_handover_text` → tiskne budicí text (níže doslova, `<AH_MIN>` dosazeno).
  - `ah_wake_message <key> <state_dir>` → `[honzapowers auto-handover] wake: run bash '<abs>/hooks/auto-handover' check '<key>' '<state_dir>' and do exactly what it prints.`

Budicí text (doslova):
`[honzapowers auto-handover] The prompt cache expires in about 5 minutes and the user has been away for <AH_MIN> minutes. Unless this session is a nocni-beh night run (then reply one line and do nothing), run the honzapowers:handover skill now in auto mode: ask nothing, run no pre-done (record code changed since the last pre-done as unfinished, pre-done pending), schedule nothing. End with one Czech line naming the handover file.`

- [x] **Step 1: Testy sekce `lib`** v `tests/test-auto-handover.sh` (vzor hlavičky `tests/test-user-prompt-submit.sh`; přepisy generuje funkce `mk_transcript <path> <tokens> <ttl:1h|5m|none> <first-prompt> <last-prompt>` přímo v testu). Asserty:
  - `ttl: 1h` → `1h`; `ttl: 5m` → `5m`; `ttl: none` → prázdné; `ttl: newest nonzero wins` (poslední záznam čisté čtení 0/0, předchozí 1h) → `1h`.
  - `kind: user` pro `"content":"ahoj"`; `kind: wake` pro `"content":"<task-notification>…[honzapowers auto-handover]…"`, pro prostý text začínající `[honzapowers auto-handover]` i pro `…queued-remote-notifications…`; `kind: other` pro jiný `<task-notification>`; tool_result (`"content":[{…`) se přeskočí.
  - `night: yes` když první prompt obsahuje `honzapowers:nocni-beh`, `night: no` když je jen v pozdějším; `night: cached` (po prvním volání se `ah-night-<key>` použije i po smazání přepisu).
  - `eligible: 130k 1h` ano; `119k` ne; `5m` ne; `HONZAPOWERS_AUTO_HANDOVER=0` ne.
- [x] **Step 2:** `bash tests/test-auto-handover.sh` → FAIL (funkce neexistují).
- [x] **Step 3:** Implementovat funkce výše (regex jako `usage_input_sum`, bez subshellů v cyklech).
- [x] **Step 4:** `bash tests/test-auto-handover.sh` → všechny `lib` PASS.
- [x] **Step 5:** Commit `feat(hooks): knihovna auto-handoveru (TTL, druh zprávy, noc)`.

### Task 2: Režim `stop` – aktivita a lokální odpočet

**Files:**
- Create: `hooks/auto-handover` (spustitelný, režim podle `$1`)
- Modify: `hooks/hooks.json` (nová událost `Stop`)
- Test: `tests/test-auto-handover.sh` (sekce `stop`)

**Interfaces:**
- Consumes: vše z Tasku 1.
- Produces: stavové soubory v `state_dir` (klíč jako `user-prompt-submit`): `ah-last-<key>` = `<epoch> <počet řádků přepisu>`; `ah-path-<key>` = cesta k přepisu; `ah-arm-<key>` = token; `ah-fired-<key>` = epoch. Task 3 je čte.

`stop` (stdin = vstup hooku `Stop`), v tomto pořadí:
1. Vypnuto nebo chybí přepis/klíč → `exit 0`.
2. `kind=$(ah_last_prompt_kind)`: `user` → smazat `ah-fired`. `wake` → `exit 0` (nic nezapisovat, nic nespouštět).
3. Zapsat `ah-last` a `ah-path` (vždy, i pod prahem) a nový token do `ah-arm`.
4. Cloud, `ah-fired` existuje, nebo `! ah_eligible` → `exit 0`.
5. Lokálně čekat po `AH_POLL` s až do `AH_SECS`. Základ počtu řádků změřit až v prvním kole (přepis se po `Stop` ještě dopisuje). V dalších kolech konec `exit 0`, když token v `ah-arm` není náš nebo počet řádků vzrostl proti základu.
6. Zapsat `ah-fired`, `ah_handover_text` na stderr, `exit 2`.

hooks.json, nový blok:
```json
"Stop": [ { "hooks": [ { "type": "command",
  "command": "\"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.cmd\" auto-handover stop",
  "shell": "bash", "timeout": 3600, "asyncRewake": true } ] } ]
```

- [x] **Step 1: Testy sekce `stop`** (`HONZAPOWERS_AUTO_HANDOVER_SECS=2`, `_POLL=1`, vstup `{"session_id":…,"transcript_path":…,"hook_event_name":"Stop"}`):
  - `stop: eligible wakes` → kód 2, stderr obsahuje `[honzapowers auto-handover]` a `honzapowers:handover`, `ah-fired` existuje; totéž přes `run-hook.cmd` (`stop: wrapper passes exit 2`).
  - `stop: below threshold` (119k) → kód 0, prázdný stderr, `ah-last` a `ah-path` zapsány.
  - `stop: 5m ttl no wake` → kód 0.
  - `stop: superseded sleeper exits 0` → první běh na pozadí (`SECS=4`), po 1 s druhý; první kód 0, druhý 2.
  - `stop: transcript growth cancels` → po prvním kole připsat řádek `"type":"assistant"` → kód 0.
  - `stop: no self-cancel after late transcript write` → řádek připsat ihned po startu (před prvním kolem) → kód 2.
  - `stop: local wake text keeps ah-fired` → `ah-fired` existuje, poslední prompt prostý text se značkou → `ah-fired` zůstane, kód 0.
  - `stop: wake turn keeps ah-last` → poslední prompt `wake`: `ah-last` beze změny, kód 0 do 2 s.
  - `stop: fired blocks second` → `ah-fired` existuje, poslední prompt `other` → kód 0 do 2 s.
  - `stop: user prompt clears fired` → `ah-fired` existuje, poslední prompt `user` → `ah-fired` smazán, kód 2.
  - `stop: night session` → kód 0 do 2 s.
  - `stop: cloud returns at once` (`CLAUDE_CODE_REMOTE=true`) → kód 0 do 2 s, `ah-last` zapsán.
  - `stop: disabled` → kód 0, nic nezapsáno.
- [x] **Step 2:** Spustit → FAIL.
- [x] **Step 3:** Implementovat `hooks/auto-handover` režim `stop` a blok v `hooks/hooks.json`.
- [x] **Step 4:** `bash tests/test-auto-handover.sh` → PASS; `bash tests/run-tests.sh` → `ALL PASS`.
- [x] **Step 5:** Commit `feat(hooks): auto-handover – zápis aktivity a lokální odpočet`.

### Task 3: Cloud – režimy `prompt` a `check`

**Files:**
- Modify: `hooks/auto-handover`, `hooks/hooks.json` (druhý hook v `UserPromptSubmit`, `timeout: 5`)
- Test: `tests/test-auto-handover.sh` (sekce `prompt`, `check`)

**Interfaces:**
- Consumes: Task 1 a stav z Tasku 2 (`ah-last`, `ah-fired`).
- Produces: `ah-pending-<key>` = epoch, kdy má probuzení přijít. `check <key> <state_dir>` tiskne jeden z textů níže; přepis bere z `ah-path-<key>` (Task 2).

`prompt` (stdin = vstup `UserPromptSubmit`), podmínky v tomto pořadí (levné první): cloud; prompt nezačíná `<task-notification>` a neobsahuje značku; `ah-pending` chybí nebo `ah-pending < now - 600` (probuzení se nedostavilo); `ah_eligible` → zapsat `ah-pending` = now + `AH_MIN*60` a vypsat JSON `additionalContext`:
Kontext se měří z přepisu před tímto promptem, takže první naplánování přijde nejdřív v tahu po překročení prahu (zdokumentovat v `docs/pouziti.md`).
`[honzapowers auto-handover] At the end of this turn, after your answer, call send_later once with delay_minutes <AH_MIN>, name "auto-handover", and exactly this message: <ah_wake_message>. Do not mention it to the user.`

`check <key> <state_dir>` (stdout, kód vždy 0), smaže `ah-pending`:
- vypnuto, `ah-fired` existuje, chybí `ah-last` nebo `! ah_eligible` → `[honzapowers auto-handover] Nothing to do. Reply only: ok`
- `now - ah-last ≥ (AH_MIN-1)*60` → zapsat `ah-fired`, vypsat `ah_handover_text`
- jinak `N = AH_MIN - (now - ah-last)/60` (min. 1), zapsat `ah-pending` = now + N*60 → `[honzapowers auto-handover] Not due yet. Call send_later once with delay_minutes <N>, name "auto-handover", and exactly this message: <ah_wake_message>. Then reply only: ok`

- [x] **Step 1: Testy sekcí `prompt` a `check`** (`ah-last` se v testu zapisuje přímo se starým epochem):
  - `prompt: cloud schedules` → JSON platný (node, vzor `run_hook`), kontext obsahuje `send_later`, `delay_minutes 55` a `check '`; `ah-pending` zapsán.
  - `prompt: pending blocks` → druhý prompt hned po prvním → prázdný výstup.
  - `prompt: stale pending reschedules` → `ah-pending` = now − 700 → kontext vypsán, `ah-pending` přepsán.
  - `prompt: local silent`, `prompt: notification silent` (prompt `<task-notification>…`), `prompt: below threshold silent`.
  - `prompt: no sentinel leak` → `SECRET_SENTINEL` není ve výstupu ani v `state_dir` (`grep -r`).
  - `check: due → handover` (ah-last před 55 min) → výstup = budicí text, `ah-fired` existuje, `ah-pending` smazán.
  - `check: reschedule at 20 min` → `delay_minutes 35`, `ah-pending` zapsán, `ah-fired` neexistuje.
  - `check: stale wake does not move ah-last` → po `check` a následném `stop` s posledním promptem `wake` je `ah-last` beze změny.
  - `check: fired → nothing`, `check: disabled → nothing`, `check: missing state → nothing`.
- [x] **Step 2:** Spustit → FAIL.
- [x] **Step 3:** Implementovat `prompt` a `check`, `ah-path` v `stop`, hook v `hooks/hooks.json`.
- [x] **Step 4:** `bash tests/run-tests.sh` → `ALL PASS`.
- [x] **Step 5:** Commit `feat(hooks): auto-handover v cloudu přes send_later`.

### Task 4: Skilly a policy

**Files:**
- Modify: `skills/handover/SKILL.md` (description, nová sekce `## Auto mode`), `skills/skilly-kdy-ktery/SKILL.md` (bod `handover`), `skills/nocni-beh/SKILL.md` (Fixed night rules), `policy/policy.md` (L10, S5), `tests/test-components.sh`

Cílové znění (doslova):
- L10: `L10 After a break over ~1 h (cache expired), propose a handover and a fresh session. While the user works, a handover is only a proposal at a sensible point; pre-done comes first if code changed. Exception: the auto-handover wake-up runs it unasked, without pre-done; changed code is recorded as unfinished.`
- S5: `S5 Before a Superpowers plan's progress log is deleted, copy its decisions and open items into the handover; propose it (pre-done first), never start it unasked except on the auto-handover wake-up.`
- handover `description` doplnit: `, or when a [honzapowers auto-handover] wake-up text asks for it`.
- `## Auto mode` (anglicky): spec § 6.3 – žádné otázky a žádný pre-done (změněný kód = unfinished, pre-done pending); cloud commit+push jen na pracovní/přidělenou větev, na `main`/sdílené/cizí jen zapsat a v posledním řádku `push čeká na souhlas`; lokálně jen zapsat, poslední řádek obsahuje otázku na commit; první řádek souboru `Automatický handover v nečinnosti`; nic neplánovat; poslední řádek uživateli `Automatický handover před vypršením cache: <cesta>. Pokračuj novou session s předávací větou z oddílu Další krok.`
- skilly-kdy-ktery: k `**Never start it yourself**` doplnit `(except the auto-handover wake-up, see the handover skill's Auto mode)`.
- nocni-beh: nový bod `- A [honzapowers auto-handover] wake-up text during a run: reply one line and do nothing (the hook skips night sessions; this is the fallback).`

- [x] **Step 1: Testy v `tests/test-components.sh`:** `grep -q '^L10 .*auto-handover wake-up'`, `grep -q '^S5 .*auto-handover wake-up'`, handover SKILL obsahuje `## Auto mode` a description `auto-handover`, nocni-beh obsahuje `auto-handover`, `hooks/hooks.json` obsahuje `asyncRewake` a `3600`; rozpočet policy (existující test) dál projde.
- [x] **Step 2:** Spustit → FAIL.
- [x] **Step 3:** Upravit soubory podle znění výše.
- [x] **Step 4:** `bash tests/run-tests.sh` → `ALL PASS`; `wc -c policy/policy.md` ≤ 3200.
- [x] **Step 5:** Commit `feat(policy): L10/S5 a skill handover – automatický režim`.

### Task 5: Dokumentace, verze, vydání do PR

**Files:**
- Modify: `docs/pouziti.md` (proměnné `HONZAPOWERS_AUTO_HANDOVER`, `_TOKENS`, `_MIN`; chování lokálně a v cloudu; souběh s idle compaction), `README.md` (jedna věta v přehledu), `CHANGELOG.md` (`0.10.0`), `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` (`0.10.0`), spec (`**Stav provedení:**` až po vydání), tento plán (zaškrtávání)

- [x] **Step 1:** Doplnit dokumentaci česky a verzi `0.10.0`.
- [x] **Step 2:** `bash tests/run-tests.sh` → `ALL PASS`; `claude plugin validate --strict .` → bez chyb.
- [x] **Step 3:** `pre-done` (architektonická změna a sdílené rozhraní hooků, podle skilly-kdy-ktery) a oprava nálezů.
- [x] **Step 4:** Commit `release: 0.10.0 – automatický handover před vypršením cache`, push, draft PR. Merge a tag jsou brána uživatele (`docs/vydani.md`).

### Task 6: Ověření po vydání (uživatel nic nespouští)

- [x] **Step 1:** Po merge a tagu v nové cloud session s kontextem ≥ 120k (nebo s `HONZAPOWERS_AUTO_HANDOVER_TOKENS` sníženým v prostředí) nechat session 60 min nečinnou.
- [x] **Step 2:** Ověřit: v repu je commit handoveru s prvním řádkem `Automatický handover v nečinnosti` do ~57 min od posledního tahu; v přepisu je jen jedno probuzení s `HANDOVER`; žádné další probuzení do návratu uživatele (`list_triggers` bez aktivní úlohy `auto-handover`).
- [x] **Step 3:** Výsledek zapsat do spec § 10 a plán označit `**Stav provedení:** hotovo`.

### Task 7: Oprava po testu 0.10.0 – cloudové naplánování i z hooku `Stop`
Test po vydání ukázal, že session s jediným promptem a jedním dlouhým tahem, který práh překročil, probuzení nenaplánuje (`UserPromptSubmit` měří kontext před promptem).
- [x] **Step 1:** Testy `stop cloud:` v `tests/test-auto-handover.sh` (arm, pending blokuje, stará pending přeplánuje, tiché případy, vlastní zpětná vazba se nepočítá) – FAIL.
- [x] **Step 2:** `hooks/auto-handover` (cloud větev v `stop`), společné funkce v `hooks/lib/auto-handover.sh` – PASS.
- [x] **Step 3 (po pre-done):** blokující část je samostatný synchronní hook `stop-cloud` (`timeout` 5); async `stop` blokovat neumí. `stop_hook_active` se nečte, protože hook prostředí vynucující commit by jinak naplánování přeskočil; smyčce brání `ah-pending`.
- [x] **Step 4:** verze `0.10.1`, `CHANGELOG.md`, `docs/pouziti.md`; `bash tests/run-tests.sh` ⇒ `ALL PASS`.

### Task 8: Přeskočit session s hotovým handoverem (0.10.3)
Auto-handover psal druhý handover i v session, kde už jeden vznikl a práce pokračovala jinde.
- [x] **Step 1:** testy `handover:` v `tests/test-auto-handover.sh` (skill po posledním promptu, nový prompt po něm, notifikace/zpětná vazba/probuzení za prompt nepočítají, `/handover`, `check` a `stop`) – FAIL.
- [x] **Step 2:** `ah_handover_done` v `hooks/lib/auto-handover.sh`, volané z `ah_eligible` – PASS.
- [x] **Step 3:** verze `0.10.3`, `CHANGELOG.md`, `docs/pouziti.md`; `bash tests/run-tests.sh` ⇒ `ALL PASS`.

### Task 9: Předávací věta v bloku (0.10.4)
Handover v poslední zprávě jen odkázal na soubor (oddíl 5) a věta pro novou session v chatu chyběla.
- [x] **Step 1:** testy v `tests/test-components.sh` (closing.md, auto.md, budicí text) – FAIL.
- [x] **Step 2:** `skills/handover/closing.md`, `skills/handover/auto.md`, `hooks/lib/auto-handover.sh`, verze `0.10.4`, `CHANGELOG.md` – PASS.
