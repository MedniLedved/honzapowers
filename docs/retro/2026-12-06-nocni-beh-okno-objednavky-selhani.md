# Retro 2026-12-06: první zkušební spuštění skillu noční běh (okno objednávky lékárny)

Zdroj: události session `Done fail nočního běhu Okno objednávky lékárny` a zkušební session z plánované úlohy (`list_events`), handover té session. Přepis lokálně není, proto bez `session-metrics`; čísla jsou z krátkého retra v jejím handoveru.

## Metriky (z handoveru analyzované session)
- Kontext 92,7k → 279k (+187k), 62 odpovědí, 60 volání (Bash 29). Největší výstupy: Write 43 kB, `list_events` 38 kB, Read 32 kB.
- Zkušební session z úlohy: 3 tahy, 8,5 s, 0,07 USD, končí bez práce.

## Co se stalo
1. Příprava noci proběhla podle `priprava.md`: noční soubor, větev `night/okno-objednavky`, krok 7 založil úlohu přes `create_trigger` (hodinová, `create_new_session_on_fire`).
2. Krok 8 (zkušební spuštění) selhal: nová session má prázdný `/home/user`, žádný repozitář, žádný plugin `honzapowers` (`folders_state: FOLDERS_STATE_NONE`, `enabled_plugins: []`). Skill nenašla, `git fetch` nebyl odkud, session skončila po ~11 s a poslala push notifikaci.
3. Příprava úlohu vypnula, noční soubor přepsala na `skončeno` (b4b07a5) a nabídla 3 cesty. Do `dev` ani `main` se nic nedostalo, kód se nezměnil.

## Nálezy

### 1. Krok 7 předpokládá, co nástroj neumí (quality)
- **Evidence:** odpověď `create_trigger`: `folders:[]`, `FOLDERS_STATE_NONE`, `enabled_plugins:[]`. Návrh „nová session při každém spuštění“ vznikl v `docs/handover/2026-11-29-nocni-beh-stafeta.md` jako oprava po retru jiného projektu, kde `create_trigger` zamítl klasifikátor. Tento typ úlohy tedy nikdy neběžel naostro. Zachytilo to až zkušební spuštění (správně, před nocí); k nevratnému kroku (migrace, vydání) se nedostalo.
- **Rule:** L13 (tvrzení bez důkazu), `new`.
- **Class:** `project` (skill v tomto repu), jedno spuštění.
- **Rung:** `skill` (`skills/nocni-beh/priprava.md`). Na levnější příčku nejde: test v `tests/` cloud nevidí.
- **Proposal:** v kroku 7 popsat omezení („`create_trigger` nepřipojí repozitář ani plugin; ověř jen zkušebním spuštěním“) a jako hlavní variantu zvolit úlohu vázanou na session s repozitářem (`create_session` se zdrojem + `persistent_session_id`, `Štafeta: ne`) nebo úlohu založenou uživatelem na webu se zdrojem a pluginem. `new session on every fire` ponechat jen s ověřeným výsledkem zkoušky.

### 2. Záložní cesta se spouští jen odmítnutím, ne neúspěšnou zkouškou (quality)
- **Evidence:** `priprava.md` krok 8: „Fallback when the preparation may not create the task“. Zkouška úlohu vytvořit dovolila, ale úloha nefungovala. Session proto nechala rozhodnutí na uživateli (varianta 2 „plugin tam nejspíš chyběl taky, jistota to není“) místo předem popsaného postupu.
- **Rule:** L11 (jasný postup a ověření), `new`.
- **Class:** `project`. **Rung:** `skill`.
- **Proposal:** doplnit do kroku 8: „Neúspěšné zkušební spuštění (nová session bez repozitáře nebo skillu) se bere jako odmítnutí: úlohu vypni a pokračuj záložní cestou. Noční soubor přepiš na `skončeno` až když selžou všechny cesty.“

### 3. Zbytečný objem při diagnóze (cost, one-off)
- **Evidence:** `list_events` selhané session 38 kB metadat v handoveru; při této analýze 73 kB, použit jen krátký výřez. **Rule:** L2, **Class:** `one-off`, jen záznam. Tip: `kinds:["result"]` a `limit` do 5.

## Kandidáti na poznatek
1. **Spouštěč:** výstup `create_trigger` s `folders_state: FOLDERS_STATE_NONE` a `enabled_plugins: []`, nebo text „v prostředí není žádný repozitář ani skill“. **Oprava:** úlohu vázat na session s repozitářem, nebo ji založit na webu se zdrojem a pluginem; vždy zkušebně spustit. **Důkaz:** `list_events` zkušební session (`ls -la` prázdný `/home/user`, bez `.git`). **Třída:** `project`; pro `general` je to `candidate` (jeden projekt).

Rules flagged: L13, L11, L2
