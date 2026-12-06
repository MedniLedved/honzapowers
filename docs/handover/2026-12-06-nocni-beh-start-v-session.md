# Handover 6. 12. 2026: noční běh startuje v session uživatele (návrh a plán hotové)

## 1. Identita a cíl
Repo `MedniLedved/honzapowers`, větev `claude/practical-archimedes-vla2k4`, koncept PR [MedniLedved/honzapowers#42](https://github.com/MedniLedved/honzapowers/pull/42). Uživatel píše česky, tyká, chce práci po fázích a schválení každé fáze. Cíl: opravit skill `nocni-beh`, aby noc spolehlivě nastartovala. Návod pro uživatele musí být naprosto jasný a jednoduchý. Zopakování neúspěšné noci (v jiném projektu) až po vydání.

Fáze: 1 návrh ✅ · 2 plán a kontrola ✅ · **3 provedení plánu (další)** · 4 vydání 0.11.0 (merge a tag dělá uživatel) · 5 zopakování noci (mimo tento PR).

## 2. Hotovo
- **Diagnóza:** noc nenastartovala, protože session založené nástrojem nedostanou pluginy uživatele. Úloha z `create_trigger` měla `enabled_plugins: []` a `FOLDERS_STATE_NONE` (`get_trigger`), session z `create_session` měla repo, ale v úvodním záznamu jen vestavěné pluginy `cc-plugin-*`. Plugin má jen session, kterou otevře uživatel. Důkazy jsou ve spec § 2.
- **Ověřeno pro variantu A:** podagent v session uživatele vidí skilly `honzapowers:` i `superpowers:` a nemá nástroj Agent. Start podagenta stojí ~69k tokenů. Auto-handover noc přeskočí, když první zpráva obsahuje `honzapowers:nocni-beh`.
- **Návrh:** `docs/superpowers/specs/2026-12-06-nocni-beh-start-v-session-design.md` (commit `31de2e8`, uživatel schválil, krok 1 návodu zní „Otevři novou session.“).
- **Plán:** `docs/plans/2026-12-06-nocni-beh-start-v-session.md`, 4 úkoly, kontrola 7 nálezů, opraveno 6, zamítnuto 1 (commit `70495a2`). CI na PR byla na obou commitech zelená.

## 3. Rozhodnutí
- Varianta **A + podagenti** (uživatel 6. 12.): uživatel otevře session a jako první zprávu vloží spouštěcí text. Noční session ověří repo a push, sama si založí hodinové buzení (`create_trigger` bez `persistent_session_id`) a každý úkol předá podagentovi. Podagent necommituje, hlavní session ověří znovu a commitne.
- Zamítnuto: B (buzení zakládá příprava), C (skill z repa), D (úloha z webového formuláře, pluginy neověřené), noc bez buzení.
- Štafeta, zkušební spuštění úlohy a záložní `create_session` odpadají.
- Spuštění plánu: inline (`executing-plans`), protože úkoly jsou jen 4 a navazují.

## 4. Otevřené body a brány
- Plán neprovedený: všechny 4 úkoly `- [ ]`.
- Dvě rizika ověří až první ostrá noc (spec § 8): probuzená session bez pluginu a odmítnuté `create_trigger` v režimu auto.
- Po provedení: `pre-done` (mění se sdílené rozhraní skillu) a pak vydání podle `docs/vydani.md`. Merge PR a tag `honzapowers--v0.11.0` dělá uživatel (G1).
- Starý handover `docs/handover/2026-12-06-vydani-0-10-2.md` má otevřený `pre-done` pro 0.10.2. Tahle oprava jeho změnu přepisuje, takže samostatně už není potřeba.
- V session této opravy běží naplánované probuzení auto-handoveru (`trig_017tJQR6h8psh7GnCLyCtav4`). Po handoveru nic neudělá.

## 5. Další krok
Provést Task 1 plánu (`superpowers:executing-plans`, inline) a pak Tasky 2–4. Ověření na konci: `bash tests/run-tests.sh` ⇒ `ALL PASS`. Pak navrhnout `pre-done` a vydání.

Věta pro novou session:
```
Pracuj na větvi claude/practical-archimedes-vla2k4, push tam máš povolený. Přečti si docs/handover/2026-12-06-nocni-beh-start-v-session.md a proveď plán docs/plans/2026-12-06-nocni-beh-start-v-session.md (fáze 3).
```

## 6. Soubory a pořadí čtení
1. Tento soubor.
2. `docs/plans/2026-12-06-nocni-beh-start-v-session.md` (Global Constraints, Review Focus, Tasky 1–4).
3. `docs/superpowers/specs/2026-12-06-nocni-beh-start-v-session-design.md` (§ 5 návrh, § 6 návod).
4. `skills/nocni-beh/` (SKILL.md, priprava.md, beh.md, rano.md, sablona.md) a `tests/test-components.sh` (řádky ~144–330).

## 7. Krátké retro
- Kontext 87k → 266k (+178k), 50 odpovědí, 46 volání (Bash 23, Agent 4). Žádné opakované běhy ani re-runy testů.
- Největší výstupy: dvakrát `list_events` (98 kB a 91 kB), Write 42 kB.
- Nález: `list_events` i s `kinds` vrátil přes 90 kB, protože `system` init nese celý seznam nástrojů. Evidence: řádky 59 a 66. Pravidlo `L2`, třída `one-off`. Je to podruhé (viz handover 0.10.2, nález 3). Tip: `kinds:["assistant","result"]` bez `system` a `limit` do 20.
- Lessons:
  1. **Spouštěč:** úvodní `system` záznam session z `create_session` má v `plugins` jen `cc-plugin-*`, nebo session píše „skill honzapowers:nocni-beh není dostupný“. **Oprava:** noc startuje jen v session, kterou otevře uživatel. **Důkaz:** `list_events` noční session (pole `plugins`, `skills`). Navazuje na kandidáta z `docs/retro/2026-12-06-nocni-beh-okno-objednavky-selhani.md` (týž spouštěč, jiná cesta). Třída `project`, podruhé ve stejném projektu. Zapíše se do retra v Tasku 4.
