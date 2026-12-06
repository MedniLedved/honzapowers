# Handover: automatický handover před vypršením cache (2026-12-06)

## 1. Identita a cíl
- Repo `honzapowers`, větev `claude/kind-cannon-hjxzl6`. Fáze: návrh a plán jsou hotové, implementace ještě nezačala.
- Cíl: plugin sám spustí handover v 55. minutě nečinnosti (kontext ≥ 120k, TTL 1 h). Lokálně přes `asyncRewake` hook `Stop`, v cloudu přes jedno probuzení `send_later` na pauzu. Cloud je pro uživatele zásadní a musí fungovat.
- Způsob práce: česky, po fázích, každou fázi uživatel potvrdí. Uživatel nespouští claude CLI.

## 2. Hotovo v této session
- Průzkum dokumentace (prompt caching, hooky, idleCompaction, ceny). Shrnutí je ve spec § 3.
- Spec `docs/superpowers/specs/2026-12-06-auto-handover-design.md`: schválen. Prošel kontrolou stavitele i kontrolou plánu ve dvou kolech.
- Spike (§ 10 spec), doklady jsou v logu:
  - lokálně `timeout: 10` zabije `asyncRewake` hook, s `timeout: 3600` hook čekal 700 s a session probudil;
  - nový prompt odpočet nezruší;
  - probuzení spustí `UserPromptSubmit` i `Stop`;
  - cloud kontejner se zastavil ~5 min po tahu, ale `send_later` po 62 min session probudil.
- Plán `docs/plans/2026-12-06-auto-handover.md` (6 úkolů): kontrola 8 nálezů, 7 opraveno, 1 zamítnut.
- Kritérium 5 v `.claude/kontrola-planu.md`: automatický režim u každé brány říká, co udělá místo otázky.
- Všechno je commitnuté a pushnuté na `claude/kind-cannon-hjxzl6`. Před každým pushem `bash tests/run-tests.sh` ⇒ `ALL PASS`.

## 3. Rozhodnutí uživatele
- Varianta C (hybrid): lokálně A (hook), v cloudu omezená B (`send_later` + skript `check`). Schváleno.
- Handover dělat i nad 200k, i když lokálně proběhne navíc idle compaction (~0,2 $).
- Práh **120k**: uživatel po návratu spíš zakládá novou session.
- Automatika jen při TTL 1 h, nikdy v nočním běhu, bez pre-done. Změněný kód se zapíše jako rozpracovaný.
- Provedení: **inline v nové session** (executing-plans), bez subagentů. Na konci pre-done.

## 4. Otevřené a brány
- Implementace Tasků 1–6 plánu. Nic z nich není hotové.
- Vydání 0.10.0 mění výchozí policy (L10, S5), proto jde jen ručně vydanou verzí: PR, merge, tag `honzapowers--v0.10.0`. Merge i tag jsou brána uživatele (`docs/vydani.md`).
- Task 6 (ověření v cloudu po vydání): uživatel jen nechá session hodinu nečinnou.
- Riziko: plných 55 min `asyncRewake` lokálně ověřeno není, jen 700 s.

## 5. Další krok
Přečíst plán a začít Taskem 1 (knihovna `hooks/lib/auto-handover.sh` a `last_cache_ttl` v `hooks/lib/usage.sh`), nejdřív testy v `tests/test-auto-handover.sh`. Ověření: `bash tests/test-auto-handover.sh` a pak `bash tests/run-tests.sh` ⇒ `ALL PASS`.

Věta pro novou session:
`Pracuj na větvi claude/kind-cannon-hjxzl6, push tam máš povolený. Přečti si docs/handover/2026-12-06-auto-handover.md a proveď plán docs/plans/2026-12-06-auto-handover.md inline (executing-plans), začni Taskem 1.`

## 6. Soubory a pořadí čtení
1. Tento soubor.
2. `docs/plans/2026-12-06-auto-handover.md`: Global Constraints, Review Focus, Tasky.
3. Spec `docs/superpowers/specs/2026-12-06-auto-handover-design.md`: § 10 (spike) a § 11 (upřesnění, má přednost před § 6.1). Zbytek jen podle potřeby.
4. Vzorový kód: `hooks/user-prompt-submit`, `hooks/lib/usage.sh`, `tests/test-user-prompt-submit.sh`.

## 7. Krátké retro
- Kontext 85,9k → 224k (+138k) za 67 odpovědí. Z cache se četlo 96 % vstupu.
- 59 volání nástrojů (Bash 41, Agent 9). Žádné opakované běhy ani zbytečné opakování testů.
- Největší výstupy: zápis plánu a spec (34 kB a 22 kB), Bash 26 kB při čtení repa.
- Nálezy:
  1. Dvě obnovy s vypršelou cache stály ~0,95 $ a ~1,37 $. Přesně tomu má nová automatika předejít. Pravidlo L10, třída `one-off` (řeší tato práce).
  2. Hodinový pokus v cloudu nechal session vychladnout (~1,37 $). Příště měřit přežití kontejneru kratším intervalem (10 min stačilo, kontejner skončil po 5 min). Pravidlo `new`, třída `project`.

**Poznatky (kandidáti):**
- Spouštěč: `asyncRewake` hook, který čeká déle než jeho `timeout`. Oprava: `timeout` musí pokrýt celé čekání, async na něj nevyjímá. Doklad: spike `arm.log` (s `timeout: 10` žádný heartbeat, s `timeout: 3600` `firing exit 2` po 700 s). Třída `project`.
- Spouštěč: probuzení cloud session přes `send_later` / scheduled task. Oprava: probuzení přijde jako `<task-notification>` typu `queued-remote-notifications` a text se čte až nástrojem, ne v promptu, a kontejner nečinné session se zastaví asi po 5 min. Doklad: přepis, záznam z 12:06:21, a `alive.log` (poslední zápis 11:08:12). Třída `project`.
