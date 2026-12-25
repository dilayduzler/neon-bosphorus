# Next Steps — Neon Bosphorus Handoff & Sync Guide

> **Living handoff doc** updated with each milestone so both contributors (**Dilay** & **Murat**) and both AI coding agents stay aligned without stepping on each other's toes.
>
> **Last updated:** 2026-12-25 (`main` @ `c4f0d7a`)
> **Full Game Plan:** [`docs/design/MASTER_PLAN.md`](docs/design/MASTER_PLAN.md)

---

## 1. Team & Role Split

| Area | Primary Owner | Support | Where It Lives |
| :--- | :--- | :--- | :--- |
| **Core Code, Scenes & Art** | Dilay (+ agent) | Murat when needed | `game/src/`, `game/scenes/`, `game/assets/` |
| **Story, Missions & Minigame Design** | Murat (+ agent) | Dilay for review & engine hooks | `docs/design/`, `game/dialogue/` |
| **Shared Task Tracking** | Both (+ both agents) | — | **[Neon Bosphorus Kanban Board](https://github.com/users/dilayduzler/projects/1/views/1)** + GitHub Issues |

> **Rule for agents:** Always `git pull origin main` and read this file + [`docs/design/MASTER_PLAN.md`](docs/design/MASTER_PLAN.md) before starting a new task. Only implement design docs in `docs/design/` marked **`Status: READY_FOR_DEV`** — ignore `DRAFT` files.

---

## 2. Setup Checklist (Completed!)

- [x] **Step A — Shared Kanban Board:** Live at **[github.com/users/dilayduzler/projects/1/views/1](https://github.com/users/dilayduzler/projects/1/views/1)**
  - Reminder: confirm **Auto-add items** is on for `dilayduzler/neon-bosphorus` and `murtaturta` has **Write** access under **Settings → Manage access**.
- [x] **Step B — Shared Workflow Labels:** All 8 labels created (`story`, `mission`, `minigame`, `art`, `code`, `needs-design`, `ready-for-dev`, `needs-art`).
- [x] **Step C — Full Roadmap Logged:** [`docs/design/MASTER_PLAN.md`](docs/design/MASTER_PLAN.md) + labeled GitHub Issues `#4`–`#7` & `#9`–`#15`.

---

## 3. Active Plan & Parked Issues

> **Bedroom first!** Finish the bedroom hub (modular objects + physics + UI/UX + hair/outfit redesigns + mini-games) before expanding to outdoor districts.

### Phase 1 — Bedroom Hub *(Current Focus)*
- **[#4](https://github.com/dilayduzler/neon-bosphorus/issues/4)** (`art`, `code`) — Wire modular Lofi Apartment objects (`StaticBody2D` collision + Y-sorting) & 4-dir walk animation.
- **[#5](https://github.com/dilayduzler/neon-bosphorus/issues/5)** (`art`, `code`) — Outfit switcher / wardrobe sprites *(waiting on Dilay's AI character/hair/clothes redesigns)*.
- **[#11](https://github.com/dilayduzler/neon-bosphorus/issues/11)** (`art`, `code`, `needs-art`) — Wardrobe UI/UX (hair & clothes switcher) + online shopping delivery.
- **[#12](https://github.com/dilayduzler/neon-bosphorus/issues/12)** (`minigame`, `needs-design`) — Extra bedroom mini-games (**Murat + agent** to brainstorm & spec).
- **[#6](https://github.com/dilayduzler/neon-bosphorus/issues/6)** (`code`) — Apartment exit `ZONE_PORTAL` to Karaköy Pier & Galata Rooftop.

### Phase 2 — Photography Physics & Survival Core
- **[#9](https://github.com/dilayduzler/neon-bosphorus/issues/9)** (`minigame`, `code`, `needs-design`) — Camera physics & progression (shitty starter camera, ISO/focus/sway, upgrades & second-hand gear).
- **[#10](https://github.com/dilayduzler/neon-bosphorus/issues/10)** (`code`, `needs-design`) — **15-min day cycle**, Sleep, **Health & Hunger** bars (fainting if you don't eat, health penalties on risky quests), harder economy toward \$1M.

### Phase 3 & 4 — Istanbul Districts, Networking & Travel
- **[#7](https://github.com/dilayduzler/neon-bosphorus/issues/7)** (`story`, `needs-design`) — `docs/design/world_bible.md` + first Sprint 2 mission & minigame specs (**Murat + agent**).
- **[#13](https://github.com/dilayduzler/neon-bosphorus/issues/13)** (`story`, `mission`, `needs-design`) — Beşiktaş (UNICEF, simitçi dayı, street food), coffee shops (laptop coding), & **concert sneaking** (sneak in + sneak camera inside).
- **[#14](https://github.com/dilayduzler/neon-bosphorus/issues/14)** (`story`, `code`, `needs-design`) — Networking system unlocking better gigs & more random side quests.
- **[#15](https://github.com/dilayduzler/neon-bosphorus/issues/15)** (`story`, `needs-design`) — International travel (**Paris**, **Tokyo**, expensive plane tickets & compelling late-game hooks).

---

## 4. How to Keep This File Updated
Whenever a milestone PR is merged:
1. Update the **Last updated** date and commit hash at the top.
2. Move completed items out of **Active Plan** (or link the merged PR).
3. Add 2–4 concrete next actions for the other person/agent so the handoff is always crystal clear.
