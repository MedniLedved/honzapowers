# Spec: automatický handover před vypršením cache

**Stav:** schváleno 2026-12-06 (práh 120k); kontrola 2026-12-06: 9 nálezů, opraveno 8, otázky 1, zamítnuto 0; druhé kolo: 4 nálezy, opraveno 4. · **Zdroj:** konverzace 2026-12-05/06 (zvolena varianta C, handover i nad 200k) · **Cílová verze:** 0.10.0 (mění výchozí policy, ručně vydaná)

## 1. Záměr a proč
Když uživatel od počítače odejde a vrátí se po vypršení prompt cache, další požadavek zapíše celý kontext znovu. Na předplatném s TTL 1 h to stojí 2× cenu vstupu za každý token kontextu, u 200k kontextu na Opus 5.5 asi 1,60 $ (nebo odpovídající část limitu). Dnes plugin handover jen **navrhne**, a to až po návratu (hook `session-start` při `resume`), kdy je zápis už zaplacený.

Nově plugin sám spustí handover zhruba v 55. minutě nečinnosti, dokud je cache ještě teplá. Handover čte kontext z cache za 0,05× a navíc odpočet obnoví, takže návrat do další hodiny je levný. Když uživatel u počítače pracuje, zůstává handover jen doporučením na smysluplném místě (L10 beze změny smyslu).

## 2. Cíle, ne-cíle, anti-cíle
**Cíle**
- Automatický handover v nečinné session s kontextem ≥ 120k a TTL 1 h, spuštěný v 55. minutě od poslední odpovědi.
- Nejvýš jeden automatický handover na jednu pauzu.
- Funguje bez ručního spouštění claude CLI: lokálně (terminál, VS Code, desktop) i v cloud session.

**Ne-cíle**
- Udržování cache naživu (keepalive). Automatika cache neprodlužuje záměrně, jen jednou jako vedlejší efekt handoveru.
- Automatika při TTL 5 min (API klíč, usage credits, Bedrock/Vertex): pauza nad 4 min je běžná a handover by rušil práci.
- Vypínání idle compaction. Ta zůstane, jak je (rozhodnutí uživatele 2026-12-06).
- Spuštění `pre-done` v automatickém handoveru.

**Anti-cíle** (selhání, i kdyby to technicky fungovalo)
- Smyčka: handover → nová odpověď → nový odpočet → další handover.
- Handover, když uživatel u počítače pracuje (i pomalu, s pauzami pod 55 min).
- Automatický handover označí neověřenou práci za hotovou.
- Automatika v nočním běhu (`nocni-beh`), který má vlastní štafetu.
- Commit bez souhlasu lokálně.

## 3. Ověřená fakta (zdroje)
- TTL hlavní konverzace: předplatné v limitu 1 h; usage credits, API klíč, Bedrock/Vertex 5 min; subagenti 5 min; každý požadavek s cache odpočet obnoví. <https://code.claude.com/docs/en/prompt-caching>
- Cloud session na předplatném má 1 h: přepis této session obsahuje `"cache_creation":{"ephemeral_1h_input_tokens":2557,"ephemeral_5m_input_tokens":0}`.
- Ceny: zápis 5 min 1,25×, zápis 1 h 2×, čtení 0,1× (Opus 5.5 a Sonnet 5.5 0,05×). Opus 5.5: vstup 4 $, výstup 20 $/MTok. <https://platform.claude.com/docs/en/about-claude/pricing>
- `idleCompaction` (výchozí zapnuto, v2.1.290+): jen lokálně (terminál, VS Code, desktop Code), TTL 1 h, kontext ≥ 200k (`CLAUDE_CODE_IDLE_COMPACT_MIN_TOKENS`, min. 100k), asi 1 h od posledního požadavku, počítač nespí. V cloud session ne. <https://code.claude.com/docs/en/settings-reference#idlecompaction> (znění ze shrnutí stránky)
- Hook s `"asyncRewake": true` „runs in the background and wakes Claude on exit code 2“; výstup (stderr) dostane Claude jako systémovou připomínku. <https://code.claude.com/docs/en/hooks>
- `Notification` s `idle_prompt` nic spustit neumí. `CronCreate`/`/loop` běží jen v běžící session a v cloudu nepřežijí uvolnění kontejneru. Desktopové naplánované úlohy a cloud rutiny zakládají novou session. <https://code.claude.com/docs/en/scheduled-tasks>, <https://code.claude.com/docs/en/routines>
- Cloud session se po nečinnosti zastaví a kontejner se uvolní; doba není zdokumentovaná. <https://code.claude.com/docs/en/claude-code-on-the-web>
- Režim účtování žádný hook nevidí; TTL je jeho spolehlivý zástupce (z přepisu; stavový řádek má `prompt_cache.ttl` a `expires_at`, ale je to nastavení uživatele).

## 4. Ekonomika a práh
C = kontext v MTok, Opus 5.5.
- Návrat po vypršení bez handoveru: R = 8 $ · C (2× vstup).
- Automatický handover: ~6 požadavků čte C za 0,2 $/MTok, ~3k výstupu, ~10k nového vstupu: H ≈ 1,2 $ · C + 0,14 $.
- Vyplatí se, když q · R > H, kde q je pravděpodobnost, že by se uživatel bez automatiky vrátil po vypršení cache (nad 60 min) a pokračoval ve staré session. Kdo se vrátí mezi 55. a 115. minutou, pokračuje díky handoveru levně; kdo se vrátí později a přesto pokračuje ve staré session, zaplatí R i H. Hranice: q = 0,8 → 27k, q = 0,5 → 50k, q = 0,3 → 117k.
- **Práh 120k** (odpovídá q ≈ 0,3; uživatel po návratu spíš zakládá novou session). Konfigurovatelný proměnnou prostředí.
- Idle compaction stojí řádově stejně (čtení C, souhrn, jeho nový zápis), ale jen ≥ 200k lokálně a nevznikne soubor v repu. Při souběhu nad 200k lokálně proběhne compaction asi v 115. minutě navíc (~0,2 $). Přijato.

## 5. Varianty
- **A) Hook pluginu s `asyncRewake`:** nejlevnější, model nic nedělá; v cloudu zanikne s kontejnerem.
- **B) Plánuje model** (`send_later`/`ScheduleWakeup`): přežije kontejner, ale volání nástroje v každém tahu, zapomínání, místo v policy.
- **C) Hybrid (zvoleno):** všude A; v cloudu doplnit omezenou B jen tehdy, když spike (§ 7) ukáže, že kontejner nečinnost 56 min nepřežije.

## 6. Návrh
### 6.1 Odpočet (hook `Stop`, nový skript `hooks/auto-handover`)
Registrace v `hooks/hooks.json`: událost `Stop`, `"asyncRewake": true`, timeout podle spiku (§ 7).

Při každém `Stop`:
1. Vypnuto (`HONZAPOWERS_AUTO_HANDOVER=0`) → konec.
2. Vstup hooku `Stop` má `session_id` a `transcript_path` (společná pole všech hooků). Klíč session a stavový adresář `CLAUDE_PLUGIN_DATA` jako v `user-prompt-submit`.
   Noční běh: když v `docs/handover/` existuje noční soubor ve stavu `běží` s poslední aktivitou do 3 h (definice „poslední aktivity“ a přerušené noci podle `skills/nocni-beh/SKILL.md`), konec. Přerušená noc (aktivita starší než 3 h) automatiku nepotlačí (rozhodnutí stavitele; budicí text má tutéž kontrolu jako pojistku).
3. Existuje `ah-fired-<key>` (handover v této pauze už proběhl) → konec. Tím odpadá smyčka: `Stop` po handoverovém tahu nic nespustí.
   Pojistka proti smyčce nezávislá na tom, zda probuzení spouští `UserPromptSubmit`: `user-prompt-submit` maže `ah-fired` jen u promptu **bez** značky budicího textu (krok níže), takže ani probuzení samo pojistku nezruší.
4. Kontext z existující funkce `last_context_tokens` (`hooks/lib/usage.sh`) < práh (`HONZAPOWERS_AUTO_HANDOVER_TOKENS`, výchozí 120000) → konec.
5. TTL z posledního záznamu s `cache_creation`: `ephemeral_1h_input_tokens > 0` → 1 h; `ephemeral_5m > 0` → 5 min; nic → neznámé. Jen 1 h pokračuje (nová funkce v `hooks/lib/usage.sh`).
6. Zapíše `ah-arm-<key>` = jedinečný token (čas + PID) a velikost přepisu.
7. Čeká po minutách do `HONZAPOWERS_AUTO_HANDOVER_MIN` (výchozí 55). Každou minutu: token v `ah-arm` už není jeho → konec (novější odpočet ho nahradil; žije tak nejvýš jeden). V přepisu přibyl řádek `"type":"user"` nebo `"type":"assistant"` (čte se jen přírůstek od uloženého offsetu) → konec (aktivita). Jiné zápisy Claude Code během nečinnosti (titulek, snapshot, výstup hooků) odpočet nezruší. Tento přírůstek přepisu je záměrně hrubé měřítko: dokončený úkol na pozadí ji zvětší a zruší odpočet, ale jeho tah skončí dalším `Stop`, který odpočet založí znovu.
8. Po uplynutí: zapíše `ah-fired-<key>`, vypíše budicí text na stderr, exit 2.

`user-prompt-submit` smaže `ah-fired-<key>` u každého promptu, který neobsahuje značku budicího textu (nová aktivita = nová pauza). Mazání stojí hned po výpočtu klíče a stavového adresáře, před čtením tokenů a před všemi brzkými `exit 0`, které na tokenech závisí; nepřidává čtení přepisu (timeout hooku 5 s). Bez jq, bez sítě, chyby končí tiše (jako ostatní hooky).

### 6.2 Budicí text (anglicky, AI-facing)
Říká: cache vyprší asi za 5 minut a uživatel je pryč; pokud běží noční běh `nocni-beh` s poslední aktivitou do 3 h, skonči jedním řádkem bez akce (přerušená noc se nepotlačí); jinak spusť skill `honzapowers:handover` v automatickém režimu; nic neplánuj; skonči jedním řádkem česky s cestou k souboru.

### 6.3 Skill `handover`, automatický režim
- `description`: doplnit spouštěč „or when the honzapowers auto-handover wake-up text asks for it“.
- Nová sekce „Auto mode“:
  - Žádné otázky, žádný `pre-done`. Změněný kód od posledního `pre-done` zapsat jako **rozpracovaný, pre-done čeká**, nikdy jako hotový.
  - Cloud: commit a push jen souboru handoveru podle § 4 (už dnes bez ptaní), ale jen na pracovní nebo session-přidělenou větev. Na `main`, sdílené nebo cizí větvi (G1) soubor jen zapsat, necommitovat; v posledním řádku „push čeká na souhlas“.
  - Ostatní ochrany sekce 0 a 1 skillu platí beze změny.
  - Lokálně: soubor jen zapsat, necommitovat. Otázku „Commitnout handover?“ zapsat do posledního řádku pro uživatele.
  - Na začátek souboru: „Automatický handover v nečinnosti (55. min)“.
  - Poslední řádek uživateli: `Automatický handover před vypršením cache: <cesta>. Pokračuj novou session s předávací větou z oddílu Další krok.`

### 6.4 Policy a návodné skilly
Rozpočet 3 200 znaků, dnes 2 584; obě změny dohromady přidají asi 150. Cílové znění (test hledá fráze `auto-handover wake-up` v L10 i S5):
- **L10:** `L10 After a break over ~1 h (cache expired), propose a handover and a fresh session. While the user works, a handover is only a proposal at a sensible point; pre-done comes first if code changed. Exception: the auto-handover wake-up runs it unasked, without pre-done; changed code is recorded as unfinished.`
- **S5:** `S5 Before a Superpowers plan's progress log is deleted, copy its decisions and open items into the handover; propose it (pre-done first), never start it unasked except on the auto-handover wake-up.`
- `skills/skilly-kdy-ktery`: stejná výjimka u `handover`.
- `skills/nocni-beh/SKILL.md`: budicí text auto-handoveru během noci s aktivitou do 3 h ukončit bez akce.
- `docs/pouziti.md`, `README.md`: česky popsat chování a proměnné `HONZAPOWERS_AUTO_HANDOVER`, `_TOKENS`, `_MIN`.

### 6.5 Cloud (podle spiku)
- Kontejner přežije 56 min nečinnosti → nic navíc.
- Nepřežije → samostatný krátký návrh omezené varianty B (jedno probuzení `send_later` na pauzu, jen ≥ 120k, probuzení si ověří aktuálnost a jinak skončí jedním řádkem) předložený uživateli před plánem. Do té doby se cloud chová jako dnes plus odpočet, který může zaniknout.

Plán se píše až po spiku 7.1; když spike neprojde, plán se nepíše a návrh se vrací uživateli. Plán pokryje jen část A (lokální i cloud odpočet, policy, skilly, testy). Omezená varianta B v cloudu není součástí plánu; pokud ji spike vyžádá, přijde jako samostatný návrh.

## 7. Spike (zahodí se; 7.1 blokuje plán, 7.2 ne: rozhoduje jen o cloudové doplňce podle § 6.5)
1. **Lokální `asyncRewake`:** nejdřív ověřit, že je v kontejneru `claude` a je přihlášený (`claude --version`, krátký neinteraktivní dotaz). Když ne, body (a) až (e) označit jako neověřené, uživateli nic nespouštět a navrhnout mu postup (zdokumentovaný model a testy odpočtu s falešným hookem). Pak v tomto kontejneru s claude CLI v `tmux` a testovacím hookem s krátkým odpočtem ověřit, (a) zda dlouhý `asyncRewake` hook ruší timeout hooku a jak ho nastavit, (b) že exit 2 probudí nečinnou session a text dojde Claudovi, (c) co se stane s odpočtem, když uživatel mezitím napíše, (d) zda probuzení spouští `UserPromptSubmit` a `Stop`, (e) že `run-hook.cmd` předá exit 2 a stderr beze změny a co Claude Code zapisuje do přepisu za 2 min nečinnosti po `Stop`. Uživatel nic nespouští.
   Když `asyncRewake` hook timeout neobejde (55 min nevydrží), návrh se mění: probudit nečinnou session lokálně umí jen `ScheduleWakeup`/`CronCreate` z modelu, tedy varianta B i lokálně. Pak se vrátím k uživateli s upraveným návrhem.
2. **Přežití cloud kontejneru:** v této session pustit na pozadí proces, který každou minutu zapisuje čas do souboru, a přes `send_later` se probudit za 60 min; podle souboru zjistit, zda kontejner (a proces) běžel celou dobu.

## 8. Testy a ověření
- Nový `tests/test-auto-handover.sh` se smyšlenými přepisy a odpočtem v sekundách (testovací proměnná): pod prahem nic; TTL 5 min nic; nahrazení starého odpočtu novým; aktivita zruší odpočet; `ah-fired` brání druhému handoveru; běžný prompt `ah-fired` smaže, prompt se značkou budicího textu ne; `Stop` po handoverovém tahu nespustí odpočet; noc `běží` s aktivitou do 3 h potlačí, starší ne; po uplynutí exit 2 a budicí text na stderr.
- `tests/test-components.sh`: rozpočet policy, fráze `auto-handover wake-up` v L10 i S5, popis skillu handover.
- `bash tests/run-tests.sh` ⇒ `ALL PASS`; `claude plugin validate --strict .`; shoda verze v `plugin.json` a marketplace.

## 9. Ponecháno stavitelovi
Názvy stavových souborů, přesné znění budicího textu a nových vět policy (v rozpočtu), struktura testu, rozdělení na commity.

## 10. Výsledky spiku (2026-12-06, Claude Code 2.1.337)
- 7.1 (a) Timeout hooku platí i pro `asyncRewake`: s `timeout: 10` byl odpočet zabit po 10 s; s `timeout: 3600` doběhl 700 s (přes 600 s) a session probudil. 55 min plně neověřeno (kontejner uvolněn, viz 7.2).
- 7.1 (b) Exit 2 probudí nečinnou session; Claude dostane stderr a odpoví.
- 7.1 (c) Nový prompt odpočet nezruší, proces běží dál → nahrazení tokenem (§ 6.1 krok 7) je nutné.
- 7.1 (d) Probuzení spustí `UserPromptSubmit` (budicí text je v poli `prompt`) i `Stop` → pojistka se značkou (§ 6.1) je nutná a proveditelná.
- 7.1 (e) `run-hook.cmd` volá `exec bash`, kód i stderr projdou. Přepis za 10 min nečinnosti nevyrostl.
- 7.2 Cloud kontejner nečinné session zastavil asi 5 min po konci tahu (minutový zápis skončil v 11:08, tah skončil 11:03); procesy zanikly, soubory v `/tmp` přežily. `send_later` session po 62 min probudil. Cloud session poznáme podle `CLAUDE_CODE_REMOTE=true`.
- Důsledek: lokálně varianta A; v cloudu A nefunguje, potřebná je omezená varianta B (§ 6.5).

### Ověření po vydání (2026-12-06, cloud)
- **0.10.0, session „Test HP v10“ (jeden prompt, jeden dlouhý tah, kontext ~93k → ~127k):** handover nevznikl. `UserPromptSubmit` měří kontext před promptem, takže naplánování nikdy nepřišlo. Oprava 0.10.1: naplánování z hooku `Stop`.
- **0.10.1, session „Test HP v10.1 Audit aplikace fáze 3“:** celý řetěz prošel. 16:11:54 zpětná vazba synchronního `Stop` hooku (`stop-cloud`), 16:11:57 jediné `send_later`, 17:07:57 probuzení (~56 min po tahu, cache ještě platná), `check` vypsal budicí text, skill `handover` načetl `auto.md`, soubor s prvním řádkem `Automatický handover v nečinnosti`, commit a push na `dev` (při odmítnutém pushi merge bez rebase), žádné další probuzení.
- **0.10.1 → 0.10.2:** `asyncRewake` hook `Stop` blokovat neumí; blok běží v samostatném synchronním hooku `stop-cloud` (`timeout` 5). Doloženo přepisem.
- **Zjištění:** push proběhl na `dev`, což nemusí být větev přidělená session. Pravidlo Auto mode (jen pracovní nebo přidělená větev) se u ní nevynutilo; posoudit podle projektu.
- **0.10.3:** přeskočení session s hotovým handoverem je pokryto testy; ostrý test běží, výsledek doplnit.
- **Neověřeno naživo:** lokální cesta (`asyncRewake`, výjezd kódem 2 po plných 55 minutách; spike jen 700 s), přeplánování při práci uživatele (`check` → `Not due yet`), noční běh, `check` po ručním handoveru.

## 11. Upřesnění při plánování (2026-12-06, schválená varianta B pro cloud)
- **Cloudové probuzení nenese značku v promptu:** `send_later` přijde jako `<task-notification>` typu `queued-remote-notifications` a text se čte nástrojem (doloženo přepisem této session). Proto se pojistky neopírají o `UserPromptSubmit`:
  - Aktivitu zapisuje hook `Stop` (`ah-last` = čas a počet řádků přepisu) po každém tahu, **kromě** tahu probuzení (poslední textová zpráva uživatele začíná `<task-notification>` a obsahuje značku nebo `queued-remote-notifications`).
  - `ah-fired` maže hook `Stop`, když poslední textová zpráva uživatele je skutečný prompt (ne `<task-notification>`). Mazání v `user-prompt-submit` z § 6.1 odpadá.
- **Noční běh** se pozná podle prvního promptu session: obsahuje `honzapowers:nocni-beh` (start i probuzení noci ho podle skillu jmenují). Nahrazuje kontrolu nočního souboru ze § 6.1; denní session automatiku nikdy neztlumí.
- **Cloud (varianta B):** `UserPromptSubmit` v cloudu (`CLAUDE_CODE_REMOTE=true`) při způsobilosti a bez čekajícího probuzení přidá poznámku: na konci tahu jednou zavolat `send_later` za 55 min se zprávou, která spustí `bash '<plugin>/hooks/auto-handover' check '<klíč>' '<stavový adresář>'`. Skript rozhodne: `HANDOVER` (≥ 54 min od `ah-last`), přeplánovat na zbytek do 55 min, nebo nic. Probuzení nikdy nepočítá jako aktivita, takže řetěz neaktuálních probuzení odpočet neposouvá.
