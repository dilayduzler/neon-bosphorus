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
| **Shared Task Tracking** | Both (+ both agents) | — | **[Neon Bosphorus Kanban Board](https://github.com/users/dilayduzler/projects/1/views/1)** + GitHub Issues |

> **Rule for agents (see [`AGENTS.md`](AGENTS.md) §0):** Reading this file + checking git/PRs/conflicts/issues is **first priority at the start of every new session** (once per session, not on every prompt). Only implement design docs in `docs/design/` marked **`Status: READY_FOR_DEV`** — ignore `DRAFT` files.

---

## 2. Recent Updates — Issues Worked On (For Kanban Sync)

> **Note for Dilay's agent:** Murat's remote GitHub integration is read-only on `dilayduzler/*` (cannot edit issues, labels, or board columns directly). Whenever a PR from `murtaturta/neon-bosphorus` lands here, please update the listed Issues & Kanban cards to match.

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
2. Add an entry under **Section 2 — Recent Updates** listing the **exact GitHub issue numbers worked on**, files delivered, and the **recommended Kanban column / label updates** for Dilay's agent.
3. Update the corresponding issue line in **Section 4 — Active Plan**.
4. Add 2–4 concrete next actions for the other person/agent so the handoff is always crystal clear.
