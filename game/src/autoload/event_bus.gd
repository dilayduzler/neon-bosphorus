extends Node
## Global decoupled signal bus for Neon Bosphorus.
## Keeps systems (Photography, Coding, Networking, Survival, HUD, World) independent.

const ActivityRes = preload("res://src/resources/activity_resource.gd")

signal money_changed(new_total: int, delta: int)
signal energy_changed(current: int, maximum: int)
signal health_changed(current: int, maximum: int)
signal hunger_changed(current: int, maximum: int)
signal networking_changed(new_total: int, tier: int)
signal player_fainted(hospital_fee: int)
signal camera_equipped(camera_id: StringName)
signal day_time_changed(day: int, hour: int, minute: int)
signal activity_completed(activity_id: StringName, payout: int)
signal photo_captured(photo_record: Dictionary)
signal quest_accepted(quest_id: StringName, title: String)
signal quest_completed(quest_id: StringName, reward: int)
signal dialogue_requested(speaker: String, lines: PackedStringArray, portrait_path: String)
signal camera_mode_toggled(active: bool)
signal phone_toggled(visible: bool)
signal coding_minigame_requested(activity: ActivityRes)
signal zone_change_requested(scene_path: String, spawn_pos: Vector2)
signal input_mode_changed(new_mode: int)
signal toast_requested(message: String, accent_color: Color)
signal appearance_changed(appearance: Dictionary)
signal wardrobe_toggled(visible: bool)
