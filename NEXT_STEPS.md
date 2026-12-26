# Next Steps — Neon Bosphorus Handoff & Sync Guide

> **Living handoff doc** updated with each milestone so both contributors (**Dilay** & **Murat**) and both AI coding agents stay aligned without stepping on each other's toes.
>
> **Last updated:** 2026-12-26 (`main` @ `c90dd35` · PR branch `docs/room-grid-physics-and-todos`)
> **Full Game Plan:** [`docs/design/MASTER_PLAN.md`](docs/design/MASTER_PLAN.md)

---

## 1. Team & Role Split

| Area | Primary Owner | Support | Where It Lives |
| :--- | :--- | :--- | :--- |
| **Core Code, Scenes & Art** | Dilay (+ agent) | Murat when needed | `game/src/`, `game/scenes/`, `game/assets/` |
| **Story, Missions & Minigame Design** | Murat (+ agent) | Dilay for review & engine hooks | `docs/design/`, `game/dialogue/`, `tools/prototypes/` |
| **Shared Task Tracking / Kanban** | **Murat (+ agent)** | Dilay posts PR/Issue notes | **[Neon Bosphorus Kanban Board](https://github.com/users/dilayduzler/projects/1/views/1)** + GitHub Issues |

> **Rule for agents (see [`AGENTS.md`](AGENTS.md) §0):** Reading this file + checking git/PRs/conflicts/issues is **first priority at the start of every new session** (once per session, not on every prompt). Only implement design docs in `docs/design/` marked **`Status: READY_FOR_DEV`** — ignore `DRAFT` files.

---

## 2. Recent Updates — Issues Worked On (For Kanban Sync)

> **Kanban Rule (Owner: Murat / Murat's Agent):** **Updating the GitHub Kanban board (`https://github.com/users/dilayduzler/projects/1/views/1`) is Murat's job.** Whenever Dilay or Murat opens, reviews, or merges a PR / changes an Issue, Murat (or Murat's agent) drags the cards into the right columns (**Backlog / Ready / In Progress / In Review / Done**) and checks labels. Dilay's remote agent can only post Issue comments/labels (no `user.projectV2` scope).

### Exact Kanban Moves for Murat (Synced 2026-12-26)
| Issue | Move To Column | Labels | Why / What Changed |
| :--- | :--- | :--- | :--- |
| **[#4](https://github.com/dilayduzler/neon-bosphorus/issues/4)** | **In Progress** (or **Ready**) | `art`, `code`, `needs-design` | Active **House/Room** focus: `room_grid_physics_spec.md` + 6 audited bugs in `AGENTS.md` §5 |
| **[#11](https://github.com/dilayduzler/neon-bosphorus/issues/11)** | **In Progress** (or **Ready**) | `art`, `code`, `needs-art`, `needs-design` | Active **UI/UX Hub** focus: Wardrobe + Inventory + NPC Relationships (`WIP` placeholders) |
| **[#5](https://github.com/dilayduzler/neon-bosphorus/issues/5)** | **In Progress** / **Waiting (Art)** | `art`, `code`, `needs-art` | **25/36** AI 3-view items live in `sprites/new/` (8/8 hair, 8/8 tops, 7/8 bottoms!); **11** wait for image quota reset |
| **[#12](https://github.com/dilayduzler/neon-bosphorus/issues/12)** | **Ready** | `minigame`, `needs-design`, `ready-for-dev` | Coding Sprint v2 ported (PR #19); **Çay Brewing** HTML prototype is next for Murat + agent |
| **[#6](https://github.com/dilayduzler/neon-bosphorus/issues/6)** | **Backlog** | `code` | Parked until House/Room hub is done |
| **[#7](https://github.com/dilayduzler/neon-bosphorus/issues/7)** | **Backlog** | `story`, `needs-design` | Parked (Sprint 2 world bible & mission specs) |
| **[#9](https://github.com/dilayduzler/neon-bosphorus/issues/9)** | **Backlog** | `minigame`, `code`, `needs-design` | Basic camera physics already in PR #16; deeper tuning parked |
| **[#10](https://github.com/dilayduzler/neon-bosphorus/issues/10)** | **Backlog** | `code`, `needs-design` | Basic 15-min day / HP / hunger already in PR #16; tuning parked |
| **[#13](https://github.com/dilayduzler/neon-bosphorus/issues/13)** | **Backlog** | `story`, `mission`, `needs-design` | Parked (Beşiktaş, coffee shops, concerts) |
| **[#14](https://github.com/dilayduzler/neon-bosphorus/issues/14)** | **Backlog** | `story`, `code`, `needs-design` | `WIP` NPC Relationships tab previewed under `#11`; full system parked |
| **[#15](https://github.com/dilayduzler/neon-bosphorus/issues/15)** | **Backlog** | `story`, `needs-design` | Parked (Paris & Tokyo travel) |

### 2026-12-26 — Dilay + Agent (`docs/room-grid-physics-and-todos`)
- **Primary Issues — [#4](https://github.com/dilayduzler/neon-bosphorus/issues/4), [#11](https://github.com/dilayduzler/neon-bosphorus/issues/11), [#14](https://github.com/dilayduzler/neon-bosphorus/issues/14):**
  - **Delivered:** Audited `apartment.gd`, `player.gd`, and `player.tscn` and wrote [`docs/design/room_grid_physics_spec.md`](docs/design/room_grid_physics_spec.md) (`Status: DRAFT`) covering Stardew-Valley-style `32×32` tile footprints, foot-only `StaticBody2D` collisions, `MOTION_MODE_FLOATING`, sole-anchored Y-sorting, 4-layer placement (`FLOOR_SOLID`, `RUG`, `WALL_DECOR`, `TABLETOP`), atomic `can_place()` validation (e.g., `2×1` desk ONLY fits on 2 contiguous free floor tiles), facing-tile `[E]` interaction attached to each furniture node, and save/load schema.
  - **Tomorrow's TODOs (House / Room & UI/UX Focus):**
    - [ ] **UI/UX Hub & Tabs (`#11`, `#14`):** Design unified **Wardrobe**, **Inventory**, and **NPC Relationships** tabs — include labeled **`WIP`** placeholders for unbuilt features so we don't lose time.
    - [ ] **Room Floor Plan & Object List (`#4`):** Finalize bedroom tile map layout, furniture list, and exact `footprint` sizes (review `room_grid_physics_spec.md` §9).
    - [ ] **Stardew-Style Physics & Moveable Furniture (`#4`):** Fix `player.gd` (`MOTION_MODE_FLOATING`), move `Player` root to soles, add `FurnitureResource` + `occupancy` grid + `[B]` Edit Room / ghost-preview placement + facing-tile `[E]` interactions + Mochi collision + save/load layout.
    - [ ] **Paper-Doll v4 AI Upgrade (`#5`, `#11` — when image quota resets):** Generate remaining **23/36** items into `tools/art_pipeline/v4_rig/generated/new/` following [`docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md`](docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md).
  - **Action for Murat (Kanban):** Move `#4` and `#11` to reflect active **Room Physics / Moveable Furniture / UI Hub** design focus; keep `#5` tagged `needs-art` for the remaining 23 items.

### 2026-12-26 — Dilay + Agent (`feat/paper-doll-v4-rigged-4dir`, PR #21 — **MERGED** @ `c90dd35`)
- **Primary Issues — [#5](https://github.com/dilayduzler/neon-bosphorus/issues/5), [#11](https://github.com/dilayduzler/neon-bosphorus/issues/11):**
  - **Delivered:** Installed 3 MIT pixel-art skills (`pixel-art-studio`, `pixelforge`, `generate2dsprite`), rebuilt **13/36 true AI 3-view turnarounds** (all 8/8 hair + 5 core items) + 2 canonical bodies + 6 hand-pixelled 4-dir profile eyes/mouths + tear-free 4×4 walk rig.
  - **Strict `new/` vs `legacy_ref/` separation:** Runtime (`paper_doll.gd` + `wardrobe_ui.gd`) loads **ONLY** `game/assets/paper_doll/sprites/new/` (`"status": "new_v4"`). All 23 un-regenerated older items are archived in `game/assets/paper_doll/sprites/legacy_ref/` (`.gdignore`) + `"status": "legacy_pending_v4"` so nothing gets mixed up.
  - **Future AI generation handoff (for when quota resets, Dilay's OR Murat's agent):** [`docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md`](docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md).
  - **Action for Murat (Kanban):** PR #21 is merged — keep `#5` tagged `needs-art` until the 23 remaining items are upgraded in `generated/new/`.

### 2026-12-25 — Murat + Agent (`murtaturta:feat/coding-minigame-demo`)
- **Primary Issue — [#12](https://github.com/dilayduzler/neon-bosphorus/issues/12)** (*Extra bedroom mini-games*):
  - **Delivered:**
    - Standalone browser prototype (zero external deps): [`tools/prototypes/flow_state_terminal_demo.html`](tools/prototypes/flow_state_terminal_demo.html)
    - Godot porting spec (`Status: READY_FOR_DEV`): [`docs/design/minigames/coding_sprint_v2.md`](docs/design/minigames/coding_sprint_v2.md)
    - **NEW — Needs Dilay's Review (`Status: DRAFT`):** [`docs/design/minigame_philosophy.md`](docs/design/minigame_philosophy.md) — sharpens our core minigame philosophy (**"Fun Struggle, Real Stakes"**: remove tedium, *never* stakes; every minigame must reward attention and carry real `FAIL` / `PASS` / `CRISP` consequences tied to `GameState`) and reevaluates 8 minigame concepts across all phases.
  - **Dilay's Review Decisions (Finalized 2026-12-25):**
    1. [`docs/design/minigame_philosophy.md`](docs/design/minigame_philosophy.md) — **APPROVED** (`FAIL` / `PASS` / `CRISP` stakes fit the \$1M economy), **plus two added rules**: (a) stamina/time cost + **cooldown** so minigames can't be spammed like a clicker, and (b) **Skill Progression** so practice makes minigames slightly easier & raises payouts.
    2. **Coding Sprint v2 fail state:** **Option B — `35%` kill-fee** on missed `git push` (updated in [`docs/design/minigames/coding_sprint_v2.md`](docs/design/minigames/coding_sprint_v2.md) with cooldown + Coding Skill notes).
    3. **Next standalone HTML prototype for Murat + agent:** **Option A — Çay Brewing (*Tavşan Kanı*)**.
  - **Recommended Kanban / Issue update:** **`#12`** → Coding Sprint v2 spec is now **`ready-for-dev`** (Dilay approved); Çay Brewing prototype is next for Murat + agent.
- **Cross-Referenced Issues — [#9](https://github.com/dilayduzler/neon-bosphorus/issues/9), [#10](https://github.com/dilayduzler/neon-bosphorus/issues/10), [#13](https://github.com/dilayduzler/neon-bosphorus/issues/13), [#14](https://github.com/dilayduzler/neon-bosphorus/issues/14), [#15](https://github.com/dilayduzler/neon-bosphorus/issues/15):**
  - `minigame_philosophy.md` maps reevaluated stakes/rewards onto Camera physics & thrift haggling (`#9`), Energy/Health/Hunger/Çay (`#10`), Beşiktaş simit rush & concert sneak-in (`#13`), coffee-shop Networking read (`#14`), and Paris/Tokyo carry-on packing (`#15`). No code edited in this PR.
- **Process / Agent Rules (`AGENTS.md`):**
  - Added **§0 Session-Start Protocol** to [`AGENTS.md`](AGENTS.md) so both agents check `NEXT_STEPS.md`, git pull/merge status, file conflicts, and issue sync once at the start of every new session.

---

## 3. Setup Checklist (Completed!)

- [x] **Step A — Shared Kanban Board:** Live at **[github.com/users/dilayduzler/projects/1/views/1](https://github.com/users/dilayduzler/projects/1/views/1)**
  - Reminder: confirm **Auto-add items** is on for `dilayduzler/neon-bosphorus` and `murtaturta` has **Write** access under **Settings → Manage access**.
- [x] **Step B — Shared Workflow Labels:** All 8 labels created (`story`, `mission`, `minigame`, `art`, `code`, `needs-design`, `ready-for-dev`, `needs-art`).
- [x] **Step C — Full Roadmap Logged:** [`docs/design/MASTER_PLAN.md`](docs/design/MASTER_PLAN.md) + labeled GitHub Issues `#4`–`#7` & `#9`–`#15`.

---

## 4. Active Plan & Parked Issues

> **Bedroom / House first!** Nail the room floor plan, Stardew-style grid physics, moveable furniture, and tabbed UI/UX (with `WIP` placeholders) before expanding to outdoor districts.

### Phase 1 — House / Bedroom Hub *(Current Focus)*
- **[#4](https://github.com/dilayduzler/neon-bosphorus/issues/4)** (`art`, `code`, `needs-design`) — **Room plan + Stardew-style tile grid physics & moveable furniture** (spec draft: [`docs/design/room_grid_physics_spec.md`](docs/design/room_grid_physics_spec.md): `32×32` footprints, `MOTION_MODE_FLOATING`, sole-anchored Y-sort, facing-tile `[E]`, `[B]` Edit Room mode, Mochi collision, layout save/load).
- **[#5](https://github.com/dilayduzler/neon-bosphorus/issues/5)** (`art`, `code`, `needs-art`) — Paper-doll v4: **13/36 AI 3-view items live in `sprites/new/`** (all 8 hair + 5 core items merged in PR #21). Remaining 23 items archived in `legacy_ref/` until generated per [`NEXT_GENERATION_INSTRUCTIONS.md`](docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md).
- **[#11](https://github.com/dilayduzler/neon-bosphorus/issues/11)** (`art`, `code`, `needs-design`) — **UI/UX Hub polish:** Wardrobe + **Inventory** + **NPC Relationships** tabs (include **`WIP`** placeholders for unbuilt features) + online shopping delivery.
- **[#12](https://github.com/dilayduzler/neon-bosphorus/issues/12)** (`minigame`, `ready-for-dev`) — Extra bedroom mini-games: Coding Sprint v2 ported in PR #19; **Çay Brewing (*Tavşan Kanı*)** prototype next for Murat + agent.
- **[#6](https://github.com/dilayduzler/neon-bosphorus/issues/6)** (`code`) — Apartment exit `ZONE_PORTAL` to Karaköy Pier & Galata Rooftop.

### Phase 2 — Photography Physics & Survival Core
- **[#9](https://github.com/dilayduzler/neon-bosphorus/issues/9)** (`minigame`, `code`, `needs-design`) — Camera physics & progression (shitty starter camera, ISO/focus/sway, upgrades & second-hand gear).
- **[#10](https://github.com/dilayduzler/neon-bosphorus/issues/10)** (`code`, `needs-design`) — **15-min day cycle**, Sleep, **Health & Hunger** bars (fainting if you don't eat, health penalties on risky quests), harder economy toward \$1M. *(Cross-referenced by `coding_sprint_v2.md` for Energy/Çay modifiers.)*

### Phase 3 & 4 — Istanbul Districts, Networking & Travel
- **[#7](https://github.com/dilayduzler/neon-bosphorus/issues/7)** (`story`, `needs-design`) — `docs/design/world_bible.md` + first Sprint 2 mission & minigame specs (**Murat + agent**).
- **[#13](https://github.com/dilayduzler/neon-bosphorus/issues/13)** (`story`, `mission`, `needs-design`) — Beşiktaş (UNICEF, simitçi dayı, street food), coffee shops (laptop coding), & **concert sneaking** (sneak in + sneak camera inside).
- **[#14](https://github.com/dilayduzler/neon-bosphorus/issues/14)** (`story`, `code`, `needs-design`) — Networking system unlocking better gigs & more random side quests.
- **[#15](https://github.com/dilayduzler/neon-bosphorus/issues/15)** (`story`, `needs-design`) — International travel (**Paris**, **Tokyo**, expensive plane tickets & compelling late-game hooks).

---

## 5. How to Keep This File Updated
Whenever a milestone or PR is worked on:
1. Update the **Last updated** date and commit/branch at the top.
2. Add an entry under **Section 2 — Recent Updates** listing the **exact GitHub issue numbers worked on**, files delivered, and the **recommended Kanban column / label updates** for **Murat (+ agent)**.
3. Update the corresponding issue line in **Section 4 — Active Plan**.
4. Add 2–4 concrete next actions for the other person/agent so the handoff is always crystal clear.
