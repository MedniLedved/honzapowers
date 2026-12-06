---
name: nocni-beh
description: Use when the user wants to prepare work that runs unattended overnight, when a start or wake-up text names this skill and a night file, or when reviewing a finished night run in the morning. Not for a single task done now.
---

# Night run

One skill, three modes. The **night file** (`docs/handover/YYYY-MM-DD-nocni-beh-<topic>.md`) is the single source of truth and is also the handover. Nothing depends on conversation memory.

## Pick the mode
When a night file exists, always `git fetch` and read the night file's state on the output branch: the one in the start or wake-up text, else `Výstupní větev` from `Pravidla noci` of the preparation-branch copy (the rules never change). That copy keeps the initial state and is stale.

**Last activity** is the later of `Poslední zápis` and `Poslední probuzení`; when both are empty, the last activity is the later of the commit that added the night file (made in preparation) and `Začátek nejdříve` (an empty or „hned“ `Začátek nejdříve` counts as that commit), so a night that never woke becomes interrupted three hours after it should have started. Before `Začátek nejdříve` a night is never interrupted: it is waiting.
0. The scheduled task's wake-up text, not a message from the user, names a night file that is `skončeno` → end at once without writing (a task the night could not disable). The same when there is no night file on the output branch (a broken setup). Never fall through to preparation without the user. A user asking about a finished night goes to 2.
1. A start or wake-up text names `honzapowers:nocni-beh` and a night file whose state is `běží` → **run**: read `${CLAUDE_SKILL_DIR}/beh.md`.
2. The night file is `skončeno`, or `běží` with the last activity older than three hours (an interrupted night), and the user asks for the result or starts the day → **morning**: read `${CLAUDE_SKILL_DIR}/rano.md`.
3. The user writes while the night file is `běží` with the last activity within three hours, or before `Začátek nejdříve` → the night is still running: tell the user „noc ještě běží“ with the last write and the next step from `Stav`. Do not prepare, never take the lock, change nothing.
4. Otherwise (the user wants to prepare night work) → **preparation**: read `${CLAUDE_SKILL_DIR}/priprava.md` and fill the night file from `${CLAUDE_SKILL_DIR}/sablona.md`.

The path in the start or wake-up text is the authority, not "the newest handover" from `session-start`. If no text names a path and the newest night file is `běží` but its last activity is older than three hours, treat it as an interrupted run: in morning mode record it as a risk; never resume the run yourself.

## Fixed night rules (run mode)
- The preparation's approval replaces the user's yes. Anything not in it is a gate.
- **Never wait for an answer.** Write the question with a default proposal; a task that depends on it is blocked. "The user wanted as much done as possible" never justifies deciding a question that belongs to the user.
- Proposals that would wait for the user (restart or `/clear`, a handover, the `handover` skill, the `session-start` hook note) are only recorded as questions; then continue. The `user-prompt-submit` context-threshold note needs nothing at night: the relay (`beh.md`) keeps the context small; without relay just continue. No handover file.
- An auto-handover wake-up text: reply one line, do nothing.
- A rejected action is a gate (permission, hook, server): never work around it. A push rejected for another reason than non-fast-forward ends the run (`beh.md`; a transport failure is retried first); a non-fast-forward rejection ends only this session; any other rejected action is recorded and stops only what needs it.
- G1 (new credential, destructive operation, production, push to a shared or default branch other than the output branch) stops only that task and the tasks that depend on it. Dependent tasks stay blocked even "locally" or "with mocks". Other tasks continue.
- After two failed fixes of the same error, write a question and take the next task. Count attempts in `Pokusy o opravu` in the state, never in memory (see `beh.md`).
- **stop-loss:** two blocked tasks in a row end the whole run. Count them in `Zablokované po sobě` (empty is 0; a done or `čeká na CI` task resets it). Count only tasks you started; a task blocked merely because it depends on a blocked task is skipped and does not count, so an independent task still runs.
- The diff may change only files named by the queued plans, the queued plan files themselves (ticks, `**Stav provedení:**`), plus the night file. Anything else is a gate.
- Fix a red CI caused by your own change; each attempt counts toward the two-attempt limit.
- In the night run, never create a scheduled task. Only fire the one from the preparation (`fire_trigger`) and disable it at the end.
- Never write project lessons (rules, skills, project criteria) at night. Collect lesson candidates in `Kandidáti na poznatek`, part of `Stav`.
- Night rules never change at night; only the state section `Stav` is rewritten. The single allowed write to `Pravidla noci` is the draft PR link, if consented.

User rules take precedence over this skill; this skill only interprets them for the night.

## Language
This file and the mode files are English. Write the night file, the morning summary and every output label in Czech.
