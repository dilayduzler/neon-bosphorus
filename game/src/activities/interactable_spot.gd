extends Node2D
## Reusable interactable station for Neon Bosphorus (Coding Desk, Networking NPC, Tea Stand).

enum Kind {
	ACTIVITY_STATION,
	NETWORKING_NPC,
	ENERGY_REFILL,
	ZONE_PORTAL,
}

@export var kind: Kind = Kind.ACTIVITY_STATION
@export var prompt_label: String = "[E] Interact"
@export var activity: ActivityResource
@export var quest_to_offer: QuestResource
@export var npc_name: String = "Deniz"
@export var portrait_path: String = "res://assets/textures/portrait_barista.png"
@export var dialogue_lines: PackedStringArray = PackedStringArray()
@export var target_scene_path: String = ""
@export var target_spawn_pos: Vector2 = Vector2(160, 128)


func get_prompt_text() -> String:
	return prompt_label


func interact(_player: Node) -> void:
	match kind:
		Kind.ACTIVITY_STATION:
			if activity != null:
				if activity.category == ActivityResource.Category.CODING:
					EventBus.coding_minigame_requested.emit(activity)
				else:
					GameState.complete_activity(activity)
		Kind.NETWORKING_NPC:
			if not dialogue_lines.is_empty():
				EventBus.dialogue_requested.emit(npc_name, dialogue_lines, portrait_path)
			if quest_to_offer != null:
				GameState.accept_quest(quest_to_offer)
		Kind.ENERGY_REFILL:
			GameState.restore_energy(35)
			GameState.advance_minutes(15)
			EventBus.toast_requested.emit("Hot Turkish cay! +35 Energy", Color(1.0, 0.77, 0.36))
		Kind.ZONE_PORTAL:
			if not target_scene_path.is_empty():
				EventBus.zone_change_requested.emit(target_scene_path, target_spawn_pos)
