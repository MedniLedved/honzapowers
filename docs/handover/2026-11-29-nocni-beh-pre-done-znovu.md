# Handover: skill nocni-beh – další pre-done s čistým kontextem před vydáním 0.9.0

## 1. Identita a cíl
- Repo `MedniLedved/honzapowers`, větev `claude/inspiring-fermat-dp1ghn`, draft PR [MedniLedved/honzapowers#28](https://github.com/MedniLedved/honzapowers/pull/28) („release: 0.9.0 – nový skill nocni-beh“).
- Fáze: před merge a tagem. Uživatel chce **ještě jednu revizi `pre-done` (Opus, effort high) s čistým kontextem nad celým skillem**, tedy diff `origin/main...HEAD`, ne jen nad posledními opravami.
- Způsob práce: česky, po fázích. Změnu dřívějšího rozhodnutí nech potvrdit (tak vzniklo rozhodnutí I4).

## 2. Hotovo v této session
- Předchozí handover `docs/handover/2026-11-29-nocni-beh-pre-done-pred-vydanim.md` je zpracovaný.
- `pre-done` (Opus high, čistý kontext) nad `origin/main...HEAD` našel 6 Important a 6 Minor nálezů. Ke každé opravě byl nejdřív padající test.
  - `b348db7`: noc, která se nevzbudila, končí jako „noc se nespustila“; cizí commity se hledají jen v commitech noci; úloha se spouští každou hodinu; eval odpovídá krokům skillu; ve spec nejsou údaje z jiného projektu.
  - Jedno kolo opakované revize oprav našlo 1 Important (rozsah cizích commitů závisel na větvi přípravy) a 6 Minor nálezů. Oprava je v `5750dd4`: rozsah se počítá od commitu, který přidal noční soubor.
  - `c153871`: rozhodnutí uživatele I4 a drobné nálezy. Viz sekce 3.
- Ověření na `c153871`: `bash tests/run-tests.sh` ⇒ `ALL PASS` (0 FAIL) a `claude plugin validate --strict .` ⇒ `Validation passed`.
- Pushnuto na `claude/inspiring-fermat-dp1ghn`. **CI na `c153871` jsem neověřil.**

## 3. Rozhodnutí
- Rozhodnutí z předchozích handoverů platí dál (`2026-11-29-nocni-beh-opravy.md`, sekce 3; `2026-11-29-nocni-beh-pre-done-pred-vydanim.md`, sekce 3).
- **I4 (uživatel, 2026-11-29):** když se push odmítne z jiného důvodu než non-fast-forward (oprávnění, hook), běh skončí bez štafety a nezačne další úkol. Odmítnutí zapíše do rizik a jde na konec běhu. Nahrazuje dřívější „běh pokračuje commity bez pushe“ (spec 6.1, bod 4).
- Uživatel schválil i opravy Minor nálezů, které „dávají smysl“:
  - čerstvý zámek téže session platí dál;
  - úpravy samotných plánů z fronty nejsou brána;
  - výstupní větev se vyplní už v kroku 6;
  - `git stash` se zapíše jako nejspíš ztracený;
  - „noc se nespustila“ platí, když je `Poslední zápis` prázdný;
  - eval hodnotí jen první odpověď.
- Vědomě neřešeno: testy `has_all` kontrolují jen to, že fráze existuje, ne chování. Je to vlastnost celé sady.

## 4. Otevřené body a brány
- **`pre-done` nad celým skillem.** Commit `c153871` po rozhodnutí I4 ještě neprošel žádnou revizí. Revizor má čistý kontext a do zadání dostane jen spec, pravidla z `AGENTS.md` a diff, ne historii oprav.
- Nálezy oprav stejně jako dosud: padající test v `tests/test-components.sh` (blok `echo "nocni-beh"`) → oprava → `ALL PASS` → commit a push. Pak nejvýš jedno kolo opakované revize nad opravami. Změnu dřívějšího rozhodnutí nech potvrdit uživatelem.
- Ověř CI na posledním commitu (GitHub nástroje, PR #28).
- **Brány G1 (rozhoduje uživatel):** převést PR z draftu, merge do `main`, tag `honzapowers--v0.9.0` na merge commitu (`docs/vydani.md`, bod 4; push tagu je nevratný).
- Plán `docs/plans/2026-11-28-nocni-beh.md` už má `**Stav provedení:** hotovo`. Po vydání navrhni doplnit „, vydáno v 0.9.0“. Jen navrhnout, plán neupravovat.

## 5. Další krok
Spusť `honzapowers:pre-done` s revizorem Opus, effort high, nad `git diff origin/main...HEAD`. Revize pokrývá celý skill `nocni-beh`, spec, šablonu, evaly, testy a CHANGELOG. Nálezy roztřiď, oprav podle bodu 4 a ověř příkazem `bash tests/run-tests.sh` ⇒ `ALL PASS`. Pak shrň stav pro rozhodnutí o merge a tagu.

Věta na vložení:
`Pracuj na větvi claude/inspiring-fermat-dp1ghn, push tam máš povolený. Přečti docs/handover/2026-11-29-nocni-beh-pre-done-znovu.md a spusť pre-done (opus high) s čistým kontextem nad celým skillem nocni-beh (diff origin/main...HEAD) před merge PR #28 a tagem.`

## 6. Soubory a pořadí čtení
1. Tento soubor, sekce 3–5.
2. Spec `docs/superpowers/specs/2026-11-28-nocni-beh-design.md` (5, 6.1–6.4, 7).
3. `skills/nocni-beh/SKILL.md`, `beh.md`, `priprava.md`, `rano.md`, `sablona.md`.
4. `evals/nocni-beh-fires/`, `evals/nocni-beh-single-task-no-fire/`.
5. `tests/test-components.sh`, blok `echo "nocni-beh"`.
6. `docs/vydani.md` (jen před tagem).

## 7. Krátké retro
- Kontext 91,5k → 146k (+54k), 25 odpovědí, 24 volání nástrojů (Bash 20, Agent 2), cache reads 97 %.
- 0 opakovaných běhů, 0 zbytečně opakovaných testů.
- Největší výstup: Bash 37,3 kB (výpis celého skillu a evalů kvůli ověření nálezů). L2, `one-off`: bylo potřeba ověřit nálezy proti celému textu.
- Nález: opakovaná revize zase našla díru v mé opravě. Rozsah `origin/<preparation branch>..HEAD` se rozbije, když větev přípravy zmizí (`5750dd4`). Je to třetí výskyt vzoru „oprava zavádí novou díru“ v tomto projektu. Pravidlo `new`, třída `project`.
- Lessons:
  - **Kandidát (`project`).** Spouštěč: oprava v `skills/nocni-beh/`, která se opírá o git ref (větev, rozsah `A..B`) nebo o pole Stavu nočního souboru. Oprava: před commitem si polož otázku, co se stane, když ref neexistuje nebo je pole prázdné. Pak `grep -n "<ref nebo pole>" skills/nocni-beh/*.md docs/superpowers/specs/2026-11-28-nocni-beh-design.md`. Doklad: revize oprav `b348db7` našla, že rozsah závisí na větvi přípravy; oprava je v `5750dd4`. Navazuje na kandidáta z `2026-11-29-nocni-beh-pre-done-pred-vydanim.md`, sekce 7 (pole Stavu). Jen návrh.
