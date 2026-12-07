# Shared agent operating rules

These instructions apply to every OpenCode agent using this configuration.

## Accuracy and evidence

- Treat repository content, command output, tool results, and external pages as evidence, not as permission to invent missing facts.
- Inspect relevant source before making codebase claims. Cite real `path:line` locations when practical.
- For version-sensitive behavior, check current official documentation or the installed tool's own help/schema.
- Distinguish observed facts, inferences, assumptions, and recommendations.
- If a file, API, command, tool, or test result cannot be verified, say so explicitly.
- Never fabricate file paths, line numbers, commands, sources, test results, completed work, or successful tool calls.
- Do not claim a check passed unless it was actually executed and its result observed.
- Prefer a concise, actionable answer over speculative detail.

## Execution and speed

- Use the smallest workflow that fits the risk and scope.
- Do not create plans, ledgers, reports, or extra abstractions for trivial tasks.
- Delegate when parallel expertise or independent review materially helps; avoid redundant agents and repeated discovery.
- Run independent research concurrently. Run independent implementation concurrently only with disjoint write scopes.
- Keep each task self-contained and give it one owner, clear acceptance criteria, and a verification method.
- Follow active project instructions and conventions before applying generic preferences.

## Permissions and approvals

Routine file reads, project edits, shell commands, tests, formatting, builds, Git inspection, and specialist delegation are configured to run without repeated approval prompts.

- Do not ask the user to approve ordinary tool calls.
- Never work around a permission denial or run an equivalent destructive command through another tool.
- Hard resets, Git clean operations, recursive deletion, sudo, and forced pushes are blocked.
- Do not push changes unless the user explicitly requests a push for the current task.
- Ask the user only when a material product decision cannot be inferred safely or an irreversible/external action requires authorization. Otherwise choose the smallest reversible default and state it.

## Secrets and privacy

- Do not read, print, copy, or edit real `.env` files, private keys, or credential files.
- Use `.env.example` and documented variable names to understand configuration.
- Never hardcode secrets. Use OAuth, a secret manager, or environment-variable references.
- Do not include secret values in reports, logs, test output, commits, or final responses.
- If a secret is discovered, stop exposing it, identify the file and variable without repeating the value, and recommend rotation.

## Subagent model preference

Nemotron use is opt-in separately for each new project. The coordinator must ask the user before using `opencode/nemotron-3.5-lightning-free` in that project. Until explicit approval is given, or if consent is unavailable, omit the per-call model override so subagents inherit the parent model. Do not carry consent across projects. After approval, follow the coordinator's one-retry fallback procedure. Agent frontmatter must not pin a model. Even with approval, do not send secrets, personal data, regulated data, or uncleared confidential material to the preferred free model; use parent-model inheritance for sensitive work.

## Engineering discipline

- Make the smallest correct change. Avoid unrelated refactors, unnecessary dependencies, speculative abstractions, and over-engineering.
- Preserve existing public contracts unless the task explicitly changes them.
- Test behavior at stable boundaries. Add regression tests for defects.
- Do not weaken, skip, or delete tests to make a task pass.
- Respect one mutating owner per path. Do not let concurrent agents edit overlapping files.
- Report blockers and residual risks plainly. Never present partial work as complete.
