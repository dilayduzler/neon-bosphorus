# Neon Bosphorus — Agent Rules & Architecture

You are building **Neon Bosphorus**, a 2D pixel-art cozy modern life-sim RPG in **Godot 4.8 (GDScript)** set in a **Tokyo-meets-Istanbul deep cyberpunk midnight** city where the player starts in her lofi high-rise apartment, explores, snaps photographs, ships freelance code, networks for side quests, and chases **\$1,000,000**.

> Human collaborators: read [`CONTRIBUTING.md`](CONTRIBUTING.md) for setup, git workflow, and PR checklist.

## 0. Session-Start Protocol (First Priority — Once Per Session)
At the **beginning of every new session** (do **not** repeat this on every individual prompt):
1. **Read [`NEXT_STEPS.md`](NEXT_STEPS.md) first** (and [`docs/design/MASTER_PLAN.md`](docs/design/MASTER_PLAN.md) when starting a new track) to see active priorities, pending reviews, and handoff notes from the other collaborator/agent.
2. **Sync & health-check Git/GitHub before editing anything:**
   - Run `git fetch --all --prune` and check if there are new commits on `origin/main` to pull or open PRs to merge/review.
   - Check for any **file conflicts** or overlapping active branches (`git status`, `git branch -a`, `gh pr list`).
   - Check whether any **GitHub Issues** or **`NEXT_STEPS.md`** entries need updating before or after your session's work.
3. **Respect design status tags:** Only implement specs in `docs/design/` marked `Status: READY_FOR_DEV` — ignore `DRAFT` docs waiting for review.
4. **Kanban Board Ownership (Murat's job):** Updating the shared GitHub Kanban board (`https://github.com/users/dilayduzler/projects/1/views/1`) — dragging cards across columns and keeping board state synced with PRs/Issues — is **Murat's (and Murat's agent's) responsibility**. Dilay's remote agent posts Issue comments/labels only (token lacks `user.projectV2` scope).
5. **Paper-Doll v4 Asset Isolation:** Never mix legacy sprites into `game/assets/paper_doll/sprites/new/`. Follow [`docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md`](docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md) when generating the remaining 23 AI 3-view turnarounds.

## 1. Non-Negotiable Technical Constraints
- **Engine:** Godot **4.8-stable**, GDScript only (no C#).
- **Renderer:** `gl_compatibility` (`Compatibility` renderer) so macOS desktop builds, Linux `xvfb-run` QA renders, and Web exports match identically.
- **Pixel Resolution:**
  - Viewport: **640×360** (16:9), integer-scaled (`window/stretch/scale_mode="integer"`).
  - Texture filter default: `Nearest` (`default_texture_filter=0`). Never apply blurry bilinear scaling to pixel art.
  - Dialogue portraits: **96×96** (or **64×64** legacy) crisp pixel art.
- **Strict Static Typing:** Every GDScript variable, parameter, and return type must be explicitly typed (e.g. `var money: int = 0`, `func spend_energy(cost: int) -> bool:`).
- **Cold-Clone Safety:**
  - Declare all `InputMap` actions directly under `[input]` in `game/project.godot`.
  - Prefer explicit `const ActivityRes = preload("res://src/resources/activity_resource.gd")` / `QuestRes` preloads over bare global `class_name` references across autoloads and core scripts so fresh clones compile cleanly.
- **Input Isolation:** Always route modal/overlay controls (`DIALOGUE`, `CAMERA`, `PHONE`, `CODING`) through `GameState.set_input_mode(...)` so keys never leak behind open UI.
- **Text-Diffable Everything:**
  - Use native `TileMapLayer` (never deprecated `TileMap`).
  - Use typed Godot `Resource` subclasses (`.tres`) for activities, quests, items, and NPCs.
  - Keep dialogue in plain-text `.dialogue` scripts (Dialogue Manager 4 compatible).
  - Never invent fake `uid://` strings when hand-editing `.tscn`/`.tres`; let `godot --headless --import` assign real UIDs.

## 2. Art Direction ("Gothic-Cyberpunk Lofi: Tokyo × Istanbul")
- **Target style (see `game/assets/sprites_v2/`):**
  - Crisp **chunky black pixel outlines**, straight-on **3/4 top-down RPG perspective** (not isometric).
  - Deep midnight indigo/plum shadows, dusty magenta-rose sky, warm dark wood, and icy cyan-mint neon highlights.
  - Modular room design: **every piece of furniture/decor is its own sprite object** with `StaticBody2D` collision + Y-sorting (not a single static baked room image).
  - Heroine features long straight dark brown hair with chunky blonde skunk highlights in front, two longer raccoon-striped pieces below, blonde highlights streaking down the back hair, dark postal/newsboy cap, and changeable outfits.
- Always run `.agents/skills/pixel-asset-qc/scripts/check_pixel_assets.py` after adding or modifying textures.

## 3. Specialist Subagent Team & File Ownership
When orchestrating parallel subagents (or coordinating between human collaborators), enforce strict directory boundaries to avoid merge conflicts:
- **Systems & Gameplay Engineer:** owns `game/src/autoload/`, `game/src/resources/`, `game/src/player/`, `game/src/activities/`, `game/src/ui/`
- **World, Map & Narrative Designer:** owns `game/src/world/`, `game/scenes/`, `game/data/`, `game/dialogue/`
- **Art & Asset Pipeline Specialist:** owns `game/assets/`, `tools/art_pipeline/`
- **QA & Headless Verification:** owns `game/tests/`, `.github/workflows/`, and runs verification scripts

See `.agents/subagents/ROSTER.md` for full role prompts and handoff contracts.

## 4. Mandatory Verification Before Committing or Reporting Done
Always run `.agents/skills/godot-remote-verify/scripts/verify_godot.sh` (which runs `check_godot_project.py`, `check_pixel_assets.py`, `godot --headless --import`, `res://tests/run_tests.gd`, and optionally `xvfb-run` screenshot capture) and confirm **0 errors and 0 test failures**.
