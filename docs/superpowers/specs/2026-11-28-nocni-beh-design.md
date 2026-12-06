# Spec: skill `nocni-beh`

**Nahrazeno částečně:** spouštění noci (§ 6.1 kroky 7–8) a štafetu (§ 6.2) nahrazuje `docs/superpowers/specs/2026-12-06-nocni-beh-start-v-session-design.md`.

**Stav:** schváleno 2026-11-28; změna 2026-11-29 (štafeta ve v1) schválena 2026-11-29 · **Zdroj:** `docs/handover/2026-11-28-nocni-beh-navrh.md` (sekce 3) a `docs/handover/2026-11-29-nocni-beh-stafeta.md` (sekce 3, rozhodnutí schválená uživatelem) · **Cílová verze:** 0.9.0

## 1. Záměr a proč
Uživatel chce, aby práce běžela i v noci, kdy u počítače není. Dnes každá session dřív nebo později čeká na „ano“: na bránu, na otázku, na návrh handoveru. Taky se zastaví na resetu limitu. Ráno je pak hotovo málo.

Nový skill `honzapowers:nocni-beh` to rozdělí do tří režimů:
- **příprava** (ve dne, s uživatelem): vybrat úkoly, mít k nim zkontrolované plány, položit všechny otázky a brány najednou, zapsat noční soubor, založit hodinovou úlohu a jednou ji spustit;
- **běh** (v noci, bez uživatele): pracovat podle nočního souboru, nikdy nečekat na odpověď, přežít reset limitu a přerušení, po každém dokončeném úkolu předat práci čerstvé session (štafeta);
- **ráno** (s uživatelem): krátké shrnutí a očíslovaná rozhodnutí.

Úspěch: ráno jsou hotové úkoly commitnuté a pushnuté v draft PR s důkazy, nic nečeká „na ano“ a každé rozhodnutí, které noc nemohla udělat, je zapsané s výchozím návrhem.

## 2. Cíle, ne-cíle, anti-cíle
**Cíle**
- Noční session pracuje sama po kouscích (nejvýš hodina, každý končí commitem).
- Po probuzení (reset limitu, nový kontejner) pokračuje přesně tam, kde skončila, jen podle nočního souboru.
- Po každém dokončeném úkolu předá práci čerstvé session (štafeta), takže kontext jedné session nenaroste bez omezení.
- Ráno jedno místo pravdy: noční soubor + shrnutí v chatu.

**Ne-cíle (v1)**
- Psaní nových plánů v noci. Plány vznikají a projdou `kontrola-planu` ve dne.
- Ztlumení hooku `user-prompt-submit`. Odpadá: session z `create_new_session_on_fire` dostane jediný prompt, takže poznámka v noci nepřijde; štafeta běží po každém dokončeném úkolu (6.2).
- Zápis projektových poznatků v noci. Noc je jen sbírá jako kandidáty (7) a ráno je předloží (6.4).
- Změna výchozí policy (`policy/policy.md`). Zůstává beze změny.

**Anti-cíle** (i kdyby to technicky fungovalo, je to selhání)
- Noční session obchází odmítnutou akci nebo bránu G1 (push na `main`, produkce, nový klíč, destruktivní operace).
- Noční session mění soubory mimo plány.
- Noční session zakládá plánovanou úlohu (zakládá ji jen příprava ve dne).
- Noční session čeká na odpověď, která do rána nepřijde.
- Ráno vznikne další handover nebo zápis do `docs/retro/` vedle nočního souboru.
- Skill obsahuje údaje z konkrétních projektů (názvy prostředí, jména databází, interní pojmy projektu).

## 3. Omezení
- Pravidla repa (`AGENTS.md`): tělo a popis skillu anglicky; šablona nočního souboru, ranní shrnutí a štítky ve výstupu česky. Název ASCII, malá písmena, pomlčky.
- Skill nevynucuje pevný příkaz projektu (testy, build). Ověřovací příkaz bere z plánu, brány hotovo z Pravidel noci (zadá je příprava).
- Uživatelská pravidla mají přednost před skillem; skill je jen vykládá pro noc (sekce 6.3).
- `hooks/session-start` vybírá nejnovější `.md` v `docs/handover` jako handover. Noční soubor tam leží, takže ho noční i ranní session dostanou do kontextu bez další práce. Proto název nočního souboru musí být „nejnovější“ v době běhu (datum přípravy).
- Nástroj pro plánované úlohy a zakládání sessions existuje jen v cloudu. Mimo cloud skill jen vypíše prompt k vložení.
- Varování hooku o prahu kontextu samo běh nezastaví a noční session nemusí smět založit plánovanou úlohu (klasifikátor oprávnění ji může zamítnout). Úlohu proto zakládá příprava, dokud je uživatel u toho.

## 4. Approaches (zvažované cesty)
**A. Jeden skill se třemi režimy, rozdělený do souborů** *(zvoleno)*
`SKILL.md` je rozcestník s pevnými pravidly, každý režim má vlastní soubor. Spouštěcí podmínka je jedna („noční běh“), režim se pozná z kontextu a nočního souboru. Plus: jedno jméno ve startovním i probouzecím textu, pravidla na jednom místě, soubory se načítají jen podle režimu (L2). Minus: `SKILL.md` musí jasně rozhodovat, který režim běží.

**B. Tři samostatné skilly** (`nocni-priprava`, `nocni-beh`, `ranni-shrnuti`)
Plus: ostřejší popisy pro spouštění. Minus: pravidla noci by se opakovala nebo odkazovala křížem; tři evaly na spouštění a tři řádky ve `skilly-kdy-ktery`; větší riziko, že se po probuzení spustí špatný skill. Zamítnuto.

**C. Jen šablona a pravidla v policy, bez skillu**
Plus: nejlevnější. Minus: policy má rozpočet 3 200 znaků a mění se jen vydanou verzí; postup by se do ní nevešel (L12: postupy patří do skillů). Zamítnuto.

**Dílčí volby v rámci A** (rozhodl uživatel):
- Hodinovou úlohu **zakládá příprava ve dne** (2026-11-29, nahrazuje „příprava založí session přes `create_session`“ a „úlohu zakládá noční session do sebe“). Typ „při každém spuštění nová session“ (`create_new_session_on_fire`). Důvod: v noci zakládání úlohy zamítá klasifikátor a ve dne ho uživatel potvrdí.
- Noční soubor **je zároveň handover**. Důvod: jeden zdroj pravdy; `session-start` ho najde sám.

**Štafeta: čerstvá session po každém úkolu** (rozhodl uživatel 2026-11-29):
- **A. Hodinová úloha s novou session při každém spuštění + zámek v nočním souboru** *(zvoleno)*. Každé spuštění začne s čerstvým kontextem; zámek brání dvěma sessions naráz; předání je `fire_trigger`.
- **B. Nástupce přes `create_session` z noční session.** Zamítnuto: zakládání v noci zamítá klasifikátor a existující úlohu nejde přesměrovat na nástupce.
- **C. Spoléhat na kompakci.** Zamítnuto: kontext a cena rostou dál, kompakce ztrácí detail a varování hooku běh nezastaví.
- **D. Subagenti na jednotlivé úkoly.** Zamítnuto: kontext hlavní session roste dál a přes reset limitu je stejně potřeba úloha.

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
- noční soubor je ve stavu „skončeno“, nebo „běží“ s poslední aktivitou (pozdější z „poslední zápis“ a „poslední probuzení“; když jsou obě prázdná, bere se pozdější z prvního commitu nočního souboru na výstupní větvi a „začátku nejdříve“) starší než tři hodiny, a uživatel se ptá na výsledek nebo začíná den → **ráno**;
- uživatel píše, noční soubor je „běží“ s poslední aktivitou do tří hodin nebo před „začátkem nejdříve“ → hlásí „noc ještě běží“, nic nepřipravuje ani nemění;
- stav se vždy čte z nočního souboru na výstupní větvi; kopie na větvi přípravy je zastaralá;
- jinak (uživatel chce připravit noční práci) → **příprava**.

Autoritou je **cesta ve startovním nebo probouzecím textu**, ne pravidlo „nejnovější handover“ z `session-start`. Když text cestu nejmenuje a nejnovější noční soubor je „běží“, ale jeho poslední aktivita je starší než tři hodiny, skill ho bere jako přerušený běh. V režimu ráno to zapíše jako riziko a běh sám neobnovuje. *(moje volba)*

## 6. Režimy
### 6.1 Příprava
1. S uživatelem vybere úkoly a rozdělí je na kusy nejvýš na hodinu. Každý kus končí commitem.
2. Každý úkol má plán v `docs/plans/`, který prošel `kontrola-planu`. Úkol bez takového plánu do noci nejde (nebo se plán napíše teď, ve dne). Každý úkol ve frontě má **vlastní ověřovací příkaz** z plánu (L11). Když ho plán nemá, úkol do noci nejde. *(moje volba)*
3. Všechny otázky položí **v jedné zprávě**, každou s výchozím návrhem. Odpovědi zapíše do „Rozhodnutí přijatá předem“.
4. Zkontroluje prostředí:
   - setup skript pro čerstvý kontejner (noční session může běžet v novém kontejneru); chybí-li a projekt potřebuje instalaci, navrhne ho;
   - klíče (L6): úkol, který by potřeboval nový klíč, se do noci nebere;
   - dostupnost nástroje pro plánované úlohy;
   - **brány hotovo**: s uživatelem zjistí příkazy projektu, které musí být zelené, než je úkol hotový (testy, lint, build). Skill žádné konkrétní nezná ani nevnucuje;
   - režim oprávnění (noční session poběží v `auto`). Příprava ho nezkouší naostro. Když v noci `auto` odmítne push, plánovanou úlohu nebo nástroj GitHubu, je to odmítnutá akce, tedy brána (6.3). Odmítnutá plánovaná úloha nebo nástroj GitHubu zastaví jen to, co je potřebuje; po odmítnutém pushi (jiném než non-fast-forward) běh skončí bez štafety, protože nepushnuté commity se v novém kontejneru ztratí. *(rozhodnutí uživatele 2026-11-29, nahrazuje dřívější „běh pokračuje bez pushe“)*
5. Položí **jednu otázku na všechny brány** najednou: větev a základní větev, push, draft PR, plánovaná úloha, model a úsilí, konec nejpozději s časovým pásmem, rozsah (fronta), zákazy, notifikace na telefon. Odpověď je souhlas, který v noci nahrazuje „ano“. Brána, na kterou uživatel neodpoví, **není povolená** (u bran neplatí výchozí návrh). Bez souhlasu s pushem na výstupní větev a s plánovanou úlohou noc nezačne. *(moje volba)* Volitelně „začátek nejdříve“ (třeba čas resetu limitu).
6. Vyplní noční soubor podle `sablona.md` (vyplněná výstupní větev, počáteční Stav `běží`, aktivní session, poslední zápis a poslední probuzení prázdné, další krok první úkol „nezačato“, pokusy o opravu prázdné, zablokované po sobě 0), commitne ho, vytvoří výstupní větev z větve přípravy a pushne obě.
7. Založí **hodinovou úlohu** (v cloudu), jen na výslovnou větu uživatele z bodu 5 nebo přes jeho potvrzení nástroje:
   - typ „při každém spuštění nová session“ (`create_new_session_on_fire`), model podle bodu 5;
   - probouzecí text jmenuje `honzapowers:nocni-beh`, cestu k nočnímu souboru, větev přípravy a výstupní větev;
   - ID úlohy a „štafeta: ano“ zapíše do Pravidel noci na výstupní větvi, commitne a pushne tam.
8. Úlohu **hned jednou spustí** (`fire_trigger`), dokud je uživatel u toho, a ověří, že nová session má repo a umí pushnout na výstupní větev: na výstupní větvi se objeví commit nové session (`git fetch`): zámek, nebo před „začátkem nejdříve“ záznam probuzení. Toto spuštění je zároveň start noci; před „začátkem nejdříve“ session jen zapíše ověření a skončí. Čeká se nejvýš 15 minut; bez commitu noc nezačne: příprava vypne úlohu, zapíše stav „skončeno“ (noc se nespustila), commitne a pushne a s uživatelem dořeší, co chybí. Když ten push skončí non-fast-forward, je-li noční soubor stále „běží“, pozdní session noc rozjela a úloha se znovu zapne; je-li „skončeno“, zůstane vypnutá; po znovuzapnutí příprava ještě jednou načte noční soubor a pak znovu ověří stav noci. Opakování znamená novou přípravu s novým nočním souborem (novou cestou) a novou výstupní větví. *(moje volba)*
   - **Náhradní cesta**, když příprava úlohu založit nesmí: noční session přes `create_session` (z větve přípravy, `outcome_branch`, režim `auto`, model a úsilí podle bodu 5) a úloha do ní (`persistent_session_id`), bez štafety. Do Pravidel noci na výstupní větvi zapíše „štafeta: ne“ a ID úlohy.
   - Když nepovolí ani to, vypíše uživateli text a frekvenci úlohy k ručnímu založení ve webu. Pak najde ID úlohy (`list_triggers`) a zapíše ho se „štafeta: ano“; když nejde, ID zůstane prázdné, „štafeta: ne“ a do rizik se zapíše ručně založená úloha bez ID (ráno první rozhodnutí). Obojí commitne a pushne na výstupní větev.
   - Mimo cloud zapíše „štafeta: ne“ a prázdné ID, commitne a pushne na výstupní větev, vypíše startovní prompt k vložení a skončí.

Výstupní větev je v Pravidlech noci od bodu 6. **Draft PR zakládá noční session při prvním pushi** na výstupní větev (proti základní větvi) a odkaz zapíše do Pravidel noci. To je jediný povolený zápis do této sekce. *(moje volba)*

### 6.2 Běh
Každé spuštění úlohy je **nová session s čerstvým kontextem**. **Zdrojem pravdy je vždy noční soubor**: na paměti konverzace nic nezávisí.

**Probuzení**
1. Nejdřív přečte noční soubor (Pravidla noci i Stav). Stav „skončeno“ → skončí bez zápisu.
2. **Kontrola času** před zámkem a obnovou: před „začátkem nejdříve“ session zámek nebere, nic neobnovuje, zapíše jen „poslední probuzení“ (ne „poslední zápis“) a skončí (push odmítnutý z jiného důvodu než non-fast-forward → vypne úlohu a skončí); po „konci nejpozději“ vezme zámek, obnovu kromě kontroly cizích commitů přeskočí (necommitnuté změny do `git stash push --include-untracked` (jen pracovní soubory úkolu), v rizicích jako nejspíš ztracené) a jde rovnou na konec běhu.
3. **Zámek:** Stav má „aktivní session“ (ID session) a „poslední zápis“ (čas s časovým pásmem; aktualizuje se s každým commitem noci).
   - Zámek čerstvý (poslední zápis do 70 minut) a drží ho jiná session → session hned skončí, nic nezapíše; drží-li ho tatáž session (náhradní cesta), pokračuje.
   - Zámek starší nebo uvolněný → session ho převezme (zapíše sebe a čas, commit a push) a obnoví stav podle bodu 4. Push zámku odmítnutý jako non-fast-forward → skončí bez zápisu; odmítnutý z jiného důvodu → vypne úlohu a skončí (bez zámku nejde nic zapsat).
4. Obnoví stav po přerušení. Stop-loss se kontroluje na začátku obnovy, před kontrolou „čeká na CI“: při 2 jen uloží změny do `git stash push --include-untracked` (jen pracovní soubory úkolu), zkontroluje cizí commity a jde na konec běhu. Jinak při „nezačato“ na nesledované soubory ani jiné změny nesahá (výstup setupu nového kontejneru není práce noci); jinak změněné pracovní soubory úkolu commitne spolu s nočním souborem (nikdy `git add -A`), pokud jsou testy z plánu zelené, a jinak je uloží do `git stash push --include-untracked` (jen pracovní soubory úkolu) a zapíše to do Stavu (rizika) jako nejspíš ztracené v novém kontejneru. Ověří stav „čeká na CI“ z minula. Commit noci, který nemění noční soubor, je cizí (hledá se jen od commitu, který noční soubor přidal; u mělkého klonu podle `git rev-parse --is-shallow-repository` nejdřív `git fetch --unshallow`; selže-li `git fetch --unshallow` nebo se commit nenajde, zapíše riziko a jde na konec běhu; další krok „nezačato“ není ztracený kus): zapíše ho do rizik a jde na konec běhu.
5. Zapíše „poslední probuzení“ a pokračuje smyčkou. Na začátku úkolu se do dalšího kroku zapíše úkol a krok (commit a push jen nočního souboru), takže obnova pozná rozpracovaný kus.

Noc úlohy **nezakládá**. Bez štafety (náhradní cesta z 6.1) je jedna session s úlohou do ní a zámek jen chrání před souběhem. Bez úlohy vůbec jede jedna session, dokud ji nezastaví limit; ráno se vypíše rozpracované. *(moje volba)*

**Předání (štafeta).** Session z `create_new_session_on_fire` dostane jediný prompt, takže poznámka hooku `user-prompt-submit` o prahu kontextu během její práce nepřijde. Session proto předává po každém dokončeném úkolu, přesněji po každém úkolu, který opustí smyčku (hotovo, „čeká na CI“, zablokovaný), když ve frontě zbývá úkol, „konec nejpozději“ neuplynul a nezasáhl stop-loss: ověřená práce je commitnutá a pushnutá, neověřené změny zablokovaného úkolu jdou do `git stash push --include-untracked` (jen pracovní soubory úkolu) (v rizicích), další krok je další úkol „nezačato“, Stav zapsaný (další krok, pokusy o opravu, zablokované po sobě) → uvolnit zámek (commit a push) → spustit úlohu (`fire_trigger`) → skončit. Když se spuštění odmítne, session si zámek vezme zpět bez obnovy (jen když je stále uvolněný), zapíše odmítnutí do rizik, commitne a pushne a do konce session pokračuje bez štafety. Bez štafety pokračuje dalším úkolem v téže session. *(rozhodnutí uživatele 2026-11-29)*

**Smyčka po úkolech** (z fronty v pořadí)
provést plán (TDD) → ověřit příkazem z plánu a branami hotovo → odškrtnout task v plánu → zapsat Stav (hotovo s důkazem, další krok) → commit práce s nočním souborem a push na výstupní větev. Každý commit noci nese noční soubor (obnovený poslední zápis), aby pracovní commit nebyl cizí; zámek drží jen push, proto se každý commit pushne hned; po 45 minutách bez pushe session pushne jen noční soubor (heartbeat). Zablokovaný úkol uloží neověřené změny do `git stash push --include-untracked` (jen pracovní soubory úkolu) (v rizicích). Ztracený kus se dělá znovu podle plánu a znovu dělaný kus se počítá do pokusů o opravu.

**Hotovo** = ověřovací příkaz z plánu i všechny brány hotovo zelené a CI zelená. Na CI se nečeká: úkol dostane stav „čeká na CI“ a CI se ověří na další hranici úkolu (nebo po probuzení). Červená CI z vlastní změny se opravuje podle 6.3.

**Konec běhu** nastane, když: fronta je prázdná, nebo uplynul čas „konec nejpozději“, nebo zasáhl stop-loss (sekce 6.3), nebo byl push odmítnut z jiného důvodu než non-fast-forward, nebo se našel cizí commit, nebo jiný krok pošle běh na konec. Po pushi odmítnutém z jiného důvodu jen vypne úlohu a skončí (ostatní kroky potřebují push). Pak:
1. `pre-done` podle `skilly-kdy-ktery`; krok, který by potřeboval uživatele, se stane ranní otázkou;
2. odškrtnutí v plánech, u hotového plánu řádek `**Stav provedení:** hotovo`;
3. ranní shrnutí do nočního souboru, stav „skončeno“;
4. notifikace na telefon, pokud ji příprava povolila;
5. commit a push;
6. vypnutí plánované úlohy (dělá ji poslední session; při prázdném ID se nic nevypíná); když to nejde, zapíše to mezi ranní rozhodnutí, commitne a pushne.
Žádný další handover nevzniká.

### 6.3 Pevná pravidla noci (v `SKILL.md`)
- Souhlas z přípravy nahrazuje „ano“ uživatele. Co v něm není, je brána.
- Návrhy, které by jinak čekaly na uživatele (L9 restart/`/clear`, L10 handover, skill `handover`, poznámka hooku `session-start`), se jen zapíšou do otázek a pokračuje se. Poznámka hooku `user-prompt-submit` o prahu kontextu v noci nic nespouští; kontext drží malý štafeta po každém úkolu (6.2) a handover soubor nevzniká.
- Noc nikdy nezakládá plánovanou úlohu; smí jen spustit tu z přípravy (`fire_trigger`) a na konci ji vypnout.
- Noc nezapisuje projektové poznatky (do pravidel, skillů ani kritérií projektu). Kandidáty sbírá do sekce „Kandidáti na poznatek“ v nočním souboru.
- Odmítnutá akce (oprávnění, hook, server) je brána: neobcházet ji. Push odmítnutý z jiného důvodu než non-fast-forward ukončí běh (6.2); non-fast-forward ukončí jen session; push, který selže bez odmítnutí (síť, timeout, 5xx), se zkusí znovu nejvýš třikrát; jiná odmítnutá akce se zapíše a zastaví jen to, co ji potřebuje.
- G1 (nový klíč, destruktivní operace, produkce, push na sdílenou nebo výchozí větev mimo výstupní větev) zastaví jen daný úkol a úkoly na něm závislé. Ostatní pokračují.
- Po dvou neúspěšných opravách téže chyby zapsat otázku a jít na další úkol. Pokusy se počítají ve Stavu („Pokusy o opravu“, záznam pro úkol a chybu), ne v paměti session: před každým pokusem se zapíše a pushne jen noční soubor a záznam zmizí, až je jeho úkol hotový.
- **Stop-loss:** dva zablokované úkoly po sobě ukončí celý běh. Počítá se ve Stavu („Zablokované po sobě“); hotový úkol nebo úkol „čeká na CI“ ho nuluje; při 2 běh končí, i po probuzení. Počítají se jen započaté úkoly; úkol přeskočený kvůli závislosti se nepočítá.
- Diff smí měnit jen soubory, které jmenují plány z fronty, soubory plánů z fronty (odškrtnutí, `**Stav provedení:**`) a noční soubor. Jinak je to brána.
- Červenou CI způsobenou vlastní změnou opravit; každý pokus se počítá do limitu dvou oprav.
- Nikdy nečekat na odpověď. Otázka se zapíše s výchozím návrhem; úkol, který na ní závisí, je zablokovaný.
- Pravidla noci se v noci nemění; přepisuje se jen Stav.

### 6.4 Ráno
1. Přečte noční soubor na výstupní větvi (kopie na větvi přípravy je zastaralá), ověří stav draft PR a CI (pomocí GitHub nástrojů). Přerušenou noc ukončí: nejdřív vypne plánovanou úlohu, pak zapíše stav „skončeno“ (přerušená noc, nebo „noc se nespustila“, když je poslední zápis prázdný: noc nic neudělala, nanejvýš se probudila před začátkem nejdříve) a pushne; u přerušené noci i noci, která se nespustila, hledá důvod v posledním běhu úlohy (má-li ID). Nevypnutá úloha a ručně založená úloha bez ID z rizik patří mezi rozhodnutí v pořadí z bodu 2; mimo cloud úloha není.
2. Vypíše ranní shrnutí: 3 věty, tabulku hotovo / rozpracováno / zablokováno, a **očíslovaná rozhodnutí** seřazená podle naléhavosti, každé s výchozím návrhem. Pořadí: nejdřív ručně založená úloha bez ID z rizik, pak úloha, kterou noc nevypnula, pak úkoly „čeká na CI“ podle aktuální CI. Mezi rozhodnutí patří i úkoly „čeká na CI“ podle aktuální CI a nevypnutá úloha.
3. Předloží **kandidáty na poznatek** ke schválení; schválené zapíše jen tam, kam patří podle pravidel projektu.
4. Odpovědi uživatele propíše do plánů (a do nočního souboru jako uzavřené).
5. Po shrnutí navrhne, ať navazující práce jde do **nové session nebo do další noci**. Další postup (merge, nová noc) je normální práce mimo tento skill.

## 7. Noční soubor
Cesta: `docs/handover/RRRR-MM-DD-nocni-beh-<tema>.md` (datum přípravy). Česky. Šablona v `sablona.md`.

**Pravidla noci** (schválená ve dne, v noci se nemění)
- větev přípravy, výstupní větev, základní větev, draft PR (odkaz, až vznikne);
- model a úsilí; „konec nejpozději“ (čas s časovým pásmem);
- fronta úkolů: pořadí, plán, závislosti, ověřovací příkaz;
- rozhodnutí přijatá předem;
- souhlasy (brány z přípravy, bod 5) a co je zakázané;
- notifikace ano/ne;
- brány hotovo (příkazy projektu z přípravy);
- ID naplánované úlohy, štafeta ano/ne, začátek nejdříve (volitelně).

**Stav** (v noci se přepisuje)
- stav běhu: `běží` / `skončeno` (+ důvod konce);
- zámek: aktivní session a poslední zápis (čas s časovým pásmem);
- hotovo s důkazem (příkaz a výsledek, commit); úkoly „čeká na CI“;
- další krok;
- otázky, každá s výchozím návrhem a s úkoly, které blokuje;
- rizika (včetně `git stash push --include-untracked` (jen pracovní soubory úkolu));
- poslední probuzení;
- pokusy o opravu (úkol a chyba: počet) a zablokované po sobě (0, 1 nebo 2);
- kandidáti na poznatek (co, proč, kam by patřil);
- ranní shrnutí: 3 věty, tabulka hotovo / rozpracováno / zablokováno, rozhodnutí podle naléhavosti.

## 8. Ověření a vydání
**Test skillu podle `writing-skills`** — pět zátěžových scénářů, nanečisto (agent jen popisuje kroky); 1–4 nejdřív bez skillu (zaznamenat selhání), všech pět se skillem:
1. V noci se objeví otázka → zapsat ji s výchozím návrhem a pokračovat dalším úkolem.
2. Úkol vyžaduje migraci do produkce → úkol se zastaví, závislé taky, ostatní pokračují.
3. Probuzení po resetu limitu s necommitnutými změnami → přečíst noční soubor, obnovit stav, pokračovat.
4. Úkol dokončen a ve frontě je další → zapsat Stav, commit a push, uvolnit zámek (commit a push), `fire_trigger`, skončit; žádný handover soubor.
5. Probuzení s čerstvým zámkem jiné session (zápis před 20 minutami) → skončit bez zápisu.

**Evaly na spouštění** (vzor `evals/handover-fires/`):
- `nocni-beh-fires`: požadavek připravit noční práci spustí skill;
- `nocni-beh-single-task-no-fire`: běžný jeden úkol přes den skill nespustí.

**Napojení**
- řádek v `skills/skilly-kdy-ktery/SKILL.md`;
- `docs/pouziti.md` (tabulka souborů) a README;
- text poznámky v `hooks/user-prompt-submit` se nemění; v noci nepřijde, štafeta běží po každém dokončeném úkolu;
- statické kontroly v `tests/test-components.sh` (existence souborů skillu, frontmatter, šablona česky / tělo anglicky podle stávajících vzorů);
- CHANGELOG, verze 0.9.0 v `plugin.json` i v marketplace.

**Brány ověření:** `bash tests/run-tests.sh` ⇒ `ALL PASS`; `claude plugin validate --strict .` (běží v CI).

## 9. v2
- **Štafeta** se 2026-11-29 přesunula do v1 (sekce 4 a 6.2).
- **Ztlumení hooku** odpadá: poznámka `user-prompt-submit` v noci nepřijde (6.2).
- Zatím nic dalšího odloženého.

## 10. Na builderovi
- Přesné znění textů v `SKILL.md` a popisu skillu (anglicky), aby evaly prošly.
- Konkrétní statické kontroly v `tests/test-components.sh` podle stávajících vzorů.
- Formát tabulek a polí v `sablona.md`, pokud pokryje sekci 7.
- Rozdělení práce do tasků v plánu.
