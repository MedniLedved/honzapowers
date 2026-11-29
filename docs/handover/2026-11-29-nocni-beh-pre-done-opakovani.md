# Handover: nocni-beh – opakovat pre-done, dokud nachází Important nálezy

## 1. Identita a cíl
- Repo `MedniLedved/honzapowers`, větev `claude/inspiring-fermat-dp1ghn`, draft PR [MedniLedved/honzapowers#30](https://github.com/MedniLedved/honzapowers/pull/30) proti `main`.
- PR [MedniLedved/honzapowers#28](https://github.com/MedniLedved/honzapowers/pull/28) (0.9.0) je mergnutý (`6d26c2b`). **Tag `honzapowers--v0.9.0` zatím není**, opravy z PR #30 patří do stejné verze.
- Uživatel chce opakovat `pre-done` (Opus, effort xhigh, čistý kontext) nad celým skillem `nocni-beh`. Každý Important opravit a revizi zopakovat, dokud nějaký Important najde. Rozumné Minor opravit taky. Pracovat česky a po fázích.

## 2. Hotovo v této session
Revize Opus xhigh a počty Important v nich:

| Kolo | Rozsah | Important | Oprava |
|---|---|---|---|
| 1 | celý skill (`origin/main...HEAD`) | 6 | `f10b959` |
| 2 | opakovaná revize oprav | 3 | `89b3baf` |
| 3 | nová změna | 4 | `ec66673` |
| 4 | opakovaná revize oprav (jen Minor) | 0 | `8a1f359` |
| lehké (Sonnet) | opravy Minor | 2 + 1 | `a8543d2`, `eec2819` |
| po merge 1 | celý skill | 3 | `ae48028` |
| po merge 2 | celý skill | 2 | `ddc7793` |
| po merge 3 | celý skill | 1 | `187a8bf` (**zatím bez revize**) |

- Ke každé opravě byl nejdřív padající test v `tests/test-components.sh` (blok `echo "nocni-beh"`).
- Ověření na `187a8bf`: `bash tests/run-tests.sh` ⇒ `ALL PASS`, `claude plugin validate --strict .` ⇒ `Validation passed`. CI na PR #30 bylo zelené na `ddc7793`; na `187a8bf` jsem ho neověřil.

## 3. Rozhodnutí
- Rozhodnutí z dřívějších handoverů platí (včetně I4).
- **Štafeta (2026-11-29, volba A):** předat po každém úkolu, který opustí smyčku. Důvod: úspora tokenů. Poznámka hooku `user-prompt-submit` v noční session nepřijde.
- Odmítnutý push zámku, odmítnuté `fire_trigger`: rozhodnuto podle I4 (doporučení schválené uživatelem).
- Hranice přerušené noci je 3 hodiny.
- Merge PR #28 uživatel schválil. Tag zatím ne.

## 4. Kde se Critical a Important vyskytovaly
Souhrn všech revizí Opus (high i xhigh) od prvního `pre-done` skillu. Revize prvních dnů jsou v handoverech `2026-11-29-nocni-beh-opravy.md` a `-pre-done-znovu.md`.

1. **`beh.md`: push, zámek a ukončení (asi 9×).** Patří sem:
   - odmítnutý push podle důvodu (I4) a rozpor s pevným pravidlem v `SKILL.md`;
   - push zámku a push před začátkem bez zámku;
   - ztracený záznam o odmítnutém `fire_trigger`;
   - neúplný seznam konců běhu;
   - síťová chyba při pushi;
   - zámek obnovovaný commitem místo pushe.
2. **`beh.md`: štafeta (asi 5×).** Signál hooku nepřijde; nedefinovaný „dokončený úkol“; štafeta po stop-lossu; neověřené změny zablokovaného úkolu (stash jen při štafetě).
3. **Pole Stavu nočního souboru (asi 7×).** Patří sem:
   - počáteční prázdné hodnoty;
   - počítadla v paměti místo ve Stavu (`Pokusy o opravu`, `Zablokované po sobě`);
   - rozpracovaný kus se nezapisoval;
   - pracovní commit bez nočního souboru se bral jako cizí;
   - rozsah cizích commitů závislý na větvi přípravy.
4. **Výběr režimu a ráno (`SKILL.md`, `rano.md`): 1 Critical a 4 Important, jen v prvních dnech.** Čtení z výstupní větve, ID úlohy na výstupní větvi, přerušená noc, „noc ještě běží“, pořadí kontroly času. Od té doby se neopakují.
5. **Spec a konzistence (2×):** pořadí smyčky ve spec, pořadí ranních rozhodnutí.

**Závěr:** soustřeď se na `skills/nocni-beh/beh.md`, sekce Wake-up (Lock, Recover), Loop, Hand-off a End of the run. Hlavně na to, jak spolu souvisí push, zámek, pole Stavu a štafeta. Příprava, ráno a výběr režimu už dávají jen Minor.

## 5. Otevřené body a brány
- **Revize kola 4 po merge** nad celým skillem; `187a8bf` ještě neprošel žádnou revizí.
- Vědomě neopravené Minor z kola 3 po merge:
  - na náhradní cestě chybí reset lokální větve po non-fast-forward;
  - „redo“ v obnově je před kontrolou cizích commitů;
  - `čeká na CI` s vyčerpanými opravami a `Zablokované po sobě`;
  - `beh.md:3` nevyjmenovává všechny případy `Štafeta: ne`.
- Ověřit CI na hlavě PR #30.
- **Brány G1 (rozhoduje uživatel):** PR #30 z draftu, merge, tag `honzapowers--v0.9.0` na merge commitu (`docs/vydani.md`, bod 4; push tagu je nevratný).
- Po vydání navrhnout do `docs/plans/2026-11-28-nocni-beh.md` doplnit „, vydáno v 0.9.0“. Jen navrhnout.

## 6. Další krok
Spusť `honzapowers:pre-done`: revizor Opus, effort xhigh, čistý kontext nad celým skillem. Do zadání dej pravidla ze sekce 3, kritérium pro Important z této revize („jen to, co by skutečnou noc pokazilo“) a zaměření ze sekce 4. Nálezy oprav: padající test → oprava → `bash tests/run-tests.sh` ⇒ `ALL PASS` → commit a push. Opakuj, dokud revize nenajde žádný Important.

Věta na vložení:
`Pracuj na větvi claude/inspiring-fermat-dp1ghn, push tam máš povolený. Přečti docs/handover/2026-11-29-nocni-beh-pre-done-opakovani.md a pokračuj v opakování pre-done (opus xhigh) nad skillem nocni-beh, dokud nachází Important nálezy.`

## 7. Soubory a pořadí čtení
1. Tento soubor, sekce 3–6.
2. `skills/nocni-beh/beh.md` (celý), `SKILL.md` (Fixed night rules), `sablona.md` (Stav).
3. Spec `docs/superpowers/specs/2026-11-28-nocni-beh-design.md`, 6.2–6.3.
4. `tests/test-components.sh`, blok `echo "nocni-beh"`.

## 8. Krátké retro
- Kontext 91,5k → 271k (+179k), 104 odpovědí, 90 volání nástrojů (Bash 57, Agent 9), cache reads 99 %.
- 0 opakovaných běhů a 0 zbytečně opakovaných testů.
- Největší výstup: Bash 40,5 kB (výpis skillu kvůli ověření nálezů). L2, `one-off`.
- Nález: počet Important klesá pomalu (6 → 3 → 4 → 3 → 2 → 1) a revize s čistým kontextem pokaždé najde něco nového ve stejné oblasti. Pravidlo `new`, třída `project`.
- Nález: když nová fráze nahradí starou, padá starý test s pevnou frází (6×). L7, `one-off`.

Lessons:
- **Kandidát (`project`).** Spouštěč: oprava v `skills/nocni-beh/beh.md`, která se týká pushe, zámku nebo pole Stavu. Oprava: před commitem projít tabulku „push uspěje / non-fast-forward / jiný důvod / síť × držím zámek / nedržím × štafeta ano / ne“ a ověřit, že každá buňka má jednoznačný krok. Doklad: kola po merge 1–3 našla Important právě v těchto kombinacích (`ae48028`, `ddc7793`, `187a8bf`). Navazuje na kandidáta z `2026-11-29-nocni-beh-pre-done-znovu.md`, sekce 7. Jen návrh.
