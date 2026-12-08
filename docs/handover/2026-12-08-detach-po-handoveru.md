Automatický handover v nečinnosti

# Handover: odhlášení session po handoveru (0.10.6)

## 1. Identita a cíl
- Repo `medniledved/honzapowers` (plugin pro Claude Code), větev `claude/exciting-goldberg-xg32yj`, cloud session.
- Cíl: po ručním i automatickém handoveru se session odhlásí ze všeho, co ji umí zvenku probudit (PR a CI, webhooky, vlastní buzení, úlohy na pozadí), aby se po vypršení cache nevzbudila draze jen kvůli události.
- Jak uživatel pracuje: česky, tykání, bez oslovení; složitější práce po fázích; žádné návrhy s `claude` CLI v terminálu.

## 2. Hotovo v této session
- Nový `skills/handover/detach.md` a § 5 v `SKILL.md` (`detach.md` se čte už v § 0, aby se do handoveru zapsalo, co se odhlásí). Odhlašuje jen to, co je navázané na tuto session; úlohy, které při každém spuštění zakládají novou session, nechává; opakované úlohy vypíná místo mazání; před zastavením úlohy na pozadí zapíše příkaz a stav.
- `auto.md`: detach běží jako poslední krok; README (řádek o skillu `handover`), CHANGELOG, verze 0.10.6, test limitu těla skillu 900 → 1000 slov, nové testy.
- Důkaz: `bash tests/run-tests.sh` ⇒ `ALL PASS`; CI na PR #43 zelené (`validate`, `hooks` na Ubuntu a Windows); PR #43 sloučen do `main` (merge commit `91b8bf4`).

## 3. Rozhodnutí
- Řešení je ve skillu `handover` (volba 1), policy se nemění. Hook-pojistka (`UserPromptSubmit` blokující prompt po vypršení TTL) zatím ne: nejdřív by se musel ověřit spikem, zda se hook u webhooku z `subscribe_pr_activity` vůbec spouští.
- Limit těla skillu zvýšen na 1000 slov (uživatel).
- Opakované úlohy se vypínají (`enabled=false`), nemažou.

## 4. Otevřené položky a brány
- **Tag `honzapowers--v0.10.6`** nezaložen. Je nevratný, čeká na výslovné ano uživatele; postup v `docs/vydani.md`.
- **Odhlášení v této session:** sledování PR #43 skončilo samo sloučením PR. Navázané buzení tato session nemá žádné (obě `send_later` už vystřelila). V účtu zůstávají jen úlohy uživatele, které při každém spuštění zakládají novou session; nedotčeno.
- **Mezera (bod 2):** auto-handover se spouští jen od kontextu 120k tokenů (`ah_eligible` v `hooks/lib/auto-handover.sh`), menší session se nikdy neodhlásí. Navrženo řešit samostatným plánem (větev „jen odhlásit“ bez handoveru); rozhodnutí čeká na uživatele.
- Skutečné chování `detach.md` při ostrém handoveru je poprvé vidět právě v této session; testy hlídají jen přítomnost klíčových slov.

## 5. Další krok
Počkat na rozhodnutí uživatele: tag 0.10.6 a plán pro menší session. Ověření: `git fetch origin main && git log --oneline -3 origin/main` ukazuje merge PR #43; po tagu `git ls-remote --tags origin 'honzapowers--v0.10.6'`.

Předávací věta pro novou session:

```
Pracuj na své přidělené větvi. Nejdřív git fetch origin claude/exciting-goldberg-xg32yj. Pokud git rev-list --count HEAD ^origin/claude/exciting-goldberg-xg32yj ^origin/HEAD vrátí 0 (nemáš nic mimo staré a výchozí větve), založ ji ze staré: git checkout -B "$(git branch --show-current)" origin/claude/exciting-goldberg-xg32yj. Jinak nic nepřepisuj a napiš mi, co na větvi je. Pak si přečti docs/handover/2026-12-08-detach-po-handoveru.md.
```

## 6. Soubory a pořadí čtení
1. Tento soubor.
2. `skills/handover/detach.md`, `skills/handover/SKILL.md` § 0, 3.4, 5, `skills/handover/auto.md`.
3. `hooks/lib/auto-handover.sh` (`ah_eligible`) pro mezeru z bodu 2 v § 4.
4. `docs/vydani.md` pro tag.

## 7. Krátké retro
- Kontext 85k → 148k (+62,5k), 57 odpovědí, 43 volání nástrojů, cache čtení 98 %; opakování ani přepisy bez změny: 0.
- Největší výstupy: `ReadNotifications` 24 kB (opakovaný text pravidel u událostí PR), `Bash` 22 kB a 17 kB.
- Nález 1: každá událost PR přinesla dlouhý standardní text, 8× `ReadNotifications` ⇒ většina růstu kontextu; pravidlo `L3`, třída `one-off` (kontext PR sledování, ne chyba pluginu).
- Nález 2: sledování PR po sloučení nepotřebuje žádný zásah, ale do té doby každé oznámení stálo jedno volání; vede to zpět k tomuto návrhu (odhlášení na konci), pravidlo `new`, třída `project`.
- Lessons: kandidát (třída `project`, nepotvrzený): spouštěč `No such file or directory` u cesty `…/honzapowers/hooks/auto-handover` z budicího textu `send_later`; po synchronizaci pluginu je složka `honzapowers~g2`. Oprava: skript najít přes `ls -d …/honzapowers*/hooks/auto-handover`. Důkaz: příkaz skončil `Exit code 127 … No such file or directory`, poté našel `honzapowers~g2/hooks/auto-handover` a vypsal `Not due yet`. Další dva kandidáty nemám.
