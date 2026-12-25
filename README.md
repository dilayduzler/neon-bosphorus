# Neon Bosphorus

> A 2D pixel-art cozy life-sim RPG built in **Godot 4.8** — explore a **Neo-Istanbul × Tokyo cyberpunk** city, snap street photographs, ship freelance code at late-night neon cafés, network for random side quests, and climb your way to **\$1,000,000**.

## Controls (Vertical Slice Starter)
| Key | Action |
| :--- | :--- |
| `W A S D` / Arrow Keys | Walk around Karaköy Neon Pier |
| `E` / `Enter` | Interact (Talk to Barista Deniz, ship code at the laptop desk, advance dialogue) |
| `C` | Toggle Camera Viewfinder Mode |
| `Space` | Snap a live photograph (saved to `user://photos/` — try snapping the tabby cat on Pier 07!) |
| `F5` | Quick Save progress (`user://savegame.json`) |

## Playtesting Locally on macOS (or Windows/Linux)
1. Install **Godot 4.8-stable** from [godotengine.org](https://godotengine.org/download/).
2. Clone or pull this repository:
   ```bash
   git clone https://github.com/dilayduzler/neon-bosphorus.git
   ```
3. Open Godot 4.8 → **Import** → select `game/project.godot` → press **Play (`Cmd + B` / `F5`)**.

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

## Antigravity Agent Setup
- **Root Rules:** [`AGENTS.md`](AGENTS.md)
- **Specialist Subagent Roster:** [`.agents/subagents/ROSTER.md`](.agents/subagents/ROSTER.md)
- **Skills (9 audited community Godot 4 skills + 3 custom project skills):** `.agents/skills/` (see [`.agents/skills/CREDITS.md`](.agents/skills/CREDITS.md))
- **Lifecycle Hooks:** `.agents/hooks.json`
