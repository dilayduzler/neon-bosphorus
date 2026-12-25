# Neon Bosphorus — Design Specs (`docs/design/`)

This folder holds **machine-friendly story, character, mission, and minigame specifications** authored for **Neon Bosphorus**. It is structured so both human collaborators and AI coding agents can implement content into Godot 4.8 without ambiguity or merge conflicts.

---

## Folder Layout

```text
docs/design/
├── README.md                  # This guide
├── world_bible.md             # (Coming soon) Setting, tone, Neo-Istanbul × Tokyo rules, $1M arc
├── characters/                # One file per NPC (<npc_id>.md)
├── missions/                  # One file per quest/mission (<mission_id>.md)
├── minigames/                 # One file per minigame (<minigame_id>.md)
└── templates/                 # Reusable spec templates
    ├── character_template.md
    ├── mission_template.md
    └── minigame_template.md
```

---

## Status Tags (Read This First!)

Every spec file **must** include a `Status` field at the top:

| Status | Meaning | What Dev Agents Should Do |
| :--- | :--- | :--- |
| `DRAFT` | Still being brainstormed or revised | **Ignore** — do not implement yet |
| `READY_FOR_DEV` | Spec is locked and approved | **Implement** into `game/` and link the PR to the matching GitHub Issue |
| `IMPLEMENTED` | Wired into `game/` and merged to `main` | Reference only — do not re-implement |

---

## Current Engine Capabilities (Sprint 1 Baseline)

When writing or reading a spec, distinguish between what **works out of the box** and what **needs a new code hook**:

- **Zones (`game/scenes/`):** `apartment.tscn`, `main.tscn` (Karaköy Pier), `galata_rooftop.tscn`.
- **State (`GameState`):** `money` (starts `$250`, goal `$1,000,000`), `energy` (`0..100`), `reputation`, `day`, `hour`, `minute`, `active_quests`, `completed_quests`, `photo_album`, `completed_activities`, `earnings_by_source` (`photography`, `coding`, `quests`), `InputMode` (`EXPLORE`, `DIALOGUE`, `CAMERA`, `PHONE`, `CODING`).
- **Interactables (`InteractableSpot`):**
  - `ACTIVITY_STATION` — triggers `CodingMinigame` (if `Category.CODING`) or completes `ActivityResource` directly.
  - `NETWORKING_NPC` — shows linear `dialogue_lines: PackedStringArray` with `npc_name` + `portrait_path`, and optionally calls `GameState.accept_quest(quest_to_offer)`.
  - `ENERGY_REFILL` — restores energy (`full_rest` or `+35`) and advances clock.
  - `ZONE_PORTAL` — emits `EventBus.zone_change_requested(target_scene_path, target_spawn_pos)`.
- **Quests (`QuestResource`):** Currently photo-subject quests (`id`, `title`, `giver_name`, `description`, `required_subject_tag`, `reward_money`, `reward_reputation`). Any other quest objective (delivery, multi-step, stat gate, dialogue choice) must be flagged as **`Needs code hook`** in the mission spec.
- **Activities (`ActivityResource`):** `Category` enum = `PHOTOGRAPHY`, `CODING`, `NETWORKING`, `COZY_ERRAND` with `energy_cost`, `duration_minutes`, `base_payout`, `reputation_reward`.
- **Dialogue Files (`game/dialogue/*.dialogue`):** Written in Dialogue Manager style as narrative scripts; runtime currently uses linear `PackedStringArray` until a branching dialogue parser is wired in.

---

## Naming & Hygiene Rules
- Use `snake_case` IDs matching Godot `StringName` conventions (e.g. `ferry_cat_photo`, `cay_pour_rush`, `npc_deniz`).
- Keep UI/minigame layouts within the **`640×360`** integer-scaled pixel viewport.
- Never include raw `.tscn` edits inside design PRs unless explicitly coordinated on the Kanban board.
