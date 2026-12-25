# Minigame: Coding Sprint v2 — "Flow-State Terminal"

- **Status:** `READY_FOR_DEV`
- **ID:** `coding_sprint_v2`
- **GitHub Issue:** `#12` *(Bedroom Mini-Games)*
- **Zone / Station:** `apartment` → `CodingDesk` (also reuses `Karaköy` & `Galata` coding stations)
- **InputMode:** `GameState.InputMode.CODING` *(existing)*
- **Viewport Budget:** `640×360` (integer-scaled pixel UI, `CanvasLayer` `layer = 18`)
- **Playable Standalone Demo:** [`tools/prototypes/flow_state_terminal_demo.html`](../../../tools/prototypes/flow_state_terminal_demo.html) *(open directly in any browser — zero dependencies)*

---

## 1. Pitch & Cozy Fantasy
> A **caricature of real software engineering** in a midnight Neo-Istanbul × Tokyo terminal: players type absurd `print("hello world")` / fake pseudocode / meaningless PR lines directly over **semi-transparent ghost text**, then nail a **final timed `git push` bar** to deploy to prod on Friday night.

---

## 2. Entry, Controls & Exit
- **Entry:** Interact (`[E]`) at any coding desk (`ActivityResource.Category.CODING`) → emits `EventBus.coding_minigame_requested(activity)` → sets `GameState.InputMode.CODING`.
- **Controls (keyboard-first):**
  - **Phase 1 (Ghost Typing):** Printable characters fill in the active line over semi-transparent ghost text. Wrong keys flash the caret red (`#ff4d6d`) and increment `typos` without blocking flow.
    - Optional player/accessibility mode: `Any Key` ("hacker typing") advances on any printable key press.
  - **Phase 2 (Final `git push` Bar):** `[SPACE]` submits the deploy push.
  - **Global:** `[ESC]` cancels cleanly from either phase with **no energy deducted** and restores `GameState.InputMode.EXPLORE`.
- **Duration:** `15–25 seconds` per sprint.

---

## 3. Core Gameplay Loop (2 Phases + Receipt)

### Phase 1 — Ghost-Text Typing (2 lines per sprint)
- Render each target line with **3 visual layers** (`RichTextLabel` with BBCode):
  1. **Typed characters:** solid mint `#5ef2b3`
  2. **Current character caret:** blinking magenta block `#ff4db2` (flashes `#ff4d6d` for `0.16s` on typo)
  3. **Remaining characters:** semi-transparent ghost text `rgba(165, 188, 230, 0.34)`
- Completing line 1 advances to line 2; completing line 2 unlocks **Phase 2 (`git push`)**.
- **Optional Cozy Interrupt (~35–45% chance on line 2 in `apartment`):**
  - Banner: `MOCHI ON KEYBOARD: "asdfghjkl;;"` with `[COMMIT (+$25)]` button/hotkey (`[E]`) granting `mochi_bonus = 25`.

### Phase 2 — Final `git push` Timing Bar
- Uses a single moving magenta cursor (`cursor_t` bouncing `0.0 ↔ 1.0`).
- **3 Hit Tiers:**

| Tier | Zone | Bonus | Example Result Line |
| :--- | :--- | :--- | :--- |
| **`10x DEV`** | Center gold (`#ffe066`) | `+$60` | `CI turned green. Nobody knows why.` |
| **`SHIPPED`** | Outer cyan (`#47f5ff`) | `+$35` | `Works on my machine.` |
| **`HOTFIX`** | Miss (dark slate) | **35% kill-fee** *(no bonus)* | `Pushed to main. Blame the rain.` |

### Anti-Spam Cooldown & Stamina Cost (No Clicker Spam)
- Every completed or failed sprint **consumes energy/stamina and in-game clock time** (`freelance_sprint`: `15` energy, `45` min; `ai_prototype_gig`: `20` energy, `60` min).
- After a sprint ends (pass **or** fail), apply a **station cooldown** (e.g., `60–90` in-game minutes; longer cooldown if you **failed** the sprint) so the player cannot spam the coding desk back-to-back like a clicker.
- `[ESC]` cancel before finishing still spends `0` energy/time and does **not** trigger a cooldown.

### Coding Skill Progression
- Completing sprints grants **Coding Skill XP** (small XP on `FAIL`, normal on `PASS`, bonus on `CRISP` / `10x DEV`).
- As **Coding Skill** levels up, typing/push windows become **slightly more forgiving** (wider `cyan`/`gold` zones and/or slightly slower jitter) and **gig payouts scale upward** — rewarding long-term mastery toward `$1M`.

### Energy / Çay Modifier (Ties into Issue `#10`)
- **Normal energy (`>= 30`):** `cyan_width = 0.24`, `gold_width = 0.075`, `speed = 1.05`, `jitter = 0.0`
- **Hot Çay Boost (recent çay):** `cyan_width = 0.34`, `gold_width = 0.11`, `speed = 0.90`, `jitter = 0.0`
- **Low Energy (`< 30`):** `cyan_width = 0.19`, `gold_width = 0.055`, `speed = 1.25`, `jitter = 0.012` + warning line `"WARN: Running on vibes and hope."`

### Scoring & Receipt Hold
- **On `PASS` / `CRISP` (hit Cyan or Gold):**
  - `clean_type_bonus = 25` if `typos == 0` else `0`
  - `flow_bonus = 50` if `typos == 0 and push_bonus > 0` else `0`
  - `total_bonus = push_bonus + clean_type_bonus + mochi_bonus + flow_bonus`
  - Receipt calls `GameState.complete_coding_sprint(finished_activity, total_bonus)` (full `base_payout` + `total_bonus`).
- **On `FAIL` (missed `git push` — Option B approved by Dilay):**
  - Energy and in-game clock time are **still spent**, plus station cooldown triggers.
  - Payout is reduced to a **`35%` kill-fee** of `base_payout` (rounded, **`$0` bonus**, no reputation gain).

---

## 4. Economy Hook (`ActivityResource` — Existing)
- Reuses existing `freelance_sprint.tres` (`$180` base, `15` energy, `45` min, `+8` rep) and `ai_prototype_gig.tres` (`$320` base, `20` energy, `60` min, `+15` rep).
- Select joke pool by `String(activity.id)`:
  - **`freelance_sprint`:**
    1. Ticket: `TICKET #104: client says "make the logo pop"` → `print("hello world")` / `if vibes == "mid": vibes = "neon"` → `$ git push --force origin main`
    2. Ticket: `PR #44: rename "data" -> "data2" (+1 -1, 0 tests)` → `print("hello world") # fixed bug` / `LGTM! squash merge` → `$ npm run ship-and-pray`
    3. Ticket: `TICKET #207: center a div before sunrise` → `display: please-center;` / `print("works on my machine")` → `$ git push --no-verify origin main`
  - **`ai_prototype_gig`:**
    1. Ticket: `KAAN: "add AI to the navbar before pitch"` → `title = "App (AI-Powered)"` / `sleep(3) # feels enterprise` → `$ python neural_core_v4.py --demo`
    2. Ticket: `PR #404: replace if-statement with LLM prompt` → `ask_llm("what is 2 + 2?")` / `LGTM! scales to 1B users` → `$ git commit -m "final tweaks lol"`
    3. Ticket: `DEMO DAY: VC staring at your terminal...` → `hardcoded_backup = True` / `print("calibrating neon tensors")` → `$ deploy --friday-23:58`

---

## 5. Visual & Implementation Notes (For Dilay's Agent)
- Target file to upgrade: `game/src/ui/coding_minigame.gd` (drop-in upgrade; keep existing `EventBus.coding_minigame_requested` and `GameState.complete_coding_sprint` contract).
- Recommended panel size inside `640×360`: `380×210` centered (`position = Vector2(130, 75)`), dark midnight `#0d0f21`, border `#5ef2b3` (turns `#ffe066` on `FLOW STATE`).
- Keep `_submit_commit()` method name intact (existing test in `game/tests/run_tests.gd` asserts `coding_node.has_method("_submit_commit")`).
- **No new pixel art sprites required** — pure procedural `PanelContainer`, `RichTextLabel`, and `ColorRect` UI.

---

## 6. Acceptance Checks (for `run_tests.gd`)
- [ ] `CodingMinigame` script instantiates headlessly and still exposes `_submit_commit`.
- [ ] Typing all target characters transitions cleanly from `TYPING` phase → `PUSH` phase.
- [ ] Pressing `Esc` during `TYPING` or `PUSH` restores `GameState.InputMode.EXPLORE` without deducting energy or crediting money.
- [ ] Completing `PUSH` with `typos == 0` and a hit in Cyan/Gold adds `flow_bonus` (`+$50`) and `clean_type_bonus` (`+$25`) to `GameState.complete_coding_sprint`.
- [ ] Missing `PUSH` (`HOTFIX` / `FAIL`) pays a **`35%` kill-fee** with `$0` bonus/rep, spends energy & clock time, and triggers the station cooldown.
- [ ] Attempting to start another coding sprint while on cooldown is blocked cleanly until the cooldown timer expires.
