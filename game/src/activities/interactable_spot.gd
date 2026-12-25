extends Node2D
## Reusable interactable station for Neon Bosphorus (Coding Desk, Networking NPC, Tea Stand).

const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")

enum Kind {
	ACTIVITY_STATION,
	NETWORKING_NPC,
	ENERGY_REFILL,
	ZONE_PORTAL,
}

@export var kind: Kind = Kind.ACTIVITY_STATION
@export var prompt_label: String = "[E] Interact"
@export var activity: Resource
@export var quest_to_offer: Resource
@export var npc_name: String = "Deniz"
@export var portrait_path: String = "res://assets/textures/portrait_barista.png"
@export var dialogue_lines: PackedStringArray = PackedStringArray()
@export var target_scene_path: String = ""
@export var target_spawn_pos: Vector2 = Vector2(290, 258)
@export var full_rest: bool = false
@export var refill_message: String = "Hot Turkish cay! +35 Energy"


func get_prompt_text() -> String:
	return prompt_label


func interact(_player: Node) -> void:
	match kind:
		Kind.ACTIVITY_STATION:
			var act := activity as ActivityRes
			if act != null:
				if act.category == ActivityRes.Category.CODING:
					EventBus.coding_minigame_requested.emit(act)
				else:
					GameState.complete_activity(act)
		Kind.NETWORKING_NPC:
			if not dialogue_lines.is_empty():
				EventBus.dialogue_requested.emit(npc_name, dialogue_lines, portrait_path)
			var q := quest_to_offer as QuestRes
			if q != null:
				GameState.accept_quest(q)
		Kind.ENERGY_REFILL:
			if full_rest:
				GameState.restore_energy(GameState.max_energy)
				GameState.advance_minutes(360)
				GameState.save_game()
			else:
				GameState.restore_energy(35)
				GameState.advance_minutes(15)
			EventBus.toast_requested.emit(refill_message, Color(1.0, 0.77, 0.36))
		Kind.ZONE_PORTAL:
			if not target_scene_path.is_empty():
				EventBus.zone_change_requested.emit(target_scene_path, target_spawn_pos)
