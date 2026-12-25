# Neon Bosphorus

> A 2D pixel-art cozy life-sim RPG built in **Godot 4.8** — explore a **Neo-Istanbul × Tokyo cyberpunk** city, snap street photographs, ship freelance code, network for random side quests, and climb your way to **\$1,000,000**.

## Controls
| Key | Action |
| :--- | :--- |
| `W A S D` / Arrow Keys | Walk around your Lofi Apartment (or Karaköy Pier / Galata Rooftop) |
| `E` / `Enter` | Interact (Coding Desk, City Window, Bed, Mochi the Cat, NPCs, Metro Portals) |
| `C` | Toggle Camera Viewfinder Mode |
| `Space` | Snap a live photograph (in Camera mode) / Commit code (in Coding mini-game) |
| `Tab` / `P` | Open Cyberpunk Smartphone (Photo Album, Quests, \$1M Goal) |
| `Esc` | Close active overlay (Dialogue, Phone, Camera, Coding mini-game) |
| `F5` | Quick Save progress (`user://savegame.json`) |

## Quick Setup (macOS / Windows / Linux)
1. **Install Godot 4.8-stable** from [godotengine.org](https://godotengine.org/download/) (or `brew install --cask godot` on macOS).
2. **Clone the repo:**
   ```bash
   git clone https://github.com/dilayduzler/neon-bosphorus.git
   cd neon-bosphorus
   ```
3. *(Optional, for art pipeline & pixel-QC Python scripts)* **Install Python dependencies:**
   ```bash
   pip install -r requirements.txt
   ```
4. **One-time Godot asset import & play:**
   ```bash
   godot --headless --path game --import --quit
   godot --path game
   ```
   *(On macOS, replace `godot` with `/Applications/Godot.app/Contents/MacOS/Godot`, or open Godot → **Import** → `game/project.godot` → press **Play**.)*

## Assets & Sprite Pack
- Current active room & starter textures: `game/assets/textures/`
- New **v2 crisp black-outlined pixel sprite pack** (4×4 walk sheet, 3 changeable outfits, 9 separate room objects, wood floor, Turkish rug, gothic-cyberpunk window backdrop): `game/assets/sprites_v2/`
- Art pipeline scripts: `tools/art_pipeline/`

## Remote Linux & CI Verification
Everything is tested headlessly on Linux (and in GitHub Actions CI on every push):
```bash
bash .agents/skills/godot-remote-verify/scripts/verify_godot.sh --screenshot
```
This runs:
1. Static Godot project reference/UID integrity check (`check_godot_project.py`)
2. Pixel-art asset QC (`check_pixel_assets.py`)
3. `godot --headless --import`
4. Automated GDScript test suite (`game/tests/run_tests.gd`)
5. Virtual-display rendered frame capture under `xvfb-run` (`game/tests/capture_screenshot.gd`)

## Collaboration & Project Rules
- **Contributor Guide (setup, branching, PR checklist, folder ownership):** [`CONTRIBUTING.md`](CONTRIBUTING.md)
- **AI Agent & Technical Rules:** [`AGENTS.md`](AGENTS.md)
- **Python Dependencies (art & QC scripts):** [`requirements.txt`](requirements.txt)

## Antigravity Agent Setup
- **Root Rules:** [`AGENTS.md`](AGENTS.md)
- **Specialist Subagent Roster:** [`.agents/subagents/ROSTER.md`](.agents/subagents/ROSTER.md)
- **Skills (9 audited community Godot 4 skills + 3 custom project skills):** `.agents/skills/` (see [`.agents/skills/CREDITS.md`](.agents/skills/CREDITS.md))
- **Lifecycle Hooks:** `.agents/hooks.json`
