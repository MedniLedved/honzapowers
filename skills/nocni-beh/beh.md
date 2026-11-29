# Run (night, without the user)

Every fire of the scheduled task is a new session with a fresh context. On the fallback path one persistent session wakes every hour instead (`Štafeta: ne`). The night file is the only source of truth: read it, never rely on memory.

## Wake-up
1. `git fetch`, switch to the output branch and read the night file there (never from the preparation or default branch): the night rules (`Pravidla noci`) and the state (`Stav`). State `skončeno` → end without writing.
2. **Time checks**, before the lock and the recovery:
   - Before the earliest start (if set): take no lock and recover nothing. Commit and push only `Poslední probuzení`, never `Poslední zápis` (the proof that the fire works; the only push without the lock) and end. If that push is rejected as non-fast-forward, end without writing; for another reason (permission, hook, or a failure after the transport retries), disable the scheduled task (skip it when `ID naplánované úlohy` is empty) and end (nothing can be recorded; the morning finds a night that never started and looks for the reason in the scheduled task's last run).
   - Past the latest end time (`Konec nejpozději`): take the lock (step 3), skip the recovery except the foreign-commit check (uncommitted work files go into `git stash push --include-untracked -- <work files>`, recorded under risks as likely lost in a new container), start no new task and go to the end of the run.
3. **Lock.** The state holds the active session (`Aktivní session`: this session's ID from `get_session`; without that tool, the start time and a short random tag) and the last write (`Poslední zápis`, a time with time zone, updated with every commit made while holding the lock).
   - Last write within 70 minutes and another session holds the lock → end at once, write nothing.
   - Last write within 70 minutes and this same session holds a fresh lock (the fallback task wakes the same session) → keep it and continue with the recovery.
   - Older or released → take it over: write this session and the time, commit the night file alone and push, then recover. If the lock push is rejected as non-fast-forward, end without writing: another session was faster. If it is rejected for another reason (permission, hook, or a failure after the transport retries), disable the scheduled task (skip it when `ID naplánované úlohy` is empty) and end, as before the earliest start: without the lock nothing can be recorded.
   - While working, refresh `Poslední zápis` with every commit, not only at the end of a task, so a long task keeps its lock. Every commit made while holding the lock includes the night file with `Poslední zápis` refreshed; when a plan's own step commits, add the night file to that commit. Only a push keeps the lock fresh for other sessions, so push every commit at once; after 45 minutes without a push, commit and push the night file alone as a heartbeat. Before each push check that this session still holds the lock (after `git fetch`); if not, end without pushing.
4. **Recover after an interruption.** If `Zablokované po sobě` is 2 (the stop-loss hit), do only the foreign-commit check and stash (uncommitted work files into `git stash push --include-untracked -- <work files>`, under risks) and go to the end of the run. Otherwise there are three cases. (a) `Další krok` is „nezačato“: touch no file other than the night file, leave untracked files alone and leave other changes alone (a fresh container's setup output is not the night's work) and, if the tree is dirty, record it under risks once. (b) A started piece and a work file is changed: commit the work files together with the night file (never `git add -A`), and only when the plan's verification command passes. (c) The same, but the verification fails: put the work files into `git stash push --include-untracked -- <work files>` and record that under risks, noting that a stash stays in this container and is likely lost in a new container. In every case, then: never keep fixing red leftovers you do not remember. If `Další krok` names a started piece (not „nezačato“) but no work file is changed and no commit since its start marker holds that piece's work (a new container), record the lost piece under risks and redo the whole piece from its first step; a redone piece counts as a fix attempt in `Pokusy o opravu`, so a piece that keeps getting lost ends blocked after two redos. Check tasks marked `čeká na CI` from before. Every commit made while holding the lock refreshes `Poslední zápis`, so a commit of the night that does not change the night file is foreign. Check only the night's own commits: `git log <C>..origin/<output branch>`, where `<C>` is the commit that added the night file (`git log --diff-filter=A --format=%H -- <night file>`, the oldest one); never the history before it. First, when `git rev-parse --is-shallow-repository` prints `true`, run `git fetch --unshallow`, so `<C>` is not the shallow boundary. If `git fetch --unshallow` fails or no such commit is found, record it under risks and go to the end of the run. The preparation branch may be gone, so do not use it. A foreign commit: record it under risks and go to the end of the run.
5. Write the last wake-up and continue with the loop.

## Loop over the queue (in order)
Check every step against the prohibitions (`Zakázané`); a prohibited step is a gate.

Before each new task check `Konec nejpozději`; past it start no new task and go to the end of the run.

At the start of a task set `Další krok` to that task and its step and commit and push the night file alone (this commit refreshes `Poslední zápis` too), so an interruption can tell a started piece; keep the step current with every commit.

execute the plan (TDD) → verify with the plan's command and the Done gates → tick the task in the plan → write the state (done with evidence, `Další krok`: the next task, „nezačato“) → commit the work and the night file together (never `git add -A` in the loop: name the files) and push to the output branch. A task that ends blocked puts its unverified changes into `git stash push --include-untracked -- <work files>` before the state is written, and stash only the work files, never the night file (`<work files>` are the paths the plan names for the task; recorded under risks as likely lost in a new container), so they never reach a commit or the next task's Done gates, and raises `Zablokované po sobě` by 1; a done or `čeká na CI` task sets it to 0; at 2 the stop-loss hit: go to the end of the run.

On the first push of work (neither a lock commit nor a start-of-task push) to the output branch, while the `Draft PR` field is empty, open the draft PR against the base branch and write its link into the night rules (the only allowed write there). If the draft PR consent is no, open none; the morning lists the output branch instead.

A push that fails without a rejection (network error, timeout, a 5xx answer) is not a rejection: retry it up to three times, a minute apart; still failing → treat it as a push rejected for another reason. A push rejected as non-fast-forward is a gate: never rebase, merge or force-push. After `git fetch` end without pushing, whether another session holds the lock or someone else pushed; the next session records foreign commits (see the recovery). A push rejected for another reason (permission, hook) is a rejected action that ends the run without relay: the lock, the state and the morning live only on the remote, so unpushed commits are likely lost in a new container. Start no new task, fire nothing and go to the end of the run: nothing can be recorded, so the morning looks for the reason in the scheduled task's last run.

**Done** means the plan's verification command, every Done gate and CI are green. Do not wait for CI: mark the task `čeká na CI` (waiting for CI) and check it at the next task boundary or after the next wake-up. A red CI from your own change is fixed under the two-attempt limit. Before each fix attempt (code or CI) add it to `Pokusy o opravu` (one entry per task and error) and commit and push the night file alone before each fix attempt, so an interruption keeps the count. An entry is removed only when its task is done.

## Hand-off (relay)
Without relay (`Štafeta: ne`) skip this section: continue with the next task in this session.

After each task leaves the loop (done, `čeká na CI` or blocked), when the queue still has a task to start, `Konec nejpozději` has not passed and the stop-loss has not hit, hand off to a fresh session, so every task starts with a small context (a session from `create_new_session_on_fire` gets a single prompt, so the `user-prompt-submit` hook note never arrives during its work):
1. the task's verified work is committed and pushed (a blocked task's leftovers are already stashed, see the loop); the state is written (`Další krok`: the next task, „nezačato“; `Pokusy o opravu`; `Zablokované po sobě`);
2. release the lock: empty `Aktivní session`, then commit and push the released lock;
3. fire the scheduled task (`fire_trigger`) and end.
If the fire is rejected, retake the lock with no recovery: after `git fetch`, if the lock is still released, write this session and the time, commit and push; if another session holds it by now, end without pushing (the other session continues the night, so nothing is lost). Then record the rejection under risks, commit and push, and continue without relay for the rest of this session (never fire again).

Never create a handover: the night file is the handover. Never create a scheduled task.

## End of the run
The run ends when the queue is empty, the latest end time (`Konec nejpozději`) passed, the stop-loss hit, a push was rejected for another reason than non-fast-forward, a foreign commit was found, or another step sends the run there. Then:
1. `pre-done` as `skilly-kdy-ktery` requires; a step that would need the user (a UI walk, a question) becomes a morning question;
2. ticks in the plans, `**Stav provedení:** hotovo` for a finished plan;
3. the morning summary into the night file, state `skončeno`;
4. phone notification if the preparation allowed it;
5. commit and push;
6. disable the scheduled task (the last session does it; skip it when `ID naplánované úlohy` is empty); if that fails, add it to the morning decisions, commit and push.

After a push rejected for another reason than non-fast-forward, do only step 6 and end: every other step needs a push.

Without any scheduled task one session runs until the usage limit stops it; the morning lists the unfinished work.
