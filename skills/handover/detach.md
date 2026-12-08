# Detach

Run after the handover file is written and, in a cloud session, pushed. Release only what this session itself started (find it in this conversation; when unsure, list with `list_triggers`):
- PR and CI watches: `unsubscribe_pr_activity` for every PR subscribed to, including the PR just created.
- Inbound webhooks: `unwatch_url` with the `trigger_id`.
- Scheduled tasks and reminders created here (`send_later`, `create_trigger`, `CronCreate`): `delete_trigger` or `CronDelete`; `ScheduleWakeup` with `stop: true`. A fired one-shot needs nothing.
- Background work: `TaskStop` for running tasks and monitors.
- Leave alone a wake-up that belongs to a running `nocni-beh` night, and anything this session did not start.
- Final message: add one line with what was released (PR numbers, count), or `nic k odhlášení`. List the released PR numbers under open items in the handover file (write it before detaching), so the next session can subscribe again if it needs to. If the user continues in this session, resubscribe on request.
