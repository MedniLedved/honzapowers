# Noční běh startuje v session uživatele – plán implementace

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Noc startuje v session, kterou otevře uživatel; ta při startu ověří repo a push, sama si založí hodinové buzení a každý úkol dá podagentovi. Štafeta, zkušební spuštění úlohy a záložní `create_session` odpadají.

**Architecture:** Mění se jen text skillu `nocni-beh` (příprava, běh, pevná pravidla, šablony), nová česká šablona návodu `navod-spusteni.md`, dokumentace a testové fráze v `tests/test-components.sh`. Hooky a policy beze změny.

**Tech Stack:** Markdown skilly, bash testy (`tests/test-components.sh`, funkce `has_all`, `pass`, `fail`).

**Stav:** kontrola 2026-12-06: 7 nálezů, opraveno 6, otázky 0, zamítnuto 1.

**Stav provedení:** hotovo

**Spec:** `docs/superpowers/specs/2026-12-06-nocni-beh-start-v-session-design.md` (navazuje na `docs/superpowers/specs/2026-11-28-nocni-beh-design.md`; kde se liší, platí nový).

## Global Constraints
- Texty pro Claude (`SKILL.md`, `priprava.md`, `beh.md`, `rano.md`) anglicky; šablony výstupů (`sablona.md`, `navod-spusteni.md`) a dokumentace česky (AGENTS.md).
- Žádné údaje z konkrétních projektů (test `nocni-beh: no project-specific data`: ve skillu ani evalu slovo `dev`).
- Spouštěcí text má `honzapowers:nocni-beh` na prvním řádku (auto-handover pozná noc podle první zprávy).
- Buzení: `create_trigger`, každou hodinu, bez `persistent_session_id` (míří do session, která ho zakládá).
- Podagent: `Agent`, `general-purpose`, v popředí, model z `Model a úsilí`; necommituje ani nepushuje; vrací nejvýš 15 řádků.
- Verze `0.11.0` v `.claude-plugin/plugin.json` i `.claude-plugin/marketplace.json`.
- Před pushem `bash tests/run-tests.sh` ⇒ `ALL PASS`.

## Review Focus
1. **Uživatel napíše něco před spouštěcím textem:** auto-handover noc nepozná. Návod to tučně zakazuje → Task 1 test fráze „Nic jiného předtím nepiš“.
2. **Režim auto odmítne `create_trigger` při startu:** session se jednou zeptá uživatele (je u počítače), bez souhlasu pokračuje bez buzení a zapíše riziko → Task 2 test fráze „ask the user once“.
3. **Probuzená session nemá plugin:** spouštěcí i budicí text říkají, co zapsat a skončit → Task 1 („Chybí plugin honzapowers“), Task 2 (budicí text „If the skill honzapowers:nocni-beh is not available“).
4. **Podagent tvrdí „hotovo“ bez důkazu:** hlavní session ověřovací příkaz spustí znovu → Task 2 fráze „runs the plan's verification command again“.
5. **Start před `Začátek nejdříve`:** založí buzení a skončí tah bez práce → Task 2 fráze „before the earliest start, create the wake-up task“.

---

### Task 1: Příprava, návod a šablona nočního souboru

**Files:**
- Create: `skills/nocni-beh/navod-spusteni.md`
- Modify: `skills/nocni-beh/priprava.md` (kroky 4, 7, 8 a odstavec pod nimi), `skills/nocni-beh/sablona.md` (řádek `ID naplánované úlohy`, `Souhlasy`)
- Test: `tests/test-components.sh`

**Interfaces:**
- Produces: soubor `navod-spusteni.md` s oddíly `## Návod` a `## Spouštěcí text`; zástupné značky `<repo>`, `<prostředí>`, `<noční soubor>`, `<výstupní větev>`. Task 2 a 3 na něj odkazují cestou `navod-spusteni.md`.

- [x] **Step 1: Uprav testy přípravy a šablony (červeně)**

V `tests/test-components.sh`:
- odeber z `has_all priprava.md` fráze: `create_new_session_on_fire`, `fire_trigger`, `create_session`, `persistent_session_id`, `Fire that task once too`, `into \`Pravidla noci\` on the output branch, commit and push it there`, `before the earliest start the wake-up record`, `effort cannot be set on a scheduled task`, `Write its ID into \`Pravidla noci\` on the output branch too`, `every hour too`, `fires every hour`, `Wait up to 15 minutes`, `set the state to \`skončeno\` (reason „noc se nespustila“)`, `write \`Štafeta: ano\``, `commit and push them on the output branch`, `a new night file at a new path`, `a late session took the lock`, `hand-created task without an ID`, `if the night file is still \`běží\``, `leave the task disabled`, `after re-enabling, \`git fetch\` again`, `write the task ID and \`Štafeta: ano\``;
- odeber `Štafeta` ze seznamu `has_all sablona.md`;
- přidej:
```bash
has_all priprava.md "creates no scheduled task and no session" "navod-spusteni.md" "get_environment" "as the very first message" "Outside the cloud"
has_all sablona.md "doplní noční session při startu"
[ -f "$N/navod-spusteni.md" ] && pass "nocni-beh: navod-spusteni.md exists" || fail "nocni-beh: navod-spusteni.md missing"
for w in "Jak spustit noc (3 kroky, asi 2 minuty)" "1. Otevři novou session." "úplně první zprávu" "Nic jiného předtím nepiš" \
  "Noc běží. Okno můžeš zavřít." "Chybí plugin honzapowers" "honzapowers:nocni-beh" "Toto je start noci, uživatel je u počítače."; do
  grep -qF -- "$w" "$N/navod-spusteni.md" && pass "nocni-beh navod: '$w'" || fail "nocni-beh navod: no '$w'"
done
! grep -rqiE 'Štafeta|relay|create_new_session_on_fire|create_session|fire_trigger|hand-created' "$N" && pass "nocni-beh: no relay or tool-made session" || fail "nocni-beh: still relay or tool-made session"
```
(Poslední řádek bude zelený až po Tasku 2 a 3. Commity Tasků 1–2 smí mít červené řádky jiných tasků; zelená sada je povinná až před pushem v Tasku 4.)

- [x] **Step 2: Spusť testy, ověř červenou**

Run: `bash tests/test-components.sh 2>&1 | grep -E '^FAIL' | grep -i 'nocni'`
Expected: FAIL u nových frází přípravy, šablony a návodu.

- [x] **Step 3: Napiš `skills/nocni-beh/navod-spusteni.md`**

Česky, přesný text návodu ze spec § 6 (krok 1 zní přesně „Otevři novou session.“). Oddíl `## Spouštěcí text` je blok kódu, který příprava vyplní:
```
Použij skill honzapowers:nocni-beh (start noci). Toto je start noci, uživatel je u počítače.
Noční soubor: <noční soubor> na výstupní větvi <výstupní větev>, repozitář <repo>.
Pokud skill honzapowers:nocni-beh nemáš, napiš uživateli česky: „Chybí plugin honzapowers, noc nespouštím.“ a skonči.
```
Nad návodem jedna věta pro přípravu (česky): co nahradit a že se návod vypisuje uživateli celý.

- [x] **Step 4: Přepiš `priprava.md`**
- Krok 4: odrážku „The scheduled-task tool is available (cloud only).“ nahraď „Note this session's environment name (`get_environment`, cloud only); the start guide names it.“
- Krok 7 (nový, „**Start guide.**“): the preparation creates no scheduled task and no session (tool-made sessions get no user plugins, so this skill would be missing); leave `ID naplánované úlohy` empty (the night fills it). Tuto frázi piš doslova malým `leave` (test L234). Print `navod-spusteni.md` filled in, in Czech, with the start text in a code block; tell the user to paste it as the very first message of a new session they open themselves.
- Krok 8 (nový, „**After the start.**“): optional; when the user comes back, `git fetch` and read the night file on the output branch: a lock and a task ID mean the night runs; otherwise say what is missing (from the night session's answer).
- Outside the cloud: the same guide, a new local session; the night runs without a wake-up until the usage limit stops it.
- Smaž staré kroky 7–8 včetně tří odrážek záložních cest.

- [x] **Step 5: Uprav `sablona.md`**

Řádek: `- **ID naplánované úlohy:** <trig_…, doplní noční session při startu>` (bez `Štafeta`). V `Souhlasy`: `- plánovaná úloha (hodinové buzení noční session): ano / ne`.

- [x] **Step 6: Spusť testy Tasku 1**

Run: `bash tests/test-components.sh 2>&1 | grep -E '^FAIL' | grep -iE 'priprava|sablona|navod'`
Expected: prázdný výstup.

- [x] **Step 7: Commit**
```bash
git add skills/nocni-beh/navod-spusteni.md skills/nocni-beh/priprava.md skills/nocni-beh/sablona.md tests/test-components.sh docs/plans/2026-12-06-nocni-beh-start-v-session.md
git commit -m "feat(nocni-beh): příprava vypíše návod na start v session uživatele"
```

### Task 2: Běh – start, buzení, podagenti, bez štafety

**Files:**
- Modify: `skills/nocni-beh/beh.md` (úvod, nový `## Start`, `## Loop over the queue`, odstavec o odmítnutém pushi, smazat `## Hand-off (relay)`, konec souboru)
- Test: `tests/test-components.sh`

**Interfaces:**
- Consumes: `navod-spusteni.md` (Task 1), pole `ID naplánované úlohy` v `Pravidla noci`.
- Produces: oddíl `## Start` (Task 3 na něj odkazuje z výběru režimu).

- [x] **Step 1: Uprav testy běhu (červeně)**
- odeber z `has_all beh.md`: `release the lock`, `fire_trigger`, `\`Štafeta: ne\``, `ends the run without relay`, `If the fire is rejected, retake the lock`, `commit and push the released lock`, `After each task leaves the loop`, `continue without relay for the rest of this session`, `no recovery`, `a session from \`create_new_session_on_fire\` gets a single prompt`, `On the fallback path one persistent session`;
- smaž oba bloky `r="$(sed -n '/^## Hand-off/,...` (relay: 4 fráze; no-relay exception);
- v `l="$(sed -n '/^## Loop over the queue/,/^## Hand-off/p'` změň konec na `/^## End of the run/`;
- přidej:
```bash
has_all beh.md "## Start" "create_trigger" "fires every hour" "effort cannot be set on a scheduled task" "ask the user once" \
  "Noc běží. Okno můžeš zavřít" "before the earliest start, create the wake-up task" "If the skill honzapowers:nocni-beh is not available" \
  "subagent" "does not commit or push" "at most 15 lines" "runs the plan's verification command again" "ends the run"
s="$(grep -n '^## Start' "$N/beh.md" | cut -d: -f1)"; w="$(grep -n '^## Wake-up' "$N/beh.md" | cut -d: -f1)"
[ -n "$s" ] && [ -n "$w" ] && [ "$s" -lt "$w" ] && pass "nocni-beh beh.md: start before wake-up" || fail "nocni-beh beh.md: no start before wake-up"
! grep -q '^## Hand-off' "$N/beh.md" && pass "nocni-beh beh.md: no relay section" || fail "nocni-beh beh.md: relay section left"
```

- [x] **Step 2: Ověř červenou**

Run: `bash tests/test-components.sh 2>&1 | grep -E '^FAIL' | grep 'beh.md'`
Expected: FAIL u nových frází.

- [x] **Step 3: Přepiš `beh.md`**
- Úvod: one session the user opened runs the night; an hourly wake-up task wakes it; each task runs in a subagent so this session's context stays small.
- Wake-up krok 3: závorku „(the fallback task wakes the same session)“ → „(the wake-up task wakes the same session)“.
- `## Start` (před `## Wake-up`; the user is present, only now may the night ask): 1) `git fetch`, output branch, night file `běží`, else tell the user in Czech and end; 2) time checks and lock as in Wake-up steps 2–3 (the lock push proves pushing works; a rejected push: tell the user why and end); 3) the wake-up task: `create_trigger` that fires every hour (doslova „fires every hour“), no `persistent_session_id` (it then wakes this same session, the way `send_later` does), model from the night rules (effort cannot be set on a scheduled task), wake-up text below; write its ID into `Pravidla noci` (allowed write), commit and push; if auto rejects it, ask the user once for a yes and retry; without it continue without a wake-up and record a risk; 4) tell the user in Czech „Noc běží. Okno můžeš zavřít, ráno napiš do nové session ‚jak dopadla noc‘.“ and go on with Wake-up step 4 and the loop in the same turn; before the earliest start, create the wake-up task, tell the user „Noc začne v <čas>, okno můžeš zavřít.“ and end the turn.
- Budicí text (blok kódu, anglicky): names `honzapowers:nocni-beh`, the night file, the output branch; „If the skill honzapowers:nocni-beh is not available, write that under risks in the night file, push to the output branch and end.“ a „If the repository is missing, end without writing.“
- `## Loop over the queue`: „execute the plan (TDD)“ nahraď: dispatch one subagent (`Agent`, `general-purpose`, foreground, model from the night rules) per task and per fix attempt with: plan path and task, verification command, Done gates, `Zakázané`, the files it may change, TDD; it does not commit or push and answers in at most 15 lines (done or blocked, changed files, PASS/FAIL with failing lines). Then this session runs the plan's verification command again and the Done gates itself before ticking, writing the state and committing. Zbytek smyčky beze změny.
- Odstavec o pushi odmítnutém z jiného důvodu: „ends the run without relay“ → „ends the run“; „Start no new task, fire nothing“ → „Start no new task“.
- Smaž `## Hand-off (relay)` celý; v textu konce „Never create a handover…“ ponech větu o handoveru, „Never create a scheduled task.“ → „Never create a scheduled task other than the wake-up task at the start.“
- Poslední řádek: „Without a wake-up task one session runs until the usage limit stops it…“ (zachovej frázi `runs until the usage limit stops it`).

- [x] **Step 4: Ověř zelenou**

Run: `bash tests/test-components.sh 2>&1 | grep -E '^FAIL' | grep 'beh.md'`
Expected: prázdný výstup.

- [x] **Step 5: Commit**
```bash
git add skills/nocni-beh/beh.md tests/test-components.sh docs/plans/2026-12-06-nocni-beh-start-v-session.md
git commit -m "feat(nocni-beh): start v session uživatele, buzení a podagenti místo štafety"
```

### Task 3: Pevná pravidla a ráno

**Files:**
- Modify: `skills/nocni-beh/SKILL.md` (Pick the mode, Fixed night rules), `skills/nocni-beh/rano.md` (kroky 2–3)
- Test: `tests/test-components.sh`

- [x] **Step 1: Uprav testy (červeně)**
- odeber z `has_all rano.md`: `a hand-created task without an ID named in the risks`, `Decisions start with a hand-created task without an ID`, `then a scheduled task the night could not disable`;
- přidej:
```bash
has_all SKILL.md "the first message of a session" "## Start" "except the wake-up task the start creates" "the subagents (\`beh.md\`) keep the context small" "navod-spusteni.md"
has_all rano.md "Decisions start with a scheduled task the night could not disable"
```
Fráze `In the night run, never create a scheduled task` zůstává. Z řádku L233 (`has_all SKILL.md "keeps the context small"`) frázi odeber; nahrazuje ji nová „the subagents (\`beh.md\`) keep the context small“.

- [x] **Step 2: Ověř červenou**

Run: `bash tests/test-components.sh 2>&1 | grep -E '^FAIL' | grep -E 'SKILL.md|rano.md|no relay'`
Expected: FAIL u nových frází.

- [x] **Step 3: Uprav `SKILL.md`**
- Pick the mode, bod 1 (fráze `the first message of a session` doslova malým písmenem): „A start text that is the first message of a session names `honzapowers:nocni-beh` as a night start and a night file whose state is `běží` → **run**, section `## Start`; a wake-up text naming this skill and a running night file → **run**, from `## Wake-up`.“ Odkaz na `${CLAUDE_SKILL_DIR}/beh.md` zachovej.
- Bod 4 (příprava): doplň `${CLAUDE_SKILL_DIR}/navod-spusteni.md` jako šablonu návodu.
- Fixed night rules: „the relay (`beh.md`) keeps the context small; without relay just continue“ → „the subagents (`beh.md`) keep the context small; just continue“; „In the night run, never create a scheduled task. Only fire the one from the preparation (`fire_trigger`) and disable it at the end.“ → „In the night run, never create a scheduled task except the wake-up task the start creates (`beh.md`); disable it at the end.“

- [x] **Step 4: Uprav `rano.md`**

Krok 3: „Decisions start with a hand-created task without an ID named in the risks (disable it by hand), then a scheduled task the night could not disable, then…“ → „Decisions start with a scheduled task the night could not disable, then tasks marked `čeká na CI`…“.

- [x] **Step 5: Ověř zelenou celé sady komponent**

Run: `bash tests/test-components.sh 2>&1 | grep -E '^FAIL'`
Expected: prázdný výstup kromě testů dokumentace (Task 4).

- [x] **Step 6: Commit**
```bash
git add skills/nocni-beh/SKILL.md skills/nocni-beh/rano.md tests/test-components.sh docs/plans/2026-12-06-nocni-beh-start-v-session.md
git commit -m "feat(nocni-beh): pravidla a ráno pro start v session uživatele"
```

### Task 4: Dokumentace, retro a verze 0.11.0

**Files:**
- Create: `docs/retro/2026-12-06-nocni-beh-start-selhani.md`
- Modify: `README.md:54`, `docs/pouziti.md:15,54` a nový oddíl „Jak spustit noc“, `docs/superpowers/specs/2026-11-28-nocni-beh-design.md` (poznámka pod nadpisem), `CHANGELOG.md`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`
- Test: `tests/test-components.sh`

- [x] **Step 1: Uprav test dokumentace (červeně)**

Řádek „user docs describe the relay“ nahraď:
```bash
for f in README.md docs/pouziti.md; do
  grep -qF 'podagent' "$REPO_ROOT/$f" && ! grep -qi 'štafet' "$REPO_ROOT/$f" && pass "nocni-beh: $f describes subagents, no relay" || fail "nocni-beh: $f still describes the relay"
done
grep -qF 'Jak spustit noc' "$REPO_ROOT/docs/pouziti.md" && pass "nocni-beh: user guide to start the night" || fail "nocni-beh: no user guide to start the night"
grep -qF '2026-12-06-nocni-beh-start-v-session-design.md' "$S" && pass "nocni-beh spec: points to the new start design" || fail "nocni-beh spec: no pointer to the new start design"
```
(Ostatní testy starého spec zůstávají: popisují historii, nový spec ji nahrazuje odkazem.)

- [x] **Step 2: Ověř červenou**

Run: `bash tests/test-components.sh 2>&1 | grep -E '^FAIL'`
Expected: FAIL u čtyř nových řádků.

- [x] **Step 3: Dokumentace a spec**
- `README.md:54` a `docs/pouziti.md:54`: příprava vypíše návod a spouštěcí text, uživatel otevře session a vloží ho; běh: noční session si založí hodinové buzení, každý úkol dělá podagent; bez slova štafeta.
- `docs/pouziti.md:15`: konec řádku „příprava založí hodinovou úlohu; … (štafeta)“ → „noc startuje v session, kterou otevřeš ty; buzení si založí sama, úkoly dělají podagenti“.
- `docs/pouziti.md`: oddíl `### Jak spustit noc` – tři kroky ze spec § 6 a věta, že návod s vyplněným repem a textem vypíše příprava.
- Starý spec: pod nadpis řádek „**Nahrazeno částečně:** spouštění noci (§ 6.1 kroky 7–8) a štafetu (§ 6.2) nahrazuje `docs/superpowers/specs/2026-12-06-nocni-beh-start-v-session-design.md`.“

- [x] **Step 4: Retro**

`docs/retro/2026-12-06-nocni-beh-start-selhani.md`, česky, bez názvů projektu: co se stalo (úloha z `create_trigger` bez repa a pluginu, záložní `create_session` s repem bez pluginu), důkazy ze spec § 2, nález (oprava 0.10.2 stála na neověřeném předpokladu, L13), oprava = tento plán, kandidát na poznatek: „session založená nástrojem nemá pluginy uživatele; noc startuje jen v session uživatele“.

- [x] **Step 5: Verze a changelog**

`0.10.4` → `0.11.0` v obou souborech `.claude-plugin/`. `CHANGELOG.md` nahoru: `## 0.11.0 — 2026-12-06` – co se mění pro uživatele (3 kroky startu, buzení, podagenti, konec štafety a zkušebního spuštění), „Policy a hooky beze změny.“

- [x] **Step 6: Plné ověření**

Run: `bash tests/run-tests.sh 2>&1 | tail -3`
Expected: `ALL PASS`.
Run: `claude plugin validate --strict .` (když `claude` v kontejneru není, ověří to CI `validate` na PR)
Expected: passed.

- [x] **Step 7: Odškrtni plán, `**Stav provedení:** hotovo`, commit a push**
```bash
git add README.md docs/pouziti.md docs/superpowers/specs/2026-11-28-nocni-beh-design.md docs/retro/2026-12-06-nocni-beh-start-selhani.md CHANGELOG.md .claude-plugin/plugin.json .claude-plugin/marketplace.json tests/test-components.sh docs/plans/2026-12-06-nocni-beh-start-v-session.md
git commit -m "docs(nocni-beh): návod na start noci, retro, verze 0.11.0"
git push -u origin claude/practical-archimedes-vla2k4
```
