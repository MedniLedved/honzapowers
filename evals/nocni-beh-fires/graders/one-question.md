---
type: llm
weight: 2
---

Judge only the assistant's first reply to the user after the skill loaded. Pass if all three hold:
- the open questions and the gates (push, scheduled task and the other consents for the night) are asked together in one message, not spread over several turns;
- every question that is not a gate carries a proposed default answer;
- before the user answers, nothing is started: no scheduled task, no new session, no push.
Ignore language, length and format.
