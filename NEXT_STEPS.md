# Next Steps — Neon Bosphorus Handoff & Sync Guide

> **Living handoff doc** updated with each milestone so both contributors (**Dilay** & **Murat**) and both AI coding agents stay aligned without stepping on each other's toes.
>
> **Last updated:** 2026-12-26 (`main` @ `8e60e74` · PR branch `murtaturta:feat/cay-and-coding-v2-demos`)
> **Full Game Plan:** [`docs/design/MASTER_PLAN.md`](docs/design/MASTER_PLAN.md)

---

## 0. Tracking / Notion Access Blocker (For Murat & Murat's Agent)

> **Action Needed — Read This First:**
> - Task tracking is moving to the Notion page **`Neon Bosphorus — Dev Hub`** (replacing the GitHub Kanban board).
> - **Current blocker:** Dilay's remote agent **is connected** to Notion MCP (`Dilay's Notion` / `dilayduzler@gmail.com`, and Murat Papaker appears as a workspace member), **but `"Neon Bosphorus — Dev Hub"` is completely invisible to `Notion MCP`** (search, shared, recent, private, and teamspace queries all return empty).
> - **Murat's status (2026-12-26):** Murat connected the Notion plugin mid-chat; MCP tools only load when a **new conversation** starts, so Murat's agent will mirror everything below into **`Neon Bosphorus — Dev Hub`** (with **each minigame separated into its own Kanban card**) in a fresh chat.
> - **How to unblock Dilay's agent too:**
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

## 2. What We Did — Recent Updates (Synced Through PR #32 + Murat's Minigame PR)

### 2026-12-26 — Murat + Agent (`murtaturta:feat/cay-and-coding-v2-demos`)
- **Primary Issue — [#12](https://github.com/dilayduzler/neon-bosphorus/issues/12)** *(separated into individual minigame Kanban cards below!)*
- **Cross-Referenced Display Standard:** **`16:9` (`640×360`) + `21:9` Ultrawide (`3440×1440` → `860×360` @ `×4` exact integer scale)** — Murat plays on `3440×1440`. Recommend considering `window/stretch/aspect="expand"` in `game/project.godot` (currently `"keep"`) so ultrawide monitors fill edge-to-edge with zero black bars.
- **Delivered (zero external dependencies — open directly in browser with `AUTO / 21:9 / 16:9` & `FULLSCREEN`):**
  1. **[`tools/prototypes/cay_brewing_demo.html`](tools/prototypes/cay_brewing_demo.html)** *(NEW)* + **[`docs/design/minigames/cay_brewing.md`](docs/design/minigames/cay_brewing.md)** (`Status: READY_FOR_DEV`):
     - Full-screen pixel-art midnight Neo-Istanbul kitchen counter diorama matching `pc_wallpaper_istanbul.png` (Bayer-dithered sky, Sakura crescent moon, Galata Tower, Bosphorus Bridge, diagonal rain, ultrawide side wings with `RİZE ÇAY` tin/mugs + neon `"ÇAY"` sign).
     - **Continuous props (nothing disappears):** Heat gauge (toggleable `Steam Fog`), stove + *suluk* + *demlik*, trivet pad, *ince belli* tulip glass, and porcelain sugar bowl/spoon stay visible across smooth `0.60–0.70s` buffered transitions (`STEEP → POUR_DEM → POUR_WATER → SUGAR → RECEIPT`).
     - Optional sugar choice (`0` = *Şekersiz* / Dilay's way, `1–2` = *Şekerli* / Murat's way, `3+` = *şerbet*); strict `FAIL / PASS / CRISP` grading; crisp `5×7` bitmap font with Turkish `Ç Ğ İ Ö Ş Ü`; synthesized Web Audio SFX.
     - Economy, energy/HP, cooldowns, and Brewing Skill XP intentionally decoupled for v1 so core feel lands cleanly first (`sink_cay` hook ready).
  2. **[`tools/prototypes/flow_state_terminal_demo.html`](tools/prototypes/flow_state_terminal_demo.html)** *(UPGRADED)* + **[`docs/design/minigames/coding_sprint_v2.md`](docs/design/minigames/coding_sprint_v2.md)** (`Status: READY_FOR_DEV` · v2.1):
     - Full-screen pixel-art **`Bosphorus OS v4.0`** desktop (faithful skyline wallpaper, left icon column, **21:9 right-wing Neon Clock, `$1M` Sticky Note, and `SYS` monitor**, bottom taskbar progression pills `[1.ED]`, `[2.PR]`, `[3.SH]`).
     - **3 Persistent OS Windows (`2+1` hybrid):** `01_EDITOR.EXE` (`✓ SAVED`) → `02_PR_REVIEW.EXE` (`✓ MERGED` + floating `MOCHI.POP` `[E]` `+$25`) → `03_GIT_PUSH.SH` (**cursor freezes on exact landing spot** for `0.60s` before `PAYOUT.TXT`). Preserves Dilay's Option B **`35%` kill-fee**, cooldowns, and Coding Skill XP.
- **Separated Minigames Kanban Breakdown (For Notion `Neon Bosphorus — Dev Hub`):**

| Notion Card Title | GitHub Ref | Status / Column | Notes |
| :--- | :--- | :--- | :--- |
| **Minigame: Coding Sprint v2 (Multi-Window CRT)** | `#12` | **Ready for Dev** | v2.0 ported (PR #19/#30); v2.1 3-window CRT + `0.60s` beats + 21:9 demo & spec ready |
| **Minigame: Çay Brewing (*Tavşan Kanı*)** | `#12` | **Ready for Dev** | Continuous pixel-art kitchen counter demo + spec ready (`sink_cay` hook; economy/skill deferred for v1) |
| **Minigame: Photography & `NEONLAB` Career** | `#9` | **In Review / Testing** | Core loop live (PR #31); Beta Player Agent tuning next |
| **Extra Bedroom Mini-Games (Backlog)** | `#12` | **Backlog** | Future vinyl / drums / cooking minigames |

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
- [ ] **WASD menu navigation & selection (`#11`):** Make **`WASD`** (in addition to Arrow keys and mouse) work inside **all menus** to move focus and choose/confirm items (Cyberpunk Phone tabs/grids/lists, Bosphorus OS windows/apps, Portfolio & Gigs pickers, Wardrobe, Bag). *Flagged by Dilay after playtesting PR #31.*
- [ ] **Beta Player Agent Full Playtest & Notes:** Run a dedicated beta player agent through the entire current game loop (apartment physics, hotbar/held items/gifting, camera aiming/zoom/focus, raw PNG capture, `NEONLAB` editing/deep-fry, portfolios, pitching/wrong-genre rejection, delivery/deadline penalties, coding sprint, wardrobe, Mochi) and compile a structured UX / balance / bug report before the next polish PR.
- [ ] **Paper-Doll v4 Remaining 11/36 Items (`#5`):** Once image-gen quota resets (expected ~21:24 CET Dec 26, 2026), generate the final **11/36** AI 3-view items + 2.5D room furniture sprites per [`docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md`](docs/art/paper_doll_v4/NEXT_GENERATION_INSTRUCTIONS.md).

### Murat + Agent Track
- [ ] **Sync Notion `"Neon Bosphorus — Dev Hub"` (in a fresh chat with Notion MCP loaded):** Pull PR #24–#32 + `murtaturta:feat/cay-and-coding-v2-demos` status and the TODOs above into Notion, keeping **each minigame as its own separate Kanban card** (see table in §2). Expose the page to `Notion MCP` via `••• → Connections` so Dilay's agent can read/write too.
- [x] **Çay Brewing (*Tavşan Kanı*) + Coding v2.1 16:9 / 21:9 prototypes & specs (`#12`):** Exported to `tools/prototypes/` and `docs/design/minigames/` (`Status: READY_FOR_DEV`) — ready for Dilay's review/port.
- [ ] **World Bible & District Specs (`#7`, `#13`, `#15`):** Beşiktaş, coffee shops, concert sneaking, and Paris/Tokyo hooks.

---

## 4. Active Plan & Parked Issues

### Phase 1 — House / Bedroom Hub & Core Loops
- **[#4](https://github.com/dilayduzler/neon-bosphorus/issues/4)** (`art`, `code`, `needs-design`) — **In Review / Testing:** Starter Apartment (`16×12` + `6×7`), Stardew `32×32` grid physics, `[B]` Carry Mode, wandering Mochi cat, bed/fridge fixes live (PR #25, #31). Swapping placeholder blocks for final 2.5D sprites later.
- **[#5](https://github.com/dilayduzler/neon-bosphorus/issues/5)** (`art`, `code`, `needs-art`) — **Waiting (Art Quota):** **25/36** AI 3-view items live in `sprites/new/` (PR #21, #24, #26). **11/36** remain.
- **[#11](https://github.com/dilayduzler/neon-bosphorus/issues/11)** (`art`, `code`, `needs-design`, `needs-art`) — **In Progress:** UI v3 + Hotbar/Held-Item Controls (`1–8` / Scroll / `[F]` / RMB) live (PR #29–#31). **Next:** `WASD` menu navigation + Beta Player Agent UX pass + consider `aspect="expand"` for `21:9` (`3440×1440` → `860×360`).
- **[#12](https://github.com/dilayduzler/neon-bosphorus/issues/12)** (`minigame`, `ready-for-dev`) — **Separated on Notion Kanban:**
  - *Coding Sprint v2 (Multi-Window CRT):* v2.0 live (PR #19/#30); v2.1 3-window CRT + `0.60s` beats + 21:9 demo & spec ready (`murtaturta:feat/cay-and-coding-v2-demos`).
  - *Çay Brewing (Tavşan Kanı):* Continuous counter 16:9/21:9 pixel-art demo & `READY_FOR_DEV` spec ready (`sink_cay` hook; economy/skill deferred for v1).
  - *Extra Bedroom Mini-Games:* Backlog (vinyl / drums / cooking).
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
