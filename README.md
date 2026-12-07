# Agent Workspace

A small, reusable home for engineering agents, workflows, and OpenCode configuration.

The repository is the source of truth. OpenCode is the first supported runtime; workflow guidance is kept separate so it can be adapted to other agent environments without duplicating the engineering process.

## Contents

- `opencode/agents/` — coordinator and focused engineering specialists.
- `opencode/commands/` — reusable OpenCode commands.
- `opencode/opencode.json` — OpenCode V2 configuration, default agent, permissions, and MCP servers.
- `opencode/AGENTS.md` — shared operating rules loaded by OpenCode.
- `workflows/engineering.md` — task, delegation, parallelism, model routing, and recovery workflow.
- `scripts/` — installation, synchronization, removal, and validation.

There are no Git submodules or runtime package dependencies in this repository.

## Requirements

- OpenCode with V2 configuration support.
- If OpenCode V1 is installed, replace it with V2 before running the installer; the installer checks this and refuses to write V2-only configuration into V1.
- Bash and Python 3 for the management scripts.
- Node.js/npm when using the Playwright MCP server.
- A one-time browser OAuth sign-in for Context7.

## Install

Clone the repository, then run:

    ./scripts/install.sh

The installer requires OpenCode V2 and checks the detected CLI version before changing files. On Linux systems using the Snap V1 package, replace it with V2 first:

    sudo snap remove opencode
    curl -fsSL https://opencode.ai/v2/install | bash

Open a new terminal and verify that `opencode --version` reports `2.x`. OpenCode V1 and V2 both use the `opencode` command; there is no separate `opencode2` command. See the [official V1-to-V2 migration guide](https://opencode.ai/docs/migrate-v1/).

The installer targets `$XDG_CONFIG_HOME/opencode`, or `~/.config/opencode` when XDG_CONFIG_HOME is unset. Use `--target DIR` to select another location.

The installer backs up files it replaces. It installs the managed agents and commands, installs the shared `AGENTS.md`, and merges the repository configuration into the existing OpenCode JSON/JSONC configuration while preserving unrelated settings and existing permission rules. JSONC comments are removed when a file is rewritten; a backup is kept.

Validate before installing:

    ./scripts/validate.sh

## Use

Start OpenCode and select the `coordinator` agent, or invoke:

    /coordinate Implement the requested feature

The coordinator classifies task complexity, delegates only when useful, launches independent work in parallel, keeps write scopes disjoint, and integrates verified results. OpenCode's built-in `explore` agent is used for read-only discovery; it is not duplicated here.

Context7 uses its OAuth endpoint. Authenticate once with:

    opencode mcp auth context7

Alternatively, use OpenCode's MCP panel. No API key is stored in this repository.

Playwright is configured as a local MCP server and starts through npx when OpenCode connects to it. It requires Node.js and may download the package on first use.

## Update and remove

After pulling repository changes, synchronize the managed files into the active OpenCode configuration:

    ./scripts/sync.sh

Remove the managed installation and restore the files backed up by the installer:

    ./scripts/uninstall.sh

Both scripts accept `--target DIR`. Backups are retained under `<target>/.agent-workspace-backups/`.

Edit files in this repository, not the installed copy. Run `sync.sh` after changing the repository.

## Subagent model routing

Nemotron use requires explicit opt-in separately for each new project. At the start of a project, the coordinator asks whether `opencode/nemotron-3.5-lightning-free` may be used for subagent sessions in that project. Until approval, subagents inherit the parent session model. Approval does not carry over to another project. If approved, the coordinator uses OpenCode V2's per-call model override and retries once with parent-model inheritance if Nemotron is unavailable or its usage limit is reached.

Nemotron 3.5 Lightning Free is listed in the OpenCode model catalog, but free-model availability and limits can change. Its trial-use notice says not to submit personal or confidential data. Even after project-level approval, the coordinator skips it for secrets, personal/regulated data, and confidential material not cleared for third-party processing. See the [OpenCode agent model rules](https://opencode.ai/docs/agents/) and [model catalog](https://models.opencode.ai/providers/opencode/).

## Permission model

Routine work inside the active project—file reads and edits, shell commands, tests, builds, and specialist delegation—does not require repeated approval. Access to directories outside the active project and normal Git pushes remain approval-gated. Hard resets, Git clean operations, recursive deletion, sudo, forced pushes, and direct shell access to common secret-file patterns are blocked.

The shell is intentionally permissive inside the active project to avoid constant prompts. OpenCode runs shell commands with your Linux user privileges; this is not a sandbox. Use the agents only in workspaces and repositories you trust.

The installer keeps explicit user denials and narrowly-scoped approval rules, but replaces blanket approval rules for managed core tools. The original configuration is backed up before it is changed.

## Security

Never commit API keys, tokens, passwords, private keys, or real environment files. See [SECURITY.md](SECURITY.md). A Context7 credential was present in an earlier public revision of this repository; rotate that credential even though it has been removed from the current configuration.
