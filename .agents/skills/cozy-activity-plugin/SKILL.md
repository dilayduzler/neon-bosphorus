---
name: cozy-activity-plugin
description: >-
  Use this skill whenever adding a new real-life activity, side hustle, mini-game, or random
  networking side quest to Neon Bosphorus (photography gigs, coding sprints, café errands,
  pop-up markets, etc.) without tightly coupling to the core engine.
---

# Adding a Modular Real-Life Activity or Side Quest

Neon Bosphorus is designed so new real-life hustles toward the $1,000,000 goal plug into `GameState` and `EventBus` via typed Godot `Resource` files.

## Steps to Add a New Activity / Hustle
1. **Create a `.tres` Resource** under `game/data/activities/<activity_id>.tres` using `res://src/resources/activity_resource.gd`:
   - Pick a unique `StringName` `id` (e.g., `&"rooftop_dj_set"` or `&"bosphorus_vlog"`).
   - Set `display_name`, `category`, `energy_cost`, `duration_minutes`, `base_payout`, and `reputation_reward`.
2. **Wire an Interactable or Custom Controller**:
   - For simple stations, instantiate `InteractableSpot` (`res://src/activities/interactable_spot.gd`) with `kind = Kind.ACTIVITY_STATION` and assign your `.tres`.
   - For interactive real-time mechanics (like Photography or a future Coding mini-game), emit signals through `EventBus` and call `GameState.complete_activity(resource)` on completion.
3. **Optional Networking Side Quest**:
   - Create a `QuestResource` under `game/data/quests/<quest_id>.tres` and attach it to a networking NPC's `quest_to_offer` or a dynamic quest pool.
4. **Add a Headless Test**:
   - Add an assertion in `game/tests/run_tests.gd` confirming your new `.tres` loads and updates `GameState` money/energy cleanly.
5. **Verify**:
   - Run `bash .agents/skills/godot-remote-verify/scripts/verify_godot.sh`.
