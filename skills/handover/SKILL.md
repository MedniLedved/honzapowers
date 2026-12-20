---
name: handover
description: Use when the user asks for a handover (or is stopping for a fresh session), said yes to a proposed one, or a [honzapowers auto-handover] wake-up text asks for it. Writes a dated handover file. Otherwise only propose it, in one sentence.
---

# Handover

Write one handover file that lets a fresh session continue without this
session's context. Link, do not copy. At most about 700 words.

## 0. Pre-done and closing order
- If the handover will call work done and code changed since the last
  `pre-done` (or none ran), stop: propose `pre-done` first, continue only
  after its result or the user's explicit yes.
- Unfinished work needs no `pre-done`: record it as unfinished, never as done.
- Read `${CLAUDE_SKILL_DIR}/closing.md` and `${CLAUDE_SKILL_DIR}/detach.md` first: closing keeps the end from looping; detach lists what § 5 releases, which § 3.4 records.

## 1. Where it goes
- Look for a handover convention in the project's `AGENTS.md` or `CLAUDE.md`
  (grep for `handover`). Use it if there is one.
- Otherwise: `docs/handover/YYYY-MM-DD-<topic>.md` (today's date). Create `docs/handover/` if needed.
- Never create a project `CLAUDE.md` (it would shadow `AGENTS.md`).
- Write in the language the project uses for its docs.
- Create the file with the Write tool, not a shell heredoc.

## 2. Measure the session (the short retro)
Run once and use only its output; do not read the transcript yourself:

```bash
bash "${CLAUDE_SKILL_DIR}/../../scripts/session-metrics" --session "${CLAUDE_SESSION_ID}" || bash "${CLAUDE_SKILL_DIR}/../../scripts/session-metrics"
```

## 3. Sections
1. **Identity and goal**: project, repo, branch, phase; how the user wants to work (language, phases, approvals) if the project files do not already say it.
2. **Done this session**: each result with its evidence (command and its result, commit, PR link). End with one line `Skilly: …` naming the skills that ran (or `žádné`), so a retro can see which ones fired.
3. **Decisions**: what the user approved or rejected, and why; decisions and open items from a Superpowers plan's progress log, carried over before it is deleted.
4. **Open items and gates**: what is unfinished, what § 5 will release, what waits on the user (credentials, destructive or production steps, pushes to shared or default branches). If a plan file is finished, propose adding `**Stav provedení:** hotovo, <what and where released>` to its header (boxes may stay unchecked). Propose only, never edit the plan unasked.
5. **Next step**: the concrete first action and its verification command. End it with a ready sentence in Czech for the user to paste as the first message of the new session, naming the branch from `git branch --show-current` (never invented). Choose it before the handover commit (§ 4), which would count as unmerged work:
   - Cloud session on the branch assigned to this session by the environment (named in its instructions as the development branch), never one you or the user chose or a shared one: take the integration branch from the project's `AGENTS.md`/`CLAUDE.md`, else `HEAD branch` from `git remote show origin`; run `git fetch origin <integration>` and `git rev-list --count origin/<integration>..HEAD`. If a step fails, treat it as unsure (last item).
     - Above 0 (unmerged work): `Pracuj na větvi <branch>, push tam máš povolený.`.
     - 0 (all merged): `Pracuj na své přidělené větvi. Nejdřív git fetch origin <branch>. Pokud git rev-list --count HEAD ^origin/<branch> ^origin/HEAD vrátí 0 (nemáš nic mimo staré a výchozí větve), založ ji ze staré: git checkout -B "$(git branch --show-current)" origin/<branch>. Jinak nic nepřepisuj a napiš mi, co na větvi je. Pak si přečti <handover path>.` A new cloud session starts from the repository's default branch.
   - In every other case, including `main`, a shared branch or when unsure, use `Pracuj na větvi <branch>.` without the push clause: a push there stays a gate.
6. **Files and reading order**: paths to read first (plan, specs, this file), with section numbers.
7. **Short retro**: 3 to 5 lines of the metrics that matter (context growth, repeated calls, re-runs, largest outputs) and at most 3 findings. Each finding: the metric as evidence, the policy rule ID it touches (`L1`..`G1`) or `new`, and the class `general` (a personal rule, never a change of the plugin policy), `project` or `one-off`. Route a `general` finding only with the user's consent: if the context has a block "Personal rules (honzapowers-osobni)", as a diff to that plugin's `pravidla.md`; otherwise as text to paste into the personal preferences on claude.ai; and only after the same finding was confirmed in a second project. Add `Lessons`: Read `${CLAUDE_SKILL_DIR}/../retro/kandidat.md` and list at most 3 candidates by it, or `žádný kandidát`; use the `Personal lessons file` line from the context if present; evidence required; propose only. For a full analysis, propose the `retro` skill.

## 4. Finish
- No secrets; no long pastes from logs or files.
- In a cloud session the container is lost when the session ends, and the environment's stop hook asks for a commit after every turn: commit and push the handover file alone, without asking, to the task's working branch or the session-assigned branch. Then report the path, branch and commit in one line and offer to revert it. A push to `main`, a shared branch or another person's branch stays a gate (G1): ask first.
- Locally, do not commit on your own, even if project rules allow it. Report the path in one line and ask once: "Commit the handover?" Commit only after an explicit yes.
- Then propose a fresh session (or `/clear`).
- **Project thread** (the session has `mcp__hearthbot__message_coordinator`): instead of proposing a fresh session, ask the coordinator for a new thread as `skilly-kdy-ktery/projekt.md` says (title, ready sentence, handover path), then tell the user in one short message.

## 5. Detach
Last step: follow `detach.md` (read in § 0).

## Auto mode
Only on a `[honzapowers auto-handover]` wake-up text: Read `${CLAUDE_SKILL_DIR}/auto.md` and follow it; it overrides § 0 and § 4.
