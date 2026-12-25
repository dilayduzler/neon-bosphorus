---
name: godot-remote-verify
description: >-
  Use this skill to validate Neon Bosphorus on headless Linux: static res:// and UID checking,
  pixel-art asset QC, Godot 4.8 headless import and unit test execution, and xvfb-run Compatibility
  renderer screenshot capture for visual QA.
---

# Godot 4.8 Remote Linux Verification

Run the bundled verification script from the repository root before committing or reporting work complete:

```bash
bash .agents/skills/godot-remote-verify/scripts/verify_godot.sh
```

To also capture a live rendered frame for visual inspection (saved to `qa_output/latest_frame.png`):

```bash
bash .agents/skills/godot-remote-verify/scripts/verify_godot.sh --screenshot
```

## What It Checks
1. **Static Project Integrity:** Runs `.agents/skills/godot-nodes-scenes/scripts/check_godot_project.py game` to catch broken `res://` paths, case mismatches (critical between macOS and Linux), duplicate IDs, and orphaned `.uid` files.
2. **Pixel Asset QC:** Runs `.agents/skills/pixel-asset-qc/scripts/check_pixel_assets.py` to ensure textures conform to 16×16 world tile or 64×64/96×96 portrait sizing rules.
3. **Godot 4.8 Headless Import:** Runs `godot --headless --path game --import` to validate `.tscn`/`.tres`/`.gd` parse integrity and generate missing `.uid`/`.import` metadata.
4. **Headless Unit & Integration Suite:** Runs `godot --headless --path game --script res://tests/run_tests.gd` verifying Resources, Road to $1M economy, photo-quest completion, and JSON save/load roundtrip.
5. **Visual Render Check (`--screenshot`):** Launches Godot under `xvfb-run` with `--rendering-driver opengl3` (Compatibility renderer) and saves a rendered PNG to `qa_output/latest_frame.png`. Open the image with `view_file` to inspect lighting, sprites, and UI layout.
