# Contributing to Neon Bosphorus

Welcome! This project is a **collaborative 2D pixel-art life-sim RPG** built in **Godot 4.8**. Follow these rules so both contributors (and any AI coding agents like Antigravity) can work cleanly without breaking builds or hitting merge conflicts.

---

## 1. Required Tools
| Tool | Version | Why |
| :--- | :--- | :--- |
| **Godot Engine** | **4.8-stable** (exact) | Game engine & editor (GDScript only — no C#) |
| **Git** | Any recent | Version control & branches |
| **Python** | **3.10+** (optional) | Art slicing & pixel-art QC scripts (`pip install -r requirements.txt`) |
| **Xvfb + Mesa** | Linux only (optional) | Headless screenshot rendering (`verify_godot.sh --screenshot`) |

> **Playing the game itself does NOT require Python packages.** Only install `requirements.txt` if you run the art pipeline or verification scripts.

---

## 2. First-Time Local Setup
```bash
git clone https://github.com/dilayduzler/neon-bosphorus.git
cd neon-bosphorus

# Optional: Python deps for art pipeline & QC scripts
pip install -r requirements.txt

# One-time Godot asset import so textures & UIDs resolve cleanly
godot --headless --path game --import --quit

# Launch the game
godot --path game
```
*(On macOS, replace `godot` with `/Applications/Godot.app/Contents/MacOS/Godot`, or open Godot 4.8 → **Import** → select `game/project.godot` → press **Play**.)*

---

## 3. Git Workflow (How to Avoid Conflicts)
1. **Always start from an up-to-date `main`:**
   ```bash
   git checkout main
   git pull origin main
   ```
2. **Create a short-lived feature branch** using a clear prefix:
   - `feat/<short-name>` — new gameplay feature, system, or room
   - `fix/<short-name>` — bug fix
   - `art/<short-name>` — new sprites, animations, or tiles
   - `docs/<short-name>` — documentation or rule updates
3. **Never push directly to `main`.** Open a **Pull Request**, wait for the **Neon Bosphorus CI** check to turn green, and squash-merge when ready.
4. **Keep PRs focused and small** — avoid editing the same `.tscn` scene file on two branches at the same time (Godot scene files are easiest to review when one person owns a scene per PR).

---

## 4. Clean Project Layout & Ownership
```text
neon-bosphorus/
├── game/
│   ├── project.godot              # 640×360 viewport, Compatibility renderer, InputMap
│   ├── assets/
│   │   ├── textures/              # Currently wired room/character textures
│   │   └── sprites_v2/            # New crisp black-outlined modular sprite pack (review/wiring)
│   ├── data/
│   │   ├── activities/            # Pluggable .tres hustles (coding, photography, etc.)
│   │   └── quests/                # Pluggable .tres side quests
│   ├── dialogue/                  # Plain-text .dialogue scripts
│   ├── scenes/                    # .tscn scenes (apartment, player, main, galata_rooftop)
│   ├── src/
│   │   ├── autoload/              # EventBus, GameState (shared contracts — coordinate edits!)
│   │   ├── resources/             # Typed Resource classes (ActivityResource, QuestResource)
│   │   ├── player/                # Player movement & interaction controller
│   │   ├── activities/            # Modular activity mechanics (photography, interactables)
│   │   ├── ui/                    # HUD, PhoneUI, CodingMinigame
│   │   └── world/                 # Zone scripts (apartment, karakoy_pier, galata_rooftop)
│   └── tests/                     # Headless tests (run_tests.gd) & screenshot capture
├── tools/art_pipeline/            # Python/Pillow asset generators & slicers
├── .agents/                       # Antigravity rules, skills, hooks & subagent roster
├── .github/workflows/ci.yml       # Automated checks & QA screenshot artifact on every push/PR
├── AGENTS.md                      # Technical & art rules for AI agents
├── CONTRIBUTING.md                # This guide
└── requirements.txt               # Python deps (Pillow)
```

---

## 5. Technical & Art Rules (Must Follow)
- **Godot 4.8 + GDScript only** with **strict static typing** on variables, parameters, and return types (e.g. `var money: int = 0`, `func spend_energy(cost: int) -> bool:`).
- **Renderer:** `gl_compatibility` (`Compatibility`) so macOS, Linux CI, and Web exports match.
- **Viewport & Pixels:** `640×360` integer-scaled (`default_texture_filter=0` Nearest). No blurry bilinear scaling on pixel art.
- **No `class_name` cold-launch crashes:** Use explicit `const X = preload("res://...")` references when typing/casting shared custom resources across autoloads and scripts.
- **Never invent fake `uid://` strings** when editing `.tscn`/`.tres` files by hand — run `godot --headless --path game --import --quit` so Godot generates valid ones.
- **InputMap & Overlays:** Declare actions in `game/project.godot` under `[input]`, and respect `GameState.InputMode` (`EXPLORE`, `DIALOGUE`, `CAMERA`, `PHONE`, `CODING`) so keys never fire behind open menus.
- **Modular Activities:** Keep new hustles/quests data-driven via `.tres` files (`ActivityResource` / `QuestResource`) and communicate across systems via `EventBus`.
- **Sprite Standards:** Clean binary alpha (`0` or `255` on pixel art, no green-screen halos), dimensions in multiples of `8px`, straight-on 3/4 top-down perspective, chunky dark outlines matching the reference style.
- **Never commit:** `game/.godot/`, `builds/`, `qa_output/`, `__pycache__/`, or `.DS_Store` (already listed in `.gitignore`).

---

## 6. Checks Before Opening a PR
**Full automated check (Linux / CI):**
```bash
bash .agents/skills/godot-remote-verify/scripts/verify_godot.sh --screenshot
```

**Quick manual checks (macOS / Windows / Linux):**
```bash
# 1. Static Godot path/UID check
python3 .agents/skills/godot-nodes-scenes/scripts/check_godot_project.py game

# 2. Pixel-art QC (when touching sprites/textures)
python3 .agents/skills/pixel-asset-qc/scripts/check_pixel_assets.py game/assets/textures
python3 .agents/skills/pixel-asset-qc/scripts/check_pixel_assets.py game/assets/sprites_v2

# 3. Headless tests
godot --headless --path game --import --quit
godot --headless --path game --script res://tests/run_tests.gd
```

Every PR automatically runs **GitHub Actions CI**, which validates everything above and uploads a rendered `qa_output/latest_frame.png` screenshot artifact you can inspect directly on GitHub.
