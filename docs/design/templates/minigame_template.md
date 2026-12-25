# Minigame: <Display Title>

- **Status:** `DRAFT` <!-- DRAFT | READY_FOR_DEV | IMPLEMENTED -->
- **ID:** `<snake_case_id>`
- **GitHub Issue:** `#<number>`
- **Zone / Station:** `<zone>` → `<InteractableSpot name>`
- **InputMode:** `<CODING | new InputMode enum value>`
- **Viewport Budget:** `640×360` (integer-scaled pixel UI, `CanvasLayer`)

---

## 1. Pitch & Cozy Fantasy
> 1–2 sentences: what does this feel like to play, and how does it fit the Neo-Istanbul × Tokyo cozy cyberpunk vibe?

---

## 2. Entry, Controls & Exit
- **Entry:** Interact (`[E]`) at `<station>` → emits `<EventBus signal>` → switches `GameState.set_input_mode(...)`.
- **Controls (keyboard-first):**
  - `<Key>`: `<Action>`
  - `Esc`: Cancel/close cleanly without deducting energy or soft-locking `InputMode`.
- **Duration:** `15–45 seconds` per run.

---

## 3. Core Gameplay Loop
1. **Setup:** What spawns/appears when the overlay opens.
2. **Action:** What the player times, matches, chooses, or steers.
3. **Feedback:** Visual/pixel juice (flash, combo counter, progress bar, neon glow).
4. **Scoring & Bonus Formula:**
   - Base payout: `$<amount>` (from `ActivityResource.base_payout`)
   - Bonus payout: `<exact formula, e.g. +$25 per clean streak, capped at $150>`
   - Failure / Low score behavior: `<e.g. still pays reduced base or lets player retry cleanly — cozy, never punishing>`

---

## 4. Economy Hook (`ActivityResource`)

| Field | Value |
| :--- | :--- |
| `id` | `&"<snake_case_id>"` |
| `display_name` | `"<Title>"` |
| `category` | `CODING` / `PHOTOGRAPHY` / `NETWORKING` / `COZY_ERRAND` |
| `energy_cost` | `15` |
| `duration_minutes` | `45` |
| `base_payout` | `180` |
| `reputation_reward` | `10` |
| `earnings_by_source` bucket | `"coding"` / `"photography"` / `"quests"` *(or new bucket)* |

---

## 5. Visual & Art Needs
- **Layout sketch (640×360):** Describe panel position, margins, and readable font sizes.
- **Assets needed:** List any new pixel sprites/icons (multiples of `8px`, binary alpha) vs. procedural `ColorRect`/`Panel` UI.

---

## 6. Acceptance Checks (for `run_tests.gd`)
- [ ] Overlay script instantiates cleanly in headless mode and exposes `<handler_method>`.
- [ ] Completing a run deducts `energy_cost`, advances `duration_minutes`, credits `base_payout + bonus`, and restores `GameState.InputMode.EXPLORE`.
- [ ] Cancelling with `Esc` restores `GameState.InputMode.EXPLORE` with no state corruption.
