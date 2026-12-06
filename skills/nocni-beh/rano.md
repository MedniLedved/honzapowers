# Morning (with the user)

1. `git fetch`. Read the night file on the output branch (`Výstupní větev`); the copy on the preparation branch is stale (it keeps the initial state). Check the draft PR and CI with the GitHub tools.
2. An interrupted night (state `běží`, last activity older than three hours, see `SKILL.md`): disable the scheduled task (`ID naplánované úlohy`) first, so a later fire cannot resume the night (skip it when `ID naplánované úlohy` is empty), then set the state to `skončeno` with the reason „přerušená noc“ (or „noc se nespustila“ when `Poslední zápis` is empty: the night never did any work, it at most woke before `Začátek nejdříve`; a likely cause is that the user never pasted the start text, then no task exists), commit and push on the output branch. For a night interrupted or never started, look for the reason in the scheduled task's last run (`list_triggers`, when a task ID exists). Record the interruption under risks and list the unfinished work. If disabling fails or is rejected, it joins the decisions in the order of step 3.
3. Write the morning summary in Czech: three sentences, a table done / in progress / blocked, and numbered decisions ordered by urgency, each with a default proposal. Decisions start with a scheduled task the night could not disable, then tasks marked `čeká na CI` (by the current CI).
4. Present the lesson candidates (`Kandidáti na poznatek`) for approval. Write an approved one only where the project's rules put it; write nothing without an explicit yes.
5. Write the user's answers into the plans and into the night file as closed, on the output branch.
6. After the summary propose that follow-up work goes into a new session or the next night. Merging and the next night are normal work outside this skill.

No new handover and no entry in `docs/retro/` besides the night file.
