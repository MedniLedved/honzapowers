# Run (night, without the user)

Every fire of the scheduled task is a new session with a fresh context. The night file is the only source of truth: read it, never rely on memory.

## Wake-up
1. `git fetch`, switch to the output branch and read the night file there (never from the preparation or default branch): the night rules (`Pravidla noci`) and the state (`Stav`). State `skončeno` → end without writing.
2. **Time checks**, before the lock and the recovery:
   - Before the earliest start (if set): take no lock and recover nothing. Commit and push only `Poslední probuzení` (the proof that the fire works; the only push without the lock) and end; if that push is rejected, end without writing.
   - Past the latest end time (`Konec nejpozději`): take the lock (step 3), skip the recovery (uncommitted changes go into `git stash`, recorded under risks), start no new task and go to the end of the run.
3. **Lock.** The state holds the active session (`Aktivní session`: this session's ID from `get_session`; without that tool, the start time and a short random tag) and the last write (`Poslední zápis`, a time with time zone, updated with every commit of the night).
   - Last write within 70 minutes and another session holds the lock → end at once, write nothing.
   - Last write within 70 minutes and this same session holds a fresh lock (the fallback task wakes the same session) → keep it and continue with the recovery.
   - Older or released → take it over: write this session and the time, commit and push, then recover. If the lock push is rejected, end without writing: another session was faster.
   - While working, refresh `Poslední zápis` with every commit, not only at the end of a task, so a long task keeps its lock. Before each push check that this session still holds the lock (after `git fetch`); if not, end without pushing.
4. **Recover after an interruption.** Commit uncommitted changes only when the plan's verification command passes. Otherwise put them into `git stash` and record that under risks, noting that a stash stays in this container and is likely lost in a new container. Never keep fixing red leftovers you do not remember. If the state names a piece in progress but the tree is clean and no commit holds it (a new container), record the lost piece under risks and redo it from the plan. Check tasks marked `čeká na CI` from before. Every commit of the night refreshes `Poslední zápis`, so a commit of the night that does not change the night file is foreign. Check only the night's own commits: `git log <C>..origin/<output branch>`, where `<C>` is the commit that added the night file (`git log --diff-filter=A --format=%H -- <night file>`, the oldest one); never the history before it. The preparation branch may be gone, so do not use it. A foreign commit: record it under risks and go to the end of the run.
5. Write the last wake-up and continue with the loop.

## Loop over the queue (in order)
Check every step against the prohibitions (`Zakázané`); a prohibited step is a gate.

Before each new task check `Konec nejpozději`; past it start no new task and go to the end of the run.

execute the plan (TDD) → verify with the plan's command and the Done gates → tick the task in the plan → commit and push to the output branch → write the state (done with evidence, next step).

On the first push of work (not a lock commit) to the output branch open the draft PR against the base branch and write its link into the night rules (the only allowed write there). If the draft PR consent is no, open none; the morning lists the output branch instead.

A push rejected as non-fast-forward is a gate: never rebase, merge or force-push. After `git fetch` end without pushing, whether another session holds the lock or someone else pushed; the next session records foreign commits (see the recovery). A push rejected for another reason (permission, hook) is a rejected action that ends the run without relay: the lock, the state and the morning live only on the remote, so unpushed commits are likely lost in a new container. Start no new task, fire nothing, record the rejection under risks in the night file and go to the end of the run (disabling the scheduled task still applies; its final push may fail too).

**Done** means the plan's verification command, every Done gate and CI are green. Do not wait for CI: mark the task `čeká na CI` (waiting for CI) and check it at the next task boundary or after the next wake-up. A red CI from your own change is fixed under the two-attempt limit.

## Hand-off (relay)
The `user-prompt-submit` hook note about the context threshold is, at night, the signal to hand off, not a handover proposal and not an order to stop:
1. finish the current piece; commit and push;
2. write the state (next step);
3. release the lock;
4. fire the scheduled task (`fire_trigger`) and end.
If the fire is rejected, record it under risks; the next hourly fire continues. Without relay (`Štafeta: ne`) only record the note as a question and go on.

Never create a handover: the night file is the handover. Never create a scheduled task.

## End of the run
The run ends when the queue is empty, the latest end time (`Konec nejpozději`) passed, or the stop-loss hit. Then:
1. `pre-done` as `skilly-kdy-ktery` requires (not a personal trial rule); a step that would need the user (a UI walk, a question) becomes a morning question;
2. ticks in the plans, `**Stav provedení:** hotovo` for a finished plan;
3. the morning summary into the night file, state `skončeno`;
4. phone notification if the preparation allowed it;
5. disable the scheduled task (the last session does it); if that fails, add it to the morning decisions;
6. commit and push.

Without any scheduled task one session runs until the limit resets; the morning lists the unfinished work.
