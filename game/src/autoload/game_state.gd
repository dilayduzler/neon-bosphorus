extends Node
## Central persistent state for Neon Bosphorus ("Road to $1,000,000").
## Owns wallet, energy, day/time clock, photo album, quests, and JSON save/load.

const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")

const GOAL_MONEY: int = 1_000_000
const SAVE_SCHEMA_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://savegame.json"

var money: int = 250
var max_energy: int = 100
var energy: int = 100
var reputation: int = 0
var day: int = 1
var hour: int = 20
var minute: int = 30

var active_quests: Dictionary = {}      # quest_id (String) -> Dictionary
var completed_quests: Array[String] = []
var photo_album: Array[Dictionary] = [] # [{id, subject_tag, score, payout, path, day}]
var completed_activities: Dictionary = {} # activity_id -> count
var earnings_by_source: Dictionary = {
	"photography": 0,
	"coding": 0,
	"quests": 0,
}
enum InputMode {
	EXPLORE,
	DIALOGUE,
	CAMERA,
	PHONE,
	CODING,
}

var input_mode: InputMode = InputMode.EXPLORE
var has_pending_spawn: bool = false
var pending_spawn_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_ensure_input_actions()
	EventBus.zone_change_requested.connect(_on_zone_change_requested)


func set_input_mode(mode: InputMode) -> void:
	if input_mode == mode:
		return
	input_mode = mode
	EventBus.input_mode_changed.emit(int(mode))


func _on_zone_change_requested(scene_path: String, spawn_pos: Vector2) -> void:
	if scene_path.is_empty():
		return
	set_input_mode(InputMode.EXPLORE)
	has_pending_spawn = true
	pending_spawn_pos = spawn_pos
	get_tree().change_scene_to_file(scene_path)


func _ensure_input_actions() -> void:
	var bindings: Dictionary = {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"interact": [KEY_E, KEY_ENTER],
		"camera_toggle": [KEY_C],
		"camera_shutter": [KEY_SPACE],
		"phone_toggle": [KEY_TAB, KEY_P],
		"quick_save": [KEY_F5],
	}
	for action_name: String in bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var keys: Array = bindings[action_name]
		for keycode: int in keys:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode as Key
			if not InputMap.action_has_event(action_name, ev):
				InputMap.action_add_event(action_name, ev)


func add_money(amount: int, reason: String = "") -> void:
	money = max(0, money + amount)
	EventBus.money_changed.emit(money, amount)
	if not reason.is_empty():
		var sign_prefix: String = "+" if amount >= 0 else ""
		EventBus.toast_requested.emit("%s$%d  %s" % [sign_prefix, amount, reason], Color(0.37, 0.95, 0.70))


func spend_energy(cost: int) -> bool:
	if cost <= 0:
		return true
	if energy < cost:
		EventBus.toast_requested.emit("Low energy! Grab a cay or rest.", Color(1.0, 0.45, 0.65))
		return false
	energy = clampi(energy - cost, 0, max_energy)
	EventBus.energy_changed.emit(energy, max_energy)
	return true


func restore_energy(amount: int) -> void:
	energy = clampi(energy + amount, 0, max_energy)
	EventBus.energy_changed.emit(energy, max_energy)


func advance_minutes(delta_minutes: int) -> void:
	var total: int = hour * 60 + minute + delta_minutes
	while total >= 24 * 60:
		total -= 24 * 60
		day += 1
	hour = int(total / 60.0)
	minute = total % 60
	EventBus.day_time_changed.emit(day, hour, minute)


func get_goal_progress() -> float:
	return clampf(float(money) / float(GOAL_MONEY), 0.0, 1.0)


func _record_earning(source_key: String, amount: int) -> void:
	if amount <= 0:
		return
	earnings_by_source[source_key] = int(earnings_by_source.get(source_key, 0)) + amount


func complete_activity(activity: ActivityRes) -> bool:
	if activity == null:
		return false
	if not spend_energy(activity.energy_cost):
		return false
	advance_minutes(activity.duration_minutes)
	reputation += activity.reputation_reward
	var key: String = String(activity.id)
	completed_activities[key] = int(completed_activities.get(key, 0)) + 1
	if activity.category == ActivityRes.Category.CODING:
		_record_earning("coding", activity.base_payout)
	elif activity.category == ActivityRes.Category.PHOTOGRAPHY:
		_record_earning("photography", activity.base_payout)
	add_money(activity.base_payout, activity.display_name)
	EventBus.activity_completed.emit(activity.id, activity.base_payout)
	return true


func complete_coding_sprint(activity: ActivityRes, bonus_payout: int) -> bool:
	if activity == null:
		return false
	if not spend_energy(activity.energy_cost):
		return false
	var clamped_bonus: int = maxi(0, bonus_payout)
	var total_payout: int = activity.base_payout + clamped_bonus
	advance_minutes(activity.duration_minutes)
	reputation += activity.reputation_reward
	var key: String = String(activity.id)
	completed_activities[key] = int(completed_activities.get(key, 0)) + 1
	_record_earning("coding", total_payout)
	var reason: String = activity.display_name
	if clamped_bonus > 0:
		reason += " (+$%d Clean Commit Bonus!)" % clamped_bonus
	add_money(total_payout, reason)
	EventBus.activity_completed.emit(activity.id, total_payout)
	return true


func accept_quest(quest: QuestRes) -> bool:
	if quest == null:
		return false
	var qid: String = String(quest.id)
	if active_quests.has(qid) or completed_quests.has(qid):
		return false
	active_quests[qid] = {
		"id": qid,
		"title": quest.title,
		"description": quest.description,
		"required_tag": String(quest.required_subject_tag),
		"reward_money": quest.reward_money,
		"giver_name": quest.giver_name,
	}
	EventBus.quest_accepted.emit(quest.id, quest.title)
	EventBus.toast_requested.emit("New Side Quest: %s" % quest.title, Color(0.28, 0.96, 1.0))
	return true


func record_photo(subject_tag: StringName, score: int, file_path: String) -> Dictionary:
	var payout: int = 35 + score * 2
	var entry: Dictionary = {
		"id": "photo_%d_%d" % [day, photo_album.size() + 1],
		"subject_tag": String(subject_tag),
		"score": score,
		"payout": payout,
		"path": file_path,
		"day": day,
	}
	photo_album.append(entry)
	_record_earning("photography", payout)
	add_money(payout, "Photo: %s" % String(subject_tag))
	EventBus.photo_captured.emit(entry)
	_check_photo_quests(String(subject_tag))
	return entry


func _check_photo_quests(subject_tag: String) -> void:
	var finished_ids: Array[String] = []
	for qid: String in active_quests.keys():
		var q: Dictionary = active_quests[qid]
		if String(q.get("required_tag", "")) == subject_tag:
			finished_ids.append(qid)
	for qid: String in finished_ids:
		var q: Dictionary = active_quests[qid]
		active_quests.erase(qid)
		completed_quests.append(qid)
		var reward: int = int(q.get("reward_money", 150))
		_record_earning("quests", reward)
		add_money(reward, "Quest: %s" % String(q.get("title", qid)))
		EventBus.quest_completed.emit(StringName(qid), reward)


func to_save_dict() -> Dictionary:
	return {
		"schema_version": SAVE_SCHEMA_VERSION,
		"money": money,
		"energy": energy,
		"max_energy": max_energy,
		"reputation": reputation,
		"day": day,
		"hour": hour,
		"minute": minute,
		"active_quests": active_quests.duplicate(true),
		"completed_quests": completed_quests.duplicate(),
		"photo_album": photo_album.duplicate(true),
		"completed_activities": completed_activities.duplicate(true),
		"earnings_by_source": earnings_by_source.duplicate(true),
	}


func load_from_dict(data: Dictionary) -> bool:
	if int(data.get("schema_version", 0)) != SAVE_SCHEMA_VERSION:
		return false
	money = int(data.get("money", 250))
	max_energy = int(data.get("max_energy", 100))
	energy = clampi(int(data.get("energy", max_energy)), 0, max_energy)
	reputation = int(data.get("reputation", 0))
	day = int(data.get("day", 1))
	hour = int(data.get("hour", 20))
	minute = int(data.get("minute", 30))
	active_quests = Dictionary(data.get("active_quests", {})).duplicate(true)
	completed_quests.clear()
	for q: Variant in Array(data.get("completed_quests", [])):
		completed_quests.append(String(q))
	photo_album.clear()
	for p: Variant in Array(data.get("photo_album", [])):
		if p is Dictionary:
			photo_album.append((p as Dictionary).duplicate(true))
	completed_activities = Dictionary(data.get("completed_activities", {})).duplicate(true)
	var saved_earnings: Variant = data.get("earnings_by_source", null)
	if saved_earnings is Dictionary:
		earnings_by_source = {
			"photography": int((saved_earnings as Dictionary).get("photography", 0)),
			"coding": int((saved_earnings as Dictionary).get("coding", 0)),
			"quests": int((saved_earnings as Dictionary).get("quests", 0)),
		}
	else:
		earnings_by_source = {
			"photography": 0,
			"coding": 0,
			"quests": 0,
		}
	EventBus.money_changed.emit(money, 0)
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.day_time_changed.emit(day, hour, minute)
	return true


func save_game(path: String = DEFAULT_SAVE_PATH) -> Error:
	var json_text: String = JSON.stringify(to_save_dict(), "\t")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(json_text)
	file.close()
	EventBus.toast_requested.emit("Progress saved!", Color(0.28, 0.96, 1.0))
	return OK


func load_game(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return load_from_dict(parsed as Dictionary)
	return false
