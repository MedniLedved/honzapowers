# Noční běh: <téma>

Noční soubor je zároveň handover. Pravidla noci se v noci nemění; přepisuje se jen Stav. Příklady jsou vymyšlené.

## Pravidla noci
- **Větev přípravy:** `<větev>` · **Výstupní větev:** `night/<téma>` · **Základní větev:** `main`
- **Draft PR:** <odkaz, doplní noční session při prvním pushi>
- **Model a úsilí:** <model>, <úsilí>
- **Konec nejpozději:** <RRRR-MM-DD HH:MM, časové pásmo>
- **Začátek nejdříve:** <RRRR-MM-DD HH:MM, časové pásmo, nebo „hned“>
- **ID naplánované úlohy:** <trig_…, doplní noční session při startu>
- **Notifikace na telefon:** ano / ne

### Fronta úkolů
| Pořadí | Plán | Závisí na | Ověřovací příkaz |
|---|---|---|---|
| 1 | `docs/plans/2026-01-15-export-faktur.md` | – | `npm test -- export` |
| 2 | `docs/plans/2026-01-15-filtr-data.md` | 1 | `npm test -- filtr` |

### Brány hotovo
Příkazy projektu, které musí být zelené, než je úkol hotový (zadá příprava). Hotovo = ověřovací příkaz z plánu + brány hotovo + CI.
- `<příkaz>`

### Rozhodnutí přijatá předem
1. <otázka> → <odpověď>

### Souhlasy
- push na výstupní větev: ano / ne
- draft PR: ano / ne
- plánovaná úloha (hodinové buzení noční session): ano / ne
- rozsah: jen fronta výše

**Zakázané:** <co v noci nesmí proběhnout>

## Stav
- **Stav běhu:** `běží` / `skončeno` (<důvod konce>)
- **Aktivní session:** <prázdné, nebo ID session>
- **Poslední zápis:** <RRRR-MM-DD HH:MM, časové pásmo>
- **Poslední probuzení:** <RRRR-MM-DD HH:MM, časové pásmo>
- **Pokusy o opravu:** <úkol a chyba: počet, nebo prázdné>
- **Zablokované po sobě:** <0, 1 nebo 2>
- **Další krok:** <úkol a krok, nebo úkol a „nezačato“>

### Hotovo s důkazem
| Úkol | Příkaz a výsledek | Commit | CI |
|---|---|---|---|
| 1 | `npm test -- export` ⇒ 12 passed | `a1b2c3d` | zelená / `čeká na CI` |

### Otázky
1. <otázka> · **výchozí návrh:** <návrh> · **blokuje:** <úkoly>

### Rizika
- <například: změny uložené do `git stash`, odmítnuté spuštění úlohy>

### Kandidáti na poznatek
Noc poznatky nezapisuje, jen je sbírá. Ráno je předloží ke schválení.
- <co> · <proč> · <kam by patřil>

### Ranní shrnutí
<3 věty>

| Hotovo | Rozpracováno | Zablokováno |
|---|---|---|
| | | |

**Rozhodnutí** (podle naléhavosti, každé s výchozím návrhem):
1. <rozhodnutí> · **výchozí návrh:** <návrh>
