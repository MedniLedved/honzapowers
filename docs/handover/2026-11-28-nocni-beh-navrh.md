# Handover: skill nocni-beh (návrh)

## 1. Identita a cíl
- Repo `MedniLedved/honzapowers`, větev `claude/inspiring-fermat-dp1ghn`.
- Fáze: návrh (brainstorming) je hotový v konverzaci, ale ještě není zapsaný.
- Cíl: nový skill `honzapowers:nocni-beh`. Ve dne s uživatelem připraví samostatný běh. V noci podle něj nová session pracuje sama, nikdy nečeká na odpověď a přežije reset limitu. Ráno dá krátké shrnutí.
- Způsob práce: česky, po fázích. Každou fázi uživatel potvrdí.

## 2. Hotovo v této session
Kód se neměnil. Vznikl jen rozbor a dvě verze návrhu v chatu. Shrnutí je níže v sekci 3.

## 3. Rozhodnutí (schválená uživatelem)
**Struktura skillu**
- Jeden skill `nocni-beh` rozdělený do souborů:
  - `SKILL.md`: rozcestník a pevná pravidla;
  - `priprava.md`, `beh.md`, `rano.md`: postupy jednotlivých režimů;
  - `sablona.md`: česká šablona nočního souboru.
- Tři režimy: příprava, běh, ráno.

**Noční soubor** `docs/handover/RRRR-MM-DD-nocni-beh-<tema>.md`
- Sekce „Pravidla noci“ (ve dne schválená, v noci se nemění):
  - větev a základní větev, draft PR;
  - model a úsilí, „konec nejpozději“;
  - fronta úkolů s plány, rozhodnutí přijatá předem;
  - co je zakázané.
- Sekce „Stav“ (v noci se přepisuje):
  - hotovo s důkazem, další krok, otázky s výchozím návrhem, rizika;
  - poslední probuzení, ID naplánované úlohy;
  - ranní shrnutí: 3 věty, tabulka hotovo / rozpracováno / zablokováno, rozhodnutí podle naléhavosti.
- Tento soubor je zároveň handover. Na konci běhu žádný další handover nevzniká.
- Ranní shrnutí patří do tohoto souboru a do chatu, ne do `docs/retro/`.

**Příprava**
1. Vybere úkoly a rozdělí je na kusy nejvýš na hodinu. Každý kus končí commitem.
2. Každý úkol má plán, který prošel `kontrola-planu`. V noci se nové plány nepíšou.
3. Všechny otázky položí v jedné zprávě, každou s výchozím návrhem.
4. Zkontroluje prostředí:
   - setup skript pro čerstvý kontejner;
   - klíče (L6): úkol, který by potřeboval nový klíč, se do noci nebere;
   - nástroj pro plánované úlohy;
   - režim oprávnění.
5. Položí jednu otázku na všechny brány: větev, push, draft PR, plánovaná úloha, model a úsilí, rozsah, zákazy, notifikace na telefon.
6. Noční soubor commitne a pushne.
7. **Noční session rovnou založí** (volba uživatele). Mimo cloud jen vypíše prompt na vložení.
   - Session se zakládá z větve přípravy, má vlastní výstupní větev a režim `auto`.
   - Výchozí je start hned. Volitelně jednorázový start v čase resetu limitu.

**Běh**
- Startovní i probouzecí text jmenuje `honzapowers:nocni-beh` a cestu k nočnímu souboru.
- Hodinovou úlohu zakládá až noční session, a to do sebe sama.
- Po probuzení:
  - nejdřív přečte noční soubor;
  - obnoví stav po přerušení: necommitnuté změny commitne při zelených testech, jinak je uloží do `git stash` a zapíše to.
- Smyčka po úkolech: provést plán (TDD) → ověřit → commit a push → zapsat stav.
- Pravidla:
  - souhlas z přípravy nahrazuje „ano“ uživatele;
  - návrhy z L9/L10, skillu `handover` a hooků se jen zapíšou do otázek;
  - odmítnutá akce je brána: neobcházet ji, zapsat ji a jít dál;
  - G1 zastaví jen daný úkol a úkoly na něm závislé;
  - po dvou neúspěšných opravách téže chyby zapsat otázku a jít dál;
  - stop-loss: dva zablokované úkoly po sobě ukončí běh;
  - diff smí měnit jen soubory z plánů;
  - červenou CI kvůli vlastní změně opravit (počítá se do limitu pokusů);
  - po čase „konec nejpozději“ nebo když není co dělat se úloha vypne.
- Konec běhu: `pre-done` podle `skilly-kdy-ktery` (ne osobní X1) → odškrtnutí v plánech → ranní shrnutí → notifikace → vypnutí úlohy.

**Ráno**
- Přečte noční soubor a ověří stav PR a CI.
- Vypíše očíslovaná rozhodnutí s výchozími návrhy. Odpovědi uživatele propíše do plánů.

**Obecnost pluginu**
- Žádné údaje z konkrétních projektů: žádné „dev“, „smíšené cykly“ ani jména DB.
- Policy se nemění.

**Ověření a vydání**
- Test podle `writing-skills`: tři zátěžové scénáře nejdřív bez skillu, potom se skillem.
  1. V noci se objeví otázka: zapsat ji a pokračovat.
  2. Migrace do produkce: úkol se zastaví.
  3. Probuzení po resetu limitu: pokračovat podle nočního souboru.
- Evaly na spouštění: `nocni-beh-fires` a `nocni-beh-single-task-no-fire`.
- Napojení:
  - řádek v `skilly-kdy-ktery`;
  - `docs/pouziti.md` (tabulka souborů) a README;
  - statické kontroly v `tests/test-components.sh`;
  - CHANGELOG, verze 0.9.0.

**Odloženo, ale zapamatovat**
- **Štafeta.** Při velkém kontextu noční session předá práci čerstvé session se stejnou výstupní větví a s naplánovanou úlohou. Uživatel ji **bude chtít**. Ve spec ji uveď jako v2.
- **Ztlumení hooku.** `user-prompt-submit` by při stavu „běží“ v nočním souboru nenavrhoval handover. Podle uživatele **asi bude potřeba**. Ve spec jako v2, nebo dřív, pokud to eval ukáže.

## 4. Otevřené body a brány
- Spec ještě není zapsaná. Plán, kód a vydání čekají.
- Push na `main` je brána (G1).

## 5. Další krok
Zapsat spec do `docs/superpowers/specs/2026-11-28-nocni-beh-design.md` podle sekce 3 (včetně části Approaches a v2). Před předáním ji dát přečíst nezávislému revizorovi (builder check), pak ji předložit ke schválení. Teprve potom `writing-plans` a `kontrola-planu`.
Ověření: `bash tests/run-tests.sh` ⇒ `ALL PASS`.

Věta na vložení:
`Pracuj na větvi claude/inspiring-fermat-dp1ghn, push tam máš povolený. Přečti docs/handover/2026-11-28-nocni-beh-navrh.md a zapiš spec skillu nocni-beh (sekce 5).`

## 6. Soubory a pořadí čtení
1. Tento soubor, sekce 3 a 5.
2. `skills/handover/SKILL.md` (formát handoveru), `skills/skilly-kdy-ktery/SKILL.md`.
3. `hooks/user-prompt-submit` a `hooks/session-start` (kvůli v2 a hledání nejnovějšího handoveru).
4. `tests/test-components.sh`, `evals/handover-fires/` (vzor evalu).

## 7. Krátké retro
- Kontext 86,5k → 119k (+32,6k), 6 volání nástrojů, cache reads 87 %.
- Bez opakovaných běhů a čtení celých souborů.
- Největší výstupy: Bash 29 kB a 25 kB (hromadné `cat` celých souborů při průzkumu).
- Nález: průzkum četl celé SKILL.md najednou. Šlo to užším výběrem (L2). Třída `one-off`, protože soubory byly potřeba celé.
- Kandidáti na poznatek: žádný kandidát.
