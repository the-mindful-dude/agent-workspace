---
description: Coordinate a scoped engineering task using the specialist agents
agent: coordinator
subagent: false
---

Objective:

$ARGUMENTS

If the objective is empty, ask one concise question about the required outcome and scope, then stop.

Otherwise:
1. Read the shared OpenCode instructions and the relevant project instructions.
2. Classify the task as small, medium, or large/sensitive.
3. Delegate only where it improves speed or quality.
4. Launch independent discovery or implementation tasks in parallel when their scopes do not overlap.
5. Give every mutating agent a precise, disjoint write scope and observable acceptance criteria.
6. Integrate results, inspect the actual diff, and run relevant verification.
7. Report what changed, what was actually verified, unresolved risks, and the next safe action.

Do not ask for approval for routine tool use. Do not fabricate evidence or push unless the user explicitly asks for a push.
