# Spec: noční běh startuje v session uživatele (varianta A + podagenti)

Navazuje na `docs/superpowers/specs/2026-11-28-nocni-beh-design.md`. Kde se liší, platí tento dokument: nahrazuje spouštění noci (§ 6.1 krok 7–8) a štafetu (§ 6.2, předání práce čerstvé session).

## 1. Záměr a proč
Noční běh dvakrát po sobě nenastartoval (6. 12. 2026, noci `okno-objednavky` a `audit-c1-b4-e1`). Session, kterou založí nástroj (`create_trigger`, `create_session`), nedostane pluginy uživatele z claude.ai, takže v ní skill `honzapowers:nocni-beh` chybí. Plugin má jen session, kterou otevře uživatel sám (web, aplikace). Cíl: noc, která spolehlivě nastartuje, a návod, který zvládne i uživatel bez znalosti cloudu.

## 2. Důkazy
| Tvrzení | Důkaz |
|---|---|
| Úloha z `create_trigger` nemá repo ani plugin | `get_trigger`: `enabled_plugins: []`, `folders_state: FOLDERS_STATE_NONE`, `created_via: meta_mcp`; zkušební session měla prázdný `/home/user` |
| Session z `create_session` má repo, ale ne plugin | úvodní záznam noční session: jen vestavěné pluginy `cc-plugin-*`, ve skillech chybí `honzapowers:` i `superpowers:` |
| Session otevřená uživatelem plugin má | session této opravy (`/root/.claude/plugins/synced/.../honzapowers`) |
| Podagent v takové session vidí skilly pluginu, nemá nástroj Agent | zkušební podagent (Haiku) 6. 12. 2026; dokumentace `sub-agents.md` |
| Start podagenta stojí ~69k tokenů | týž podagent bez jediného nástroje: 69 226 tokenů |
| Auto-handover noc přeskočí, když první zpráva obsahuje `honzapowers:nocni-beh` | `hooks/auto-handover`, `docs/plans/2026-12-06-auto-handover.md` (Global Constraints) |
| Session si umí naplánovat buzení do sebe | `send_later` a `create_trigger` prošly v režimu auto v session uživatele |
| Úloha založená na webu: pluginy | dokumentace `routines.md` o pluginech mlčí: neověřeno |

## 3. Cíle, ne-cíle, anti-cíle
- **Cíle:** noc startuje v session, kterou otevře uživatel; uživatel udělá tři kroky (nová session, repo, vložit text jako první zprávu); start ověří vše, dokud je uživatel u počítače; kontext hlavní session nebobtná; buzení po přerušení.
- **Ne-cíle:** oprava synchronizace pluginů v cloudu (mimo plugin); úloha založená ve webovém formuláři.
- **Anti-cíle:** návod s pojmy, kterým uživatel nerozumí (trigger, persistent session, cron); noc, která se ptá uprostřed noci; tichý neúspěch bez zápisu.

## 4. Approaches
| Cesta | Co dělá | Proč (ne) |
|---|---|---|
| **A + podagenti (vybráno)** | uživatel otevře session a vloží text; noční session ověří start, sama si založí hodinové buzení a každý úkol dá podagentovi | nejméně kroků pro uživatele, vše ověřené kromě 2 rizik (§ 8), která se ukážou při startu |
| B | jako A, buzení založí přípravná session | o přepnutí okna víc, nic navíc neověří |
| C | čerstvé session si načtou skill z repa honzapowers | chybí policy, hooky a ostatní skilly; křehké |
| D | úlohu založí uživatel ve webovém formuláři, štafeta zůstane | pluginy neověřené, složité pro uživatele |
| bez buzení | jedna session, jeden tah | po přerušení noc nepokračuje |

Rozhodl uživatel 6. 12. 2026 po ověření (A + podagenti).

## 5. Návrh
### 5.1 Příprava (`priprava.md`)
- Kroky 1–6 beze změny. Krok 4 navíc zjistí název prostředí této session (`get_environment`), aby ho návod mohl jmenovat.
- **Krok 7 (nový): Návod na spuštění.** Příprava nezakládá žádnou úlohu ani session. Na výstupní větvi zapíše `ID naplánované úlohy` prázdné (doplní noc). Uživateli vypíše návod podle šablony `navod-spusteni.md` (česky) se spouštěcím textem v bloku ke zkopírování.
- **Krok 8 (nový): Po startu.** Uživatel se může do přípravy vrátit a napsat, co noční session odpověděla; příprava zkontroluje noční soubor na výstupní větvi (zámek, ID buzení) a řekne, zda noc běží. Není povinné.
- Mimo cloud: týž návod bez buzení (noc poběží, dokud ji nezastaví limit).
- Odpadá: `create_new_session_on_fire`, zkušební `fire_trigger`, záložní `create_session`, ruční úloha na webu, `Štafeta`.

### 5.2 Spouštěcí text
Jediná zpráva, kterou uživatel vloží. První řádek obsahuje `honzapowers:nocni-beh` (to pozná auto-handover i výběr režimu), dál cesta k nočnímu souboru, výstupní větev, repozitář a věta „Toto je start noci, uživatel je u počítače.“

### 5.3 Start (`beh.md`, nový oddíl, uživatel je přítomen)
1. Skill načten (jinak session nemůže číst tyto kroky: spouštěcí text proto obsahuje i větu „Pokud skill honzapowers:nocni-beh nemáš, napiš uživateli česky: Chybí plugin honzapowers, noc nespouštěj. A skonči.“).
2. `git fetch`, výstupní větev, noční soubor `běží`; jinak to česky řekni uživateli a skonči.
3. Zámek jako dnes (commit + push = důkaz, že push funguje). Odmítnutý push: řekni uživateli proč a skonči.
4. **Buzení:** `create_trigger` bez `persistent_session_id` (míří do této session), každou hodinu, text buzení podle šablony. ID zapiš do `Pravidla noci`, commit + push. Odmítne-li to režim auto: zeptej se uživatele jednou větou na „ano“ a zkus znovu; bez souhlasu pokračuj bez buzení a zapiš riziko.
5. Uživateli česky: „Noc běží. Okno můžeš zavřít, ráno napiš do přípravné nebo nové session ‚jak dopadla noc‘.“ a pokračuj smyčkou ve stejném tahu.
6. Před `Začátek nejdříve`: kroky 1–4, pak zpráva „Noc začne v <čas>, okno můžeš zavřít.“ a konec tahu; práci spustí buzení.

### 5.4 Smyčka s podagenty (`beh.md`)
- Hlavní session drží jen noční soubor a krátká shrnutí. Každý úkol (i pokus o opravu) dostane jeden podagent (`Agent`, `general-purpose`, v popředí, model z `Model a úsilí`).
- Zadání podagenta: cesta k plánu a task, ověřovací příkaz, brány hotovo, zákazy, povolené soubory, TDD, **necommituje a nepushuje**, vrátí nejvýš 15 řádků: hotovo/zablokováno, změněné soubory, výstup ověření (PASS/FAIL + chybné řádky).
- Hlavní session ověřovací příkaz spustí znovu (důkaz, ne důvěra), odškrtne plán, zapíše stav, commitne pojmenované soubory s nočním souborem a pushne. Počítání pokusů a stop-loss beze změny.
- Zámek a obnova zůstávají (chrání před druhou session spuštěnou omylem). Oddíl štafeta odpadá.

### 5.5 Buzení
- Hodinové, do téže session. Probíhá-li tah, buzení počká. Probuzení čte noční soubor a pokračuje podle `Stav` (dnešní oddíl Wake-up).
- Konec běhu buzení vypne (beze změny).

### 5.6 Pevná pravidla (`SKILL.md`)
- Výběr režimu: spouštěcí text (první zpráva) → režim běh, oddíl Start.
- „In the night run, never create a scheduled task“ → jediná výjimka: buzení při startu.
- Ostatní pravidla beze změny.

### 5.7 Šablony a dokumentace
- `sablona.md`: odstranit `Štafeta`; `ID naplánované úlohy` doplní noční session při startu; souhlas „plánovaná úloha“ = buzení noční session.
- Nový `skills/nocni-beh/navod-spusteni.md` (česky): návod a spouštěcí text, viz § 6.
- `docs/pouziti.md`: popis skillu bez štafety, krátký oddíl „Jak spustit noc“.
- Retro: `docs/retro/2026-12-06-nocni-beh-audit-selhani.md`.

## 6. Návrh návodu pro uživatele (výstup přípravy)
> **Jak spustit noc (3 kroky, asi 2 minuty)**
> 1. Otevři **novou** session Claude Code (na claude.ai/code tlačítko pro novou session, nebo v aplikaci Claude záložka Code).
> 2. Vyber repozitář **<repo>** a prostředí **<prostředí>** (stejné jako tady).
> 3. Zkopíruj text níže a vlož ho jako **úplně první zprávu**. Nic jiného předtím nepiš.
>
> Do pár minut odpoví „Noc běží. Okno můžeš zavřít.“ Pak okno zavři.
> Když se na něco zeptá, odpověz mu (jen při startu, v noci se už neptá).
> Když napíše „Chybí plugin honzapowers“, vrať se sem a napiš to.

## 7. Ověření
- `bash tests/run-tests.sh` ⇒ `ALL PASS` (aktualizované fráze v `tests/test-components.sh`: nový oddíl Start, podagent, výjimka pro buzení, šablona návodu; zákaz `create_new_session_on_fire` a `Štafeta` ve skillu).
- `claude plugin validate --strict .`
- Ostrá zkouška: zopakování noci `audit-c1-b4-e1` s novým nočním souborem (po vydání, mimo tento plán).

## 8. Rizika (ověří první noc, při startu)
1. Probuzená session po zániku kontejneru nemusí mít plugin. Pak zapíše „skill nedostupný“ a skončí; hotová práce je na výstupní větvi. Nepřímý důkaz pro: probuzení auto-handoveru plugin měla.
2. Režim auto může odmítnout `create_trigger`: uživatel je u startu a potvrdí.

## 9. Na builderovi
Přesné formulace kroků v angličtině, rozsah testových frází, název souboru retra.
