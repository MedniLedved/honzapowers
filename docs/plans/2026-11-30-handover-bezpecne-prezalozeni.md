# Handover: bezpečné přezaložení větve v předávací větě – plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (inline, S1). Steps use checkbox (`- [x]`) syntax.

**Goal:** Předávací věta pro novou cloudovou session (`skills/handover/SKILL.md` § 3 bod 5, větev „0 (all merged)“) přezaloží přidělenou větev ze staré jen tehdy, když na ní nezanikne žádný vlastní commit. Podmínku vyhodnotí git, ne úsudek modelu.

**Architecture:** Jen text skillu, statické testy, changelog a verze. Hook se nemění. `git checkout -B` zůstává (rozhodnutí z plánu 2026-11-29, aby šlo založit i z větve, kam výchozí větev mezitím postoupila).

**Stav provedení:** hotovo, 0.9.4 v PR

**Stav:** kontrola 2026-11-30: 5 nálezů, opraveno 2, otázky 0 (odpověď podle navržené výchozí), zamítnuto 3.

**Zdroj:** pozorování uživatele z 2026-11-30: tři odpovědi session na dnešní větu. Jedna z nich přezaložila přidělenou větev ze staré na základě odhadu „commity nejsou z této session“; odhad vznikl z mělkého klonu, kde `rev-list` a `merge-base` neviděly společného předka. Výsledek byl bezpečný jen náhodou. Věta „Dokud na ní nemáš vlastní commity“ nechává rozhodnutí na modelu a odpovědi se liší.

## Global Constraints
- Text skillu anglicky, předávací věta česky (AGENTS.md, Jazyk). Žádné údaje z konkrétních projektů, žádné `dev` (test `no project-specific branch name`).
- Tělo `SKILL.md` max 900 slov (test `body … <= 900 words`); dnes 896 slov (test počítá celý soubor včetně hlavičky); text se zkrátil jinde, výsledek 897.
- Zachovat fráze hledané testy: `git checkout -B "$(git branch --show-current)" origin/<branch>`, `repository's default branch`, `without the push clause`, `Pracuj na větvi <branch>.`, `push tam máš povolený`, `before the handover commit`, `git rev-list --count origin/<integration>..HEAD`.
- Podmínka je `git rev-list --count HEAD ^origin/<branch> ^origin/HEAD` = 0: počet commitů, které nejsou ani ve staré větvi, ani ve výchozí větvi. Při selhání příkazu (chybí `origin/HEAD`, mělký klon nafoukne počet) session nic nepřepíše a zeptá se: selhání je bezpečné.
- Mezi tasky `bash tests/test-components.sh`; před pushem `bash tests/run-tests.sh` ⇒ `ALL PASS`.

Známá omezení: v jednovětvovém klonu (`--single-branch`) `git fetch origin <branch>` neaktualizuje `origin/<branch>`; příkaz pak selže nahlas a session se zeptá (stejné jako dnes). Mělký klon může počet nafouknout ⇒ zbytečné zastavení, ne ztráta práce.

## Task 1: Skill § 3 bod 5 a test

**Files:** `skills/handover/SKILL.md` (řádek začínající `     - 0 (all merged):`), `tests/test-components.sh` (za test `handover: merged work starts the assigned branch from the old one`)

- [x] Nahradit celý řádek `     - 0 (all merged): …` tímto textem doslova:

```
     - 0 (all merged): `Pracuj na své přidělené větvi. Nejdřív git fetch origin <branch>. Pokud git rev-list --count HEAD ^origin/<branch> ^origin/HEAD vrátí 0 (nemáš nic mimo staré a výchozí větve), založ ji ze staré: git checkout -B "$(git branch --show-current)" origin/<branch>. Jinak nic nepřepisuj a napiš mi, co na větvi je. Pak si přečti <handover path>.` A new cloud session starts from the repository's default branch.
```

- [x] Do `tests/test-components.sh` za zmíněný test přidat:

```bash
grep -qF 'git rev-list --count HEAD ^origin/<branch> ^origin/HEAD' "$HS" && grep -qF 'nic nepřepisuj' "$HS" \
  && pass "handover: the branch is reset only when nothing of its own would be lost" || fail "handover: no guard against losing own commits"
```

- [x] Ověření: `bash tests/test-components.sh 2>&1 | grep -E "FAIL|handover: body"` ⇒ žádný `FAIL`, řádek `handover: body N <= 900 words`. Při N > 900 zkrátit okolní text (závorka o `Write`, závorka u povolení pushe), ne fráze hledané testy.
- [x] Odškrtnout Task 1 v commitu Tasku 3 (jeden commit na konci, bez samostatných commitů tasků 1 a 2).

## Task 2: Zkouška nanečisto

**Files:** žádné v repu; skript `zkouska-vety.sh` jen ve scratchpadu, vymyšlená repa.

- [x] Skript vytvoří bare `origin` (`main`, `work` o 2 commity napřed) a klony: (b) nová session z `main` bez vlastního, (b') `main` mezitím postoupila, (c) nová session s vlastním commitem, (d) mělký klon s `--no-single-branch`.
- [x] Ověření: výstup `b: 0`, `b: handover ok`, `b': 0`, `b': handover ok`, `c: 1` (zastavit), `d(shallow,all branches): 0`. Zkoušku nelze dát do repa jako test (potřebuje git klony); do repa jde jen statický test z Tasku 1.
- [x] Odškrtnout Task 2 v commitu Tasku 3.

## Task 3: Changelog, verze, vydání

**Files:** `CHANGELOG.md`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`

- [x] Verzi `0.9.3` ⇒ `0.9.4` v `plugin.json` i v záznamu `honzapowers` v `marketplace.json`.
- [x] Nahoru do `CHANGELOG.md` sekce `## 0.9.4 — 2026-11-30`: `**handover:** předávací věta přezakládá přidělenou větev jen tehdy, když na ní nezanikne vlastní commit (git rev-list --count HEAD ^origin/<branch> ^origin/HEAD = 0), jinak nic nepřepíše a zeptá se. Dřív to záleželo na úsudku modelu a mělký klon mohl vést k zbytečnému resetu. Policy a hooky beze změny.`
- [x] Ověření: `bash tests/run-tests.sh` ⇒ `ALL PASS`; `claude plugin validate --strict .`, pokud je `claude` v prostředí (jinak to řekne CI).
- [x] Commit `feat(handover): bezpečné přezaložení větve v předávací větě (0.9.4)`, push na `claude/jolly-noether-7xa4cs`, koncept PR do `main`. Tag `honzapowers--v0.9.4` až po merge a zeleném CI; push tagu je nevratný (G1), nedělá se bez uživatele.
- [x] Ve stejném commitu odškrtnout všechny tři tasky a označit plán `**Stav provedení:** hotovo, 0.9.4 v PR`.
