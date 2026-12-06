# Preparation (daytime, with the user)

Goal: everything the night needs is decided now, so nothing waits for a yes at night.

1. **Queue.** With the user pick the tasks and cut them into pieces of at most one hour. Each piece ends with a commit.
2. **Plans.** Every task has a plan in `docs/plans/` that passed `kontrola-planu`. A task without such a plan does not go into the night (or write and check the plan now, in daytime). Every queued task has its own verification command from its plan (L11); a plan without one keeps its task out of the night.
3. **Questions.** Ask all questions in one message, each with a default proposal. Write the answers into `Rozhodnutí přijatá předem`.
4. **Environment.**
   - Setup script for a fresh container (the night may run in a new one); if missing and the project needs installs, propose it.
   - Credentials (L6): a task that would need a new credential stays out of the night.
   - Note this session's environment name (`get_environment`, cloud only); the start guide names it.
   - **Done gates:** ask the user which project commands must be green before a task counts as done (tests, lint, build). This skill knows none and prescribes none.
   - The night runs in permission mode auto. Do not try it for real now. If auto rejects a push, a scheduled task or a GitHub tool at night, that is a rejected action, i.e. a gate: a rejected scheduled task or GitHub tool stops only what needs it, a rejected push ends the run (see `beh.md`).
5. **Gates.** Ask one question covering all gates at once: preparation branch and base branch, push to the output branch, draft PR, the scheduled task, model and effort, the latest end time with time zone (`Konec nejpozději`), scope (the queue), prohibitions, phone notification, optional earliest start (for example the limit reset time). The answer is the consent that replaces yes at night. An unanswered gate is not allowed: defaults do not apply to gates. Without consent to push to the output branch and to the scheduled task the night does not start.
6. **Night file.** Fill it from the template, with `Výstupní větev` filled. The initial state is `běží` with an empty `Aktivní session`, `Poslední zápis` and `Poslední probuzení`, `Další krok` the first task „nezačato“, `Pokusy o opravu` empty and `Zablokované po sobě` 0. Commit it, then create the output branch from the preparation branch and push both. From now on the night file lives on the output branch; the night reads and writes it only there.
7. **Start guide.** The preparation creates no scheduled task and no session: a session made by a tool gets none of the user's plugins, so this skill would be missing there. There is no task ID yet: leave `ID naplánované úlohy` empty, the night fills it at the start. Print `navod-spusteni.md` (next to this file) filled in, in Czech, with the start text in a code block, and tell the user to paste it as the very first message of a new session they open themselves, with the same repository and environment.
8. **After the start.** Optional: when the user comes back, `git fetch` and read the night file on the output branch. A lock (`Aktivní session`) and a task ID mean the night runs; otherwise say what is missing, from the night session's answer.
   - Outside the cloud: the same guide, a new local session; the night runs without a wake-up task until the usage limit stops it.

If the draft PR is allowed, the night session opens it against the base branch on its first push and writes the link into the night rules.
