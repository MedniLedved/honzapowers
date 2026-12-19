# Closing order (no loop)
A handover written before the last change goes stale and starts another
round. Keep this order:
1. Checks and their fixes first: run the checks the project's CI runs,
   locally, before writing. Prefer merging through a pull request, so CI runs
   before the integration branch, not after.
2. Release steps (version bump, changelog), if any.
3. The handover last, in the same pull request, so it describes the final state.

- No stale facts: do not record the final commit SHA, the version number or
  the CI status of the result; write "the latest commit on the integration
  branch". Evidence of past steps (SKILL.md § 3.2) stays.
- Lessons and candidates for `AGENTS.md`, `CLAUDE.md` or a lessons file are
  only listed (SKILL.md § 3.7); do not edit those files while closing. The next session
  or a retro applies them, so the handover does not trigger another check.
- One round at most: if a check finds something after the handover is
  written, make one fix. Rewrite the handover only if an open item or the next
  step changed. What is not fixed quickly goes in as an open item; never start
  another round.

## Final message
End the final message with the ready sentence from SKILL.md § 3.5, alone in a
fenced code block (the app shows a copy button), after the path, branch and
commit line. Never only a pointer to the file ("see section 5").
In a project thread the ready sentence goes to the coordinator (SKILL.md § 4), and the message to the user needs no code block.
