# Mission: <Display Title>

- **Status:** `DRAFT` <!-- DRAFT | READY_FOR_DEV | IMPLEMENTED -->
- **ID:** `<snake_case_id>`
- **GitHub Issue:** `#<number>`
- **Zone:** `<apartment | karakoy_pier | galata_rooftop | new_zone>`
- **Giver NPC:** `<npc_name>` (`<npc_id>`)
- **Engine Support:** `Ready now` <!-- or: Needs code hook (list exact hook below) -->

---

## 1. Resource Data (`QuestResource`)

| Field | Value |
| :--- | :--- |
| `id` | `&"<snake_case_id>"` |
| `title` | `"<Title>"` |
| `giver_name` | `"<NPC Name>"` |
| `description` | `"<1-2 sentence phone quest log description>"` |
| `required_subject_tag` | `&"<subject_tag>"` *(or `N/A — see Code Hooks`)* |
| `reward_money` | `250` |
| `reward_reputation` | `15` |

### Prerequisites & Code Hooks *(if any)*
- **Prerequisites:** `None` *(e.g. `reputation >= 20`, `completed_quests.has("ferry_cat_photo")`, `hour >= 21`)*
- **Code hooks needed:** `None` *(list exact fields/signals if beyond current `QuestResource`)*

---

## 2. State Flow
1. **Trigger:** Player interacts (`[E]`) with `<InteractableSpot>` in `<zone>`.
2. **Offer:** Dialogue plays; `GameState.accept_quest(...)` adds quest to `active_quests`.
3. **Objective:** Player performs `<exact action / photo tag / minigame>`.
4. **Completion:** Quest moves to `completed_quests`, awards `reward_money` + `reward_reputation`, emits `EventBus.quest_completed`.
5. **Fallback / Repeat:** What happens if player talks to NPC again while active or after completion.

---

## 3. Dialogue Lines

### Linear Offer (`PackedStringArray` — playable immediately)
1. `"<Line 1>"`
2. `"<Line 2>"`
3. `"<Line 3 — includes clear player hint/controls>"`

### In-Progress Reminder (1 line)
- `"<Reminder line>"`

### Completion Line (1–2 lines)
- `"<Celebration / payout line>"`

### Branching Script *(optional, for `game/dialogue/<id>.dialogue`)*
```text
~ start
NPC: <Opening line>
- <Player choice A>
	NPC: <Response A>
	=> END
- <Player choice B>
	NPC: <Response B>
	=> END
```

---

## 4. Art / Assets Needed
- [ ] None (reuses existing sprites) *or list specific sprite/portrait/prop needed*

## 5. Acceptance Checks (for `run_tests.gd`)
- [ ] `.tres` loads cleanly with expected `id`, `reward_money`, and `required_subject_tag`.
- [ ] Completing the objective moves quest to `GameState.completed_quests` and updates `money` + `earnings_by_source["quests"]`.
