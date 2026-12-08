# Detach

Run after the handover file is written and, in a cloud session, pushed. Release only what is bound to this session and started by it (find it in this conversation; when unsure, list with `list_triggers`). Before releasing anything that a fresh session would need, note it in the handover file (write the file first): name, schedule or command, id, and how to recreate or rerun it.
- PR and CI watches: `unsubscribe_pr_activity` for every PR subscribed to, including the PR just created. List the PR numbers under open items.
- Inbound webhooks: `unwatch_url` with the `trigger_id`.
- Scheduled tasks and reminders that fire into this session (`send_later`, `create_trigger` without `create_new_session_on_fire`, `CronCreate`): recurring ones are disabled (`update_trigger` with `enabled=false`, or `CronDelete`), never deleted; a fired one-shot needs nothing. `ScheduleWakeup` with `stop: true`.
- Never touch a scheduled task that starts a new session on each fire (a user's recurring task, a `nocni-beh` night) or anything this session did not start.
- Background work: write the command and state of each running task or monitor into the handover first, then `TaskStop`. A result still needed is read before stopping, or the task is recorded as rerun-needed.
- Final message: add one line with what was released (PR numbers, count), or `nic k odhlášení`. If the user continues in this session, resubscribe on request.
