# Handover: skill nocni-beh – pre-done s čistým kontextem před vydáním 0.9.0

## 1. Identita a cíl
- Repo `MedniLedved/honzapowers`, větev `claude/inspiring-fermat-dp1ghn`, draft PR [MedniLedved/honzapowers#28](https://github.com/MedniLedved/honzapowers/pull/28) („release: 0.9.0 – nový skill nocni-beh“).
- Fáze: skill `nocni-beh` je opravený, `main` převzatý, CI zelená. Před merge a tagem chce uživatel ještě jednu revizi `pre-done` s čistým kontextem nad **celým** skillem.
- Způsob práce: česky, po fázích. Změnu dřívějšího rozhodnutí nech potvrdit.

## 2. Hotovo v této session
- Nálezy A1–A8 z `docs/handover/2026-11-29-nocni-beh-opravy.md` (sekce 4A) jsou opravené, ke každému je nejdřív padající test (`60c43c2`).
- Jedno kolo revize oprav (Sonnet) našlo 3 Important a 4 Minor. Všechny jsou opravené s testy (`a2f8857`):
  - stáří noci se počítá z poslední aktivity;
  - noc čekající na začátek nejdříve se nebere jako přerušená;
  - cizí commity na výstupní větvi se poznají a zapíšou;
  - spec 5, 6.1 a 6.4 jsou v souladu se skillem.
- B1–B3: merge `origin/main` bez konfliktu (`962e956`). Záznam z [MedniLedved/honzapowers#29](https://github.com/MedniLedved/honzapowers/pull/29) je v `CHANGELOG.md` pod 0.9.0 (`e9c4754`).
- `superpowers:verification-before-completion`: `bash tests/run-tests.sh` ⇒ `ALL PASS` (exit 0, 0 FAIL) a `claude plugin validate --strict .` ⇒ `Validation passed`, obojí na `e9c4754`.
- CI na `e9c4754` je zelená (`validate` a `hooks` na ubuntu i windows), `mergeable_state: clean`.
- Název a popis PR #28 jsou přepsané na vydání 0.9.0.

## 3. Rozhodnutí
- Rozhodnutí z předchozích handoverů platí dál (`2026-11-29-nocni-beh-opravy.md`, sekce 3).
- Tag má tvar `honzapowers--v0.9.0` podle `docs/vydani.md`, ne `v0.9.0`, jak psal starší handover.
- Řádek do pokusu X1 se nezapsal: `docs/retro/pokus-lehka-revize.md` v repu není a osobní záznamy sem nepatří (AGENTS.md).

## 4. Otevřené body a brány
- **`pre-done` nad celým skillem** (výslovné přání uživatele): diff `origin/main...HEAD`, ne jen od posledního `pre-done`. Revizor má čistý kontext a do zadání nedostane historii oprav, jen spec a diff.
- Nálezy opravuj stejně jako dosud: padající test v `tests/test-components.sh` (blok `echo "nocni-beh"`) → oprava → `ALL PASS` → push.
- **Brány G1 (rozhoduje uživatel):** převést PR z draftu, merge do `main` a tag `honzapowers--v0.9.0` na merge commitu (push tagu je nevratný, postup v `docs/vydani.md`, bod 4).
- Plán `docs/plans/2026-11-28-nocni-beh.md` už má `**Stav provedení:** hotovo`. Po vydání navrhni doplnit „, vydáno v 0.9.0“. Jen navrhnout, plán neupravovat.
- V této session je naplánovaná jedna kontrola PR (15:45 UTC, `trig_019LRKErw8GUdikn1NGjdgke`). Nová session ji nepotřebuje.

## 5. Další krok
Spusť `honzapowers:pre-done` nad `git diff origin/main...HEAD` (celý skill `nocni-beh`, spec, šablona, testy, CHANGELOG). Nálezy oprav podle bodu 4 a ověř je příkazem `bash tests/run-tests.sh` ⇒ `ALL PASS`. Pak shrň stav pro rozhodnutí o merge a tagu.

Věta na vložení:
`Pracuj na větvi claude/inspiring-fermat-dp1ghn, push tam máš povolený. Přečti docs/handover/2026-11-29-nocni-beh-pre-done-pred-vydanim.md a spusť pre-done s čistým kontextem nad celým skillem nocni-beh (diff origin/main...HEAD) před merge PR #28 a tagem.`

## 6. Soubory a pořadí čtení
1. Tento soubor, sekce 4 a 5.
2. Spec `docs/superpowers/specs/2026-11-28-nocni-beh-design.md` (5, 6.1–6.4, 7).
3. `skills/nocni-beh/SKILL.md`, `beh.md`, `priprava.md`, `rano.md`, `sablona.md`.
4. `tests/test-components.sh`, blok `echo "nocni-beh"`.
5. `docs/vydani.md` (jen před tagem).

## 7. Krátké retro
- Kontext 92,9k → 163k (+70k), 44 odpovědí, 49 volání nástrojů, cache reads 98 %.
- Žádná opakovaná volání ani zbytečně opakované testy. Největší výstup: Bash 26,8 kB (celý blok testů). L2, `one-off`: stačilo číst jen jeho začátek.
- Nález: i čtvrté kolo revize našlo nové díry, tentokrát v mých opravách (prázdný `Poslední zápis` před začátkem, nesrozumitelné pravidlo odmítnutého pushe). Je to druhý výskyt nálezu z předchozího handoveru. Pravidlo `new`, třída `project`.
- Lessons:
  - **Kandidát (`project`).** Spouštěč: oprava pravidla, které čte nebo píše pole Stavu nočního souboru (`Poslední zápis`, `Poslední probuzení`, `Aktivní session`). Oprava: před commitem projít `grep -n "<pole>" skills/nocni-beh/*.md docs/superpowers/specs/2026-11-28-nocni-beh-design.md` a ověřit každé místo, kde se pole čte. Doklad: revize `60c43c2` našla, že `SKILL.md` a `rano.md` posuzovaly stáří podle `Poslední zápis`, který se před začátkem nezapisuje. Oprava je v `a2f8857`. Druhý výskyt v projektu, jen návrh.
