# Auto mode

The user is away and the prompt cache is about to expire. This overrides § 0 and § 4 of the skill; everything else applies unchanged.

- Ask nothing and run no `pre-done`. Code changed since the last `pre-done` (or none ran) is recorded as **unfinished, pre-done pending**, never as done.
- Schedule nothing (no `send_later`, no scheduled task).
- First line of the file: `Automatický handover v nečinnosti`.
- Cloud: commit and push the handover file alone, but only to the working branch or the session-assigned branch. On `main`, a shared or another person's branch (G1) write the file without committing and end the last line with `push čeká na souhlas`.
- Locally: write the file, do not commit; the last line contains the question whether to commit the handover.
- Detach (§ 5) applies unchanged and runs last, after the push (or after writing the file when no push is allowed). The waking text of this wake-up is a one-shot and needs no deletion.
- Final message to the user (Czech): the line `Automatický handover před vypršením cache: <path>.`, then the ready sentence from § 3.5 alone in a fenced code block (copy button), never only a pointer to the file. Mention any unusual push (merge, conflict) after the block. Add the detach line (§ 5).
- Project thread (the session has `mcp__hearthbot__message_coordinator`): do not call `message_coordinator` (it would wake the coordinator while the user is away, and the new thread would idle until its cache expires). Instead append one line to project memory, in the file for this work: `čeká na spuštění: <new thread title>, <handover path>`. Post the final message with the thread's message tool: the handover line, then `Až se vrátíš, napiš do projektového chatu „pokračuj“.` instead of the code block. Then resolve the thread.
