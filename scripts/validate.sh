#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

python3 - "$ROOT_DIR" <<'PY'
import json
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
config_path = root / "opencode" / "opencode.json"
errors = []

try:
    config_text = config_path.read_text(encoding="utf-8")
    config = json.loads(config_text)
except Exception as exc:
    errors.append(f"Invalid OpenCode JSON: {exc}")
    config_text = ""
    config = {}

if config.get("default_agent") != "coordinator":
    errors.append("default_agent must be coordinator")
if config.get("experimental", {}).get("subagent_depth", 0) < 2:
    errors.append("experimental.subagent_depth must be at least 2")
if config.get("mcp", {}).get("servers", {}).get("context7", {}).get("url") != "https://mcp.context7.com/mcp":
    errors.append("Context7 must use the OAuth endpoint")
if "permission" in config:
    errors.append("Deprecated V1 permission configuration remains")
if config.get("mcp", {}).get("servers", {}).get("context7", {}).get("headers"):
    errors.append("Context7 must not contain hard-coded headers or credentials")

agents_dir = root / "opencode" / "agents"
agent_files = sorted(agents_dir.glob("*.md"))
if not agent_files:
    errors.append("No agent definitions found")

secret_patterns = [
    r"ctx7sk-[A-Za-z0-9_-]{12,}",
    r"gh[pousr]_[A-Za-z0-9]{20,}",
    r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----",
]

for path in agent_files:
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n") or "\n---\n" not in text[4:]:
        errors.append(f"{path.relative_to(root)}: missing YAML frontmatter")
        continue
    frontmatter = text.split("\n---\n", 1)[0]
    if not re.search(r"(?m)^description:\s*.+$", frontmatter):
        errors.append(f"{path.relative_to(root)}: missing description")
    if not re.search(r"(?m)^mode:\s*(all|subagent|primary)\s*$", frontmatter):
        errors.append(f"{path.relative_to(root)}: invalid or missing mode")
    if not re.search(r"(?m)^permissions:\s*$", frontmatter):
        errors.append(f"{path.relative_to(root)}: V2 permissions list is missing")
    if re.search(r"(?m)^(permission|bash|task):", frontmatter):
        errors.append(f"{path.relative_to(root)}: V1 permission/task fields remain")
    if path.name != "coordinator.md" and re.search(r"(?m)^model:", frontmatter):
        errors.append(f"{path.relative_to(root)}: subagents must not pin a model; coordinator applies a per-call preference with parent-model fallback")
# Scan repository text files, not just agent prompts and runtime configuration.
text_suffixes = {".md", ".mdx", ".json", ".jsonc", ".sh", ".yaml", ".yml", ".toml", ".txt"}
for path in root.rglob("*"):
    if not path.is_file() or ".git" in path.parts or path.suffix.lower() not in text_suffixes:
        continue
    try:
        content = path.read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError):
        continue
    for pattern in secret_patterns:
        if re.search(pattern, content):
            errors.append(f"{path.relative_to(root)}: possible credential detected")

if (root / ".gitmodules").exists():
    errors.append("Stale .gitmodules file remains")
for removed in ("neuron", "simplify"):
    if (root / removed).exists():
        errors.append(f"Removed repository component still exists: {removed}")
if (root / "opencode" / "command").exists():
    errors.append("Use opencode/commands/; legacy singular command directory remains")
if not (root / "opencode" / "commands" / "coordinate.md").is_file():
    errors.append("Missing /coordinate command")
if (root / "package.json").exists() or (root / "opencode" / "package.json").exists():
    errors.append("Unused package.json manifest remains")

coordinator = (agents_dir / "coordinator.md").read_text(encoding="utf-8")
for phrase in ["in parallel", "disjoint", "session ID", "Do not fabricate", "opencode/nemotron-3.5-lightning-free", "ask the user", "separately for each new project", "omit the per-call", "parent session model"]:
    if phrase.lower() not in coordinator.lower():
        errors.append(f"Coordinator is missing required orchestration guidance: {phrase}")

if errors:
    print("Validation failed:")
    for error in errors:
        print(f"- {error}")
    raise SystemExit(1)

print(f"Validated {len(agent_files)} agent definitions and the OpenCode configuration.")
print("No legacy V1 frontmatter, stale submodule references, or known secret patterns detected.")
PY

for script in "$ROOT_DIR"/scripts/*.sh; do
  bash -n "$script"
done
printf 'Shell syntax checks passed.\n'
