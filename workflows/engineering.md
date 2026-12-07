# Engineering workflow

This workflow is runtime-independent. The OpenCode coordinator implements it with the built-in `subagent` tool and the specialist agents in `opencode/agents/`.

## 1. Classify the work

Use the smallest process that gives reliable results.

- **Small:** one file or a clear, isolated fix. One specialist, focused verification; skip formal planning and extra reviewers unless risk warrants them.
- **Medium:** several related files or a feature. Brief discovery, one implementation owner per write scope, and an independent review.
- **Large or sensitive:** cross-module changes, architecture, authentication, data migrations, infrastructure, secrets, concurrency, or production risk. Parallel discovery, architecture input, bounded implementation, independent review, and security checks as applicable.

Do not create process artifacts for trivial work.

## 2. Establish facts and scope

Read relevant project instructions and inspect the actual code before deciding. Record the objective, constraints, acceptance criteria, affected paths, and exact verification. Separate observed facts from assumptions and proposals.

Use the built-in `explore` agent for read-only repository discovery. Use current official documentation for version-sensitive APIs and configuration. If evidence is unavailable, state what is unknown rather than filling gaps.

## 3. Delegate and parallelize

Delegate only work that benefits from a separate context or independent expertise.

- Launch independent research tasks concurrently, in the same turn, rather than waiting for one before starting the next.
- Parallelize implementation only when write scopes are disjoint and tasks have no dependency on each other's output.
- Give each task one owner, a precise scope, acceptance criteria, and expected evidence.
- Keep normal fan-out to two or three agents. Add more only when work is genuinely independent.
- Use specialist agents for architecture, implementation, bug repair, review, security, documentation, foundation, performance, and UI/UX.
- Specialists do not delegate further. The coordinator owns decomposition and integration.
- Do not dispatch multiple agents to edit the same file or shared package concurrently.

OpenCode subagents run in the background. Track each returned session ID, continue useful independent work, and collect each required result before integration.

## Subagent model routing

Nemotron use is opt-in separately for each new project. At the start of a new project, ask the user whether `opencode/nemotron-3.5-lightning-free` may be used for subagent sessions in that project. Until explicit approval, omit the V2 per-call `model` override so every child inherits the parent session model. Do not carry approval to another project. If the user declines or consent cannot be obtained, continue using parent-model inheritance.

After project-level approval, the coordinator may request Nemotron through the V2 per-call model override. Agent definitions intentionally omit a frontmatter `model` so a fresh child call without that override inherits the current parent-session model. If the preferred model is unavailable or reaches a rate/usage limit, retry the task once in a fresh child session without the `model` override and without a `sessionID`. Do not retry unrelated errors or loop. For secrets, personal/regulated data, or confidential material not cleared for third-party processing, skip the preferred model and inherit the parent model from the start, even when project-level approval exists.

## 4. Implement with evidence

Use the smallest change that satisfies acceptance criteria. Follow existing project conventions and avoid unrelated refactors, speculative abstractions, and unnecessary dependencies.

Do not invent APIs, files, configuration keys, test results, or runtime behavior. For codebase claims, include a real `path:line` reference when practical. For external claims, use current primary documentation. Label estimates and assumptions.

## 5. Review and verify

Use an independent reviewer for medium and larger changes. Add architecture, security, performance, or UI/UX review only when the change warrants it.

Run the narrowest relevant check first, then project validation commands. Record exact commands and actual results. A check that was not run is **not verified**. Never weaken or remove a test to make a change pass.

Fix failures caused by the current task. Record unrelated pre-existing failures separately; do not expand scope silently.

## 6. Integrate and recover

The coordinator owns integration and final reporting. Confirm the diff, acceptance criteria, tests, review findings, and remaining risks. Commit completed work locally when the user asked for implementation. Do not push unless the user explicitly requests a push for that task.

For multi-step work, keep a small task ledger under `.agents/ledger.yaml`. Add a handoff under `.agents/handoffs/` only when work spans sessions or may need recovery. A useful handoff records:

- Objective, acceptance criteria, branch, and base commit.
- Completed work and changed paths.
- Verification performed and actual outcomes.
- Remaining work, blockers, and active ownership.
- The exact next action.

Do not create duplicate reports or process files when a concise task summary is sufficient.
