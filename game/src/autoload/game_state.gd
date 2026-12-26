extends Node
## Central persistent state for Neon Bosphorus ("Road to $1,000,000").
## Owns wallet, 15-min real-time day clock, Health/Hunger/Energy survival loop,
## Networking progression, Camera gear ownership, photo album, quests, and JSON save/load.

const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")
const CameraRes = preload("res://src/resources/camera_resource.gd")

const GOAL_MONEY: int = 1_000_000
const SAVE_SCHEMA_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://savegame.json"

# 15 real minutes (900s) = 1 full in-game day (1440 game minutes)
const DAY_DURATION_SECONDS: float = 900.0
const GAME_MINUTES_PER_REAL_SECOND: float = 1440.0 / DAY_DURATION_SECONDS # 1.6 min/sec
const HUNGER_DRAIN_PER_REAL_SECOND: float = 0.045 # ~40 hunger over 15 min
const STARVE_HEALTH_DRAIN_PER_REAL_SECOND: float = 0.45
const FAINT_FEE: int = 75

const CAMERA_CATALOG: Dictionary = {
	"starter_potato_cam": "res://data/cameras/starter_potato_cam.tres",
	"thrift_film_35mm": "res://data/cameras/thrift_film_35mm.tres",
	"neon_mirrorless_pro": "res://data/cameras/neon_mirrorless_pro.tres",
}

var money: int = 250
var max_energy: int = 100
var energy: int = 100
var max_health: int = 100
var health: int = 100
var max_hunger: int = 100
var hunger: int = 100
var reputation: int = 0
var networking: int = 0
var day: int = 1
var hour: int = 20
var minute: int = 30

const WARDROBE_CATALOG_PATH: String = "res://assets/paper_doll/wardrobe_catalog.json"

var owned_cameras: Array[String] = ["starter_potato_cam"]
var equipped_camera_id: String = "starter_potato_cam"

var appearance: Dictionary = {
	"body": "body_female_neckless_slim",
	"eyes": "eyes_round_anime",
	"eye_color": "#FF1E8E",
	"mouth": "mouth_neutral",
	"hair": "hair_streaked_braids",
	"top": "top_fur_punk_jacket",
	"bottom": "bottom_red_tartan_skirt",
	"footwear": "shoes_platform_combat",
	"headwear": "hat_leather_newsboy",
	"gloves": "", # Pending v4 AI regeneration (see legacy_ref/gloves/)
	"accessory_body": "", # Pending v4 AI regeneration (was acc_starter_camera -> legacy_ref/accessories/)
}
var owned_wardrobe_ids: Array[String] = [
	"body_female_neckless_slim",
	"body_male_neckless_slim",
	"bottom_red_tartan_skirt",
]

var coding_skill_xp: int = 0
var coding_cooldown_remaining_mins: int = 0

var active_quests: Dictionary = {}       # quest_id (String) -> Dictionary
var completed_quests: Array[String] = []
var photo_album: Array[Dictionary] = []  # [{id, subject_tag, score, payout, path, day}]
var completed_activities: Dictionary = {} # activity_id -> count
var earnings_by_source: Dictionary = {
	"photography": 0,
	"coding": 0,
	"quests": 0,
}

var room_layouts: Dictionary = {} # room_id -> Array[{id, cell:[x,y], rot}]
var photo_skill_xp: int = 0

const BAG_TIERS: Array[Dictionary] = [
	{"slots": 8, "cost": 0, "name": "Starter Tote"},
	{"slots": 16, "cost": 350, "name": "Messenger Bag"},
	{"slots": 24, "cost": 900, "name": "Cyber Courier Pack"},
]

const ITEM_CATALOG: Dictionary = {
	"simit": {"name": "Simit", "short": "SM", "desc": "Sesame bagel. +25 Food, +5 HP.", "color": "#d49a52", "stack_max": 10, "kind": "food", "hunger": 25, "health": 5, "energy": 0, "price": 12},
	"cay_cup": {"name": "Hot Çay", "short": "CY", "desc": "Tavşan kanı tea. +20 Energy, +8 Food.", "color": "#ff665e", "stack_max": 8, "kind": "food", "hunger": 8, "health": 4, "energy": 20, "price": 10},
	"midnight_ramen": {"name": "Ramen", "short": "RM", "desc": "Late-night cup ramen. +45 Food, +12 HP.", "color": "#ff8f4a", "stack_max": 6, "kind": "food", "hunger": 45, "health": 12, "energy": 10, "price": 20},
	"film_roll": {"name": "Film Roll", "short": "FL", "desc": "35mm ISO 400 roll. Photo gear (WIP).", "color": "#45f0ff", "stack_max": 5, "kind": "gear", "price": 45},
	"mochi_treat": {"name": "Cat Treat", "short": "CT", "desc": "Mochi's favorite salmon snack!", "color": "#ff7ab8", "stack_max": 10, "kind": "gift", "price": 8},
	"usb_drive": {"name": "Code USB", "short": "US", "desc": "Neon Bosphorus client build backups.", "color": "#a970ff", "stack_max": 1, "kind": "key", "price": 0},
}

var bag_slots: int = 8
var inventory: Array[Dictionary] = [
	{"id": "simit", "qty": 2},
	{"id": "cay_cup", "qty": 1},
	{"id": "film_roll", "qty": 1},
	{"id": "mochi_treat", "qty": 2},
	{"id": "usb_drive", "qty": 1},
]
var npc_hearts: Dictionary = {
	"mochi": 3,
	"kaan": 1,
	"barista": 1,
}

enum InputMode {
	EXPLORE,
	DIALOGUE,
	CAMERA,
	PHONE,
	CODING,
	WARDROBE,
	BUILD,
	HUB,
	PC_DESKTOP,
}

var input_mode: InputMode = InputMode.EXPLORE
var has_pending_spawn: bool = false
var pending_spawn_pos: Vector2 = Vector2.ZERO

var _clock_accum: float = 0.0
var _hunger_accum: float = 0.0
var _starve_accum: float = 0.0


func _ready() -> void:
	_ensure_input_actions()
	EventBus.zone_change_requested.connect(_on_zone_change_requested)


func _process(delta: float) -> void:
	# Pause real-time clock and survival drain while in menus, dialogue, or coding minigame
	if input_mode != InputMode.EXPLORE and input_mode != InputMode.CAMERA:
		return
	tick_simulation(delta)


func tick_simulation(delta_seconds: float) -> void:
	if delta_seconds <= 0.0:
		return
	_clock_accum += delta_seconds * GAME_MINUTES_PER_REAL_SECOND
	if _clock_accum >= 1.0:
		var whole_mins: int = int(_clock_accum)
		_clock_accum -= float(whole_mins)
		advance_minutes(whole_mins)

	_hunger_accum += delta_seconds * HUNGER_DRAIN_PER_REAL_SECOND
	if _hunger_accum >= 1.0:
		var drain: int = int(_hunger_accum)
		_hunger_accum -= float(drain)
		hunger = clampi(hunger - drain, 0, max_hunger)
		EventBus.hunger_changed.emit(hunger, max_hunger)

	if hunger <= 0:
		_starve_accum += delta_seconds * STARVE_HEALTH_DRAIN_PER_REAL_SECOND
		if _starve_accum >= 1.0:
			var hp_drain: int = int(_starve_accum)
			_starve_accum -= float(hp_drain)
			apply_health_damage(hp_drain, "Starving! Eat something!")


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
		"wardrobe_toggle": [KEY_O],
		"build_toggle": [KEY_B],
		"rotate_item": [KEY_R],
		"cancel_action": [KEY_ESCAPE],
		"hub_toggle": [KEY_H],
		"bag_toggle": [KEY_I],
		"npc_toggle": [KEY_N],
		"map_toggle": [KEY_M],
		"quest_toggle": [KEY_Q],
	}
	for action_name: String in bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var keys: Array = bindings[action_name]
		for keycode: int in keys:
			var ev_phys := InputEventKey.new()
			ev_phys.physical_keycode = keycode as Key
			if not InputMap.action_has_event(action_name, ev_phys):
				InputMap.action_add_event(action_name, ev_phys)
			# Also bind logical keycode so Turkish-Q/F & non-US macOS layouts work seamlessly
			var ev_log := InputEventKey.new()
			ev_log.keycode = keycode as Key
			if not InputMap.action_has_event(action_name, ev_log):
				InputMap.action_add_event(action_name, ev_log)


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
		EventBus.toast_requested.emit("Low energy! Sleep in bed or grab cay.", Color(1.0, 0.45, 0.65))
		return false
	energy = clampi(energy - cost, 0, max_energy)
	EventBus.energy_changed.emit(energy, max_energy)
	return true


func restore_energy(amount: int) -> void:
	energy = clampi(energy + amount, 0, max_energy)
	EventBus.energy_changed.emit(energy, max_energy)


func eat_food(hunger_restore: int, health_restore: int, cost: int, food_label: String = "Snack") -> bool:
	if cost > 0 and money < cost:
		EventBus.toast_requested.emit("Need $%d for %s!" % [cost, food_label], Color(1.0, 0.45, 0.65))
		return false
	if cost > 0:
		add_money(-cost)
	hunger = clampi(hunger + hunger_restore, 0, max_hunger)
	health = clampi(health + health_restore, 0, max_health)
	EventBus.hunger_changed.emit(hunger, max_hunger)
	EventBus.health_changed.emit(health, max_health)
	EventBus.toast_requested.emit("Ate %s! +%d Hunger  +%d HP" % [food_label, hunger_restore, health_restore], Color(1.0, 0.77, 0.36))
	return true


func apply_health_damage(amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	health = clampi(health - amount, 0, max_health)
	EventBus.health_changed.emit(health, max_health)
	if not reason.is_empty():
		EventBus.toast_requested.emit("-%d HP  %s" % [amount, reason], Color(1.0, 0.35, 0.50))
	if health <= 0:
		faint()


func faint() -> void:
	var fee: int = mini(money, FAINT_FEE)
	if fee > 0:
		add_money(-fee)
	day += 1
	hour = 9
	minute = 0
	health = 60
	hunger = 40
	energy = 70
	_clock_accum = 0.0
	_hunger_accum = 0.0
	_starve_accum = 0.0
	set_input_mode(InputMode.EXPLORE)
	EventBus.health_changed.emit(health, max_health)
	EventBus.hunger_changed.emit(hunger, max_hunger)
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.day_time_changed.emit(day, hour, minute)
	EventBus.player_fainted.emit(fee)
	EventBus.toast_requested.emit("You fainted! Woke up Day %d (-$%d clinic fee)." % [day, fee], Color(1.0, 0.35, 0.50))


func sleep_to_next_day() -> void:
	day += 1
	hour = 8
	minute = 30
	energy = max_energy
	health = clampi(health + 20, 0, max_health)
	hunger = clampi(hunger - 12, 0, max_hunger)
	_clock_accum = 0.0
	_hunger_accum = 0.0
	_starve_accum = 0.0
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.health_changed.emit(health, max_health)
	EventBus.hunger_changed.emit(hunger, max_hunger)
	EventBus.day_time_changed.emit(day, hour, minute)
	save_game()
	EventBus.toast_requested.emit("Good morning! Day %d — Energy full & game saved." % day, Color(0.28, 0.96, 1.0))


func add_networking(amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	networking += amount
	EventBus.networking_changed.emit(networking, get_networking_tier())
	if not reason.is_empty():
		EventBus.toast_requested.emit("+%d Networking  %s" % [amount, reason], Color(0.28, 0.96, 1.0))


func get_networking_tier() -> int:
	if networking >= 100:
		return 3
	elif networking >= 50:
		return 2
	elif networking >= 20:
		return 1
	return 0


func get_networking_payout_multiplier() -> float:
	match get_networking_tier():
		3: return 1.60
		2: return 1.35
		1: return 1.15
		_: return 1.00


func get_equipped_camera() -> CameraRes:
	var path: String = String(CAMERA_CATALOG.get(equipped_camera_id, CAMERA_CATALOG["starter_potato_cam"]))
	if ResourceLoader.exists(path):
		return load(path) as CameraRes
	return null


func buy_or_equip_camera(camera_id: String) -> bool:
	if not CAMERA_CATALOG.has(camera_id):
		return false
	var cam := load(String(CAMERA_CATALOG[camera_id])) as CameraRes
	if cam == null:
		return false
	if owned_cameras.has(camera_id):
		equipped_camera_id = camera_id
		EventBus.camera_equipped.emit(StringName(camera_id))
		EventBus.toast_requested.emit("Equipped: %s" % cam.display_name, Color(0.28, 0.96, 1.0))
		return true
	if money < cam.price:
		EventBus.toast_requested.emit("Need $%d for %s!" % [cam.price, cam.display_name], Color(1.0, 0.45, 0.65))
		return false
	add_money(-cam.price)
	owned_cameras.append(camera_id)
	equipped_camera_id = camera_id
	EventBus.camera_equipped.emit(StringName(camera_id))
	EventBus.toast_requested.emit("Bought & equipped %s!" % cam.display_name, Color(0.37, 0.95, 0.70))
	return true


func advance_minutes(delta_minutes: int) -> void:
	if coding_cooldown_remaining_mins > 0 and delta_minutes > 0:
		coding_cooldown_remaining_mins = maxi(0, coding_cooldown_remaining_mins - delta_minutes)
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
	elif activity.category == ActivityRes.Category.NETWORKING:
		add_networking(5)
	add_money(activity.base_payout, activity.display_name)
	EventBus.activity_completed.emit(activity.id, activity.base_payout)
	return true


func get_coding_skill_level() -> int:
	if coding_skill_xp >= 200:
		return 5
	elif coding_skill_xp >= 120:
		return 4
	elif coding_skill_xp >= 65:
		return 3
	elif coding_skill_xp >= 25:
		return 2
	return 1


func complete_coding_sprint_v2(activity: ActivityRes, bonus_payout: int, failed: bool) -> int:
	if activity == null:
		return 0
	if not spend_energy(activity.energy_cost):
		return 0
	advance_minutes(activity.duration_minutes)
	var key: String = String(activity.id)
	completed_activities[key] = int(completed_activities.get(key, 0)) + 1

	var paid: int = 0
	if failed:
		# Dilay Option B: 35% kill-fee on missed git push, $0 bonus/rep, 90 min cooldown
		paid = int(round(float(activity.base_payout) * 0.35))
		coding_skill_xp += 5
		coding_cooldown_remaining_mins = 90
	else:
		var skill_mult: float = 1.0 + float(get_coding_skill_level() - 1) * 0.08
		paid = int(round(float(activity.base_payout + bonus_payout) * skill_mult))
		reputation += activity.reputation_reward
		coding_skill_xp += 20 if bonus_payout >= 80 else 12
		coding_cooldown_remaining_mins = 60

	_record_earning("coding", paid)
	add_money(paid, activity.display_name + (" (Kill-Fee)" if failed else " (Shipped!)"))
	EventBus.activity_completed.emit(activity.id, paid)
	return paid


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
	add_networking(4)
	EventBus.quest_accepted.emit(quest.id, quest.title)
	EventBus.toast_requested.emit("New Side Quest: %s" % quest.title, Color(0.28, 0.96, 1.0))
	return true


func record_photo(subject_tag: StringName, score: int, file_path: String, camera_mult: float = 1.0) -> Dictionary:
	var payout: int = int(round((35.0 + float(score) * 2.0) * camera_mult))
	var entry: Dictionary = {
		"id": "photo_%d_%d" % [day, photo_album.size() + 1],
		"subject_tag": String(subject_tag),
		"score": score,
		"payout": payout,
		"path": file_path,
		"day": day,
		"camera_id": equipped_camera_id,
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
		add_networking(10)
		_record_earning("quests", reward)
		add_money(reward, "Quest: %s" % String(q.get("title", qid)))
		EventBus.quest_completed.emit(StringName(qid), reward)


func load_wardrobe_catalog() -> Dictionary:
	if not FileAccess.file_exists(WARDROBE_CATALOG_PATH):
		return {}
	var file: FileAccess = FileAccess.open(WARDROBE_CATALOG_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func set_appearance_slot(slot: String, item_id: String) -> void:
	appearance[slot] = item_id
	EventBus.appearance_changed.emit(appearance.duplicate(true))


func set_eye_color(hex_color: String) -> void:
	appearance["eye_color"] = hex_color
	EventBus.appearance_changed.emit(appearance.duplicate(true))


func buy_or_equip_wardrobe_item(item_id: String, slot: String, price: int) -> bool:
	if price <= 0 or owned_wardrobe_ids.has(item_id):
		set_appearance_slot(slot, item_id)
		return true
	if money < price:
		EventBus.toast_requested.emit("Need $%d!" % price, Color(1.0, 0.35, 0.45))
		return false
	money -= price
	owned_wardrobe_ids.append(item_id)
	EventBus.money_changed.emit(money, -price)
	EventBus.toast_requested.emit("Bought %s!" % item_id, Color(0.37, 0.95, 0.70))
	set_appearance_slot(slot, item_id)
	return true


func to_save_dict() -> Dictionary:
	return {
		"schema_version": SAVE_SCHEMA_VERSION,
		"money": money,
		"energy": energy,
		"max_energy": max_energy,
		"health": health,
		"max_health": max_health,
		"hunger": hunger,
		"max_hunger": max_hunger,
		"reputation": reputation,
		"networking": networking,
		"day": day,
		"hour": hour,
		"minute": minute,
		"owned_cameras": owned_cameras.duplicate(),
		"equipped_camera_id": equipped_camera_id,
		"appearance": appearance.duplicate(true),
		"owned_wardrobe_ids": owned_wardrobe_ids.duplicate(),
		"coding_skill_xp": coding_skill_xp,
		"coding_cooldown_remaining_mins": coding_cooldown_remaining_mins,
		"active_quests": active_quests.duplicate(true),
		"completed_quests": completed_quests.duplicate(),
		"photo_album": photo_album.duplicate(true),
		"completed_activities": completed_activities.duplicate(true),
		"earnings_by_source": earnings_by_source.duplicate(true),
		"room_layouts": room_layouts.duplicate(true),
		"bag_slots": bag_slots,
		"inventory": inventory.duplicate(true),
		"photo_skill_xp": photo_skill_xp,
		"npc_hearts": npc_hearts.duplicate(true),
	}


func get_bag_next_cost() -> int:
	for tier: Dictionary in BAG_TIERS:
		if int(tier["slots"]) > bag_slots:
			return int(tier["cost"])
	return -1


func get_bag_next_slots() -> int:
	for tier: Dictionary in BAG_TIERS:
		if int(tier["slots"]) > bag_slots:
			return int(tier["slots"])
	return bag_slots


func upgrade_bag() -> bool:
	var cost: int = get_bag_next_cost()
	if cost < 0 or money < cost:
		return false
	money -= cost
	bag_slots = get_bag_next_slots()
	EventBus.money_changed.emit(money, -cost)
	EventBus.inventory_changed.emit()
	EventBus.toast_requested.emit("Bag upgraded to %d slots!" % bag_slots, Color(0.27, 0.94, 1.0))
	return true


func add_item(item_id: String, qty: int = 1) -> bool:
	if not ITEM_CATALOG.has(item_id) or qty <= 0:
		return false
	var def: Dictionary = ITEM_CATALOG[item_id] as Dictionary
	var stack_max: int = maxi(1, int(def.get("stack_max", 1)))
	var left: int = qty
	# Fill existing stacks first
	for slot: Dictionary in inventory:
		if String(slot.get("id", "")) == item_id:
			var cur: int = int(slot.get("qty", 0))
			var space: int = stack_max - cur
			if space > 0:
				var take: int = mini(left, space)
				slot["qty"] = cur + take
				left -= take
				if left <= 0:
					EventBus.inventory_changed.emit()
					return true
	# Create new stacks if bag has free slots
	while left > 0:
		if inventory.size() >= bag_slots:
			EventBus.toast_requested.emit("Bag is full! (%d/%d)" % [inventory.size(), bag_slots], Color(1.0, 0.42, 0.50))
			EventBus.inventory_changed.emit()
			return false
		var take_new: int = mini(left, stack_max)
		inventory.append({"id": item_id, "qty": take_new})
		left -= take_new
	EventBus.inventory_changed.emit()
	return true


func remove_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0:
		return false
	for i: int in range(inventory.size() - 1, -1, -1):
		var slot: Dictionary = inventory[i]
		if String(slot.get("id", "")) != item_id:
			continue
		var cur: int = int(slot.get("qty", 0))
		if cur > qty:
			slot["qty"] = cur - qty
		else:
			inventory.remove_at(i)
		EventBus.inventory_changed.emit()
		return true
	return false


func use_item(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= inventory.size():
		return false
	var slot: Dictionary = inventory[slot_index]
	var iid: String = String(slot.get("id", ""))
	if not ITEM_CATALOG.has(iid):
		return false
	var def: Dictionary = ITEM_CATALOG[iid] as Dictionary
	var kind: String = String(def.get("kind", ""))
	if kind == "food":
		hunger = clampi(hunger + int(def.get("hunger", 0)), 0, max_hunger)
		health = clampi(health + int(def.get("health", 0)), 0, max_health)
		energy = clampi(energy + int(def.get("energy", 0)), 0, max_energy)
		EventBus.hunger_changed.emit(hunger, max_hunger)
		EventBus.health_changed.emit(health, max_health)
		EventBus.energy_changed.emit(energy, max_energy)
		EventBus.toast_requested.emit("Used %s!" % String(def.get("name", iid)), Color(0.37, 0.95, 0.70))
		var cur_q: int = int(slot.get("qty", 1))
		if cur_q > 1:
			slot["qty"] = cur_q - 1
		else:
			inventory.remove_at(slot_index)
		EventBus.inventory_changed.emit()
		return true
	elif kind == "gift":
		return give_gift(iid, "mochi")
	EventBus.toast_requested.emit("%s (WIP / key item)" % String(def.get("name", iid)), Color(0.60, 0.85, 1.0))
	return false


func give_gift(item_id: String, npc_id: String) -> bool:
	if not npc_hearts.has(npc_id):
		return false
	if not remove_item(item_id, 1):
		EventBus.toast_requested.emit("No %s in your Bag!" % item_id, Color(1.0, 0.45, 0.65))
		return false
	var cur: int = int(npc_hearts.get(npc_id, 0))
	npc_hearts[npc_id] = clampi(cur + 1, 0, 5)
	add_networking(5)
	var item_label: String = String(Dictionary(ITEM_CATALOG.get(item_id, {})).get("name", item_id))
	EventBus.toast_requested.emit("Gave %s to %s! (+1 Heart, +5 Net)" % [item_label, npc_id.capitalize()], Color(1.0, 0.62, 0.82))
	return true


func complete_photo_edit(match_pct: float) -> int:
	if energy < 10:
		EventBus.toast_requested.emit("Too tired to edit! Rest or drink çay.", Color(1.0, 0.45, 0.50))
		return 0
	energy = maxi(0, energy - 10)
	var skill_bonus: int = int(photo_skill_xp / 50) * 12
	var payout: int = int(round(30.0 + clampf(match_pct, 0.0, 1.0) * 110.0)) + skill_bonus
	money += payout
	photo_skill_xp += 20
	earnings_by_source["photography"] = int(earnings_by_source.get("photography", 0)) + payout
	advance_minutes(25)
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.money_changed.emit(money, payout)
	EventBus.toast_requested.emit("Edited & sold photo! +$%d (%d%% match)" % [payout, int(round(match_pct * 100.0))], Color(0.37, 0.95, 0.70))
	return payout


func load_from_dict(data: Dictionary) -> bool:
	if int(data.get("schema_version", 0)) != SAVE_SCHEMA_VERSION:
		return false
	money = int(data.get("money", 250))
	max_energy = int(data.get("max_energy", 100))
	energy = clampi(int(data.get("energy", max_energy)), 0, max_energy)
	max_health = int(data.get("max_health", 100))
	health = clampi(int(data.get("health", max_health)), 0, max_health)
	max_hunger = int(data.get("max_hunger", 100))
	hunger = clampi(int(data.get("hunger", max_hunger)), 0, max_hunger)
	reputation = int(data.get("reputation", 0))
	networking = int(data.get("networking", 0))
	day = int(data.get("day", 1))
	hour = int(data.get("hour", 20))
	minute = int(data.get("minute", 30))

	owned_cameras.clear()
	for cam_id: Variant in Array(data.get("owned_cameras", ["starter_potato_cam"])):
		var cid: String = String(cam_id)
		if CAMERA_CATALOG.has(cid) and not owned_cameras.has(cid):
			owned_cameras.append(cid)
	if owned_cameras.is_empty():
		owned_cameras.append("starter_potato_cam")
	var eq: String = String(data.get("equipped_camera_id", "starter_potato_cam"))
	equipped_camera_id = eq if owned_cameras.has(eq) else owned_cameras[0]

	var saved_app: Variant = data.get("appearance", null)
	if saved_app is Dictionary:
		for k: Variant in (saved_app as Dictionary).keys():
			appearance[String(k)] = String((saved_app as Dictionary)[k])
	var saved_wardrobe: Variant = data.get("owned_wardrobe_ids", null)
	if saved_wardrobe is Array:
		owned_wardrobe_ids.clear()
		for wid: Variant in (saved_wardrobe as Array):
			var ws: String = String(wid)
			if not owned_wardrobe_ids.has(ws):
				owned_wardrobe_ids.append(ws)
	coding_skill_xp = int(data.get("coding_skill_xp", 0))
	coding_cooldown_remaining_mins = maxi(0, int(data.get("coding_cooldown_remaining_mins", 0)))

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
	var saved_layouts: Variant = data.get("room_layouts", null)
	if saved_layouts is Dictionary:
		room_layouts = (saved_layouts as Dictionary).duplicate(true)
	else:
		room_layouts = {}
	bag_slots = clampi(int(data.get("bag_slots", 8)), 8, 24)
	photo_skill_xp = maxi(0, int(data.get("photo_skill_xp", 0)))
	var saved_hearts: Variant = data.get("npc_hearts", null)
	if saved_hearts is Dictionary:
		for hk: Variant in (saved_hearts as Dictionary).keys():
			npc_hearts[String(hk)] = clampi(int((saved_hearts as Dictionary)[hk]), 0, 5)
	var saved_inv: Variant = data.get("inventory", null)
	if saved_inv is Array:
		inventory.clear()
		for slot_v: Variant in (saved_inv as Array):
			if slot_v is Dictionary:
				var sd: Dictionary = slot_v as Dictionary
				var sid: String = String(sd.get("id", ""))
				if ITEM_CATALOG.has(sid):
					inventory.append({"id": sid, "qty": maxi(1, int(sd.get("qty", 1)))})
	EventBus.inventory_changed.emit()
	EventBus.money_changed.emit(money, 0)
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.health_changed.emit(health, max_health)
	EventBus.hunger_changed.emit(hunger, max_hunger)
	EventBus.networking_changed.emit(networking, get_networking_tier())
	EventBus.appearance_changed.emit(appearance.duplicate(true))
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
