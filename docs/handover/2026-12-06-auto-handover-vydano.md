# Handover: auto-handover vydán (0.10.0–0.10.4), čeká ostrý test 0.10.3 (2026-12-06)

## 1. Identita a cíl
- Repo `honzapowers` (plugin pro Claude Code), větev `claude/kind-cannon-hjxzl6`. Fáze: implementace a vydání hotové, zbývá ověření naživo.
- Cíl funkce: plugin sám spustí handover v 55. minutě nečinnosti (kontext ≥ 120k, cache TTL 1 h). Lokálně `asyncRewake` hook `Stop`, v cloudu blokující `stop-cloud` + jedno `send_later` a skript `check`.
- Způsob práce: česky, tykat, po fázích. Uživatel nespouští claude CLI. Merge a tag dělá uživatel sám (G1).

## 2. Hotovo v této session
- Plán `docs/plans/2026-12-06-auto-handover.md`, Tasky 1–9 odškrtnuté, hlavička `**Stav provedení:** hotovo (…)`.
- Vydáno a otagováno: 0.10.0–0.10.4 (0.10.4 = [PR #40](https://github.com/MedniLedved/honzapowers/pull/40), mergnutý, tag dal uživatel).
- Ostrý test 0.10.1 v cloudu prošel (stop-cloud blok, jediné `send_later`, probuzení po ~56 min, soubor `Automatický handover v nečinnosti`, push). Výsledek je ve spec § 10 „Ověření po vydání".
- Poslední změna: po probuzení `check` už neodpovídá „ok", ale srozumitelnou českou větou (`hooks/auto-handover`, testy, CHANGELOG 0.10.4). Doklad: `bash tests/run-tests.sh` ⇒ `ALL PASS`, CI zelená včetně Windows.

## 3. Rozhodnutí
- Cloud je zásadní; lokální cesta je vedlejší (ověřeno jen 700 s).
- `asyncRewake` neblokuje → blokování dělá samostatný synchronní `stop-cloud`.
- Session s už hotovým handoverem se přeskočí (0.10.3). Předávací věta se vždy vypisuje do bloku kódu (0.10.4).
- Policy se mění jen ručně vydanou verzí (merge PR + tag), proto je to brána uživatele.

## 4. Otevřené a brány
- **Ostrý test 0.10.3** (spouští uživatel): session s jedním dlouhým zadáním přes 120k, do 55 min ručně `handover`; po hodině nesmí vzniknout druhý soubor ani commit a odpověď po probuzení má být česká věta „Automatický handover … se nespustil, protože není potřeba". Výsledek zapsat do spec § 10 (a případně upravit „Stav provedení").
- Neověřeno naživo: přeplánování (`check` → `Not due yet`, uživatel pošle prompt po ~25 min), lokální 55 min `asyncRewake`, noční běh (`nocni-beh` nesmí spustit auto-handover), push na přidělenou větev vs. `dev`.
- Nevyřešeno: příčina, proč handover přestal vypisovat větu do chatu, není prokázaná; 0.10.4 je jen explicitní pravidlo. Ověří se při příštím handoveru.
- Plán (řádky 126, 128) a spec ještě zmiňují původní „Reply only: ok"; jen historie, neměnit.

## 5. Další krok
Počkat na výsledek ostrého testu 0.10.3 od uživatele, zapsat ho do spec § 10. Ověření: `bash tests/run-tests.sh` ⇒ `ALL PASS` před pushem.

Věta pro novou session:

```
Pracuj na své přidělené větvi. Nejdřív git fetch origin claude/kind-cannon-hjxzl6. Pokud git rev-list --count HEAD ^origin/claude/kind-cannon-hjxzl6 ^origin/HEAD vrátí 0 (nemáš nic mimo staré a výchozí větve), založ ji ze staré: git checkout -B "$(git branch --show-current)" origin/claude/kind-cannon-hjxzl6. Jinak nic nepřepisuj a napiš mi, co na větvi je. Pak si přečti docs/handover/2026-12-06-auto-handover-vydano.md.
```

## 6. Soubory a pořadí čtení
1. Tento soubor.
2. Spec `docs/superpowers/specs/2026-12-06-auto-handover-design.md`: § 10 (ověření po vydání).
3. Plán `docs/plans/2026-12-06-auto-handover.md` (jen hlavička a Tasky 7–9).
4. Kód: `hooks/auto-handover`, `hooks/lib/auto-handover.sh`, `skills/handover/auto.md`, `skills/handover/closing.md`.

## 7. Krátké retro
- Kontext po kompakci 81k → 115k (+34k), maximum 366k. 177 odpovědí, 144 volání nástrojů (Bash 100, ReadNotifications 17). Z cache se četlo 98 %.
- Žádné opakované běhy ani testy bez změny. Největší výstupy: `list_events` 65 kB a 49 kB (čtení přepisů jiné session).
- Nálezy:
  1. Session přerostla 250k a pokračovala přes dvě kompakce; handover šel napsat dřív. Pravidlo L9/L10, třída `one-off`. Doklad: max 366k.
  2. Čtení přepisů přes `list_events` stálo 114 kB výstupu; příště filtrovat `kinds` a malý `limit`. Pravidlo L2, třída `project`. Doklad: největší výstupy 65,2 kB a 49,3 kB.
- Lessons: žádný kandidát.
