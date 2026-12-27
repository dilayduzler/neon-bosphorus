# Next Steps — Neon Bosphorus Handoff & Sync Guide

> **Living handoff doc** updated with each milestone so both contributors (**Dilay** & **Murat**) and both AI coding agents stay aligned without stepping on each other's toes.
>
> **Last updated:** 2026-12-26 (`main` @ `d552780` · **PR #33 merged** + **Jan 10 Domestic Milestone** branch `feat/domestic-milestone-housing-hobbies-career`)
> **Full Game Plan:** [`docs/design/MASTER_PLAN.md`](docs/design/MASTER_PLAN.md)

---

## 0. Tracking / Notion Access Blocker (For Murat & Murat's Agent)

> **Action Needed — Read This First:**
> - Task tracking is moving to the Notion page **`Neon Bosphorus — Dev Hub`** (replacing the GitHub Kanban board).
> - **Current blocker:** Dilay's remote agent **is connected** to Notion MCP (`Dilay's Notion` / `dilayduzler@gmail.com`, and Murat Papaker appears as a workspace member), **but `"Neon Bosphorus — Dev Hub"` is completely invisible to `Notion MCP`** (search, shared, recent, private, and teamspace queries all return empty).
> - Dilay tried to grant access on her side and couldn't figure out how to expose the page to the MCP bot yet, so **everything we did, what we're doing next, and all handoff notes are written right here in Git (`NEXT_STEPS.md`)** for **Murat's agent** to read and mirror into Notion.
> - **How to unblock later:**
>   1. If the page lives in Murat's personal Notion workspace, invite/move it into **`Dilay's Notion`**.
>   2. On the **`Neon Bosphorus — Dev Hub`** page, open **`•••` (top right) → `Connections` → add `Notion MCP`**.
>   3. Share the exact Notion page URL in chat if needed.

---

## 1. Team & Role Split

| Area | Primary Owner | Support | Where It Lives |
| :--- | :--- | :--- | :--- |
| **Core Code, Scenes & Art** | Dilay (+ agent) | Murat when needed | `game/src/`, `game/scenes/`, `game/assets/` |
| **Story, Missions & Minigame Design** | Murat (+ agent) | Dilay for review & engine hooks | `docs/design/`, `game/dialogue/`, `tools/prototypes/` |
| **Shared Task Tracking (Notion / Fallback Git)** | **Murat (+ agent)** | Dilay logs updates here in `NEXT_STEPS.md` | Notion **`Neon Bosphorus — Dev Hub`** (synced from `NEXT_STEPS.md` until MCP access is fixed) |

> **Rule for agents (see [`AGENTS.md`](AGENTS.md) §0):** Reading this file + checking git/PRs/conflicts/issues is **first priority at the start of every new session** (once per session, not on every prompt). Only implement design docs in `docs/design/` marked **`Status: READY_FOR_DEV`** — ignore `DRAFT` files.

---

## 2. What We Did — Recent Updates (Synced Through PR #31)

### 2026-12-26 — Dilay + Agent (PR #31 — **MERGED** @ `bae8d9d`)
- **Primary Issues — [#9](https://github.com/dilayduzler/neon-bosphorus/issues/9), [#11](https://github.com/dilayduzler/neon-bosphorus/issues/11), [#14](https://github.com/dilayduzler/neon-bosphorus/issues/14):**
- **Status:** Verified by **Dilay on macOS** ("everything works fine!") · **176/176** headless Godot 4.8 tests pass · **0** errors in `xvfb-run` GL Compatibility visual QA (`01`–`06b`).
- **Delivered:**
  1. **Hotbar & Held-Item Controls (`1–8` / Scroll / `[F]` / Right-Click):**
     - Dual keybinds (`physical_keycode` + `keycode`) in `game/project.godot` & `GameState._ensure_input_actions()` for `hotbar_1`–`hotbar_8`, `use_held_item` (`[F]`), `camera_zoom_in/out` (`=`/`-`), `camera_steady` (`[SHIFT]`), `camera_grid_toggle` (`[G]`).
     - Single-click hotbar slot / **`1–8`** / **Mouse Scroll Wheel** selects slot and visibly holds the item in Dilay's hands (`PaperDoll.HeldItemSprite`, direction-aware z-order, walk bob, eat/use bounce).
     - **`[F]`** or **Right-Click** in world consumes food/drinks or gifts held items when facing/near Mochi, Barista Deniz, or Kaan — cleanly separated from **`[E]`** world interaction.
     - Numbered `1–8` HUD hotbar, centered **Held-Item Action Pill** (`Simit (x2) • [F / RMB] Eat`), HUD auto-hides in `CAMERA` mode, left-rail link renamed to `Gigs [Q]`.
  2. **Movable, Zoomable Photography System (`game/src/activities/photography_system.gd`):**
     - Movable `220×140` viewfinder (Mouse aim or Arrow Keys, while `WASD` walks Dilay slowly at `0.5×`).
     - Live `Camera2D` zoom (`Mouse Wheel`, `+/-`, or compact `14×14` `[-]`/`[+]` buttons), `[SHIFT]` breath steady meter (`0.45×` sway), `[G]` Rule-of-Thirds grid, live AF lock box with subject tag & distance-based focus, optical exposure/grain/color-cast overlay, and a post-snap 5-part breakdown card (`SUBJ / FRM / FOC / EXP / SKL`).
     - Clean raw PNG capture (`await process_frame` + `await RenderingServer.frame_post_draw` so zero UI chrome/AF box/grid/tint is baked in), with subtle starter-cam softness/color-cast/noise baked into the pixels.
  3. **No Free Cash Per Snap + `Lv.0 → Lv.10` Skills + Hardware Ceiling:**
     - Snapping photos pays **`$0`** directly.
     - **Photography** and **Editing** skills both start at **`Lv.0`** (with daily diminishing repeat XP per subject).
     - Beat-Up Starter Cam caps raw score at **`52`** (`Thrift 35mm: 78`, `Pro Mirrorless: 98`).
  4. **Real-Photo `NEONLAB` (`photo_grade.gdshader` + `pc_desktop_ui.gd`):**
     - Live GL Compatibility 4-slider color-grading shader over actual captured PNGs, CPU-graded saved copy (`user://photos/edit_*.png`), one-time Editing Skill XP (`$0` direct cash), and `"OVER-EDITED!"` deep-fried negative-delta penalty.
  5. **6-Tag Taxonomy, 4-Slot Portfolios & 12 Client Gigs (`game_state.gd`, `pc_desktop_ui.gd`, `hub_ui.gd`):**
     - Categories: `cozy`, `landscape`, `portrait`, `street`, `event`, `editorial` with verified vs off-genre (`35%`) weighting, duplicate penalty (`0.85×`), completeness multiplier, and diversity bonus — accessible on **both** PC Desktop (`PORTFOLIO & GIGS STUDIO`) and Cyberpunk Phone (`Skills`, `Gigs`, `Album`).
     - 12 handcrafted gigs across Tiers 0–3: wrong-genre pitches rejected (`0%`), matching strong portfolios win contracts (networking multiplier boosts delivery payout), `CRISP` / `PASS` / `WEAK` / `REJECTED` delivery verdicts, and **`-10 Rep / -8 Net / -1 Heart`** penalties on abandon or missed deadline.
  6. **World Subjects & Apartment Bugfixes:**
     - Multi-tag photographable subjects registered across Apartment (`mochi`, skyline, drums, wardrobe, PC desk), Karaköy Pier, and Galata Rooftop.
     - Fixed bed sleep (`sleep_to_next_day()`) and fridge snack arg order (`eat_food(45, 10, 12, "Late-Night Snack")`).

### 2026-12-26 — Dilay + Agent (PR #24–#30 — **MERGED** @ `beb337d`..`97b56a4`)
- **PR #29–#30 (`a4260ca`, `97b56a4`) — `#11`, `#14`:** Full **UI v3** — Sakura-Moon Cyberpunk Phone Hub with 7 right-edge bookmark tabs (`Bag` / `Look` / `Skills` / `NPCs` / `Gigs` / `Album` / `Map`), free IDLE-only clickable picture-box wardrobe, bottom-center 8-slot hotbar, minimal left vertical HUD links, and **CRT Bosphorus OS v4.0** PC Desktop with inline `TERMINAL` Coding Sprint v2.
- **PR #25–#28 (`c72b207`..`1ff5a1d`) — `#4`, `#5`, `#11`, `#14`:** Starter Apartment (`16×12` main + `6×7` kitchen + open 2-tile doorway), Stardew `32×32` grid physics, `[B]` Carry/Arrange Mode, BFS-wandering Mochi cat, paper-doll face/eye alignment fix, PC desk wired to Coding Sprint v2, deleted 18 unused legacy sprites.
- **PR #24 (`beb337d`) — `#5`:** Paper-Doll v4 Batch 2 — **25/36 AI 3-view items done** (8/8 hair, 8/8 tops, 7/8 bottoms). Remaining 11/36 parked in `sprites/legacy_ref/` (`.gdignore`) until image-gen quota resets.

### 2026-12-26 — Dilay + Agent (PR #21–#23 — **MERGED** @ `c90dd35`..`830b543`)
- **PR #21 (`c90dd35`) — `#5`, `#11`:** Paper-Doll v4 rigged 4-dir rebuild, strict `sprites/new/` vs `sprites/legacy_ref/` separation, AI generation handoff guide (`docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md`).
- **PR #22–#23 (`830b543`) — `#4`:** `docs/design/room_grid_physics_spec.md` + `AGENTS.md` §5 Stardew grid physics rules.

### 2026-12-25 — Murat + Agent (PR #17–#19 — **MERGED**)
- **Primary Issue — [#12](https://github.com/dilayduzler/neon-bosphorus/issues/12):** Coding Sprint v2 (`35%` kill-fee on missed `git push`, anti-spam cooldown, Coding Skill XP) and approved [`docs/design/minigame_philosophy.md`](docs/design/minigame_philosophy.md).

---

## 3. What We Will Do Next (Prioritized TODOs)

> **For Murat's Agent:** Please mirror these items into Notion **`Neon Bosphorus — Dev Hub`**.

### Immediate Next Session (Dilay + Agent)
- [ ] **TOP PRIORITY — Game Dynamics & Economy/XP Progression (`#9`, `#10`, `#12`, `#14`):** Focus deeply on core progression design — how players gain XP, level up skills, earn and spend money, balance Coding vs. Photography vs. Hobbies, meaningful furniture stat upgrades (beyond cosmetics), and pacing all the way toward **`$1,000,000`**. *Flagged by Dilay on 2026-12-26 after PR #36.*
- [ ] **WASD menu navigation & selection (`#11`):** Make **`WASD`** (in addition to Arrow keys and mouse) work inside **all menus** to move focus and choose/confirm items (Cyberpunk Phone tabs/grids/lists, Bosphorus OS windows/apps, Portfolio & Gigs pickers, Wardrobe, Bag). *Flagged by Dilay after playtesting PR #31.*
- [ ] **Beta Player Agent Full Playtest & Notes:** Run a dedicated beta player agent through the entire current game loop (apartment physics, hotbar/held items/gifting, camera aiming/zoom/focus, raw PNG capture, `NEONLAB` editing/deep-fry, portfolios, pitching/wrong-genre rejection, delivery/deadline penalties, coding sprint, wardrobe, Mochi) and compile a structured UX / balance / bug report before the next polish PR.
- [ ] **Paper-Doll v4 Remaining 11/36 Items (`#5`):** Once image-gen quota resets (expected ~21:24 CET Dec 26, 2026), generate the final **11/36** AI 3-view items + 2.5D room furniture sprites per [`docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md`](docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md).

### Murat + Agent Track
- [ ] **Sync Notion `"Neon Bosphorus — Dev Hub"`:** Pull PR #24–#33 + Jan 10 Domestic Milestone status and the TODOs above from this file into Notion; optionally help connect `Notion MCP` to the page so Dilay's agent can read/write directly next session.
- [ ] **Çay Brewing (*Tavşan Kanı*) prototype (`#12`):** Next standalone HTML prototype + Godot porting spec (`Status: READY_FOR_DEV`).
- [ ] **World Bible & District Specs (`#7`, `#13`, `#15`):** Beşiktaş, coffee shops, concert sneaking, and Paris/Tokyo hooks.

### Jan 10 Domestic Milestone (`feat/domestic-milestone-housing-hobbies-career` — Sync to Notion)
- **Milestone Goal (by Jan 10):** Ship a complete, deeply replayable **domestic life-sim** before expanding out into full Istanbul districts — 3 upgradeable apartments, a live furniture shop & room decorator, interactive household hobbies, 2 complete creative careers (Coding + Photography), cozy procedural SFX, and real financial progression toward `$1,000,000`.
- **PR #33 (`d552780` — MERGED, `#4`, `#9`, `#11`, `#14`):** Beta playtest polish pass — `InputMode` safety guards, full **`WASD` menu navigation & selection** across Cyberpunk Phone & Bosphorus OS, repeatable photo gigs & economy tuning.
- **Jan 10 Domestic Milestone (`PR #35` @ `7e4257d` — MERGED, + HUD v4 & Çay Removal PR):**
  - **3 Apartment Tiers (`GameState.APARTMENT_CATALOG` + `RoomGridManager.configure_floor_plan`):** *Kadıköy Starter Loft* (`$0`), *Cihangir Artist Loft* (`$4,500`, `+10 Max EN`), and *Bosphorus Cyber Penthouse* (`$18,000`), with dynamic floor plans, live HUD short-name display (`Starter Loft` / `Cihangir Loft` / `Penthouse`), and Phone Map ownership readout (`Active: <name> (X/3 owned)`).
  - **Furniture Shop & Decorator:** 6-piece `FURNITURE_SHOP_CATALOG`, buy/store/place persistence, and Stardew `32×32` grid placement integration.
  - **Household Hobbies & Buffs:** Live **Music (`Lv.0–10`)** skill, 3 home-cooking recipes (`COOK_RECIPES`), Lofi buff timer (`-25%` hunger drain) with live HUD buff pill (`♪ Lofi %dm`), plant watering, and bookshelf study.
  - **Çay Brewing Minigame Restored to `WIP` (Murat's Ownership):** Removed our placeholder Çay Brewing minigame (`hobby_minigames_ui.gd` `"cay"` mode, `complete_cay_brew()`, `cay_buff_mins`, `cay_skill_xp`) so **Murat's Çay Brewing (*Tavşan Kanı*)** prototype/spec remains the single source of truth. `sink_cay`, `espresso_bar`, and Phone `Skills → Çay` are back to `WIP`.
  - **HUD v4 Redesign (`hud.gd`):** Compact top-left wallet/clock pill (clears Istanbul window), compact top-right visual vitals card with thin color-coded `HP`/`FD`/`EN` pixel bars, bottom-left `Phone [TAB]` dock button replacing the PC-desk-covering 7-row vertical rail, and non-overlapping toast placement across all modes (`PC_DESKTOP` toast cleanly above taskbar).
  - **2 Full Creative Careers:** Photography career (viewfinder, `NEONLAB`, 6 portfolios, 12 gigs) + expanded Coding career with high-tier sprints (`saas_backend_sprint.tres` `$1,150`, `neon_architecture_retainer.tres` `$3,200`).
  - **Cozy Procedural Audio (`SfxManager` autoload):** 16-bit `22050Hz` procedural `AudioStreamWAV` synth (`click`, `cash`, `shutter`, `purr`, `eat`, `cay`, `beat`, `fail`, `levelup`) auto-wired to `EventBus`.

---

## 4. Active Plan & Parked Issues

### Phase 1 — House / Bedroom Hub & Core Loops
- **[#4](https://github.com/dilayduzler/neon-bosphorus/issues/4)** (`art`, `code`, `needs-design`) — **In Review / Testing:** Starter Apartment (`16×12` + `6×7`), Stardew `32×32` grid physics, `[B]` Carry Mode, wandering Mochi cat, bed/fridge fixes live (PR #25, #31). Swapping placeholder blocks for final 2.5D sprites later.
- **[#5](https://github.com/dilayduzler/neon-bosphorus/issues/5)** (`art`, `code`, `needs-art`) — **Waiting (Art Quota):** **25/36** AI 3-view items live in `sprites/new/` (PR #21, #24, #26). **11/36** remain.
- **[#11](https://github.com/dilayduzler/neon-bosphorus/issues/11)** (`art`, `code`, `needs-design`, `needs-art`) — **In Progress:** UI v3 + Hotbar/Held-Item Controls (`1–8` / Scroll / `[F]` / RMB) live (PR #29–#31). **Next:** `WASD` menu navigation + Beta Player Agent UX pass.
- **[#12](https://github.com/dilayduzler/neon-bosphorus/issues/12)** (`minigame`, `ready-for-dev`) — **Ready:** Coding Sprint v2 ported & running inline in PC `TERMINAL` (PR #19, #30). **Çay Brewing** prototype next for Murat + agent.
- **[#6](https://github.com/dilayduzler/neon-bosphorus/issues/6)** (`code`) — Apartment exit `ZONE_PORTAL` to Karaköy Pier & Galata Rooftop. *(Backlog)*

### Phase 2 — Photography Career & Survival Core
- **[#9](https://github.com/dilayduzler/neon-bosphorus/issues/9)** (`minigame`, `code`, `needs-design`) — **In Review / Testing (Core Loop Done!):** Movable/zoomable viewfinder, clean raw PNGs, starter-cam `max_raw_score=52`, `$0` per snap, **Photography & Editing `Lv.0→10` skills**, live `NEONLAB` shader editor, 6-tag 4-slot Portfolios, and 12 Client Gigs live on `main` (PR #31). Tuning via Beta Player Agent next.
- **[#10](https://github.com/dilayduzler/neon-bosphorus/issues/10)** (`code`, `needs-design`) — Basic 15-min day / HP / hunger already in PR #16; deeper economy tuning parked. *(Backlog)*

### Phase 3 & 4 — Istanbul Districts, Networking & Travel
- **[#14](https://github.com/dilayduzler/neon-bosphorus/issues/14)** (`story`, `code`, `needs-design`) — **In Progress:** NPC scrapbook tab (PR #29) + client gig pitching, networking payout multipliers, and `-Rep / -Net / -Heart` deadline/abandon penalties live (PR #31). Full networking system & districts pending.
- **[#7](https://github.com/dilayduzler/neon-bosphorus/issues/7)** (`story`, `needs-design`) — `docs/design/world_bible.md` + Sprint 2 specs. *(Backlog)*
- **[#13](https://github.com/dilayduzler/neon-bosphorus/issues/13)** (`story`, `mission`, `needs-design`) — Beşiktaş, coffee shops, concerts. *(Backlog)*
- **[#15](https://github.com/dilayduzler/neon-bosphorus/issues/15)** (`story`, `needs-design`) — International travel (Paris, Tokyo). *(Backlog)*

---

## 5. How to Keep This File Updated
Whenever a milestone or PR is worked on:
1. Update the **Last updated** date and commit/PR at the top.
2. Add an entry under **Section 2 — What We Did** listing the **exact GitHub issue numbers**, PR/commit hash, and files delivered.
3. Update **Section 3 — What We Will Do Next** and **Section 4 — Active Plan**.
4. Keep this file synced with Notion **`Neon Bosphorus — Dev Hub`** whenever Murat's agent reads it (and directly once `Notion MCP` has page access).
