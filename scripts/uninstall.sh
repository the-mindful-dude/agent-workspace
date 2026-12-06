#!/usr/bin/env bash
set -Eeuo pipefail

TARGET_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
usage() {
  cat <<'EOF'
Usage: scripts/uninstall.sh [--target DIR]

Remove files recorded by the latest Agent Workspace install manifest and
restore the files backed up before the first installation of each managed path.
EOF
}

while (($#)); do
  case "$1" in
    --target) [[ $# -ge 2 ]] || { usage >&2; exit 2; }; TARGET_DIR="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

MANIFEST="$TARGET_DIR/.agent-workspace-manifest"
[[ -f "$MANIFEST" ]] || {
  printf 'No Agent Workspace install manifest found at %s\n' "$MANIFEST" >&2
  exit 1
}

while IFS=$'\t' read -r rel backup_rel; do
  [[ -n "$rel" ]] || continue
  dest="$TARGET_DIR/$rel"
  if [[ -n "$backup_rel" && -e "$TARGET_DIR/$backup_rel" ]]; then
    mkdir -p "$(dirname -- "$dest")"
    rm -f -- "$dest"
    cp -a -- "$TARGET_DIR/$backup_rel" "$dest"
    printf 'Restored %s\n' "$rel"
  else
    rm -f -- "$dest"
    printf 'Removed %s\n' "$rel"
  fi
done < "$MANIFEST"

rm -f -- "$MANIFEST"
printf 'Agent Workspace managed files removed. Backups remain under %s/.agent-workspace-backups/\n' "$TARGET_DIR"
