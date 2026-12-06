#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
TARGET_DIR="$TMP_DIR/config/opencode"
trap 'rm -rf -- "$TMP_DIR"' EXIT

mkdir -p "$TARGET_DIR/agents" "$TARGET_DIR/command"
cat > "$TARGET_DIR/opencode.jsonc" <<'JSONC'
{
  // Existing user settings must survive a managed install.
  "$schema": "https://opencode.ai/config.json",
  "model": "existing-provider/existing-model",
  "mcp": {
    "servers": {
      "context7": {
        "type": "remote",
        "url": "https://legacy.example/mcp",
        "headers": { "X-Old-Placeholder": "remove-this-header" }
      },
      "my-custom-server": {
        "type": "remote",
        "url": "https://example.test/mcp"
      }
    }
  },
  "permissions": [
    { "action": "shell", "resource": "*", "effect": "ask" },
    { "action": "read", "resource": "private/**", "effect": "deny" }
  ],
}
JSONC
printf 'original coder\n' > "$TARGET_DIR/agents/coder.md"
printf 'original global instructions\n' > "$TARGET_DIR/AGENTS.md"
printf 'original legacy command\n' > "$TARGET_DIR/command/coordinate.md"

"$ROOT_DIR/scripts/install.sh" --target "$TARGET_DIR"

python3 - "$TARGET_DIR" <<'PY'
import json
import sys
from pathlib import Path

target = Path(sys.argv[1])
config_path = target / "opencode.jsonc"
config = json.loads(config_path.read_text(encoding="utf-8"))

assert config["default_agent"] == "coordinator"
assert config["model"] == "existing-provider/existing-model"
assert "my-custom-server" in config["mcp"]["servers"]
context7 = config["mcp"]["servers"]["context7"]
assert context7["url"] == "https://mcp.context7.com/mcp"
assert "headers" not in context7
rules = config["permissions"]
assert not any(
    r.get("action") == "shell" and r.get("resource") == "*" and r.get("effect") == "ask"
    for r in rules
)
assert any(
    r.get("action") == "read" and r.get("resource") == "private/**" and r.get("effect") == "deny"
    for r in rules
)
assert (target / "agents" / "coordinator.md").is_file()
assert (target / "commands" / "coordinate.md").is_file()
assert not (target / "command" / "coordinate.md").exists()
print("Install merge checks passed.")
PY

"$ROOT_DIR/scripts/sync.sh" --target "$TARGET_DIR"

python3 - "$TARGET_DIR" <<'PY'
import sys
from pathlib import Path

target = Path(sys.argv[1])
manifest = target / ".agent-workspace-manifest"
rows = [line.split("\t") for line in manifest.read_text(encoding="utf-8").splitlines()]
backup = next((row[1] for row in rows if row[0] == "agents/coder.md"), "")
assert backup, "Original agent file backup was not retained across sync."
assert (target / backup).read_text(encoding="utf-8") == "original coder\n"
assert any(row[0] == "command/coordinate.md" for row in rows), "Sync dropped the removed legacy command restore record."
print("Idempotent sync backup and removed-path recovery checks passed.")
PY

"$ROOT_DIR/scripts/uninstall.sh" --target "$TARGET_DIR"

python3 - "$TARGET_DIR" <<'PY'
import sys
from pathlib import Path

target = Path(sys.argv[1])
assert (target / "agents" / "coder.md").read_text(encoding="utf-8") == "original coder\n"
assert (target / "AGENTS.md").read_text(encoding="utf-8") == "original global instructions\n"
assert (target / "command" / "coordinate.md").read_text(encoding="utf-8") == "original legacy command\n"
assert "existing-provider/existing-model" in (target / "opencode.jsonc").read_text(encoding="utf-8")
assert not (target / "commands" / "coordinate.md").exists()
assert not (target / "agents" / "coordinator.md").exists()
assert not (target / ".agent-workspace-manifest").exists()
print("Uninstall restore checks passed.")
PY

printf 'Install, sync, and uninstall round-trip passed.\n'
