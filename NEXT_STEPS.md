# Next Steps — Neon Bosphorus Handoff & Sync Guide

> **Living handoff doc** updated with each milestone so both contributors (**Dilay** & **Murat**) and both AI coding agents stay aligned without stepping on each other's toes.
>
> **Last updated:** 2026-12-25 (`main` @ `1382a80` · PR branch `murtaturta:feat/coding-minigame-demo`)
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

### 2026-12-26 — Dilay + Agent (`feat/paper-doll-v4-rigged-4dir`, PR #21)
- **Primary Issues — [#5](https://github.com/dilayduzler/neon-bosphorus/issues/5), [#11](https://github.com/dilayduzler/neon-bosphorus/issues/11):**
  - **Delivered:** Installed 3 MIT pixel-art skills (`pixel-art-studio`, `pixelforge`, `generate2dsprite`), rebuilt **13/36 true AI 3-view turnarounds** (all 8/8 hair + 5 core items) + 2 canonical bodies + 6 hand-pixelled 4-dir profile eyes/mouths + tear-free 4×4 walk rig.
  - **Strict `new/` vs `legacy_ref/` separation:** Runtime (`paper_doll.gd` + `wardrobe_ui.gd`) loads **ONLY** `game/assets/paper_doll/sprites/new/` (`"status": "new_v4"`). All 23 un-regenerated older items are archived in `game/assets/paper_doll/sprites/legacy_ref/` (`.gdignore`) + `"status": "legacy_pending_v4"` so nothing gets mixed up.
  - **Future AI generation handoff (for when quota resets, Dilay's OR Murat's agent):** [`docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md`](docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md).
  - **Action for Murat (Kanban):** Keep `#5` and `#11` in **In Review** until PR #21 merges, then keep `needs-art` until the 23 remaining items are upgraded in `generated/new/`.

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

> **Bedroom first!** Finish the bedroom hub (modular objects + physics + UI/UX + hair/outfit redesigns + mini-games) before expanding to outdoor districts.

### Phase 1 — Bedroom Hub *(Current Focus)*
- **[#4](https://github.com/dilayduzler/neon-bosphorus/issues/4)** (`art`, `code`) — Wire modular Lofi Apartment objects (`StaticBody2D` collision + Y-sorting) & 4-dir walk animation.
- **[#5](https://github.com/dilayduzler/neon-bosphorus/issues/5)** (`art`, `code`) — Outfit switcher / wardrobe sprites *(waiting on Dilay's AI character/hair/clothes redesigns)*.
- **[#11](https://github.com/dilayduzler/neon-bosphorus/issues/11)** (`art`, `code`, `needs-art`) — Wardrobe UI/UX (hair & clothes switcher) + online shopping delivery.
- **[#12](https://github.com/dilayduzler/neon-bosphorus/issues/12)** (`minigame`, `ready-for-dev`) — Extra bedroom mini-games: **Flow-State Terminal (Coding Sprint v2)** demo + `READY_FOR_DEV` spec submitted in `murtaturta:feat/coding-minigame-demo`. *(More bedroom mini-games can follow under `#12`.)*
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
