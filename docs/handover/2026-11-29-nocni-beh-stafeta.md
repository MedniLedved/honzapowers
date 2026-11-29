# Handover: skill nocni-beh – štafeta do spec a plánu

## 1. Identita a cíl
- Repo `MedniLedved/honzapowers`, větev `claude/inspiring-fermat-dp1ghn`, draft PR #28.
- Fáze: spec a plán napsané a zkontrolované. Uživatel pak schválil změnu návrhu (štafeta ve v1), kterou je třeba do obou dokumentů zapsat. Kód ani skill zatím nevznikly.
- Způsob práce: česky, po fázích; změnu dřívějšího rozhodnutí vždy nechat potvrdit.

## 2. Hotovo v této session
- Spec `docs/superpowers/specs/2026-11-28-nocni-beh-design.md`: nezávislý revizor (builder check) vrátil 7 otázek, všechny vyřešeny jako „moje volba“. Uživatel spec schválil. Commity `dd12e1d`, `492180c`.
- Plán `docs/plans/2026-11-28-nocni-beh.md`, 6 tasků. `kontrola-planu`: 8 nálezů, opraveno 8, otázky 0, zamítnuto 0. Commity `59e3ba3`, `492180c`.
- `bash tests/run-tests.sh` ⇒ `ALL PASS` (před každým pushem).

## 3. Rozhodnutí (schválená 2026-11-29, ve spec a plánu ještě nejsou)
Zdroj: retro jednoho nočního běhu v jiném projektu. Kontext narostl na 569k, protože varování hooku běh nezastavila. Noční session tam navíc nesměla založit hodinovou úlohu, `create_trigger` zamítl klasifikátor.

**Štafeta ve v1, cesta A** (místo „příprava založí session přes `create_session`“ a „úlohu zakládá noční session do sebe“):
- **Hodinovou úlohu zakládá příprava ve dne**, na výslovnou větu uživatele nebo přes jeho potvrzení nástroje. Je typu „při každém spuštění nová session“ (`create_new_session_on_fire`). Noc úlohy nezakládá.
- Příprava ji **hned jednou spustí** (`fire_trigger`), dokud je uživatel u toho, a ověří, že nová session má repo a umí pushnout na výstupní větev. Náhradní cesta: session podle původní spec 6.1 a úloha do ní, bez štafety. Když nepovolí ani příprava, vypíše uživateli text a frekvenci úlohy k ručnímu založení ve webu.
- **Zámek v nočním souboru:** „aktivní session“ + čas posledního zápisu (aktualizuje se s každým commitem). Čerstvý zámek (do 70 min) → nová session hned skončí bez zápisu. Starší → převezme práci podle pravidel obnovy po přerušení.
- **Předání:** poznámka hooku `user-prompt-submit` o prahu kontextu v noci znamená: dodělat rozpracovaný kus, commit a push, zapsat Stav, uvolnit zámek, spustit úlohu (`fire_trigger`) a skončit. Odmítnuté spuštění zapsat; naváže další hodinové spuštění.
- Konec noci: poslední session úlohu vypne; když to nejde, zapíše to mezi ranní rozhodnutí.
- Bez úlohy vůbec: jedna session do resetu limitu, ráno se vypíše rozpracované.
- Zamítnuté cesty (do sekce Approaches): B nástupce přes `create_session` (klasifikátor, úlohu nejde přesměrovat), C spoléhat na kompakci, D subagenti na úkoly (kontext roste dál, reset limitu stejně potřebuje úlohu).
- „Ztlumení hooku“ z v2 odpadá, poznámka hooku se stane signálem k předání.

**Bod 2:** do Pravidel noci přidat pole „Brány hotovo“ s příkazy projektu, které zadá příprava. Hotovo = všechny zelené + CI. Na CI se nečeká: stav „čeká na CI“, ověřit na další hranici úkolu. Konkrétní příkazy do skillu nepatří.

**Bod 4:** projektové poznatky (např. lint) do skillu nepatří. Noc poznatky nezapisuje, sbírá je do sekce „Kandidáti na poznatek“ v nočním souboru a ráno je předloží ke schválení.

**Ráno:** po shrnutí navrhnout, ať navazující práce jde do nové session nebo do další noci.

## 4. Otevřené body a brány
- Upravit spec (sekce 4, 5, 6.1, 6.2, 6.3, 6.4, 7, 9) a plán (Task 2 fráze, Task 3 pole šablony, zátěžový scénář pro štafetu a zámek, Review Focus). Pak znovu `kontrola-planu`.
- Uživatel ještě nevybral způsob provedení plánu; doporučeno inline (Native).
- Push na `main` a tag vydání jsou brána (G1).

## 5. Další krok
Zapsat rozhodnutí ze sekce 3 do spec a plánu. Upravenou spec ukázat uživateli k potvrzení, pak spustit `kontrola-planu` a zeptat se na způsob provedení.
Ověření: `bash tests/run-tests.sh` ⇒ `ALL PASS`.

Věta na vložení:
`Pracuj na větvi claude/inspiring-fermat-dp1ghn, push tam máš povolený. Přečti docs/handover/2026-11-29-nocni-beh-stafeta.md a zapiš štafetu do spec a plánu skillu nocni-beh (sekce 5).`

## 6. Soubory a pořadí čtení
1. Tento soubor, sekce 3 a 5.
2. `docs/superpowers/specs/2026-11-28-nocni-beh-design.md` (sekce 4, 6, 7, 9).
3. `docs/plans/2026-11-28-nocni-beh.md` (Review Focus, Task 2, 3, 5).
4. `hooks/user-prompt-submit:96` (text poznámky o prahu).

## 7. Krátké retro
- Kontext 82,3k → 159k (+77k), 31 odpovědí, 26 volání nástrojů, cache reads 95 %.
- Žádná opakovaná volání ani zbytečně opakované testy. Největší výstupy: zápisy spec a plánu (28 kB, 25 kB) a jeden Bash 20 kB.
- Nález: `grep -rn` přes `~/.claude` (hledání „Personal lessons“) vypsal celé řádky přepisu session. L2. Třída `one-off`: hledat jen v kontextu, ne v přepisech.
- Lessons: žádný kandidát.
