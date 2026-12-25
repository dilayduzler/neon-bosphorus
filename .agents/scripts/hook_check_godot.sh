#!/usr/bin/env bash
# Fast PostToolUse hook: validates Godot res:// paths when game/ files are edited.
# Reads Antigravity hook JSON on stdin and emits valid protojson on stdout.
set -euo pipefail

PAYLOAD="$(cat)"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CHECKER="$REPO_ROOT/.agents/skills/godot-nodes-scenes/scripts/check_godot_project.py"

if [[ -f "$CHECKER" && -f "$REPO_ROOT/game/project.godot" ]] && echo "$PAYLOAD" | grep -q "game/"; then
  if ! OUT="$(python3 "$CHECKER" "$REPO_ROOT/game" 2>&1)"; then
    echo "$OUT" >&2
  fi
fi

printf '{}\n'
