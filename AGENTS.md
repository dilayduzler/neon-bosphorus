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
4. **Tracking & Notion Sync (Murat's job):** Task tracking moved from GitHub Kanban to the Notion page **`Neon Bosphorus — Dev Hub`**. Keeping Notion updated is **Murat's (and Murat's agent's) responsibility**. *(Current blocker 2026-12-26: Dilay's `Notion MCP` cannot see the page yet despite being connected to `Dilay's Notion`, so Dilay's agent logs all updates & TODOs directly in [`NEXT_STEPS.md`](NEXT_STEPS.md) and GitHub Issue comments for Murat's agent to sync.)*
5. **Paper-Doll v4 Asset Isolation:** Never mix legacy sprites into `game/assets/paper_doll/sprites/new/`. Follow [`docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md`](docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md) when generating the remaining **11/36** AI 3-view turnarounds (25/36 already live).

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

## 5. Room Physics, Tile Footprints & Object Interaction Rules (Learned 2026-12-26)
Follow *Stardew Valley*-style 2.5D top-down grid physics for **every** room/house scene (full spec: [`docs/design/room_grid_physics_spec.md`](docs/design/room_grid_physics_spec.md)):

- **Single Tile Grid (`TILE_SIZE = 32` px on `640×360` = `20×11`):** Every furniture object is defined by grid `origin: Vector2i`, `footprint: Vector2i`, and `rot: int` — **never** arbitrary pixel coordinates or hand-guessed collision rectangles.
- **Foot-Only Solid Collision:** Generate `StaticBody2D` strictly from `footprint * TILE_SIZE` (e.g., a `2×1` table blocks 2 full tiles = `64×32` px so the player can **never** stand on it). Tall visual art rises *above* the footprint so the player walks cleanly *behind* tall objects.
- **Sole-Anchored Y-Sorting:** Anchor every furniture `Node2D` at bottom-center of its footprint AND anchor `Player`'s root at her **soles** (not waist/hip offset).
- **4-Layer Placement & Exact Validation:** `FLOOR_SOLID`, `RUG` (walkable; solids can sit on top), `WALL_DECOR`, `TABLETOP`. `can_place()` checks ALL cells of the rotated footprint: inside room bounds & layer, zero same-layer overlap (a `2×1` table only fits on 2 contiguous free tiles), never on the player's current cell, never blocking `protected_cells` (doors/wake-up tile).
- **Atomic Move Preview:** Pick up → vacate old cells temporarily → green/cyan vs red tile highlight → `[R]` rotate / `[ESC]` cancel restores old cells → commit rebuilds `StaticBody2D` + saves JSON layout `[{id, cell, rot}]`.
- **Top-Down Movement & Layers:** Always set `motion_mode = CharacterBody2D.MOTION_MODE_FLOATING` with a collider slightly smaller than 1 tile (`~20×12` px) so gliding around corners feels smooth. Use explicit collision layers (`1=world_walls`, `2=furniture_solid`, `3=player`, `4=npcs_pets`, `5=interactables`).
- **Parented Facing-Tile Interactions:** Attach `[E]` interaction metadata directly to each furniture node so it moves automatically with the object, and target `player_cell + facing_dir_vec` instead of a giant circle trigger.

### Known Current Room Bugs to Fix (Audit 2026-12-26 — Tracked in `#4`)
- [ ] `game/src/world/apartment.gd`: hardcoded pixel positions & guessed `col_size` instead of `32×32` grid + `FurnitureResource` footprints.
- [ ] `game/src/player/player.gd`: missing `motion_mode = CharacterBody2D.MOTION_MODE_FLOATING`.
- [ ] `game/scenes/player.tscn`: `Player` root is at `(0, 0)` while `PaperDoll` & `CollisionShape2D` sit at `(0, 18)` (wrong Y-sort origin).
- [ ] `game/src/world/apartment.gd`: `CodingDeskSpot` / `CozyBedSpot` are disconnected static invisible nodes (won't move with furniture).
- [ ] `game/src/world/apartment.gd`: `LofiCat` (`Mochi`) has no `StaticBody2D` collision (player walks through her).
- [ ] `game/scenes/player.tscn` & `player.gd`: oversized `CircleShape2D(radius=40)` `InteractArea` instead of facing-tile selection.

