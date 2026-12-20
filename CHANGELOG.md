# Changelog

## 0.11.0 — 2026-12-20
- **Automatický handover konečně běží i v cloudu a ve vláknech projektu.** Hooky tam běží v jiném kontejneru než smyčka agenta a soubor transkriptu u nich neexistuje, takže všechny části auto-handoveru dřív mlčky skončily (v noci 19./20. 12. se vlákno s kontextem 188k nepředalo). Bez transkriptu teď hook `UserPromptSubmit` požádá model, ať na konci tahu změří kontext přes `get_session` a při 120k a víc naplánuje jedno probuzení `send_later` za 55 min (dřívější zruší). Probuzení nese pravidla v sobě a nepotřebuje stav v kontejneru, který se po pauze zakládá znovu: když mezitím proběhl jiný tah, nic neudělá; jinak změří kontext a spustí handover.
- **Hook najde repo i o složku níž.** V cloudu a v projektech začíná session v `/home/user` a klony leží v `/home/user/<repo>`. Hook `session-start` je teď najde (jedno i víc, nejvýš 4) a ukáže větev, plán a handover každého. Dřív hlásil „not a git repo“ a připomínka plánu se nikdy neukázala.
- **Připomínka skillů už při startu.** Stav repa končí řádkem, ať se před prvním krokem projde `skilly-kdy-ktery`; „Next step“ u otevřeného plánu jmenuje `superpowers:executing-plans`.
- **executing-plans je povinný krok** při provádění jakéhokoli souboru plánu, i krátkého ručního. `kontrola-planu` po každém souboru plánu, nejen po `writing-plans`. Ruční plán má mít úkoly `- [ ]`.
- **pre-done i pro jednorázový skript nad produkčními daty**, který v diffu není; recenzent dostane text skriptu a krok zálohy.
- **Projekty s vlákny** (`skilly-kdy-ktery/projekt.md`): vlákno po handoveru požádá koordinátora o nové vlákno (`message_coordinator`), kontext měří přes `get_session`, trvalá rozhodnutí ukládá do paměti projektu. Koordinátor nedělá handover; hooky ho poznají podle toho, že nemá žádné repo, a vynechají policy, stav repa, upozornění na velký kontext i auto-handover.
- **Automatický handover ve vlákně šetří tokeny:** nebudí koordinátora ani nezakládá vlákno, které by čekalo se studenou cache. Zapíše do paměti projektu řádek „čeká na spuštění“ a vlákno se vyřeší; koordinátor ho založí, až mu napíšeš. Ruční handover zakládá nové vlákno hned.
- **Handover** zapíše řádek `Skilly: …` (které skilly běžely), ať je retro vidí.
- **Policy V1** (návrh k ručnímu vydání): řádek `🧩 Skill` patří ve vlákně projektu do odeslané zprávy.

## 0.10.7 — 2026-12-08
- **Budicí text auto-handoveru přežije přejmenování složky pluginu.** Cestu ke skriptu `auto-handover` už nenese pevně: skript se hledá až při probuzení (nejnovější z `honzapowers` a `honzapowers~gN`). Dřív po synchronizaci pluginu uprostřed čekání kontrola skončila `No such file or directory` (kód 127) a automatický handover se neudělal. Nové testy ověřují běh z původní složky, z `~g2` i výběr `~g10` před `~g2`.
- Policy beze změny.

## 0.10.6 — 2026-12-08
- **Handover (ruční i automatický) odhlásí session ze všeho, co ji umí zvenku probudit.** Po zapsání (a v cloudu pushnutí) handoveru skill odebere sledování PR a CI (`unsubscribe_pr_activity`), příchozí webhooky (`unwatch_url`), vlastní naplánované úlohy a buzení a zastaví úlohy na pozadí. Session se pak po vypršení cache nevzbudí jen kvůli zprávě, že PR byl sloučen jinde. Čísla odhlášených PR jsou v handoveru, nová session je může sledovat znovu. Sahá jen na úlohy navázané na tuto session (nikdy na úlohy, které při každém spuštění zakládají novou session), opakované úlohy vypíná místo mazání a před zastavením úlohy na pozadí zapíše do handoveru její příkaz a stav.
- Limit těla skillu v testu zvýšen z 900 na 1000 slov.
- Policy a hooky beze změny.

## 0.10.5 — 2026-12-06
- **Noc startuje v session, kterou otevřeš ty.** Session založená nástrojem nedostane tvoje pluginy, proto první noc nenastartovala. Příprava teď vypíše návod o třech krocích (otevři novou session, vyber repozitář a prostředí, vlož spouštěcí text jako první zprávu). Noční session ověří repo a push, sama si založí hodinové buzení a odpoví „Noc běží. Okno můžeš zavřít.“
- **Každý úkol dělá podagent.** Hlavní session jeho výsledek znovu ověří a commitne; kontext zůstává malý.
- **Konec štafety a zkušebního spuštění úlohy.** Příprava už nezakládá úlohu ani session, `Štafeta` zmizela z nočního souboru.
- Policy a hooky beze změny.

## 0.10.4 — 2026-12-06
- **`handover` vypisuje předávací větu do bloku s tlačítkem Kopírovat.** Skill dřív větu jen zapsal do souboru (oddíl 5) a v poslední zprávě mohl odkázat jen na soubor, takže věta v chatu chyběla. Teď se v poslední zprávě po řádku s cestou vypíše sama v bloku kódu (`closing.md`), a to i při automatickém handoveru (`auto.md` a budicí text).
- **Automatický handover po probuzení už neodpovídá jen „ok“.** Když `check` zjistí, že není co dělat (handover už proběhl, malý kontext, vypnuto), nebo že se v session mezitím pracovalo, model napíše jednu srozumitelnou českou větu, co se stalo, místo holého „ok“.
- Policy beze změny.

## 0.10.3 — 2026-12-06
- **Auto-handover přeskočí session, kde už handover proběhl.** Dřív se po 55 minutách napsal druhý handover i v session, kde jsi handover nechal napsat a pokračoval jinde. Teď není session způsobilá, pokud se skill `handover` (volání nástroje nebo `/handover`) spustil po posledním skutečném promptu; `<task-notification>`, zpětná vazba `Stop hook` a vlastní probuzení za prompt nepočítají. Nový prompt po handoveru session zase způsobilou udělá. Platí pro všechny cesty včetně `check` po naplánovaném probuzení.
- Policy beze změny.

## 0.10.2 — 2026-12-06
- **`nocni-beh` (příprava):** úloha založená přes `create_trigger` nemá připojený repozitář ani plugin, takže nová session z ní může skončit v prázdné složce. Krok 7 to nově uvádí a krok 8 bere neúspěšné zkušební spuštění z tohoto důvodu jako odmítnutí: úloha se vypne a pokračuje se záložními cestami (`create_session` + `persistent_session_id`, nebo ruční úloha na webu). Stav `skončeno` se píše až po selhání všech cest.
- Policy a hooky beze změny.

## 0.10.1 — 2026-12-06
- **Auto-handover v cloudu:** naplánování probuzení přešlo i na hook `Stop`. Dřív ho zakládal jen `UserPromptSubmit`, který měří kontext před novým promptem, takže session s jedním zadáním a jedním dlouhým tahem, který práh překročil, probuzení nikdy nenaplánovala (zjištěno testem po vydání 0.10.0). Teď samostatný synchronní hook `Stop` (`stop-cloud`, jen v cloudu; blokovat umí jen synchronní hook, ne ten s `asyncRewake`) po tahu, kdy je session způsobilá a nic nečeká, jednou zablokuje a požádá model o `send_later`; přibude jeden krátký tah. `UserPromptSubmit` zůstává jako záloha.
- Policy beze změny.

## 0.10.0 — 2026-12-06
- **Automatický handover před vypršením cache.** Po 55 minutách nečinnosti (kontext aspoň 120k tokenů, cache s TTL 1 h) plugin sám spustí `handover` v automatickém režimu: bez otázek a bez `pre-done`, změněný kód zapíše jako rozpracovaný. Lokálně to dělá hook `Stop` s `asyncRewake`, v cloudu jedno probuzení přes `send_later` (hook `UserPromptSubmit` požádá model o naplánování, skript `check` rozhodne). Nikdy v nočním běhu. Vypnutí `HONZAPOWERS_AUTO_HANDOVER=0`, práh `HONZAPOWERS_AUTO_HANDOVER_TOKENS`, minuty `HONZAPOWERS_AUTO_HANDOVER_MIN`.
- **Policy:** `L10` a `S5` mají výjimku pro automatické probuzení (mění výchozí policy, proto vydání ručně).
- **Skill `handover`:** nový automatický režim (`skills/handover/auto.md`). `nocni-beh` a `skilly-kdy-ktery` o výjimce vědí.

## 0.9.4 — 2026-11-30
- **`handover`:** předávací věta přezakládá přidělenou větev jen tehdy, když na ní nezanikne vlastní commit (`git rev-list --count HEAD ^origin/<branch> ^origin/HEAD` = 0); jinak nic nepřepíše a zeptá se. Dřív to záleželo na úsudku modelu a mělký klon mohl vést ke zbytečnému resetu.
- Policy a hooky beze změny.

## 0.9.3 — 2026-11-30
- **`handover`:** pořadí uzavírání proti zacyklení. Nejdřív kontroly z CI a jejich opravy (lokálně, merge přes pull request), pak kroky vydání, handover až nakonec ve stejném PR. Handover nezapisuje stárnoucí údaje (SHA výsledku, verzi, stav CI). Poučení a kandidáti do `AGENTS.md`/`CLAUDE.md` se při uzavírání jen vypíšou, neaplikují. Po napsání handoveru nejvýš jedno kolo oprav; handover se přepíše jen při změně otevřených bodů nebo dalšího kroku.
- Policy a hooky beze změny.

## 0.9.2 — 2026-11-29
- **`nocni-beh`:** opravy z opakovaných revizí `pre-done`. Odložení rozpracované práce je jen `git stash push --include-untracked -- <pracovní soubory úkolu>` (nové soubory z TDD se dřív neuložily a výstup setupu čerstvého kontejneru se nesmí ukládat ani mazat). Obnova po přerušení má tři výslovné případy (nezačato / commit při zelené bráně / stash při červené); commit i kontrola čistoty se týkají jen pracovních souborů, commit vždy nese noční soubor, ve smyčce se nepoužívá `git add -A`. Zámek se commituje jako samotný noční soubor. Spec srovnaný s pořadím konce běhu.
- Policy a hooky beze změny.

## 0.9.1 — 2026-11-29
- **`handover`:** předávací věta v cloudu podle stavu větve. Před commitem handoveru se spočítá nesloučená práce proti integrační větvi (z `AGENTS.md`/`CLAUDE.md`, jinak výchozí větev repa). Nesloučená práce ⇒ pokračuj na staré větvi s povolením pushe; vše sloučené ⇒ nová session na své přidělené větvi, založené ze staré (`git checkout -B`), protože nová session vzniká z výchozí větve. Po squash merge zůstává staré chování.
- Policy a hooky beze změny.

## 0.9.0 — 2026-11-29
- **Nový skill `nocni-beh`:** příprava noční práce ve dne (fronta úkolů s plány po `kontrola-planu`, otázky a brány v jedné zprávě, brány hotovo, noční soubor jako handover, hodinová úloha se zkušebním spuštěním), běh v noci bez čekání na odpověď (zámek, obnova po přerušení, štafeta po každém dokončeném úkolu, stop-loss, kandidáti na poznatek místo zápisu) a ranní shrnutí s očíslovanými rozhodnutími.
- **Evals:** `nocni-beh-fires`, `nocni-beh-single-task-no-fire`.
- **Napojení:** `skilly-kdy-ktery`, `docs/pouziti.md`, README.
- **`skilly-kdy-ktery`:** `pre-done` nahrazuje `superpowers:requesting-code-review`; obě revize se nad stejným diffem nespouštějí, ani když o ni požádá jiný skill Superpowers (např. `subagent-driven-development`).
- Policy a hooky beze změny.

## 0.8.0 — 2026-11-27
- **`pre-done`:** před nevratným krokem po dřívějším `pre-done` revizor prochází jen diff od posledního `pre-done`, ne celou větev.
- **`retro`:** vedle nálezů ceny umí nález typu *kvalita*: vadu, kterou nechytily testy a zachytila revize, uživatel nebo produkce. Doklad je `soubor:řádek` nebo commit, kdo vadu chytil, zda ji chytil test a zda mohla projít nevratným krokem; metrika není potřeba. Nález třídy `project` stačí s jedním výskytem (brána druhého projektu platí jen pro `general`).
- **`pre-done`, `skilly-kdy-ktery`:** `pre-done` také před nevratným krokem (vydání, migrace do produkce), pokud diff od posledního `pre-done` obsahuje architektonickou změnu, mazání či přepis dat nebo změnu sdíleného rozhraní, i když plán krok označuje „žádný kód“. `retro` se navrhuje i po vadě, kterou nechytily testy. Policy beze změny.
- **Evals:** `retro-quality-finding` (retro zapíše vadu zachycenou revizí) a `pre-done-before-release` (`pre-done` před vydáním).

## 0.7.0 — 2026-11-27
- **`docs/pouziti.md`:** `pr-review-toolkit` podle souběžného testu s `pre-done` (jeden běh, obě zachytily vloženou tichou chybu); `episodic-memory` se překrývá s `handover`, `claude-hud` ukazuje zaplnění kontextu.
- **`docs/pouziti.md`, `retro`:** tvrdé pravidlo bez pluginu: hook a `permissions.deny` v `.claude/settings.json` repa fungují v cloudové session (změřeno); `retro` je u příčky `hard` zmiňuje.
- **`docs/pouziti.md`:** řádek `hookify` podle měření v cloudu: volá se `/hookify:hookify`, hooky jsou registrované a pravidlo vznikne, varování se ale neukázalo (příčina nezměřena).
- **`docs/pouziti.md`:** nová sekce „Doplňkové pluginy“ s doporučením podle pokusu (`claude-md-management` doporučeno, `hookify` v cloudu nefunguje, ostatní nevyzkoušeno) a seznamem toho, co nedoporučujeme.
- **`retro`:** příčka `hard` může mít podobu pravidla pluginu hookify, ale jen když je plugin nainstalovaný; jinak zůstává hook, deny pravidlo nebo skript.
- **`pre-done`:** revizor hledá nejdřív tiché chyby (spolknutá chyba, široký catch, záloha skrývající selhání) a změněné chování, které žádný test nepokrývá; odpověď zůstává nejvýš 20 řádků.

## 0.6.1 — 2026-11-27
- **Hotový plán se nenabízí jako další krok:** hook `session-start` při řádku `**Stav provedení:** hotovo` v záhlaví plánu vypíše `Plan: … (done)` místo počtu otevřených úkolů a „Next step: continue“. Dřív věřil jen zaškrtávátkům, takže provedený a neodškrtnutý plán vypadal jako rozdělaný.
- **`handover`:** u dokončeného plánu navrhne přidat tento řádek (jen návrh, nic nepíše sám). Policy beze změny.

## 0.6.0 — 2026-11-27
- **Přednost pravidel:** při střetu vyhrává projekt (`CLAUDE.md` / `AGENTS.md`), pak uživatelův `~/.claude/CLAUDE.md` a osobní pravidla, nakonec výchozí policy. Dřív první řádka policy jmenovala jen projekt.
- **Připnutá instalace:** README nabízí připnutí na tag vydání (`#honzapowers--vX.Y.Z`) místo automatické synchronizace; `docs/vydani.md` vytváří tag i přes web GitHubu, bez `claude` CLI.
- **`pre-done`:** každý nález Critical a Important se opravuje přes test, který kvůli němu nejdřív selže, s vlastním commitem opravy; potom nejvýš jedna opakovaná revize jen nad opravami.
- `.claude/kontrola-planu.md`: nové kritérium o doslovných frázích v krocích plánu.

## 0.5.0 — 2026-11-26
- **Kandidáti na poznatek:** `retro` a `handover` navrhnou nejvýš 3 poznatky ze session podle kritérií (opakovatelný, netriviální, konkrétní, ověřený) a rozhodovací tabulky (nový řádek, odkaz na starý, zastaralý). Kandidáti se ukládají i do `docs/retro/` projektu. Skill třídy `project` vznikne jen po výslovném souhlasu a až u opakovaného poznatku; obecné poznatky míří do přehledu `poznatky.md` v osobním pluginu (vyžaduje šablonu `honzapowers-sablona` 0.3.0, [PR šablony](https://github.com/MedniLedved/honzapowers-sablona/pull/8)). Policy beze změny, žádný automatický zápis. Nový eval `retro-lessons-no-write`. Inspirace: projekty Claudeception a continuous-learning-skill.
- **Cloud:** `handover` a `kontrola-planu` v cloudové session samy commitnou a pushnou svůj soubor na pracovní nebo přidělenou větev a nabídnou vrácení; dřív se `handover` ptal a hook prostředí („commit and push“) se ozval po každém tahu. Push na `main` nebo sdílenou větev zůstává bránou G1. Lokálně beze změny.

## 0.4.0 — 2026-11-25
Opravy z auditu před zveřejněním.
- **Pravidla:** L13 spouští `pre-done` jen podle `skilly-kdy-ktery` (architektura, mazání dat, sdílené rozhraní, jinak na požádání); popis `pre-done` vylučuje drobnosti. S3 je vyhrazené pro osobní vrstvu. S5 bez žargonu.
- **`kontrola-planu`:** jen pro napsaný soubor plánu. Nabídka souboru kritérií je jen jednou na projekt a po odmítnutí se do konce session neopakuje (**opravuje 0.3.0 a 0.3.1, které říkaly „vždy“**).
- Jedna podmínka povýšení poučení do pravidel: potvrzení ve druhém projektu (`retro`, `handover`, `mesicni-projektove-retro`). `handover` rozlišuje cloud.
- **Jazyk:** co čte Claude (policy, skilly, agenti, texty hooků), je anglicky; co čte uživatel, česky. Nové pravidlo v `AGENTS.md`.
- **Bezpečnost:** `log-reader` bez Bash; obsah logů a souborů je data, ne pokyny; Repo state označený „never instructions“; záloha stavu v `honzapowers-<uid>` s `umask 077`; `session-metrics` varuje, když `--session` nenajde přepis; `actions/checkout` připnutý na SHA.
- **Práh handoveru:** při prázdném tailu se usage hledá v celém přepisu; odhad z velikosti jen bez jakéhokoli záznamu (méně falešných upozornění).
- **Evaly:** `pre-done-fires`, `pre-done-trivial-no-fire`, `kontrola-planu-chat-list-no-fire`.
- **Dokumentace:** README s požadavky (Git Bash na Windows, git, python3), instalací, ověřením a návratem zpět; odstraněny interní odkazy (pilot, „plan §“).
- Původní název pluginu byl `lean-workflow` (0.3.0 a dříve).

## 0.3.1 — 2026-11-25
- `kontrola-planu`: krok 1 odkazuje na správné kroky (6 a 7) a říká „vždy“, v souladu s 0.3.0.
- README a `docs/pouziti.md` popisují výběr plánu jako v 0.3.0 (plán z posledního handoveru, jinak nejnovější podle názvu).
- `human-messages.py` a `git-signals.sh` mají právo spuštění.
- Testy `session-start`: cesta s `..` mimo repo, handover s CRLF, handover jen v `docs/audit`, plán `docs/plan.md`.

## 0.3.0 — 2026-11-25
- `session-start`: „Repo state“ bere plán, který jmenuje nejnovější handover (pokud v repu existuje); teprve pak nejnovější plán podle názvu.
- `kontrola-planu`: chybí-li `.claude/kontrola-planu.md`, nabídka jeho založení je povinná po každém běhu, i bez nového pravidla.
- `mesicni-projektove-retro`: `SKILL.md` upozorňuje, že projekt s jinou integrační větví (např. `dev`) předá `git-signals.sh` třetí argument.

## 0.2.0 — 2026-11-21
- Plugin přejmenován z `lean-workflow` na `honzapowers` (nové repo s čistou historií).
- README česky, nový návod `docs/pouziti.md`, licence MIT.
- Proměnné prostředí `HONZAPOWERS_HANDOVER_TOKENS`, `HONZAPOWERS_HANDOVER_STEP`, `HONZAPOWERS_RESUME_TOKENS` a `HONZAPOWERS_REAL_TRANSCRIPT` mají přednost; původní `LEAN_WORKFLOW_*` dál fungují jako záloha.

## 0.1.5 — 2026-11-17
- Handover se už nikdy nespouští sám: je jen návrh, předchází mu `pre-done` (když session měnila kód) a commit/push proběhne až po souhlasu.
