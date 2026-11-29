# Preparation (daytime, with the user)

Goal: everything the night needs is decided now, so nothing waits for a yes at night.

1. **Queue.** With the user pick the tasks and cut them into pieces of at most one hour. Each piece ends with a commit.
2. **Plans.** Every task has a plan in `docs/plans/` that passed `kontrola-planu`. A task without such a plan does not go into the night (or write and check the plan now, in daytime). Every queued task has its own verification command from its plan (L11); a plan without one keeps its task out of the night.
3. **Questions.** Ask all questions in one message, each with a default proposal. Write the answers into `Rozhodnutí přijatá předem`.
4. **Environment.**
   - Setup script for a fresh container (the night may run in a new one); if missing and the project needs installs, propose it.
   - Credentials (L6): a task that would need a new credential stays out of the night.
   - The scheduled-task tool is available (cloud only).
   - **Done gates:** ask the user which project commands must be green before a task counts as done (tests, lint, build). This skill knows none and prescribes none.
   - The night runs in permission mode auto. Do not try it for real now. If auto rejects a push, a scheduled task or a GitHub tool at night, that is a rejected action, i.e. a gate: a rejected scheduled task or GitHub tool stops only what needs it, a rejected push ends the run (see `beh.md`).
5. **Gates.** Ask one question covering all gates at once: preparation branch and base branch, push to the output branch, draft PR, the scheduled task, model and effort, the latest end time with time zone (`Konec nejpozději`), scope (the queue), prohibitions, phone notification, optional earliest start (for example the limit reset time). The answer is the consent that replaces yes at night. An unanswered gate is not allowed: defaults do not apply to gates. Without consent to push to the output branch and to the scheduled task the night does not start.
6. **Night file.** Fill it from the template, with `Výstupní větev` filled. The initial state is `běží` with an empty `Aktivní session`, `Poslední zápis` and `Poslední probuzení`. Commit it, then create the output branch from the preparation branch and push both. From now on the night file lives on the output branch; the night reads and writes it only there.
7. **Scheduled task** (cloud), only on the user's explicit sentence from step 5 or through their approval of the tool call:
   - fires every hour (the 70-minute lock and the three-hour staleness assume it: a stale lock is taken over at most about 130 minutes after the last write);
   - type "new session on every fire" (`create_new_session_on_fire`), model from step 5; effort cannot be set on a scheduled task, so say so when the user asked for one;
   - the wake-up text names `honzapowers:nocni-beh`, the night-file path, the preparation branch and the output branch;
   - write the task ID into `Pravidla noci` on the output branch, commit and push it there (never on the preparation branch, or two copies of the night file diverge).
8. **Trial fire.** Fire it once now (`fire_trigger`) while the user is here, and verify the new session has the repo and can push to the output branch: after `git fetch` the output branch shows a commit by the new session (the lock, or before the earliest start the wake-up record). This fire is also the start of the night; before the earliest start the session only records the check and ends. Wait up to 15 minutes; no such commit → the night does not start: disable the task, set the state to `skončeno` (reason „noc se nespustila“) on the output branch, commit and push, so a late session ends at once; tell the user what is missing and fix it together.
   - Fallback when the preparation may not create the task: a night session via `create_session` (from the preparation branch, `outcome_branch`, permission mode auto, model and effort from step 5) and a task into it (`persistent_session_id`), without relay. Write relay "no" (`Štafeta: ne`) into the night rules. Write its ID into `Pravidla noci` on the output branch too. It fires every hour too. Fire that task once too and verify the push the same way.
   - If that is refused too, print the wake-up text and the frequency for the user to create the task by hand on the web. Once it exists, find its ID (`list_triggers`), write it and write `Štafeta: ano` into `Pravidla noci`; if you cannot, leave `ID naplánované úlohy` empty and write `Štafeta: ne` (the night cannot fire or disable it; the morning makes disabling it the first decision). Either way commit and push them on the output branch.
   - Outside the cloud write `Štafeta: ne`, leave `ID naplánované úlohy` empty, commit and push them on the output branch, then print the start prompt to paste and stop.

If the draft PR is allowed, the night session opens it against the base branch on its first push and writes the link into the night rules.
