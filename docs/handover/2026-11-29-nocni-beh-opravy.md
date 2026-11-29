# Handover: skill nocni-beh – opravy z pre-done a převzetí main

## 1. Identita a cíl
- Repo `MedniLedved/honzapowers`, větev `claude/inspiring-fermat-dp1ghn`, draft PR [MedniLedved/honzapowers#28](https://github.com/MedniLedved/honzapowers/pull/28).
- Fáze: skill `nocni-beh` (0.9.0) je implementovaný a dvakrát zrevidovaný. Zbývají opravy z posledního `pre-done`, pak ověření a vydání.
- Práce: česky, po fázích; změnu dřívějšího rozhodnutí nechat potvrdit.

## 2. Hotovo v této session
- Štafeta zapsaná do spec a plánu, schválena uživatelem (`61ddee5`, `f97afe4`). `kontrola-planu`: 10 nálezů, opraveno 9, zamítnuto 1 (`e4ae960`). Nové kritérium 4 v `.claude/kontrola-planu.md` (`baff583`).
- Plán `docs/plans/2026-11-28-nocni-beh.md` proveden inline, všech 6 tasků (`4dea38c`..`14a6849`), `**Stav provedení:** hotovo`. RED/GREEN výsledky jsou v plánu, sekce „Výsledky zátěžových scénářů“.
- `pre-done` nad celou větví: 5 nálezů opraveno s testy (`469eb69`, `640bbe4`).
- Drobnosti a code review (`superpowers:requesting-code-review`): opraveno 1 Critical (noční soubor na výstupní větvi) + 3 Important + drobné (`19ca3b3`, `d6bcbd9`).
- `bash tests/run-tests.sh` ⇒ `ALL PASS` (na `d6bcbd9`); CI na PR zelená na `d6bcbd9`.

## 3. Rozhodnutí
- Prompty evalů anglicky (jako ostatní evaly), ne česky podle plánu.
- RED scénář 5 (zámek) vynechán: bez skillu zámek neexistuje.
- Stop-loss počítá jen započaté úkoly; závislé zablokované se přeskočí.
- Noční soubor žije od přípravy na výstupní větvi; noc ho čte a píše jen tam.
- Odkaz na osobní pravidlo X1 ze skillu odstraněn (AGENTS.md).

## 4. Otevřené body a brány
**A. Nálezy posledního `pre-done` (diff `14a6849..d6bcbd9`). Opraveno 2026-11-29 i s testy: A1–A8 v `60c43c2`. Kolo revize nad opravami (Sonnet) našlo 3 Important a 4 Minor; všechny opravené v dalším commitu (poslední aktivita, čekající noc, cizí commity, spec v souladu).**
1. *Critical* – `skills/nocni-beh/rano.md:1` (a `SKILL.md` body 0–2): neříká, že ráno se noční soubor čte a zapisuje **na výstupní větvi**; kopie na větvi přípravy je zastaralá.
2. *Important* – `priprava.md` krok 7: zápis ID úlohy bez větve → dvě kopie nočního souboru. Zapisovat na výstupní větev.
3. *Important* – přerušená noc ráno: `rano.md` ji nezmiňuje a nevypne plánovanou úlohu (ta může noc obnovit).
4. *Important* – `SKILL.md` body 1–3: `běží` s posledním zápisem do 2 h a uživatel „začíná den“ padne do přípravy. Doplnit: uživatel + `běží` → hlásit „noc ještě běží“, nepřipravovat.
5. *Important* – `beh.md`: „konec nejpozději“ kontrolovat i mezi úkoly ve smyčce.
6. *Important* – `beh.md` pořadí: kontrolu začátku nejdříve a konce nejpozději dát před převzetí zámku a obnovu.
7. *Important* – `beh.md`: odmítnutý běžný push (cizí commity) → skončit bez rebase/force, zapsat riziko.
8. *Minor* – jak se session identifikuje v `Aktivní session`; draft PR až při prvním pushi práce, ne zámku; spec 6.2/7 sjednotit „poslední zápis“.
Postup jako dosud: ke každému Critical/Important nejdřív padající test v `tests/test-components.sh` (blok `nocni-beh`), pak oprava, pak jedno opakované kolo revize jen nad opravami.

**B. Převzetí `main` (PR [MedniLedved/honzapowers#29](https://github.com/MedniLedved/honzapowers/pull/29), merged). Hotovo 2026-11-29: merge bez konfliktu, záznam z #29 přesunut do 0.9.0.**
1. Než budeš vydávat, převezmi main do své větve: `git fetch origin main && git merge origin/main`.
2. Při konfliktu v `CHANGELOG.md` ponech pod „Nepublikováno“ oba záznamy. V `skills/skilly-kdy-ktery/SKILL.md` ponech řádek o tom, že `pre-done` nahrazuje `superpowers:requesting-code-review`, i když tahle větev sekci 3 měnila (přidala řádek `nocni-beh`).
3. Při vydání patří záznam z #29 do stejné verze jako nový skill (0.9.0).

**C. Další:**
- `superpowers:verification-before-completion` ještě neproběhl.
- Přepsat název a popis PR #28 na vydání 0.9.0 (uživatel schválil).
- Merge do `main` a tag `v0.9.0` jsou brána (G1).

## 5. Další krok
Opravit nálezy A1–A7 (test → oprava), `bash tests/run-tests.sh` ⇒ `ALL PASS`, jedno kolo revize nad opravami, pak B1–B3, `verification-before-completion`, přepis PR.

Věta na vložení:
`Pracuj na větvi claude/inspiring-fermat-dp1ghn, push tam máš povolený. Přečti docs/handover/2026-11-29-nocni-beh-opravy.md a oprav nálezy ze sekce 4A.`

## 6. Soubory a pořadí čtení
1. Tento soubor, sekce 4 a 5.
2. `skills/nocni-beh/SKILL.md`, `beh.md`, `rano.md`, `priprava.md`.
3. `tests/test-components.sh`, blok `echo "nocni-beh"`.
4. Spec `docs/superpowers/specs/2026-11-28-nocni-beh-design.md` (6.2, 6.4, 7), jen při pochybnosti.

## 7. Krátké retro
- Kontext 85,7k → 262k (+176k), 89 odpovědí, 90 volání nástrojů (Agent 13), cache reads 98 %.
- Žádná opakovaná volání ani zbytečně opakované testy.
- Největší výstupy: Bash 46 kB a 35 kB (celý plán a velké části `tests/test-components.sh`). L2, třída `one-off`: číst jen bloky, které se mění.
- Nález: tři kola revize (pre-done, code review, pre-done) našla pokaždé nové díry ve větvi a zámku. Novou, `project`: u skillů s během bez uživatele dát do plánu zátěžový scénář na větev a souběh. Jen návrh.
- Lessons: žádný kandidát.
