# Next Steps — Neon Bosphorus Handoff & Sync Guide

> **Living handoff doc** updated with each milestone so both contributors (**Dilay** & **Murat**) and both AI coding agents stay aligned without stepping on each other's toes.
>
> **Last updated:** 2026-12-25 (post-Sprint 1, `main` @ `826385a`)

---

## 1. Team & Role Split

| Area | Primary Owner | Support | Where It Lives |
| :--- | :--- | :--- | :--- |
| **Core Code, Scenes & Art** | Dilay (+ agent) | Murat when needed | `game/src/`, `game/scenes/`, `game/assets/` |
| **Story, Missions & Minigame Design** | Murat (+ agent) | Dilay for review & engine hooks | `docs/design/`, `game/dialogue/` |
| **Shared Task Tracking** | Both (+ both agents) | — | GitHub Projects (Kanban) + GitHub Issues |

> **Rule for agents:** Always `git pull origin main` and read this file before starting a new task. Only implement design docs in `docs/design/` marked **`Status: READY_FOR_DEV`** — ignore `DRAFT` files.

---

## 2. Immediate Next Steps (For Dilay & Her Agent)

### Step A — Create the Shared Kanban Board (~1 min on GitHub)
1. Open **[github.com/dilayduzler/neon-bosphorus/projects](https://github.com/dilayduzler/neon-bosphorus/projects)** → click **New project** → choose the **Board** template (name it `Neon Bosphorus`).
2. Set up these 6 columns:
   - `Backlog / Ideas`
   - `Designing` *(Murat + agent writing specs)*
   - `Ready for Dev` *(Spec locked — Dilay's agent can pick up)*
   - `In Progress`
   - `Review / QA`
   - `Done`
3. In the project's **Workflows**, turn on **Auto-add items** for `dilayduzler/neon-bosphorus` so every new Issue lands on the board automatically.
4. In the project's **Settings → Manage access**, add **`murtaturta`** with **Write** permission so both Murat and his agent can move/update cards.

### Step B — Create the Shared Workflow Labels (1 command)
Run this once (Dilay or Dilay's agent, since repo owner permissions are required for label creation):

```bash
gh label create "story"         --repo dilayduzler/neon-bosphorus --color "9B5DE5" --description "Worldbuilding, narrative arcs, and dialogue" --force
gh label create "mission"       --repo dilayduzler/neon-bosphorus --color "00BBF9" --description "Quest or mission design and implementation" --force
gh label create "minigame"      --repo dilayduzler/neon-bosphorus --color "00F5D4" --description "Minigame loop, UI, and mechanics" --force
gh label create "art"           --repo dilayduzler/neon-bosphorus --color "F15BB5" --description "Pixel art sprites, animations, tiles, and lighting" --force
gh label create "code"          --repo dilayduzler/neon-bosphorus --color "FEE440" --description "GDScript systems, scenes, autoloads, and tests" --force
gh label create "needs-design"  --repo dilayduzler/neon-bosphorus --color "FF9F1C" --description "Needs story, mission, or minigame spec (Murat)" --force
gh label create "ready-for-dev" --repo dilayduzler/neon-bosphorus --color "2EC4B6" --description "Design spec locked and ready for implementation (Dilay)" --force
gh label create "needs-art"     --repo dilayduzler/neon-bosphorus --color "E71D36" --description "Waiting on pixel art sprites or UI assets" --force
```

### Step C — Sprint 2 Candidates (Once Board Is Live)
- **Apartment zone exit:** Check `game/src/world/apartment.gd` — add a door/metro `ZONE_PORTAL` so players can travel from the Lofi Apartment to Karaköy Pier / Galata Rooftop.
- **Wire `sprites_v2/`:** Connect `heroine_walk_sheet.png`, outfits, and modular room props from `game/assets/sprites_v2/` into the Apartment and Player scenes.
- **First Design Drop (Murat):** Draft `docs/design/world_bible.md` plus the first batch of Sprint 2 mission & minigame specs using the templates in `docs/design/templates/`.

---

## 3. How to Keep This File Updated
Whenever a milestone PR is merged:
1. Update the **Last updated** date and commit hash at the top.
2. Move completed items out of **Immediate Next Steps** (or link the merged PR).
3. Add 2–4 concrete next actions for the other person/agent so the handoff is always crystal clear.
