# Neon Bosphorus — Agent Rules & Architecture

You are building **Neon Bosphorus**, a 2D pixel-art cozy modern life-sim RPG in **Godot 4.8 (GDScript)** set in a **Neo-Istanbul × Tokyo neon cyberpunk** city where the player explores neighborhoods, takes photographs, ships freelance code, networks for random side quests, and chases **\$1,000,000**.

## 1. Non-Negotiable Technical Constraints
- **Engine:** Godot **4.8-stable**, GDScript only (no C#).
- **Renderer:** `gl_compatibility` (`Compatibility` renderer) so macOS desktop builds, Linux `xvfb-run` QA renders, and Web exports match identically.
- **Pixel Resolution:**
  - World tiles: **16×16 px**, viewport **480×270** (16:9), integer-scaled (`window/stretch/scale_mode="integer"`).
  - Texture filter default: `Nearest` (`default_texture_filter=0`). Never apply blurry bilinear scaling to pixel art.
  - Dialogue portraits: **64×64** or **96×96** crisp pixel art.
- **Strict Static Typing:** Every GDScript variable, parameter, and return type must be explicitly typed (e.g. `var money: int = 0`, `func spend_energy(cost: int) -> bool:`).
- **Text-Diffable Everything:**
  - Use native `TileMapLayer` (never deprecated `TileMap`).
  - Use typed Godot `Resource` subclasses (`.tres`) for activities, quests, items, and NPCs.
  - Keep dialogue in plain-text `.dialogue` scripts (Dialogue Manager 4 compatible).
  - Never invent fake `uid://` strings when hand-editing `.tscn`/`.tres`; let `godot --headless --import` assign real UIDs.

## 2. Art Direction ("Neo-Istanbul × Tokyo Neon")
- Blend historic Istanbul warmth (wet cobblestones, brick tea houses, Turkish amber streetlamps, Bosphorus ferries, street cats) with Tokyo-inspired cyan/magenta neon signage, glowing café windows, and gentle rain reflections.
- Use `CanvasModulate` dusk tint + `PointLight2D` radial pools for neon lighting.
- Always run `.agents/skills/pixel-asset-qc/scripts/check_pixel_assets.py` after adding or modifying textures.

## 3. Specialist Subagent Team & File Ownership
When orchestrating parallel subagents, enforce strict directory boundaries to avoid merge conflicts:
- **Systems & Gameplay Engineer:** owns `game/src/autoload/`, `game/src/resources/`, `game/src/player/`, `game/src/activities/`, `game/src/ui/`
- **World, Map & Narrative Designer:** owns `game/src/world/`, `game/scenes/`, `game/data/`, `game/dialogue/`
- **Art & Asset Pipeline Specialist:** owns `game/assets/`, `tools/art_pipeline/`
- **QA & Headless Verification:** owns `game/tests/`, `.github/workflows/`, and runs verification scripts

See `.agents/subagents/ROSTER.md` for full role prompts and handoff contracts.

## 4. Mandatory Verification Before Committing or Reporting Done
Always run `.agents/skills/godot-remote-verify/scripts/verify_godot.sh` (which runs `check_godot_project.py`, `check_pixel_assets.py`, `godot --headless --import`, `res://tests/run_tests.gd`, and optionally `xvfb-run` screenshot capture) and confirm **0 errors and 0 test failures**.
