# Handover: předávací věta podle stavu větve – plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (inline, S1). Steps use checkbox (`- [ ]`) syntax.

**Goal:** Předávací věta v `skills/handover/SKILL.md` § 3 bod 5 sama rozliší, jestli na pracovní větvi v cloudu zbývá nesloučená práce (pokračuj na ní), nebo je vše sloučené (nová session na své přidělené větvi, založené ze staré větve).

**Architecture:** Jen text skillu a statické testy. Hook `hooks/session-start` se nemění (detekce by potřebovala `git fetch` při každém startu).

**Stav:** kontrola 2026-11-29: 4 nálezy, opraveno 3, otázky 1, zamítnuto 0.

**Zdroj:** zadání uživatele z 2026-11-29 (pozorování v projektu, který HP používá) a rozhodnutí v chatu: větev se zakládá ze staré větve přes `checkout -B` místo `merge --ff-only` z integrační, hook beze změny, vydání 0.9.1.

## Global Constraints
- Text skillu anglicky, předávací věty česky (AGENTS.md, Jazyk).
- Žádné údaje z konkrétních projektů: ve skillu ani testech žádné `dev`, jména projektů, data pozorování. Obecně „integration branch“, „default branch“.
- Tělo `SKILL.md` max 900 slov (test `body … <= 900 words`); dnes 803 slov.
- Zachovat fráze, které hledají stávající testy: `assigned to this session`, `when unsure`, `without the push clause`, `Pracuj na větvi <branch>.`, `git branch --show-current`, `push tam máš povolený`, `session-assigned branch`, `cloud session`.
- Mezi tasky `bash tests/test-components.sh`; před pushem `bash tests/run-tests.sh` ⇒ `ALL PASS`.

Známé omezení: po squash nebo rebase merge vyjde počet > 0 a věta zůstane u staré větve (dnešní chování).

## Task 1: Skill § 3 bod 5 a § 4, testy

**Files:** `skills/handover/SKILL.md`, `tests/test-components.sh`

- [ ] Nahradit bod 5 v § 3 (nadpis `5. **Next step**`) tímto textem doslova:

```
5. **Next step**: the concrete first action and its verification command. End it with a ready sentence in Czech for the user to paste as the first message of the new session, naming the branch from `git branch --show-current` (never invented). Choose it before the handover commit (§ 4), which would count as unmerged work:
   - Cloud session on the branch assigned to this session by the environment (named in its instructions as the development branch), never one you or the user chose or a shared one: take the integration branch from the project's `AGENTS.md`/`CLAUDE.md`, else `HEAD branch` from `git remote show origin`; run `git fetch origin <integration>` and `git rev-list --count origin/<integration>..HEAD`. If a step fails, treat it as unsure (last item).
     - Above 0 (unmerged work): `Pracuj na větvi <branch>, push tam máš povolený.` (the paste is the explicit permission to push here instead of the newly assigned branch).
     - 0 (all merged): `Pracuj na své přidělené větvi. Dokud na ní nemáš vlastní commity, založ ji ze staré: git fetch origin <branch> && git checkout -B "$(git branch --show-current)" origin/<branch>. Pak si přečti <handover path>.` A new cloud session starts from the repository's default branch, not the integration branch; without this it works on old code and cannot see the handover.
   - In every other case, including `main`, a shared branch or when unsure, use `Pracuj na větvi <branch>.` without the push clause: a push there stays a gate.
```

- [ ] V § 4, odrážka začínající `- In a cloud session the container is lost`, nic neměnit (bod 5 už říká „before the handover commit“).
- [ ] Do `tests/test-components.sh` za test `handover: ready sentence with the branch for the next session` přidat:

```bash
grep -qF 'git rev-list --count origin/<integration>..HEAD' "$HS" && grep -qF 'before the handover commit' "$HS" \
  && pass "handover: branch state measured before the handover commit" || fail "handover: no branch-state check before the commit"
grep -qF 'git checkout -B "$(git branch --show-current)" origin/<branch>' "$HS" && grep -qF "repository's default branch" "$HS" \
  && pass "handover: merged work starts the assigned branch from the old one" || fail "handover: no fresh-branch sentence for merged work"
! grep -qwF 'dev' "$HS" && pass "handover: no project-specific branch name" || fail "handover: names a project branch"
```

- [ ] Ověření: `bash tests/test-components.sh` ⇒ bez `FAIL`, řádek `handover: body N <= 900 words`. Při N > 900 zkrátit závorku za větou s povolením pushe, ne fráze hledané testy.
- [ ] Odškrtnout Task 1 v tomto plánu a commitnout ve stejném commitu `feat(handover): předávací věta podle stavu větve`.

## Task 2: Zkouška nanečisto ve scratchpadu

**Files:** žádné v repu; skript a repa jen ve scratchpadu.

- [ ] Ve scratchpadu vytvořit bare repo `origin` s větvemi `main` (výchozí), `dev` (o 2 commity napřed) a pracovní `work` z `dev`.
- [ ] Scénář (a): `work` má 1 nesloučený commit ⇒ `git rev-list --count origin/dev..HEAD` = 1 ⇒ věta se starou větví a povolením pushe.
- [ ] Scénář (b): `work` sloučená do `dev` (fast-forward) ⇒ počet 0; pak commit handoveru na `work`, push; nový klon na větvi `new` z `main` provede `git fetch origin work && git checkout -B "$(git branch --show-current)" origin/work` ⇒ `HEAD` = `origin/work`, soubor handoveru existuje.
- [ ] Scénář (b'): `main` není předkem `dev` (vlastní commit na `main`) ⇒ stejný příkaz projde.
- [ ] Ověření: skript vypíše `a: 1`, `b: 0`, `b: handover ok`, `b': handover ok`. Task 2 se odškrtne v commitu Tasku 3.

## Task 3: Vydání 0.9.1

**Files:** `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `CHANGELOG.md`, tento plán.

- [ ] Verze `0.9.1` v obou souborech; záznam v `CHANGELOG.md` (česky, jedna odrážka).
- [ ] Odškrtnout tasky a přidat `**Stav provedení:** hotovo` do hlavičky tohoto plánu.
- [ ] Ověření: `bash tests/run-tests.sh` ⇒ `ALL PASS`; `claude plugin validate --strict .`, pokud je CLI dostupné, jinak to hlídá CI.
- [ ] Commit, push na `claude/festive-davinci-5xgkwz`, draft PR do `main`. Tag `honzapowers--v0.9.1` až po merge a jen se souhlasem uživatele (`docs/vydani.md` bod 4, nevratné).
