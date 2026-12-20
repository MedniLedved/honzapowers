# Jak se s honzapowers pracuje

## Běžný průběh
1. **Začátek session.** Hook vloží krátká stálá pravidla a stav repa (větev, rozpracovaný plán a počet otevřených úkolů – ten, který jmenuje poslední handover, pokud existuje; jinak nejnovější podle názvu, nakonec `docs/plan.md` –, poslední handover, navržený další krok). Nic dalšího nedělej, jen začni pracovat.
2. **Před větší prací.** U nového plánu spusť skill `kontrola-planu`; plán zkontrolují čtecí agenti dřív, než se začne psát kód.
3. **Před „hotovo“.** U architektonické práce, mazání dat a změny sdíleného rozhraní spusť `pre-done` (jinak jen na požádání): revizor v čistém kontextu porovná diff se zadáním a pravidly projektu. Totéž před vydáním nebo migrací do produkce, pokud od poslední revize přibyla taková změna (i když plán krok označuje „žádný kód“).
4. **U velkého kontextu.** Od 250k tokenů (pak po každých +50k) přijde návrh na `pre-done` a `handover`. Je to jen návrh: nic se nespustí, dokud neodpovíš.
5. **Konec nebo pauza.** Řekni „handover“ (nebo odpověz „ano“ na návrh). Vznikne datovaný soubor s tím, co je hotové, co je otevřené a co číst jako první; další session na něj naváže.
6. **Po delší době.** Skill `retro` změří jednu session (i vadu, kterou nechytily testy), `mesicni-projektove-retro` projde projekt za období. Obojí jen navrhuje, pravidla sám nemění. `retro` i `handover` k tomu nabídnou nejvýš 3 kandidáty na poznatek (kritéria jsou v `skills/retro/kandidat.md`). Kandidáti jsou jen návrh: do `AGENTS.md`, do skillu ani do osobního přehledu se nezapíše nic, dokud to výslovně neschválíš.

## Soubory, které plugin vytváří v projektech
| Soubor | Kdo ho vytváří | K čemu |
|---|---|---|
| `docs/handover/RRRR-MM-DD-<téma>.md` | skill `handover` | předání práce další session, včetně krátkého retro; lokálně se commituje až po tvém souhlasu, v cloudu se hned commitne na pracovní větev (kontejner by zmizel) a nabídne se vrácení |
| `docs/handover/RRRR-MM-DD-nocni-beh-<téma>.md` | skill `nocni-beh` (příprava ve dne) | noční soubor, zároveň handover: pravidla noci se schválenými branami a frontou úkolů, v noci se přepisuje jen Stav (zámek, hotovo s důkazem, otázky, kandidáti na poznatek), ráno shrnutí s očíslovanými rozhodnutími; noc startuje v session, kterou otevřeš ty; buzení si založí sama, úkoly dělají podagenti |
| `docs/retro/RRRR-MM-DD-<téma>.md` | skill `retro` | změřená session s nálezy |
| `docs/retro/RRRR-MM-DD-obdobi-<téma>.md` | skill `mesicni-projektove-retro` | retrospektiva projektu za období |
| `.claude/kontrola-planu.md` | skill `kontrola-planu` (po tvém schválení) | kritéria kontroly plánu specifická pro projekt, nejvýš 15 bodů |
| `.claude/skills/<název>/SKILL.md` | skill `retro` (po tvém výslovném souhlasu) | skill třídy `project`, jen u poznatku, který se v projektu objevil podruhé |
| `poznatky.md` | osobní plugin (návrh řádku po tvém schválení) | přehled obecných poznatků napříč projekty; vyžaduje šablonu 0.3.0 ([PR](https://github.com/MedniLedved/honzapowers-sablona/pull/8)) |

Skill `handover` se řídí konvencí projektu (cesta `docs/handover/` je jen výchozí). Cesty skillů `retro`, `mesicni-projektove-retro`, `kontrola-planu` a `.claude/skills/` jsou pevné.

### Jak spustit noc
Příprava ve dne vypíše návod s vyplněným repozitářem, prostředím a spouštěcím textem. Jsou to tři kroky (asi 2 minuty):
1. Otevři novou session.
2. Vyber stejný repozitář a stejné prostředí jako v přípravě.
3. Vlož spouštěcí text jako **úplně první zprávu**. Nic jiného předtím nepiš.

Do pár minut odpoví „Noc běží. Okno můžeš zavřít.“ Na dotaz při startu odpověz (v noci se už neptá). Když napíše „Chybí plugin honzapowers“, vrať se do přípravy a napiš to.

## Na které úrovni pravidla platí
1. **Výchozí** (plugin): `policy/policy.md`, vkládá se při startu session, po `/clear` a po kompaktaci (ne při `resume` a `fork`, tam přijde jen stav repa). Mění se jen ručně vydanou verzí pluginu, nikdy retrem, kontrolou plánu ani handoverem.
2. **Uživatel**: tvůj `~/.claude/CLAUDE.md` a osobní vrstva, tj. vlastní pravidla v osobním pluginu vytvořeném ze šablony `honzapowers-sablona` (soubor `pravidla.md`, max 800 znaků). Platí ve všech tvých projektech, doplňují výchozí pravidla a při střetu s nimi vyhrávají. Číslo S3 je vyhrazené pro tvoje osobní pravidlo (výchozí policy ho nepoužívá), další vlastní pravidla čísluj třeba M1, M2…
3. **Projekt**: `CLAUDE.md` / `AGENTS.md` repa a `.claude/kontrola-planu.md`. Při střetu vyhrává projekt, pak uživatel, nakonec výchozí pravidla pluginu; stojí to v první řádce policy.

Nový poznatek patří tam, kde platí: jednorázové věci nikam, projektové do projektu, obecné jako návrh do osobního pluginu; výchozí pravidla se mění jen ručně vydanou verzí.

## Kam se poznatky ukládají
- **Samo:** do `docs/retro/` a `docs/handover/` projektu (sekce `Kandidáti na poznatek`); podle nich se příště hledají duplicity.
- **Jen po tvém souhlasu:** řádek do `AGENTS.md`, skill třídy `project` do `.claude/skills/` a u obecného poznatku návrh do osobního pluginu.
- **Nikdy:** `docs/learnings.md` je soubor správce pluginu, uživatel ho nepíše a skilly ho nemění.
- **Osobní přehled `poznatky.md`:** soubor v osobním pluginu s obecnými poznatky napříč projekty. Hook do kontextu vloží jen jeho cestu, ne obsah. Vyžaduje šablonu `honzapowers-sablona` 0.3.0 ([PR](https://github.com/MedniLedved/honzapowers-sablona/pull/8)); postup aktualizace existující kopie popisuje README šablony.

## Automatický handover před vypršením cache
Cache promptu s TTL 1 h po hodině nečinnosti vyprší a obnova session pak stojí zbytečně moc. Proto plugin sám napíše handover v 55. minutě nečinnosti, pokud je kontext aspoň 120k tokenů a cache má TTL 1 h.
- **Lokálně:** hook `Stop` (`asyncRewake`, `timeout` 3600) čeká na pozadí; když do 55 minut nepřijde nový prompt ani nic nepřibude v přepisu, probudí session a ta spustí `handover` v automatickém režimu. Soubor se jen zapíše, necommituje; v posledním řádku je otázka na commit. Plných 55 minut je ověřeno jen nepřímo (spike s čekáním 700 s).
- **V cloudu:** hook `UserPromptSubmit` požádá model, aby na konci tahu zavolal `send_later` na 55 minut; po probuzení skript `check` rozhodne, zda handover spustit, naplánovat znovu (uživatel mezitím pracoval), nebo nedělat nic. Naplánování zakládá synchronní hook `Stop` (jen v cloudu) po tahu, ve kterém kontext překročil práh (jeden krátký tah navíc), a hook `UserPromptSubmit` jako záloha. Handover se commitne a pushne jen na pracovní nebo přidělenou větev.
- **Nikdy:** v nočním běhu (`nocni-beh`), při TTL 5 min, pod prahem a v session, kde `handover` proběhl po posledním skutečném promptu (po dalším promptu je session zase způsobilá). Bez `pre-done`: změněný kód je v handoveru označen jako rozpracovaný.
- **Souběh s idle compaction:** lokálně může po hodině proběhnout i ta (~0,2 $); handover se dělá i tak.
- Po návratu založ novou session s předávací větou z oddílu Další krok.

## Práce v projektu s vlákny
V projektu Claude Code mluvíš s koordinátorem v projektovém chatu a ten zakládá vlákna. Plugin se tam chová takto:
- **Vlákno** dostane policy i stav repa (hook najde klon v `/home/user/<repo>`). Na konci kroku napíše kontext změřený přes `get_session` a doporučí, jestli pokračovat. Po ručním handoveru sám požádá koordinátora o nové vlákno; nic nekopíruješ. Po automatickém handoveru (když nejsi u počítače) koordinátora nebudí, jen zapíše do paměti projektu „čeká na spuštění“; až se vrátíš, napiš do projektového chatu „pokračuj“. Rozhodnutí, která platí dál (třeba „soubor kritérií nechci“), uloží do paměti projektu, aby se další vlákno neptalo znovu.
- **Koordinátor** handover nepotřebuje: platforma ho sama nahrazuje novým se shrnutím chatu, vláken a paměti projektu. Jeho trvalá paměť je paměť projektu. Hooky ho poznají podle toho, že nemá žádné repo, a nic zbytečného mu nevkládají. Co můžeš ovlivnit ty: krátký rejstřík paměti (`MEMORY.md` jen s odkazy), protože se načítá do každého vlákna i do koordinátora.

## Nastavení
- `HONZAPOWERS_AUTO_HANDOVER` – `0` vypne automatický handover.
- `HONZAPOWERS_AUTO_HANDOVER_TOKENS` – nejnižší kontext pro automatický handover (výchozí 120000).
- `HONZAPOWERS_AUTO_HANDOVER_MIN` – minuty nečinnosti do handoveru (výchozí 55).- `HONZAPOWERS_HANDOVER_TOKENS` – práh prvního návrhu handoveru (výchozí 250000).
- `HONZAPOWERS_HANDOVER_STEP` – další upozornění po tolika tokenech (výchozí 50000).
- `HONZAPOWERS_RESUME_TOKENS` – po `resume` nebo `fork` s vypršenou cache promptu a kontextem aspoň tolik tokenů hook navrhne handover a novou session (výchozí 50000).
- Starší proměnné `LEAN_WORKFLOW_*` fungují jako záloha.

## Doplňkové pluginy

Vedle HP můžeš zapnout další pluginy. Tabulka uvádí jen to, co ověřil pokus v cloudové session (Sonnet medium, 2 session bez pluginů a 2 s nimi); co se nezkoušelo, je označeno „nevyzkoušeno“. Měřilo se `Context tokens: first` přes `retro`: průměr bez pluginů 84,1k, s `claude-md-management` a `hookify` 84,05k, tedy bez znatelného nárůstu.

| Plugin | K čemu vedle HP | Kde funguje | Verdikt |
|---|---|---|---|
| `claude-md-management` | audit `CLAUDE.md` / `AGENTS.md` (`claude-md-improver`) a návrhy zápisu poznatků do souboru s pravidly (`/revise-claude-md`) | cloud: ano; terminál: nevyzkoušeno | doporučeno |
| `hookify` | pravidla jako soubor `.claude/hookify.*.local.md`, např. varování před příkazem | cloud: volá se jako skill `/hookify:hookify`, pravidlo vznikne a je `enabled`, varování se ale při `echo` neukázalo; terminál: nevyzkoušeno | v cloudu nefunguje (příčina nezměřena), lokálně nevyzkoušeno |
| `pr-review-toolkit` | revize změn více agenty; alternativa k revizoru z `pre-done` | cloud: v jednom běhu na 10řádkovém diffu zachytil vloženou tichou chybu (`\|\| true`) jako `pre-done`, ale nenašel chybějící test; podagenty nespustil; plugin zvedl kontext na startu o ~4k (84,4k → 88,4k) | jeden běh, nerozhoduje; `pre-done` stačí |
| `episodic-memory` | paměť napříč session; překrývá se s `handover` | jen lokálně | nevyzkoušeno |
| `claude-hud` | stavový panel, ukazuje zaplnění kontextu; hodí se jen při lokální práci | jen lokálně | nevyzkoušeno |

`/revise-claude-md` navrhuje zápisy do `AGENTS.md`, `CLAUDE.md` nezakládá. S `handover` se potkává jen u poznatků ze session; `handover` píše do `docs/handover/`. Navržené změny posuzuj sám, plugin je nepřijímá za tebe.

Pokud pravidla `hookify` zkoušíš lokálně, přidej do `.gitignore` řádek `.claude/*.local.md`, ať se testovací pravidlo omylem nedostane do commitu.

**Tvrdé pravidlo bez pluginu.** Stejnou službu jako hookify udělá soubor `.claude/settings.json` v repu. Zkoušeno v cloudové session na větvi jiné než `main`: hook `PreToolUse` na Bash příkaz zablokoval s hláškou hooku, a pravidlo `permissions.deny` (`Bash(echo …:*)`) příkaz odmítlo hláškou oprávnění; neutrální příkaz proběhl. Na rozdíl od `hookify`, který se v cloudu nepotvrdil, tedy tahle cesta v cloudu funguje. Soubor se dostane do repa commitem, proto ho dávej jen tam, kam ho tým chce; lokální terminál nevyzkoušen.

**Nedoporučujeme:**
- `claude-mem` a `context-mode`: vkládají kontext na startu session a při PreCompact podruhé, takže zdvojují to, co už dělá HP.
- Samoučící pluginy (claude-smart a podobné): mění pravidla bez tvého souhlasu, což odporuje bráně G1.

## Co plugin nedělá
Nečte obsah souborů při startu (jen cesty a počty), nepoužívá síť, nic nepushuje a nic nemaže bez tvého souhlasu.
