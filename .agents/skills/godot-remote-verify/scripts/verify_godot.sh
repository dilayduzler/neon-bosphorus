#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
GAME_DIR="$REPO_ROOT/game"
GODOT_BIN="${GODOT_BIN:-$(command -v godot || echo "$HOME/.local/bin/godot")}"
CAPTURE_SCREENSHOT=0

for arg in "$@"; do
  if [[ "$arg" == "--screenshot" ]]; then
    CAPTURE_SCREENSHOT=1
  fi
done

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "ERROR: Godot binary not found at '$GODOT_BIN'. Set GODOT_BIN or install Godot 4.8 to ~/.local/bin/godot." >&2
  exit 2
fi

echo "==> [1/4] Static Godot project check"
python3 "$REPO_ROOT/.agents/skills/godot-nodes-scenes/scripts/check_godot_project.py" "$GAME_DIR"

echo "==> [2/4] Pixel asset QC"
python3 "$REPO_ROOT/.agents/skills/pixel-asset-qc/scripts/check_pixel_assets.py" "$GAME_DIR/assets/textures"

echo "==> [3/4] Godot headless --import"
"$GODOT_BIN" --headless --path "$GAME_DIR" --import --quit

echo "==> [4/4] Godot headless test suite"
"$GODOT_BIN" --headless --path "$GAME_DIR" --script res://tests/run_tests.gd

if [[ "$CAPTURE_SCREENSHOT" -eq 1 ]]; then
  echo "==> [Visual QA] Capturing live rendered frame under xvfb-run"
  mkdir -p "$REPO_ROOT/qa_output"
  LOG_FILE="$REPO_ROOT/qa_output/visual_qa.log"
  SCREENSHOT_OUT="$REPO_ROOT/qa_output/latest_frame.png" \
    xvfb-run -a -s "-screen 0 1440x810x24" \
    "$GODOT_BIN" --audio-driver Dummy --rendering-driver opengl3 --path "$GAME_DIR" --script res://tests/capture_screenshot.gd \
    2>&1 | tee "$LOG_FILE"
  if grep -q "SCRIPT ERROR:\|ERROR:" "$LOG_FILE"; then
    echo "ERROR: Runtime or script errors detected during visual QA capture!" >&2
    exit 1
  fi
  echo "Screenshot ready: $REPO_ROOT/qa_output/latest_frame.png"
fi

echo "ALL CHECKS PASSED."
