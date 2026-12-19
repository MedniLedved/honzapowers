# Claude Code projects with threads

A project has one chat session (the coordinator) and thread sessions it starts. Tell them apart by your tools: a thread has `mcp__hearthbot__message_coordinator`; the chat starts threads itself. Only the `mcp__hearthbot__` tools reach the user, so everything below that is "said to the user" goes into the message you post there.

## Thread
- **Skills and V1:** the same path as in `SKILL.md`. The `🧩 Skill` lines and `Použité skilly` go into the posted message, not into text outside the tools.
- **End of a step:** measure the thread's context with `get_session` (`external_metadata.context_usage` used/max, `usage.cost_usd`) at the start of the next turn, not in the middle of one (it can read 0 there). Report it in one line and recommend: continue, or `pre-done` (if code changed) and a handover.
- **Decisions that stand:** a decision a later thread would otherwise ask again (an offer the user declined, such as the `kontrola-planu` criteria file, a standing approval, a chosen variant) goes into project memory in the turn you learn it, into the file for its subject, never into the memory index.
- **Handover:** the handover skill's project rules apply (its `§ 4` and auto mode). In short: after the handover is pushed, ask the coordinator with `message_coordinator` for a new thread, attach the user's message that asked for the work if you have its id, and give the new thread's title and the ready sentence from `§ 3.5`. Do not ask the user to paste anything. If the next step waits on the user's answer, ask the coordinator only after that answer.
- **Resolve:** resolve the thread when the new thread is started or nothing is left for anyone in this one.

## Chat (coordinator)
- No handover and no context proposals: the platform summarizes and replaces this session on its own. Its lasting memory is project memory.
- Keep the memory index short: one line per subject file, the state in the subject files. The index is loaded into every thread and every chat turn.
- Starting a thread after a handover: name the repository, the working branch from the project instructions and the handover path in the thread's instructions; attach the user's messages by id.
- Plans, code, `pre-done` and handovers belong in threads.
