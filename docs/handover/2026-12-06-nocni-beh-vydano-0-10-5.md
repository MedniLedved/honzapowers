Automatický handover v nečinnosti

# Handover 6. 12. 2026: noční běh startuje v session uživatele (vydáno 0.10.5)

## 1. Identita a cíl
Repo `MedniLedved/honzapowers`, pracovní větev `claude/practical-archimedes-vla2k4`, PR [MedniLedved/honzapowers#42](https://github.com/MedniLedved/honzapowers/pull/42) je sloučený (větev nemá nic mimo `main`). Uživatel píše česky, tyká, chce práci po fázích a schválení každé fáze. Cíl: noční běh po vydání spolehlivě nastartuje.

Fáze: 1 návrh ✅ · 2 plán a kontrola ✅ · 3 provedení plánu ✅ · 4 vydání ✅ (tag vydal uživatel) · **5 zopakování noci v jiném projektu (další, dělá uživatel)**.

## 2. Hotovo
- Plán `docs/plans/2026-12-06-nocni-beh-start-v-session.md` (4 úkoly) proveden inline; `bash tests/run-tests.sh` ⇒ `ALL PASS`, `claude plugin validate --strict .` prošel.
- Verze **0.10.5** (uživatel zamítl 0.11.0) v `plugin.json`, `marketplace.json`, CHANGELOGu, plánu a retru. Tag vydal uživatel.
- `pre-done` (revizor Sonnet, high) našel 1 kritický a 3 důležité nálezy, opraveno v `36e30eb` s testy RED→GREEN: časný start před `Začátek nejdříve` nezaložil buzení, dvojí vložení startu zanechalo osiřelou úlohu, budicí text bez skillu úlohu nevypnul, podagent mohl commitovat podle kroků plánu. Druhé kolo revize se nespouštělo.

## 3. Rozhodnutí
- Varianta A + podagenti: noc startuje v session, kterou otevře uživatel; session si sama založí hodinové buzení (`create_trigger` bez `persistent_session_id`), každý úkol dělá podagent, hlavní session ověřuje a commituje.
- Verze 0.10.5, ne 0.11.0 (uživatel).

## 4. Otevřené body a brány
- Dvě rizika ověří až první ostrá noc: probuzená session po zániku kontejneru bez pluginu a odmítnuté `create_trigger` v režimu auto.
- Drobnosti bez opravy: „první zpráva session“ model neověří (chrání zámek); testy hlídají jen fráze, ne pořadí kroků startu.
- Plán je označen `**Stav provedení:** hotovo`.

## 5. Další krok
Uživatel aktualizuje plugin na 0.10.5, v projektu, kde noc selhala, nechá udělat novou přípravu (nový noční soubor a výstupní větev) a podle vypsaného návodu (3 kroky) vloží spouštěcí text jako první zprávu nové session. Ověření: odpověď „Noc běží. Okno můžeš zavřít.“ a po `git fetch` v nočním souboru na výstupní větvi `Aktivní session` a `ID naplánované úlohy`.

Věta pro novou session:
```
Pracuj na své přidělené větvi. Nejdřív git fetch origin claude/practical-archimedes-vla2k4. Pokud git rev-list --count HEAD ^origin/claude/practical-archimedes-vla2k4 ^origin/HEAD vrátí 0 (nemáš nic mimo staré a výchozí větve), založ ji ze staré: git checkout -B "$(git branch --show-current)" origin/claude/practical-archimedes-vla2k4. Jinak nic nepřepisuj a napiš mi, co na větvi je. Pak si přečti docs/handover/2026-12-06-nocni-beh-vydano-0-10-5.md.
```

## 6. Soubory a pořadí čtení
1. Tento soubor.
2. `skills/nocni-beh/` (`beh.md` oddíl Start, `priprava.md`, `navod-spusteni.md`).
3. `docs/retro/2026-12-06-nocni-beh-start-selhani.md`.

## 7. Krátké retro
- Kontext 87,0k → 180k (+93,1k), 63 odpovědí, 59 volání (Bash 49), žádné opakované běhy ani re-runy testů.
- Největší výstupy: Bash 53,7 kB a 40,2 kB, Read 42,9 kB (plán celý).
- Nález: čtení celého plánu a spec jednou (42,9 kB) bylo nutné pro inline provedení; `L2`, třída `one-off`.
- Lessons: `žádný kandidát`.
