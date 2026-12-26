# Minigame: Coding Sprint v2.1 — "Flow-State Terminal" (Multi-Window CRT)

- **Status:** `READY_FOR_DEV` *(v2.0 base already ported in PR #19/#30; **v2.1 multi-window CRT + pacing + 21:9 ultrawide upgrade ready**)*
- **ID:** `coding_sprint_v2`
- **GitHub Issue:** `#12` *(Separate Kanban Card: **Minigame — Coding Sprint v2 (Multi-Window CRT)**)*
- **Zone / Station:** `apartment` → `pc_desk` (`pc_desktop_ui.gd` CRT `TERMINAL`) + `Karaköy` & `Galata` coding stations (`coding_minigame.gd`)
- **InputMode:** `GameState.InputMode.CODING` / `GameState.InputMode.PC_DESKTOP` *(existing)*
- **Viewport Budget:** `640×360` safe zone (`ox = floor((W - 640) / 2)`) + **`860×360` ultrawide support** (`21:9` `3440×1440` @ `×4` integer scale via `window/stretch/aspect="expand"`)
- **Playable Standalone Demo:** [`tools/prototypes/flow_state_terminal_demo.html`](../../../tools/prototypes/flow_state_terminal_demo.html) *(zero dependencies — open directly in any browser; includes `AUTO / 21:9 / 16:9` toggle and `FULLSCREEN`)*

---

## 1. Pitch & Cozy Fantasy
> A **caricature of real software engineering** inside the **`Bosphorus OS v4.0`** CRT desktop over a rain-lit Neo-Istanbul skyline: each task opens in its **own persistent pixel window** (`01_EDITOR.EXE` → `02_PR_REVIEW.EXE` → `03_GIT_PUSH.SH`) so you literally watch your progress stack up before nailing the final timed `git push` bar.

---

## 2. Entry, Controls & Exit
- **Entry:** Interact (`[E]`) at any coding desk (`ActivityResource.Category.CODING`) or launch `TERMINAL` inside `Bosphorus OS v4.0`.
- **Controls (keyboard-first):**
  - **Window 1 & 2 (Ghost Typing):** Printable characters fill in the active line over semi-transparent ghost text (`Any Key` default or `Exact` toggle). Wrong keys in `Exact` mode flash the caret red (`#ff4d6d`) and increment `typos` without blocking flow.
  - **Floating `MOCHI.POP` (`~45%` chance during Window 2):** `[E]` commits Mochi's `"asdfghjkl;;"` for `+$25`.
  - **Window 3 (Final `git push` Bar):** `[SPACE]` / `[ENTER]` submits the deploy push.
  - **Global:** `[ESC]` cancels cleanly from any active phase with **no energy deducted / no cooldown** and restores `EXPLORE` (or returns to desktop).
- **Input Safety:** Strictly ignore keystrokes (`echo`, printable chars, `SPACE`, `ENTER`) during `TRANS_*` beats so stray inputs never skip a window or auto-trigger `git push`.
- **Duration:** `15–25 seconds` per sprint.

---

## 3. Core Gameplay Loop (3 Persistent OS Windows — Nothing Overwrites!)

Inside the full-width `Bosphorus OS v4.0` desktop (with left desktop icon column + **21:9 right-wing widgets** for Neon Clock, `$1M` Sticky Note, and live `SYS` bars when `W >= 740`), use a **2+1 hybrid window layout** inside the centered `640×360` safe zone:

```text
IDLE -> WIN1_CODE -> TRANS_TO_PR (0.60s) -> WIN2_PR -> TRANS_TO_PUSH (0.65s)
     -> WIN3_PUSH -> TRANS_TO_RECEIPT (0.60s, cursor frozen!) -> RECEIPT (PAYOUT.TXT)
```

### Window 1 — `01_EDITOR.EXE` (`ox + 66, y: 22, w: 278, h: 132`)
- Shows ticket header, fake line numbers, and ghost-text **Line 1** (mint `#5ef2b3` typed, blinking magenta/red block caret, muted `#56648f` ghost text).
- On completion: stamps **`✓ SAVED`** on titlebar, logs `>> saved main.py (ready for PR)`, dims border softly, holds **`0.60s` (`TRANS_TO_PR`)**, and **stays open**.

### Window 2 — `02_PR_REVIEW.EXE` (`ox + 354, y: 22, w: 274, h: 132`)
- Pops open beside Window 1 (reserve its empty dashed slot during Window 1 so Window 1 never jumps horizontally!).
- Shows comical PR diff (`- / +`) and ghost-text **Line 2 / Review Stamp**.
- Optional floating **`MOCHI.POP`** (`ox + 372, y: 176, w: 236, h: 96`) opens cleanly in the empty lower-right desktop space with zero layout shift (`[E]` Commit `+$25`).
- On completion: stamps **`✓ MERGED`**, holds **`0.65s` (`TRANS_TO_PUSH`)**, and **stays open**.

### Window 3 — `03_GIT_PUSH.SH` (`ox + 124, y: 168, w: 432, h: 132`)
- Pops open below **both open windows** (`01_EDITOR.EXE ✓` and `02_PR_REVIEW.EXE ✓` stay clearly visible above!).
- Shows deploy command + wide pixel timing bar (`Gold +$60`, `Cyan +$35`, `Miss = 35% kill-fee`).
- **Frozen Landing Beat (`0.60s` `TRANS_TO_RECEIPT`):** Pressing `[SPACE]` **immediately freezes the cursor on the exact landing pixel** and stamps the verdict (`✓ 10x DEV` / `✓ SHIPPED` / `✗ KILLED`) so the player clearly sees *where* they landed before `PAYOUT.TXT` appears!

### Bottom OS Taskbar (`y: 332..360`, full `W` width)
- Displays `✦ OS`, live progression pills (`[1.ED]`, `[2.PR]`, `[3.SH]` transitioning `idle → active → ✓ done / ✗ fail`), gig chip, wallet, and `[ESC]`.

### Hit Tiers (`03_GIT_PUSH.SH`)
| Tier | Zone | Bonus | Example Result Line |
| :--- | :--- | :--- | :--- |
| **`10x DEV`** | Center gold (`#ffd166`) | `+$60` | `CI GREEN! NOBODY KNOWS WHY.` |
| **`SHIPPED`** | Outer cyan (`#45f0ff`) | `+$35` | `WORKS ON MY MACHINE!` |
| **`HOTFIX`** | Miss (dark slate) | **35% kill-fee** *(no bonus)* | `MISSED! 35% KILL-FEE ONLY.` |

### Anti-Spam Cooldown & Stamina Cost (No Clicker Spam)
- Every completed or failed sprint **consumes energy/stamina and in-game clock time** (`freelance_sprint`: `15` energy, `45` min; `ai_prototype_gig`: `20` energy, `60` min).
- After a sprint ends (pass **or** fail), apply a **station cooldown** (`60` game min on pass, `90` game min on fail) so the player cannot spam the desk like a clicker.
- `[ESC]` cancel before finishing still spends `0` energy/time and triggers no cooldown.

### Coding Skill Progression & Energy / Çay Modifiers
- Completing sprints grants **Coding Skill XP** (`+5` on `FAIL`, `+12` on `PASS`, `+20` on `CRISP`), widening zones slightly and scaling payouts.
- **Normal energy (`>= 30`):** `cyan_width = 0.24`, `gold_width = 0.075`, `speed = 1.05`, `jitter = 0.0`
- **Hot Çay Boost (future `#12` link):** `cyan_width = 0.34`, `gold_width = 0.11`, `speed = 0.90`, `jitter = 0.0`
- **Low Energy (`< 30`):** `cyan_width = 0.19`, `gold_width = 0.055`, `speed = 1.25`, `jitter = 0.012`

### Scoring & `PAYOUT.TXT` Receipt (`ox + 170, y: 172, w: 340, h: 132`)
- **On `PASS` / `CRISP`:** `clean_type_bonus = 25` if `typos == 0`, `flow_bonus = 50` if `typos == 0 and push_bonus > 0`, `total_bonus = push_bonus + clean_type_bonus + mochi_bonus + flow_bonus` → `GameState.complete_coding_sprint_v2(activity, total_bonus, false)`.
- **On `FAIL` (missed `git push` — Option B approved by Dilay):** `35%` kill-fee of `base_payout`, `$0` bonus, `0` rep, `90m` cooldown → `GameState.complete_coding_sprint_v2(activity, 0, true)`.

---

## 4. Economy Hook (`ActivityResource` — Existing)
- Reuses existing `freelance_sprint.tres` (`$180` base, `15` energy, `45` min, `+8` rep) and `ai_prototype_gig.tres` (`$320` base, `20` energy, `60` min, `+15` rep).
- Select joke pool by `String(activity.id)`:
  - **`freelance_sprint`:**
    1. Ticket: `TICKET #104: "make the logo pop"` → `print("hello world")` / `PR #12: rename data -> data2` (`if vibes == "mid": vibes = "neon"`) → `$ git push --force origin main`
    2. Ticket: `TICKET #207: center a div by dawn` → `display: please-center;` / `PR #44: add rocket emoji` (`LGTM! squash merge`) → `$ npm run ship-and-pray`
  - **`ai_prototype_gig`:**
    1. Ticket: `KAAN: "add AI to navbar now"` → `title = "App (AI-Powered)"` / `PR #404: replace if() w/ LLM` (`sleep(3) # feels enterprise`) → `$ python neural_core.py --demo`
    2. Ticket: `DEMO DAY: VC watching terminal` → `hardcoded_backup = True` / `PR #77: fake_loader(4s)` (`print("calibrating tensors")`) → `$ deploy --friday-23:58`

---

## 5. Visual & Implementation Notes (For Dilay's Agent)
- Upgrade `game/src/ui/pc_desktop_ui.gd` (inline `TERMINAL`) and `game/src/ui/coding_minigame.gd` (outdoor desk fallback) to match the **3 persistent windows + `0.60–0.65s` buffered transition beats + frozen push cursor**.
- Keep `_submit_commit()` method name intact on `coding_minigame.gd` (checked by `game/tests/run_tests.gd`).
- Consider updating `game/project.godot` `window/stretch/aspect="expand"` so **21:9 `3440×1440`** displays expand edge-to-edge to `860×360` with right-wing desktop widgets.
- **No new pixel art sprites required** — reuses existing `pc_wallpaper_istanbul.png` and procedural pixel UI panels.

---

## 6. Acceptance Checks (for `run_tests.gd`)
- [ ] `CodingMinigame` script instantiates headlessly and still exposes `_submit_commit`.
- [ ] Finishing Line 1 enters `TRANS_TO_PR` (`0.60s`) while keeping `01_EDITOR.EXE` visible (`✓ SAVED`); stray keystrokes during `TRANS_*` are ignored.
- [ ] Finishing PR Line 2 enters `TRANS_TO_PUSH` (`0.65s`) while keeping both `01_EDITOR.EXE` and `02_PR_REVIEW.EXE` visible (`✓ MERGED`).
- [ ] Hitting `[SPACE]` on `03_GIT_PUSH.SH` freezes cursor on landing position for `0.60s` (`TRANS_TO_RECEIPT`) before showing `PAYOUT.TXT`.
- [ ] Pressing `[ESC]` restores `EXPLORE` / closes cleanly without deducting energy, crediting money, or starting cooldown.
- [ ] Missing `PUSH` (`FAIL`) pays a **`35%` kill-fee** with `$0` bonus/rep, spends energy & clock time, and triggers the `90m` cooldown.
- [ ] Attempting to start another coding sprint while on cooldown is blocked cleanly until expired.
