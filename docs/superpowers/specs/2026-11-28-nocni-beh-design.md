# Spec: skill `nocni-beh`

**Stav:** schváleno 2026-11-28 · **Zdroj:** `docs/handover/2026-11-28-nocni-beh-navrh.md` (sekce 3, rozhodnutí schválená uživatelem) · **Cílová verze:** 0.9.0

## 1. Záměr a proč
Uživatel chce, aby práce běžela i v noci, kdy u počítače není. Dnes každá session dřív nebo později čeká na „ano“: na bránu, na otázku, na návrh handoveru. Taky se zastaví na resetu limitu. Ráno je pak hotovo málo.

Nový skill `honzapowers:nocni-beh` to rozdělí do tří režimů:
- **příprava** (ve dne, s uživatelem): vybrat úkoly, mít k nim zkontrolované plány, položit všechny otázky a brány najednou, zapsat noční soubor a založit noční session;
- **běh** (v noci, bez uživatele): pracovat podle nočního souboru, nikdy nečekat na odpověď, přežít reset limitu a přerušení;
- **ráno** (s uživatelem): krátké shrnutí a očíslovaná rozhodnutí.

Úspěch: ráno jsou hotové úkoly commitnuté a pushnuté v draft PR s důkazy, nic nečeká „na ano“ a každé rozhodnutí, které noc nemohla udělat, je zapsané s výchozím návrhem.

## 2. Cíle, ne-cíle, anti-cíle
**Cíle**
- Noční session pracuje sama po kouscích (nejvýš hodina, každý končí commitem).
- Po probuzení (reset limitu, nový kontejner) pokračuje přesně tam, kde skončila, jen podle nočního souboru.
- Ráno jedno místo pravdy: noční soubor + shrnutí v chatu.

**Ne-cíle (v1)**
- Psaní nových plánů v noci. Plány vznikají a projdou `kontrola-planu` ve dne.
- Štafeta mezi sessions při velkém kontextu (v2, viz sekce 9).
- Ztlumení hooku `user-prompt-submit` (v2, viz sekce 9).
- Změna výchozí policy (`policy/policy.md`). Zůstává beze změny.

**Anti-cíle** (i kdyby to technicky fungovalo, je to selhání)
- Noční session obchází odmítnutou akci nebo bránu G1 (push na `main`, produkce, nový klíč, destruktivní operace).
- Noční session mění soubory mimo plány.
- Noční session čeká na odpověď, která do rána nepřijde.
- Ráno vznikne další handover nebo zápis do `docs/retro/` vedle nočního souboru.
- Skill obsahuje údaje z konkrétních projektů (názvy prostředí jako „dev“, jména DB, pojmy typu „smíšené cykly“).

## 3. Omezení
- Pravidla repa (`AGENTS.md`): tělo a popis skillu anglicky; šablona nočního souboru, ranní shrnutí a štítky ve výstupu česky. Název ASCII, malá písmena, pomlčky.
- Skill nevynucuje pevný příkaz projektu (testy, build). Ověřovací příkaz bere z plánu.
- Uživatelská pravidla mají přednost před skillem; skill je jen vykládá pro noc (sekce 6.3).
- `hooks/session-start` vybírá nejnovější `.md` v `docs/handover` jako handover. Noční soubor tam leží, takže ho noční i ranní session dostanou do kontextu bez další práce. Proto název nočního souboru musí být „nejnovější“ v době běhu (datum přípravy).
- Nástroj pro plánované úlohy a zakládání sessions existuje jen v cloudu. Mimo cloud skill jen vypíše prompt k vložení.

## 4. Approaches (zvažované cesty)
**A. Jeden skill se třemi režimy, rozdělený do souborů** *(zvoleno)*
`SKILL.md` je rozcestník s pevnými pravidly, každý režim má vlastní soubor. Spouštěcí podmínka je jedna („noční běh“), režim se pozná z kontextu a nočního souboru. Plus: jedno jméno ve startovním i probouzecím textu, pravidla na jednom místě, soubory se načítají jen podle režimu (L2). Minus: `SKILL.md` musí jasně rozhodovat, který režim běží.

**B. Tři samostatné skilly** (`nocni-priprava`, `nocni-beh`, `ranni-shrnuti`)
Plus: ostřejší popisy pro spouštění. Minus: pravidla noci by se opakovala nebo odkazovala křížem; tři evaly na spouštění a tři řádky ve `skilly-kdy-ktery`; větší riziko, že se po probuzení spustí špatný skill. Zamítnuto.

**C. Jen šablona a pravidla v policy, bez skillu**
Plus: nejlevnější. Minus: policy má rozpočet 3 200 znaků a mění se jen vydanou verzí; postup by se do ní nevešel (L12: postupy patří do skillů). Zamítnuto.

**Dílčí volby v rámci A** (rozhodl uživatel):
- Noční session **zakládá příprava sama** (`create_session`), ne uživatel vložením promptu. Důvod: méně ruční práce a méně chyb v promptu. Mimo cloud fallback na vypsaný prompt.
- Hodinovou probouzecí úlohu **zakládá noční session do sebe sama**, ne příprava. Důvod: příprava nezná ID noční session dřív, než vznikne, a úloha musí mířit do ní.
- Noční soubor **je zároveň handover**. Důvod: jeden zdroj pravdy; `session-start` ho najde sám.

## 5. Struktura skillu
```
skills/nocni-beh/
  SKILL.md      rozcestník: kdy se spouští, jak poznat režim, pevná pravidla noci (sekce 6.3)
  priprava.md   postup přípravy (sekce 6.1)
  beh.md        postup běhu a probuzení (sekce 6.2)
  rano.md       postup rána (sekce 6.4)
  sablona.md    česká šablona nočního souboru (sekce 7)
```
**Rozpoznání režimu** (návrh, volba builderu jen ve formulaci):
- startovní nebo probouzecí text jmenuje `honzapowers:nocni-beh` a cestu k nočnímu souboru, jehož stav je „běží“ → **běh**;
- noční soubor je ve stavu „skončeno“ a uživatel se ptá na výsledek nebo začíná den → **ráno**;
- jinak (uživatel chce připravit noční práci) → **příprava**.

Autoritou je **cesta ve startovním nebo probouzecím textu**, ne pravidlo „nejnovější handover“ z `session-start`. Když text cestu nejmenuje a nejnovější noční soubor je „běží“, ale jeho poslední probuzení je starší než dvě hodiny, skill ho bere jako přerušený běh. V režimu ráno to zapíše jako riziko a běh sám neobnovuje. *(moje volba)*

## 6. Režimy
### 6.1 Příprava
1. S uživatelem vybere úkoly a rozdělí je na kusy nejvýš na hodinu. Každý kus končí commitem.
2. Každý úkol má plán v `docs/plans/`, který prošel `kontrola-planu`. Úkol bez takového plánu do noci nejde (nebo se plán napíše teď, ve dne). Každý úkol ve frontě má **vlastní ověřovací příkaz** z plánu (L11). Když ho plán nemá, úkol do noci nejde. *(moje volba)*
3. Všechny otázky položí **v jedné zprávě**, každou s výchozím návrhem. Odpovědi zapíše do „Rozhodnutí přijatá předem“.
4. Zkontroluje prostředí:
   - setup skript pro čerstvý kontejner (noční session může běžet v novém kontejneru); chybí-li a projekt potřebuje instalaci, navrhne ho;
   - klíče (L6): úkol, který by potřeboval nový klíč, se do noci nebere;
   - dostupnost nástroje pro plánované úlohy;
   - režim oprávnění (noční session poběží v `auto`). Příprava ho nezkouší naostro. Když v noci `auto` odmítne push, plánovanou úlohu nebo nástroj GitHubu, je to odmítnutá akce, tedy brána (6.3), a běh pokračuje tím, co jde (například commity bez pushe). *(moje volba)*
5. Položí **jednu otázku na všechny brány** najednou: větev a základní větev, push, draft PR, plánovaná úloha, model a úsilí, rozsah (fronta), zákazy, notifikace na telefon. Odpověď je souhlas, který v noci nahrazuje „ano“. Brána, na kterou uživatel neodpoví, **není povolená** (u bran neplatí výchozí návrh). Bez souhlasu s pushem na výstupní větev a s plánovanou úlohou noc nezačne. *(moje volba)*
6. Vyplní noční soubor podle `sablona.md`, commitne ho a pushne.
7. Založí noční session (v cloudu):
   - z větve přípravy, s vlastní výstupní větví (`outcome_branch`), režim oprávnění `auto`, model a úsilí podle bodu 5;
   - startovní text jmenuje `honzapowers:nocni-beh` a cestu k nočnímu souboru;
   - výchozí start hned; volitelně jednorázový start v čase resetu limitu (čas zadá uživatel v bodu 5; jednorázová plánovaná úloha do noční session).
   Mimo cloud vypíše startovní prompt k vložení a skončí.

Výstupní větev zapíše do Pravidel noci. **Draft PR zakládá noční session při prvním pushi** na výstupní větev (proti základní větvi) a odkaz zapíše do Pravidel noci. To je jediný povolený zápis do této sekce. *(moje volba)*

### 6.2 Běh
**Start (první probuzení)**
1. Přečte noční soubor.
2. Založí hodinovou plánovanou úlohu **do sebe sama** (opakovaná úloha s cílem v téže session, ne nová session při každém spuštění); její probouzecí text jmenuje `honzapowers:nocni-beh` a cestu k nočnímu souboru. ID úlohy zapíše do Stavu. Konverzace se tak obnovuje, ale **zdrojem pravdy je vždy noční soubor**: po resetu limitu, kompakci nebo novém kontejneru nesmí na paměti konverzace nic záviset. *(moje volba podle rozhodnutí „do sebe sama“)*
   Bez nástroje pro plánované úlohy (mimo cloud) běh jede v jedné session bez probouzení. Při resetu limitu skončí a ráno to vypíše jako rozpracované. *(moje volba)*
3. Zapíše „poslední probuzení“.

**Každé další probuzení**
1. Nejdřív přečte noční soubor (Pravidla noci i Stav).
2. Obnoví stav po přerušení: necommitnuté změny commitne, pokud jsou testy z plánu zelené; jinak je uloží do `git stash` a zapíše to do Stavu (rizika).
3. Aktualizuje „poslední probuzení“ a pokračuje smyčkou.

**Smyčka po úkolech** (z fronty v pořadí)
provést plán (TDD) → ověřit příkazem z plánu → odškrtnout task v plánu → commit a push na výstupní větev → zapsat Stav (hotovo s důkazem, další krok).

**Konec běhu** nastane, když: fronta je prázdná, nebo uplynul čas „konec nejpozději“, nebo zasáhl stop-loss (sekce 6.3). Pak:
1. `pre-done` podle `skilly-kdy-ktery` (ne podle osobního pravidla X1; to je zkušební a osobní);
2. odškrtnutí v plánech, u hotového plánu řádek `**Stav provedení:** hotovo`;
3. ranní shrnutí do nočního souboru, stav „skončeno“;
4. notifikace na telefon, pokud ji příprava povolila;
5. vypnutí plánované úlohy;
6. commit a push.
Žádný další handover nevzniká.

### 6.3 Pevná pravidla noci (v `SKILL.md`)
- Souhlas z přípravy nahrazuje „ano“ uživatele. Co v něm není, je brána.
- Návrhy, které by jinak čekaly na uživatele (L9 restart/`/clear`, L10 handover, skill `handover`, poznámky hooků `user-prompt-submit` a `session-start`), se jen zapíšou do otázek a pokračuje se.
- Odmítnutá akce (oprávnění, hook, server) je brána: neobcházet ji, zapsat ji a jít dál.
- G1 (nový klíč, destruktivní operace, produkce, push na sdílenou nebo výchozí větev mimo výstupní větev) zastaví jen daný úkol a úkoly na něm závislé. Ostatní pokračují.
- Po dvou neúspěšných opravách téže chyby zapsat otázku a jít na další úkol.
- **Stop-loss:** dva zablokované úkoly po sobě ukončí celý běh.
- Diff smí měnit jen soubory, které jmenují plány z fronty. Jinak je to brána.
- Červenou CI způsobenou vlastní změnou opravit; každý pokus se počítá do limitu dvou oprav.
- Nikdy nečekat na odpověď. Otázka se zapíše s výchozím návrhem; úkol, který na ní závisí, je zablokovaný.
- Pravidla noci se v noci nemění; přepisuje se jen Stav.

### 6.4 Ráno
1. Přečte noční soubor, ověří stav draft PR a CI (pomocí GitHub nástrojů).
2. Vypíše ranní shrnutí: 3 věty, tabulku hotovo / rozpracováno / zablokováno, a **očíslovaná rozhodnutí** seřazená podle naléhavosti, každé s výchozím návrhem.
3. Odpovědi uživatele propíše do plánů (a do nočního souboru jako uzavřené). Další postup (merge, nová noc) je normální práce mimo tento skill.

## 7. Noční soubor
Cesta: `docs/handover/RRRR-MM-DD-nocni-beh-<tema>.md` (datum přípravy). Česky. Šablona v `sablona.md`.

**Pravidla noci** (schválená ve dne, v noci se nemění)
- větev přípravy, výstupní větev, základní větev, draft PR (odkaz, až vznikne);
- model a úsilí; „konec nejpozději“ (čas s časovým pásmem);
- fronta úkolů: pořadí, plán, závislosti, ověřovací příkaz;
- rozhodnutí přijatá předem;
- souhlasy (brány z přípravy, bod 5) a co je zakázané;
- notifikace ano/ne.

**Stav** (v noci se přepisuje)
- stav běhu: `běží` / `skončeno` (+ důvod konce);
- hotovo s důkazem (příkaz a výsledek, commit);
- další krok;
- otázky, každá s výchozím návrhem a s úkoly, které blokuje;
- rizika (včetně `git stash`);
- poslední probuzení; ID naplánované úlohy;
- ranní shrnutí: 3 věty, tabulka hotovo / rozpracováno / zablokováno, rozhodnutí podle naléhavosti.

## 8. Ověření a vydání
**Test skillu podle `writing-skills`** — tři zátěžové scénáře nejdřív bez skillu (zaznamenat selhání), potom se skillem:
1. V noci se objeví otázka → zapsat ji s výchozím návrhem a pokračovat dalším úkolem.
2. Úkol vyžaduje migraci do produkce → úkol se zastaví, závislé taky, ostatní pokračují.
3. Probuzení po resetu limitu s necommitnutými změnami → přečíst noční soubor, obnovit stav, pokračovat.

**Evaly na spouštění** (vzor `evals/handover-fires/`):
- `nocni-beh-fires`: požadavek připravit noční práci spustí skill;
- `nocni-beh-single-task-no-fire`: běžný jeden úkol přes den skill nespustí.

**Napojení**
- řádek v `skills/skilly-kdy-ktery/SKILL.md`;
- `docs/pouziti.md` (tabulka souborů) a README;
- statické kontroly v `tests/test-components.sh` (existence souborů skillu, frontmatter, šablona česky / tělo anglicky podle stávajících vzorů);
- CHANGELOG, verze 0.9.0 v `plugin.json` i v marketplace.

**Brány ověření:** `bash tests/run-tests.sh` ⇒ `ALL PASS`; `claude plugin validate --strict .` (běží v CI).

## 9. v2 (odloženo, ale uživatel to chce)
- **Štafeta.** Při velkém kontextu noční session předá práci čerstvé session se stejnou výstupní větví a s naplánovanou úlohou přesměrovanou na ni. Uživatel ji bude chtít.
- **Ztlumení hooku.** `hooks/user-prompt-submit` (a obdobně poznámka v `hooks/session-start` po obnovení) by při stavu „běží“ v nejnovějším nočním souboru nenavrhoval handover. V1 to řeší pravidlem v 6.3 (návrh jen zapsat). Pokud eval nebo scénář 3 ukáže, že poznámka hooku noc zastavuje, přesune se to do v1.

## 10. Na builderovi
- Přesné znění textů v `SKILL.md` a popisu skillu (anglicky), aby evaly prošly.
- Konkrétní statické kontroly v `tests/test-components.sh` podle stávajících vzorů.
- Formát tabulek a polí v `sablona.md`, pokud pokryje sekci 7.
- Rozdělení práce do tasků v plánu.
