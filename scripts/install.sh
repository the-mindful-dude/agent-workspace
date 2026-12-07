#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_DIR="$ROOT_DIR/opencode"
TARGET_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: scripts/install.sh [--target DIR] [--dry-run]

Install managed OpenCode agents, commands, instructions, and configuration.
Existing files are backed up. Existing JSON/JSONC settings are merged.
EOF
}

while (($#)); do
  case "$1" in
    --target) [[ $# -ge 2 ]] || { usage >&2; exit 2; }; TARGET_DIR="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -d "$SOURCE_DIR/agents" && -d "$SOURCE_DIR/commands" ]] || {
  printf 'OpenCode source files are missing under %s\n' "$SOURCE_DIR" >&2
  exit 1
}
command -v python3 >/dev/null 2>&1 || {
  printf 'Python 3 is required to merge OpenCode JSON/JSONC configuration.\n' >&2
  exit 1
}

# This repository intentionally ships native OpenCode V2 configuration and
# V2 agent frontmatter. Never write it into a V1 installation.
if command -v opencode >/dev/null 2>&1; then
  OPENCODE_VERSION="$(opencode --version 2>/dev/null | head -n 1 || true)"
  if [[ "$OPENCODE_VERSION" =~ (^|[^0-9])([0-9]+)\\. ]]; then
    OPENCODE_MAJOR="${BASH_REMATCH[2]}"
    if ((OPENCODE_MAJOR < 2)); then
      cat >&2 <<EOF
Agent Workspace requires OpenCode V2, but the detected CLI is: $OPENCODE_VERSION
The installer has not changed any files.

On Linux, remove the Snap V1 package and install V2:
  sudo snap remove opencode
  curl -fsSL https://opencode.ai/v2/install | bash

Then open a new terminal and verify:
  opencode --version

Run ./scripts/install.sh again only after the version reports 2.x.
EOF
      exit 1
    fi
  else
    printf 'Could not determine OpenCode version from: %s\n' "$OPENCODE_VERSION" >&2
    printf 'Refusing to install V2-only configuration without confirming OpenCode V2.\n' >&2
    exit 1
  fi
fi

if ((DRY_RUN)); then
  printf 'Would install OpenCode files from: %s\n' "$SOURCE_DIR"
  printf 'Target configuration directory: %s\n' "$TARGET_DIR"
  exit 0
fi

# Resolve the config destination before changing any target files.
if [[ -f "$TARGET_DIR/opencode.jsonc" && -f "$TARGET_DIR/opencode.json" ]]; then
  printf 'Both opencode.json and opencode.jsonc exist in %s. Merge or rename one, then rerun.\n' "$TARGET_DIR" >&2
  exit 1
elif [[ -f "$TARGET_DIR/opencode.jsonc" ]]; then
  CONFIG_DEST="$TARGET_DIR/opencode.jsonc"
else
  CONFIG_DEST="$TARGET_DIR/opencode.json"
fi

mkdir -p "$TARGET_DIR"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP_DIR="$TARGET_DIR/.agent-workspace-backups/$STAMP"
MANIFEST="$TARGET_DIR/.agent-workspace-manifest"
NEW_MANIFEST="$MANIFEST.tmp"
mkdir -p "$BACKUP_DIR"
: > "$NEW_MANIFEST"

previous_backup() {
  local rel="$1"
  if [[ -f "$MANIFEST" ]]; then
    awk -F '\t' -v path="$rel" '$1 == path { found=1; print $2; exit } END { if (!found) exit 1 }' "$MANIFEST" 2>/dev/null
    return $?
  fi
  return 1
}

backup_existing() {
  local rel="$1" dest="$2" prior=""
  if prior="$(previous_backup "$rel")"; then
    printf '%s' "$prior"
    return 0
  fi
  if [[ -e "$dest" || -L "$dest" ]]; then
    local backup="$BACKUP_DIR/$rel"
    mkdir -p "$(dirname -- "$backup")"
    cp -a -- "$dest" "$backup"
    printf '%s' "${backup#"$TARGET_DIR"/}"
  fi
}

copy_managed_file() {
  local rel="$1" src="$2" dest="$TARGET_DIR/$1" backup_rel=""
  mkdir -p "$(dirname -- "$dest")"
  backup_rel="$(backup_existing "$rel" "$dest" || true)"
  cp -a -- "$src" "$dest"
  printf '%s\t%s\n' "$rel" "$backup_rel" >> "$NEW_MANIFEST"
}

for src in "$SOURCE_DIR/AGENTS.md" "$SOURCE_DIR"/agents/*.md "$SOURCE_DIR"/commands/*.md; do
  [[ -f "$src" ]] || continue
  rel="${src#"$SOURCE_DIR"/}"
  copy_managed_file "$rel" "$src"
done

# Remove the old singular command path after backing it up for uninstall.
LEGACY_COMMAND="$TARGET_DIR/command/coordinate.md"
if [[ -e "$LEGACY_COMMAND" || -L "$LEGACY_COMMAND" ]]; then
  legacy_backup="$(backup_existing "command/coordinate.md" "$LEGACY_COMMAND" || true)"
  rm -f -- "$LEGACY_COMMAND"
  printf 'command/coordinate.md\t%s\n' "$legacy_backup" >> "$NEW_MANIFEST"
  rmdir "$TARGET_DIR/command" 2>/dev/null || true
fi

CONFIG_REL="${CONFIG_DEST#"$TARGET_DIR"/}"
CONFIG_BACKUP="$(backup_existing "$CONFIG_REL" "$CONFIG_DEST" || true)"

python3 - "$SOURCE_DIR/opencode.json" "$CONFIG_DEST" <<'PY'
import json
import re
import sys
from pathlib import Path

source_path, target_path = map(Path, sys.argv[1:])

def parse_jsonc(text):
    # Remove comments without interpreting comment markers inside quoted strings.
    out = []
    i = 0
    in_string = False
    escaped = False
    while i < len(text):
        ch = text[i]
        nxt = text[i + 1] if i + 1 < len(text) else ""
        if in_string:
            out.append(ch)
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == '"':
                in_string = False
            i += 1
            continue
        if ch == '"':
            in_string = True
            out.append(ch)
            i += 1
        elif ch == "/" and nxt == "/":
            i += 2
            while i < len(text) and text[i] not in "\r\n":
                i += 1
        elif ch == "/" and nxt == "*":
            i += 2
            while i + 1 < len(text) and text[i:i+2] != "*/":
                i += 1
            i = min(i + 2, len(text))
        else:
            out.append(ch)
            i += 1
    cleaned = re.sub(r",\s*([}\]])", r"\1", "".join(out))
    return json.loads(cleaned)

def merge(existing, managed):
    result = dict(existing)
    for key, value in managed.items():
        if key == "permissions" and isinstance(value, list):
            # Managed defaults remove blanket prompts. Retain explicit denies and
            # narrowly-scoped asks; discard broad core-tool asks that would make
            # routine agent work prompt on every read, edit, or shell command.
            existing_rules = existing.get(key, [])
            managed_actions = {rule.get("action") for rule in value if isinstance(rule, dict)}
            retained = []
            for rule in existing_rules:
                if not isinstance(rule, dict):
                    continue
                action = rule.get("action")
                effect = rule.get("effect")
                resource = rule.get("resource")
                if effect == "deny":
                    retained.append(rule)
                elif effect == "ask":
                    if resource == "*" and (action == "*" or action in managed_actions):
                        continue
                    retained.append(rule)
                elif action not in managed_actions:
                    retained.append(rule)
            result[key] = value + retained
            # Remove deprecated V1 rules after the managed V2 rules are installed.
            result.pop("permission", None)
        elif key == "mcp" and isinstance(value, dict):
            old_mcp = dict(existing.get(key, {}))
            merged_mcp = dict(old_mcp)
            for mcp_key, mcp_value in value.items():
                if mcp_key == "servers" and isinstance(mcp_value, dict):
                    servers = dict(old_mcp.get("servers", {}))
                    # Replace managed servers completely so stale headers do not survive.
                    servers.update(mcp_value)
                    merged_mcp["servers"] = servers
                elif isinstance(merged_mcp.get(mcp_key), dict) and isinstance(mcp_value, dict):
                    merged_mcp[mcp_key] = merge(merged_mcp[mcp_key], mcp_value)
                else:
                    merged_mcp[mcp_key] = mcp_value
            result[key] = merged_mcp
        elif key in result and isinstance(result[key], dict) and isinstance(value, dict):
            result[key] = merge(result[key], value)
        else:
            result[key] = value
    return result

managed = parse_jsonc(source_path.read_text(encoding="utf-8"))
existing = parse_jsonc(target_path.read_text(encoding="utf-8")) if target_path.exists() else {}
if not isinstance(existing, dict) or not isinstance(managed, dict):
    raise SystemExit("OpenCode configuration must contain a JSON object.")

merged = merge(existing, managed)
target_path.parent.mkdir(parents=True, exist_ok=True)
temporary = target_path.with_name(target_path.name + ".agent-workspace.tmp")
temporary.write_text(json.dumps(merged, indent=2) + "\n", encoding="utf-8")
temporary.replace(target_path)
PY

printf '%s\t%s\n' "$CONFIG_REL" "$CONFIG_BACKUP" >> "$NEW_MANIFEST"

# Preserve uninstall records for managed paths removed from this repository
# across repeated syncs. This includes backups for retired/renamed files.
python3 - "$NEW_MANIFEST" "$MANIFEST" <<'PY'
import sys
from pathlib import Path

new_path, old_path = map(Path, sys.argv[1:])
if old_path.exists():
    current_lines = new_path.read_text(encoding="utf-8").splitlines()
    current_paths = {line.split("\t", 1)[0] for line in current_lines if line}
    with new_path.open("a", encoding="utf-8") as output:
        for line in old_path.read_text(encoding="utf-8").splitlines():
            if not line:
                continue
            rel = line.split("\t", 1)[0]
            if rel not in current_paths:
                output.write(line + "\n")
PY

mv -f -- "$NEW_MANIFEST" "$MANIFEST"

printf 'Installed Agent Workspace configuration to %s\n' "$TARGET_DIR"
printf 'Backups: %s\n' "$TARGET_DIR/.agent-workspace-backups/"
printf 'Context7 uses OAuth; authenticate once with: opencode mcp auth context7\n'
