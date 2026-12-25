# Next Steps — Neon Bosphorus Handoff & Sync Guide

> **Living handoff doc** updated with each milestone so both contributors (**Dilay** & **Murat**) and both AI coding agents stay aligned without stepping on each other's toes.
>
> **Last updated:** 2026-12-25 (`main` @ `c4f0d7a`)

---

## 1. Team & Role Split

| Area | Primary Owner | Support | Where It Lives |
| :--- | :--- | :--- | :--- |
| **Core Code, Scenes & Art** | Dilay (+ agent) | Murat when needed | `game/src/`, `game/scenes/`, `game/assets/` |
| **Story, Missions & Minigame Design** | Murat (+ agent) | Dilay for review & engine hooks | `docs/design/`, `game/dialogue/` |
| **Shared Task Tracking** | Both (+ both agents) | — | **[Neon Bosphorus Kanban Board](https://github.com/users/dilayduzler/projects/1/views/1)** + GitHub Issues |

> **Rule for agents:** Always `git pull origin main` and read this file before starting a new task. Only implement design docs in `docs/design/` marked **`Status: READY_FOR_DEV`** — ignore `DRAFT` files.

---

## 2. Setup Checklist (Completed!)

- [x] **Step A — Shared Kanban Board:** Live at **[github.com/users/dilayduzler/projects/1/views/1](https://github.com/users/dilayduzler/projects/1/views/1)**
  - Reminder: confirm **Auto-add items** is on for `dilayduzler/neon-bosphorus` and `murtaturta` has **Write** access under **Settings → Manage access**.
- [x] **Step B — Shared Workflow Labels:** All 8 labels created on `dilayduzler/neon-bosphorus` (`story`, `mission`, `minigame`, `art`, `code`, `needs-design`, `ready-for-dev`, `needs-art`).
- [x] **Starter GitHub Issues Seeded:** Issues `#4`–`#7` created with workflow labels (see parked notes below).

---

## 3. Parked Notes — Sprint 2 Ideas (Waiting for Dilay's Plan)

> **Do not start implementing `game/` code for these yet.** Dilay is sharing her finalized plan before Sprint 2 coding begins.

- **[#4 — Wire `game/assets/sprites_v2/` into modular Lofi Apartment](https://github.com/dilayduzler/neon-bosphorus/issues/4)** (`art`, `code`)
  - Replace the static baked background with individual room objects (`obj_coding_desk.png`, `obj_desk_chair.png`, `obj_bed.png`, `obj_vinyl_cabinet.png`, `obj_bookshelf.png`, `obj_monstera_plant.png`, `obj_cat_mochi.png`, `obj_nightstand.png`, `obj_speaker.png`, `obj_persian_rug.png`, `tile_dark_wood_floor.png`, `room_window_backdrop.png`).
  - Add per-object `StaticBody2D` collisions + Y-sorting so the player cannot walk over furniture and properly passes behind/in front of objects.
  - Switch the player sprite to a 4-direction `AnimatedSprite2D` using `heroine_walk_sheet.png` (showing the chunky blonde highlights down the back hair).
- **[#5 — Add outfit switcher / wardrobe system](https://github.com/dilayduzler/neon-bosphorus/issues/5)** (`art`, `code`)
  - Support switching between the 3 outfits in `game/assets/sprites_v2/`: `outfit_goth_punk.png`, `outfit_crimson_lolita.png`, and `outfit_cyber_hoodie.png` (plus matching walk sheets when approved).
- **[#6 — Add Apartment door/metro `ZONE_PORTAL`](https://github.com/dilayduzler/neon-bosphorus/issues/6)** (`code`)
  - Add an exit `ZONE_PORTAL` in `game/src/world/apartment.gd` so players can travel seamlessly between the Lofi Apartment, Karaköy Pier, and Galata Rooftop.
- **[#7 — First Design Drop (Murat)](https://github.com/dilayduzler/neon-bosphorus/issues/7)** (`story`, `needs-design`)
  - Draft `docs/design/world_bible.md` plus the first batch of Sprint 2 mission & minigame specs using the templates in `docs/design/templates/`.

---

## 4. How to Keep This File Updated
Whenever a milestone PR is merged:
1. Update the **Last updated** date and commit hash at the top.
2. Move completed items out of **Parked Notes / Next Steps** (or link the merged PR).
3. Add 2–4 concrete next actions for the other person/agent so the handoff is always crystal clear.
