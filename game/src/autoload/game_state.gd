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

const SKILL_XP_THRESHOLDS: Array[int] = [0, 40, 95, 165, 250, 355, 480, 625, 790, 980, 1200]
const CODING_XP_THRESHOLDS: Array[int] = [0, 25, 65, 120, 200]
const PORTFOLIO_MAX_SLOTS: int = 4

const PHOTO_CATEGORIES: Array[Dictionary] = [
	{"id": "cozy", "name": "Cozy / Pets", "short": "COZY", "color": "#ff7ab8"},
	{"id": "landscape", "name": "City / Landscape", "short": "CITY", "color": "#45f0ff"},
	{"id": "portrait", "name": "Portrait", "short": "PORTRAIT", "color": "#ffd166"},
	{"id": "street", "name": "Street / Neon", "short": "STREET", "color": "#5ef2b3"},
	{"id": "event", "name": "Concert / Event", "short": "EVENT", "color": "#ff4796"},
	{"id": "editorial", "name": "Fashion / Editorial", "short": "EDIT", "color": "#b896ff"},
]

const PHOTO_GIG_CATALOG: Array[Dictionary] = [
	{
		"id": "gig_cat_zine",
		"tier": 0,
		"title": "Stray Cat Zine",
		"required_tag": "cozy",
		"client_id": "barista",
		"client_name": "Ece (Barista)",
		"min_portfolio_score": 18,
		"target_score": 42,
		"base_payout": 260,
		"duration_days": 2,
		"brief": "Warm cozy shot of a sleeping cat or cafe corner for our indie zine.",
	},
	{
		"id": "gig_rain_blog",
		"tier": 0,
		"title": "Rainy Window Blog",
		"required_tag": "landscape",
		"client_id": "kaan",
		"client_name": "Kaan",
		"min_portfolio_score": 20,
		"target_score": 44,
		"base_payout": 290,
		"duration_days": 2,
		"brief": "Moody Bosphorus skyline or misty tower view for a midnight travel post.",
	},
	{
		"id": "gig_indie_demo",
		"tier": 0,
		"title": "Indie Demo Sleeve",
		"required_tag": "event",
		"client_id": "promoter",
		"client_name": "Sera (Promoter)",
		"min_portfolio_score": 18,
		"target_score": 40,
		"base_payout": 275,
		"duration_days": 2,
		"brief": "Gritty DIY gig energy for a cassette demo sleeve.",
	},
	{
		"id": "gig_goth_lookbook",
		"tier": 0,
		"title": "Thrift Lookbook Test",
		"required_tag": "editorial",
		"client_id": "kaan",
		"client_name": "Kaan",
		"min_portfolio_score": 20,
		"target_score": 42,
		"base_payout": 310,
		"duration_days": 2,
		"brief": "Cyber-goth outfit detail shot for a neighborhood thrift drop.",
	},
	{
		"id": "gig_cafe_portraits",
		"tier": 1,
		"title": "Cafe Regular Portraits",
		"required_tag": "portrait",
		"client_id": "barista",
		"client_name": "Ece (Barista)",
		"min_portfolio_score": 42,
		"target_score": 56,
		"base_payout": 340,
		"duration_days": 2,
		"brief": "Expressive midnight portraits for the cafe corkboard gallery.",
	},
	{
		"id": "gig_neon_vapur",
		"tier": 1,
		"title": "Neon Vapur Feature",
		"required_tag": "street",
		"client_id": "barista",
		"client_name": "Ece (Barista)",
		"min_portfolio_score": 45,
		"target_score": 58,
		"base_payout": 380,
		"duration_days": 2,
		"brief": "Cyan reflections and late-night neon street life by the ferry pier.",
	},
	{
		"id": "gig_startup_deck",
		"tier": 1,
		"title": "Bosphorus Startup Deck",
		"required_tag": "landscape",
		"client_id": "kaan",
		"client_name": "Kaan",
		"min_portfolio_score": 48,
		"target_score": 62,
		"base_payout": 460,
		"duration_days": 2,
		"brief": "Crisp skyline hero image for a seed-stage pitch deck.",
	},
	{
		"id": "gig_pet_calendar",
		"tier": 1,
		"title": "Kadikoy Cats Calendar",
		"required_tag": "cozy",
		"client_id": "mochi",
		"client_name": "Mochi (Charity)",
		"min_portfolio_score": 44,
		"target_score": 58,
		"base_payout": 350,
		"duration_days": 2,
		"brief": "Adorable feline portrait for the annual street-cat shelter calendar.",
	},
	{
		"id": "gig_bosphorus_mag",
		"tier": 2,
		"title": "Bosphorus Night Spread",
		"required_tag": "street",
		"client_id": "kaan",
		"client_name": "Kaan",
		"min_portfolio_score": 66,
		"target_score": 74,
		"base_payout": 920,
		"duration_days": 3,
		"brief": "Magazine-grade street neon framing across rain-slick cobblestones.",
	},
	{
		"id": "gig_underground_show",
		"tier": 2,
		"title": "Underground Synth Show",
		"required_tag": "event",
		"client_id": "promoter",
		"client_name": "Sera (Promoter)",
		"min_portfolio_score": 68,
		"target_score": 76,
		"base_payout": 1150,
		"duration_days": 3,
		"brief": "Electric stage haze and crowd silhouettes for the flyer & press kit.",
	},
	{
		"id": "gig_cyber_editorial",
		"tier": 2,
		"title": "Cyber Editorial Campaign",
		"required_tag": "editorial",
		"client_id": "kaan",
		"client_name": "Kaan",
		"min_portfolio_score": 70,
		"target_score": 78,
		"base_payout": 1300,
		"duration_days": 3,
		"brief": "Editorial lookbook shot with balanced magenta shadows and clean skin tones.",
	},
	{
		"id": "gig_tokyo_istanbul_cover",
		"tier": 3,
		"title": "Tokyo x Istanbul Cover",
		"required_tag": "landscape",
		"client_id": "kaan",
		"client_name": "Kaan",
		"min_portfolio_score": 82,
		"target_score": 86,
		"base_payout": 2600,
		"duration_days": 3,
		"brief": "Signature cover shot uniting Bosphorus horizon and neon city glow.",
	},
]

var room_layouts: Dictionary = {} # room_id -> Array[{id, cell:[x,y], rot}]
var photo_skill_xp: int = 0
var editing_skill_xp: int = 0
var selected_hotbar_slot: int = 0
var portfolios: Dictionary = {
	"cozy": [],
	"landscape": [],
	"portrait": [],
	"street": [],
	"event": [],
	"editorial": [],
}
var active_photo_gigs: Array[Dictionary] = []
var completed_photo_gigs: Array[String] = []
var pitched_rejected_today: Dictionary = {}
var _daily_subject_snaps: Dictionary = {}
var daily_gifts_given: Dictionary = {}
var mochi_petted_today: bool = false

const APARTMENT_CATALOG: Array[Dictionary] = [
	{
		"id": "starter_lofi",
		"name": "Kadıköy Starter Loft",
		"price": 0,
		"main_rect": [0, 3, 16, 9],
		"kitchen_rect": [16, 3, 6, 4],
		"map_cols": 22,
		"map_rows": 12,
		"shared_wall_x": 15,
		"doorway_rows": [4, 5],
		"door_col": 7,
		"window_cols": [2, 11],
		"spawn_cell": [7, 6],
		"mochi_cell": [8, 7],
		"wall_color": "#26223e",
		"floor_color": "#4a3339",
		"kitchen_floor_color": "#4f3840",
		"window_label": "Window: Istanbul skyline, moon, rain",
		"desc": "Cozy lofi high-rise starter studio with rain-streaked view.",
		"max_energy_bonus": 0,
	},
	{
		"id": "cihangir_loft",
		"name": "Cihangir Artist Loft",
		"price": 4500,
		"main_rect": [0, 3, 18, 10],
		"kitchen_rect": [18, 3, 6, 6],
		"map_cols": 24,
		"map_rows": 13,
		"shared_wall_x": 17,
		"doorway_rows": [4, 5, 6],
		"door_col": 8,
		"window_cols": [2, 14],
		"spawn_cell": [8, 7],
		"mochi_cell": [10, 7],
		"wall_color": "#2a2042",
		"floor_color": "#523a46",
		"kitchen_floor_color": "#443a52",
		"window_label": "Balcony View: Galata & Neon Cihangir Rooftops",
		"desc": "Wider sunlit studio, bigger kitchen, +10 Max Energy!",
		"max_energy_bonus": 10,
	},
	{
		"id": "bosphorus_penthouse",
		"name": "Bosphorus Cyber Penthouse",
		"price": 18000,
		"main_rect": [0, 3, 20, 11],
		"kitchen_rect": [20, 3, 8, 7],
		"map_cols": 28,
		"map_rows": 14,
		"shared_wall_x": 19,
		"doorway_rows": [4, 5, 6],
		"door_col": 9,
		"window_cols": [2, 16],
		"spawn_cell": [9, 7],
		"mochi_cell": [11, 7],
		"wall_color": "#1c1838",
		"floor_color": "#3b2c4a",
		"kitchen_floor_color": "#2d354f",
		"window_label": "Panoramic View: Bosphorus Bridge & Tokyo-Neon Horizon",
		"desc": "Massive panoramic penthouse, +25 Max Energy & +15% client rep!",
		"max_energy_bonus": 25,
	},
]

const FURNITURE_SHOP_CATALOG: Array[Dictionary] = [
	{
		"id": "neon_cat_tree",
		"name": "Neon Cat Tree",
		"price": 220,
		"fp": [1, 2],
		"layer": 0,
		"blocks": true,
		"fill": "#6e4d82",
		"border": "#2a1838",
		"accent": "#ff7ab8",
		"overhang": 22,
		"desc": "Mochi's favorite tower! Cozy photo subject.",
	},
	{
		"id": "cyber_sofa",
		"name": "Cyber Velvet Sofa",
		"price": 480,
		"fp": [3, 1],
		"layer": 0,
		"blocks": true,
		"fill": "#5c2b5e",
		"border": "#261029",
		"accent": "#45f0ff",
		"overhang": 12,
		"desc": "Plush midnight-purple lounge couch.",
	},
	{
		"id": "sakura_rug",
		"name": "Sakura Neon Rug",
		"price": 320,
		"fp": [4, 3],
		"layer": 1,
		"blocks": false,
		"fill": "#4a2752",
		"border": "#ff7ab8",
		"accent": "#ffa6cf",
		"overhang": 0,
		"desc": "Soft pink-indigo woven centerpiece rug.",
	},
	{
		"id": "espresso_bar",
		"name": "Espresso & Çay Bar",
		"price": 650,
		"fp": [2, 1],
		"layer": 0,
		"blocks": true,
		"fill": "#4d3632",
		"border": "#1f1412",
		"accent": "#ffd166",
		"overhang": 14,
		"interaction_kind": "cay",
		"prompt": "[E] Brew Specialty Çay",
		"desc": "Upgrade your tea ritual anywhere in your room!",
	},
	{
		"id": "studio_ring_light",
		"name": "Studio Ring Light",
		"price": 890,
		"fp": [1, 1],
		"layer": 0,
		"blocks": true,
		"fill": "#2e3454",
		"border": "#14182b",
		"accent": "#45f0ff",
		"overhang": 20,
		"desc": "Editorial photo prop! Great for lookbook shoots.",
	},
	{
		"id": "arcade_cabinet",
		"name": "Midnight Arcade Cab",
		"price": 1650,
		"fp": [1, 2],
		"layer": 0,
		"blocks": true,
		"fill": "#2b2054",
		"border": "#120d26",
		"accent": "#ff4796",
		"overhang": 22,
		"interaction_kind": "music",
		"prompt": "[E] Play Synth Jam",
		"desc": "Retro neon cabinet — doubles as a synth jam station!",
	},
]

const COOK_RECIPES: Dictionary = {
	"menemen": {"name": "Menemen", "cost": 10, "mins": 15, "hunger": 42, "health": 12, "energy": 10},
	"midnight_noodles": {"name": "Midnight Noodles", "cost": 14, "mins": 15, "hunger": 55, "health": 15, "energy": 18},
	"borek_plate": {"name": "Börek Plate", "cost": 18, "mins": 20, "hunger": 70, "health": 22, "energy": 25},
}

var current_apartment_id: String = "starter_lofi"
var owned_apartments: Array[String] = ["starter_lofi"]
var owned_furniture_ids: Array[String] = []
var stored_furniture_ids: Array[String] = []
var cay_skill_xp: int = 0
var music_skill_xp: int = 0
var cay_buff_mins: int = 0
var lofi_buff_mins: int = 0
var plant_watered_today: bool = false
var books_studied_today: bool = false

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
	"promoter": 0,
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

	var hunger_mult: float = 0.75 if lofi_buff_mins > 0 else 1.0
	_hunger_accum += delta_seconds * HUNGER_DRAIN_PER_REAL_SECOND * hunger_mult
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
		"hotbar_1": [KEY_1],
		"hotbar_2": [KEY_2],
		"hotbar_3": [KEY_3],
		"hotbar_4": [KEY_4],
		"hotbar_5": [KEY_5],
		"hotbar_6": [KEY_6],
		"hotbar_7": [KEY_7],
		"hotbar_8": [KEY_8],
		"use_held_item": [KEY_F],
		"camera_zoom_in": [KEY_EQUAL, KEY_KP_ADD],
		"camera_zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT],
		"camera_steady": [KEY_SHIFT],
		"camera_grid_toggle": [KEY_G],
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
	_on_new_day_started()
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
	coding_cooldown_remaining_mins = 0
	_clock_accum = 0.0
	_hunger_accum = 0.0
	_starve_accum = 0.0
	_on_new_day_started()
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.health_changed.emit(health, max_health)
	EventBus.hunger_changed.emit(hunger, max_hunger)
	EventBus.day_time_changed.emit(day, hour, minute)
	save_game()
	EventBus.toast_requested.emit("Good morning! Day %d — Energy full & game saved." % day, Color(0.28, 0.96, 1.0))


func _on_new_day_started() -> void:
	_daily_subject_snaps.clear()
	pitched_rejected_today.clear()
	daily_gifts_given.clear()
	mochi_petted_today = false
	plant_watered_today = false
	books_studied_today = false
	_check_expired_photo_gigs()


func pet_mochi() -> bool:
	if mochi_petted_today:
		return false
	mochi_petted_today = true
	adjust_npc_hearts("mochi", 1)
	add_networking(2)
	EventBus.toast_requested.emit("Mochi purrs happily! (+1 Heart, +2 Net)", Color(1.0, 0.62, 0.82))
	return true


func add_reputation(amount: int, reason: String = "") -> void:
	reputation = maxi(0, reputation + amount)
	EventBus.reputation_changed.emit(reputation, amount)
	if not reason.is_empty():
		var sign_prefix: String = "+" if amount >= 0 else ""
		var col: Color = Color(0.37, 0.95, 0.70) if amount >= 0 else Color(1.0, 0.42, 0.55)
		EventBus.toast_requested.emit("%s%d Rep  %s" % [sign_prefix, amount, reason], col)


func add_networking(amount: int, reason: String = "") -> void:
	if amount == 0:
		return
	networking = maxi(0, networking + amount)
	EventBus.networking_changed.emit(networking, get_networking_tier())
	if not reason.is_empty():
		var sign_prefix: String = "+" if amount >= 0 else ""
		var col: Color = Color(0.28, 0.96, 1.0) if amount >= 0 else Color(1.0, 0.42, 0.55)
		EventBus.toast_requested.emit("%s%d Networking  %s" % [sign_prefix, amount, reason], col)


func adjust_npc_hearts(npc_id: String, delta: int) -> void:
	if not npc_hearts.has(npc_id):
		return
	npc_hearts[npc_id] = clampi(int(npc_hearts[npc_id]) + delta, 0, 5)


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
	if delta_minutes > 0:
		if coding_cooldown_remaining_mins > 0:
			coding_cooldown_remaining_mins = maxi(0, coding_cooldown_remaining_mins - delta_minutes)
		if cay_buff_mins > 0:
			cay_buff_mins = maxi(0, cay_buff_mins - delta_minutes)
		if lofi_buff_mins > 0:
			lofi_buff_mins = maxi(0, lofi_buff_mins - delta_minutes)
	var total: int = hour * 60 + minute + delta_minutes
	var rolled_days: int = 0
	while total >= 24 * 60:
		total -= 24 * 60
		day += 1
		rolled_days += 1
	hour = int(total / 60.0)
	minute = total % 60
	if rolled_days > 0:
		_on_new_day_started()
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


func get_coding_skill_progress() -> Dictionary:
	var safe_xp: int = maxi(0, coding_skill_xp)
	var level: int = get_coding_skill_level()
	var max_xp: int = CODING_XP_THRESHOLDS[CODING_XP_THRESHOLDS.size() - 1]
	if safe_xp >= max_xp:
		return {
			"level": level,
			"cur_xp": 0,
			"next_xp": 0,
			"is_max": true,
		}
	var idx: int = clampi(level - 1, 0, CODING_XP_THRESHOLDS.size() - 2)
	var base_xp: int = CODING_XP_THRESHOLDS[idx]
	var target_xp: int = CODING_XP_THRESHOLDS[idx + 1]
	return {
		"level": level,
		"cur_xp": safe_xp - base_xp,
		"next_xp": target_xp - base_xp,
		"is_max": false,
	}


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


func get_skill_progress(xp: int) -> Dictionary:
	var safe_xp: int = maxi(0, xp)
	var level: int = 0
	var max_level: int = SKILL_XP_THRESHOLDS.size() - 1
	for i: int in range(SKILL_XP_THRESHOLDS.size()):
		if safe_xp >= SKILL_XP_THRESHOLDS[i]:
			level = i
		else:
			break
	if level >= max_level:
		return {
			"level": max_level,
			"cur_xp": 0,
			"next_xp": 0,
			"is_max": true,
		}
	var base_xp: int = SKILL_XP_THRESHOLDS[level]
	var target_xp: int = SKILL_XP_THRESHOLDS[level + 1]
	return {
		"level": level,
		"cur_xp": safe_xp - base_xp,
		"next_xp": target_xp - base_xp,
		"is_max": false,
	}


func get_photo_skill_level() -> int:
	return int(get_skill_progress(photo_skill_xp)["level"])


func get_editing_skill_level() -> int:
	return int(get_skill_progress(editing_skill_xp)["level"])


func get_cay_skill_level() -> int:
	return int(get_skill_progress(cay_skill_xp)["level"])


func get_music_skill_level() -> int:
	return int(get_skill_progress(music_skill_xp)["level"])


func get_apartment_def(apt_id: String) -> Dictionary:
	for apt: Dictionary in APARTMENT_CATALOG:
		if String(apt["id"]) == apt_id:
			return apt
	return {}


func get_active_apartment_def() -> Dictionary:
	var def: Dictionary = get_apartment_def(current_apartment_id)
	if def.is_empty():
		return APARTMENT_CATALOG[0]
	return def


func buy_or_switch_apartment(apt_id: String) -> bool:
	var def: Dictionary = get_apartment_def(apt_id)
	if def.is_empty():
		return false
	var apt_name: String = String(def.get("name", apt_id))
	var price: int = int(def.get("price", 0))
	var newly_bought: bool = false
	if not owned_apartments.has(apt_id):
		if money < price:
			EventBus.toast_requested.emit("Need $%d for %s!" % [price, apt_name], Color(1.0, 0.45, 0.65))
			return false
		if price > 0:
			add_money(-price)
		owned_apartments.append(apt_id)
		newly_bought = true
	current_apartment_id = apt_id
	max_energy = 100 + int(def.get("max_energy_bonus", 0))
	energy = clampi(energy, 0, max_energy)
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.apartment_changed.emit(apt_id)
	if newly_bought:
		EventBus.toast_requested.emit("Bought & moved into %s!" % apt_name, Color(0.37, 0.95, 0.70))
	else:
		EventBus.toast_requested.emit("Moved into %s!" % apt_name, Color(0.28, 0.96, 1.0))
	return true


func get_furniture_shop_def(fid: String) -> Dictionary:
	for item: Dictionary in FURNITURE_SHOP_CATALOG:
		if String(item["id"]) == fid:
			return item
	return {}


func buy_furniture(fid: String) -> bool:
	var def: Dictionary = get_furniture_shop_def(fid)
	if def.is_empty():
		return false
	var item_name: String = String(def.get("name", fid))
	if owned_furniture_ids.has(fid):
		EventBus.toast_requested.emit("Already own %s!" % item_name, Color(1.0, 0.77, 0.36))
		return false
	var price: int = int(def.get("price", 0))
	if money < price:
		EventBus.toast_requested.emit("Need $%d for %s!" % [price, item_name], Color(1.0, 0.45, 0.65))
		return false
	if price > 0:
		add_money(-price)
	owned_furniture_ids.append(fid)
	if not stored_furniture_ids.has(fid):
		stored_furniture_ids.append(fid)
	EventBus.furniture_inventory_changed.emit()
	EventBus.toast_requested.emit("Bought %s! Press [B] to place it." % item_name, Color(0.37, 0.95, 0.70))
	return true


func mark_furniture_placed(fid: String) -> void:
	if stored_furniture_ids.has(fid):
		stored_furniture_ids.erase(fid)
		EventBus.furniture_inventory_changed.emit()


func mark_furniture_stored(fid: String) -> void:
	if not stored_furniture_ids.has(fid):
		stored_furniture_ids.append(fid)
		EventBus.furniture_inventory_changed.emit()


func complete_cay_brew(tier: String) -> Dictionary:
	var normalized: String = tier.to_upper()
	advance_minutes(15)
	if normalized == "CRISP":
		restore_energy(50)
		hunger = clampi(hunger + 12, 0, max_hunger)
		EventBus.hunger_changed.emit(hunger, max_hunger)
		cay_buff_mins = 120
		cay_skill_xp += 25
		EventBus.buffs_changed.emit()
		EventBus.skills_changed.emit()
		EventBus.toast_requested.emit("Tavşan Kanı! +50 EN, +12 Food & Hot Çay Buff (2h)!", Color(0.37, 0.95, 0.70))
		return {"ok": true, "tier": "CRISP", "energy": 50, "hunger": 12, "hp": 0, "cost": 0, "xp": 25, "buff_mins": 120}
	elif normalized == "PASS":
		restore_energy(35)
		hunger = clampi(hunger + 10, 0, max_hunger)
		EventBus.hunger_changed.emit(hunger, max_hunger)
		cay_skill_xp += 14
		EventBus.skills_changed.emit()
		EventBus.toast_requested.emit("Brewed cozy çay! (+35 EN, +10 Food)", Color(0.28, 0.96, 1.0))
		return {"ok": true, "tier": "PASS", "energy": 35, "hunger": 10, "hp": 0, "cost": 0, "xp": 14, "buff_mins": 0}
	else:
		add_money(-8)
		restore_energy(10)
		apply_health_damage(5, "Burnt çay!")
		cay_skill_xp += 4
		EventBus.skills_changed.emit()
		return {"ok": true, "tier": "FAIL", "energy": 10, "hunger": 0, "hp": -5, "cost": 8, "xp": 4, "buff_mins": 0}


func cook_recipe(recipe_id: String) -> Dictionary:
	if not COOK_RECIPES.has(recipe_id):
		return {"ok": false, "reason": "unknown_recipe"}
	var rec: Dictionary = COOK_RECIPES[recipe_id] as Dictionary
	var rec_name: String = String(rec["name"])
	var cost: int = int(rec["cost"])
	if money < cost:
		EventBus.toast_requested.emit("Need $%d to cook %s!" % [cost, rec_name], Color(1.0, 0.45, 0.65))
		return {"ok": false, "reason": "insufficient_funds"}
	add_money(-cost)
	advance_minutes(int(rec["mins"]))
	var h_gain: int = int(rec["hunger"])
	var hp_gain: int = int(rec["health"])
	var en_gain: int = int(rec["energy"])
	hunger = clampi(hunger + h_gain, 0, max_hunger)
	health = clampi(health + hp_gain, 0, max_health)
	energy = clampi(energy + en_gain, 0, max_energy)
	cay_skill_xp += 8
	EventBus.hunger_changed.emit(hunger, max_hunger)
	EventBus.health_changed.emit(health, max_health)
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.skills_changed.emit()
	EventBus.toast_requested.emit("Cooked %s! +%d Food, +%d HP, +%d EN" % [rec_name, h_gain, hp_gain, en_gain], Color(1.0, 0.77, 0.36))
	return {
		"ok": true,
		"recipe_id": recipe_id,
		"name": rec_name,
		"cost": cost,
		"hunger": h_gain,
		"health": hp_gain,
		"energy": en_gain,
		"xp": 8,
	}


func complete_lofi_session(tier: String) -> Dictionary:
	if not spend_energy(15):
		return {"ok": false, "reason": "low_energy"}
	var normalized: String = tier.to_upper()
	advance_minutes(30)
	var music_lv: int = get_music_skill_level()
	var payout: int = 0
	var rep: int = 0
	var xp: int = 5
	var buff: int = 0
	if normalized == "CRISP":
		payout = 175 + music_lv * 25
		lofi_buff_mins = 240
		buff = 240
		rep = 6
		xp = 28
	elif normalized == "PASS":
		payout = 85 + music_lv * 15
		lofi_buff_mins = 180
		buff = 180
		xp = 15
	music_skill_xp += xp
	if rep > 0:
		add_reputation(rep)
	if payout > 0:
		add_money(payout, "Lofi Synth Session")
	if buff > 0:
		EventBus.buffs_changed.emit()
	EventBus.skills_changed.emit()
	EventBus.activity_completed.emit(&"lofi_music_session", payout)
	return {"ok": true, "tier": normalized, "payout": payout, "rep": rep, "xp": xp, "buff_mins": buff}


func water_plant() -> bool:
	if plant_watered_today:
		EventBus.toast_requested.emit("Plant is already happy today!", Color(0.60, 0.85, 1.0))
		return false
	plant_watered_today = true
	restore_energy(5)
	add_reputation(3)
	EventBus.toast_requested.emit("Watered your monstera! (+5 EN, +3 Rep)", Color(0.37, 0.95, 0.70))
	return true


func study_bookshelf(skill_key: String) -> Dictionary:
	if books_studied_today:
		EventBus.toast_requested.emit("Already studied today! Rest your eyes until tomorrow.", Color(1.0, 0.77, 0.36))
		return {"ok": false, "reason": "already_studied"}
	var valid_skills: Array[String] = ["coding", "photo", "editing", "cay", "music"]
	if not valid_skills.has(skill_key):
		return {"ok": false, "reason": "invalid_skill"}
	if not spend_energy(10):
		return {"ok": false, "reason": "low_energy"}
	advance_minutes(30)
	match skill_key:
		"coding":
			coding_skill_xp += 22
		"photo":
			photo_skill_xp += 22
		"editing":
			editing_skill_xp += 22
		"cay":
			cay_skill_xp += 22
		"music":
			music_skill_xp += 22
	books_studied_today = true
	EventBus.skills_changed.emit()
	EventBus.toast_requested.emit("Studied %s! (+22 XP)" % skill_key.capitalize(), Color(0.28, 0.96, 1.0))
	return {"ok": true, "skill": skill_key, "xp": 22}


func get_photo_category_def(cat_id: String) -> Dictionary:
	for cat: Dictionary in PHOTO_CATEGORIES:
		if String(cat["id"]) == cat_id:
			return cat
	return {}


func is_valid_photo_category(cat_id: String) -> bool:
	return not get_photo_category_def(cat_id).is_empty()


func get_photo_grade(score: int) -> String:
	if score >= 92:
		return "S"
	elif score >= 80:
		return "A"
	elif score >= 65:
		return "B"
	elif score >= 50:
		return "C"
	elif score >= 35:
		return "D"
	return "F"


func get_photo_effective_score(entry: Dictionary) -> int:
	if bool(entry.get("is_edited", false)):
		return clampi(int(entry.get("edited_score", entry.get("score", 0))), 0, 100)
	return clampi(int(entry.get("raw_score", entry.get("score", 0))), 0, 100)


func is_photo_tag_verified(entry: Dictionary, tag: String = "") -> bool:
	var target: String = tag if not tag.is_empty() else String(entry.get("primary_tag", ""))
	if target.is_empty():
		return false
	var raw_tags: Variant = entry.get("detected_tags", [])
	if raw_tags is Array:
		for t: Variant in (raw_tags as Array):
			if String(t) == target:
				return true
	return false


func get_photo_by_id(photo_id: String) -> Dictionary:
	for p: Dictionary in photo_album:
		if String(p.get("id", "")) == photo_id:
			return p
	return {}


func _find_photo_index(photo_id: String) -> int:
	for i: int in range(photo_album.size()):
		if String(photo_album[i].get("id", "")) == photo_id:
			return i
	return -1


func _generate_photo_id() -> String:
	var candidate_num: int = photo_album.size() + 1
	while _find_photo_index("photo_%d_%d" % [day, candidate_num]) != -1:
		candidate_num += 1
	return "photo_%d_%d" % [day, candidate_num]


func _infer_detected_tags(subject_tag: String) -> Array[String]:
	var s: String = subject_tag.to_lower()
	var tags: Array[String] = []
	if "cat" in s or "mochi" in s or "pet" in s or "cozy" in s or "bed" in s:
		tags.append("cozy")
		tags.append("street")
	elif "skyline" in s or "galata" in s or "tower" in s or "bosphorus" in s or "bridge" in s or "window" in s or "rain" in s:
		tags.append("landscape")
		tags.append("street")
	elif "portrait" in s or "kaan" in s or "barista" in s or "ece" in s or "npc" in s or "selfie" in s:
		tags.append("portrait")
	elif "concert" in s or "show" in s or "event" in s or "stage" in s or "music" in s:
		tags.append("event")
	elif "fashion" in s or "editorial" in s or "outfit" in s or "wardrobe" in s or "lookbook" in s:
		tags.append("editorial")
	else:
		tags.append("street")
	return tags


func _normalize_photo_entry(raw_entry: Dictionary) -> Dictionary:
	var entry: Dictionary = raw_entry.duplicate(true)
	var tag_str: String = String(entry.get("subject_tag", "street"))
	var subject_id: String = String(entry.get("subject_id", tag_str))
	var subject_label: String = String(entry.get("subject_label", tag_str.replace("_", " ").capitalize()))

	var detected_tags: Array[String] = []
	var raw_tags: Variant = entry.get("detected_tags", null)
	if raw_tags is Array:
		for t: Variant in (raw_tags as Array):
			var ts: String = String(t)
			if is_valid_photo_category(ts) and not detected_tags.has(ts):
				detected_tags.append(ts)
	if detected_tags.is_empty():
		detected_tags = _infer_detected_tags(tag_str)

	var primary_tag: String = String(entry.get("primary_tag", detected_tags[0] if not detected_tags.is_empty() else "street"))
	if not is_valid_photo_category(primary_tag):
		primary_tag = detected_tags[0] if not detected_tags.is_empty() else "street"

	var base_score: int = clampi(int(entry.get("score", 0)), 0, 100)
	var raw_score: int = clampi(int(entry.get("raw_score", base_score)), 0, 100)
	var is_edited: bool = bool(entry.get("is_edited", false))
	var edited_score: int = clampi(int(entry.get("edited_score", base_score if is_edited else raw_score)), 0, 100)
	var raw_path: String = String(entry.get("raw_path", entry.get("path", "")))
	var edited_path: String = String(entry.get("edited_path", ""))

	var ideal_grade: Dictionary = {"exp": 0.58, "con": 0.62, "sat": 0.60, "warm": 0.54}
	var saved_ideal: Variant = entry.get("ideal_grade", null)
	if saved_ideal is Dictionary:
		for k: String in ["exp", "con", "sat", "warm"]:
			if (saved_ideal as Dictionary).has(k):
				ideal_grade[k] = clampf(float((saved_ideal as Dictionary)[k]), 0.0, 1.0)

	var edit_params: Dictionary = {"exp": 0.50, "con": 0.50, "sat": 0.50, "warm": 0.50}
	var saved_params: Variant = entry.get("edit_params", null)
	if saved_params is Dictionary:
		for k: String in ["exp", "con", "sat", "warm"]:
			if (saved_params as Dictionary).has(k):
				edit_params[k] = clampf(float((saved_params as Dictionary)[k]), 0.0, 1.0)

	entry["id"] = String(entry.get("id", _generate_photo_id()))
	entry["day"] = int(entry.get("day", day))
	entry["subject_id"] = subject_id
	entry["subject_label"] = subject_label
	entry["subject_tag"] = tag_str
	entry["detected_tags"] = detected_tags
	entry["primary_tag"] = primary_tag
	entry["camera_id"] = String(entry.get("camera_id", equipped_camera_id))
	entry["raw_path"] = raw_path
	entry["path"] = raw_path
	entry["edited_path"] = edited_path
	entry["raw_score"] = raw_score
	entry["edited_score"] = edited_score
	entry["score"] = edited_score if is_edited else raw_score
	var bd: Variant = entry.get("breakdown", null)
	entry["breakdown"] = (bd as Dictionary).duplicate(true) if bd is Dictionary else {}
	entry["ideal_grade"] = ideal_grade
	entry["edit_params"] = edit_params
	entry["is_edited"] = is_edited
	entry["edit_xp_awarded"] = bool(entry.get("edit_xp_awarded", false))
	entry["payout"] = int(entry.get("payout", 0))
	return entry


func record_photo(subject_tag: StringName, score: int, file_path: String, camera_mult: float = 1.0, meta: Dictionary = {}) -> Dictionary:
	var _unused_mult: float = camera_mult  # Signature kept for compatibility; snaps pay $0 directly.
	var tag_str: String = String(subject_tag)
	var subject_id: String = String(meta.get("subject_id", tag_str))
	var subject_label: String = String(meta.get("subject_label", tag_str.replace("_", " ").capitalize()))

	var detected_tags: Array[String] = []
	var meta_tags: Variant = meta.get("detected_tags", null)
	if meta_tags is Array:
		for t: Variant in (meta_tags as Array):
			var ts: String = String(t)
			if is_valid_photo_category(ts) and not detected_tags.has(ts):
				detected_tags.append(ts)
	if detected_tags.is_empty():
		detected_tags = _infer_detected_tags(tag_str)

	var primary_tag: String = String(meta.get("primary_tag", detected_tags[0] if not detected_tags.is_empty() else "street"))
	if not is_valid_photo_category(primary_tag):
		primary_tag = detected_tags[0] if not detected_tags.is_empty() else "street"

	var raw_score: int = clampi(score, 0, 100)
	var ideal_grade: Dictionary = {"exp": 0.58, "con": 0.62, "sat": 0.60, "warm": 0.54}
	var meta_ideal: Variant = meta.get("ideal_grade", null)
	if meta_ideal is Dictionary:
		for k: String in ["exp", "con", "sat", "warm"]:
			if (meta_ideal as Dictionary).has(k):
				ideal_grade[k] = clampf(float((meta_ideal as Dictionary)[k]), 0.0, 1.0)

	var breakdown: Dictionary = {}
	var meta_bd: Variant = meta.get("breakdown", null)
	if meta_bd is Dictionary:
		breakdown = (meta_bd as Dictionary).duplicate(true)

	var entry: Dictionary = {
		"id": _generate_photo_id(),
		"day": day,
		"subject_id": subject_id,
		"subject_label": subject_label,
		"subject_tag": tag_str,
		"detected_tags": detected_tags,
		"primary_tag": primary_tag,
		"camera_id": String(meta.get("camera_id", equipped_camera_id)),
		"raw_path": file_path,
		"path": file_path,
		"edited_path": "",
		"raw_score": raw_score,
		"edited_score": raw_score,
		"score": raw_score,
		"breakdown": breakdown,
		"ideal_grade": ideal_grade,
		"edit_params": {"exp": 0.50, "con": 0.50, "sat": 0.50, "warm": 0.50},
		"is_edited": false,
		"edit_xp_awarded": false,
		"payout": 0,
	}
	photo_album.append(entry)

	var is_blank: bool = bool(meta.get("is_blank", subject_id == "ambient" or subject_id == "blank" or subject_id.is_empty()))
	var snap_count: int = int(_daily_subject_snaps.get(subject_id, 0)) + 1
	_daily_subject_snaps[subject_id] = snap_count
	var xp_gain: int = 0
	if is_blank:
		xp_gain = 2 if snap_count == 1 else 0
	else:
		var base_xp: int = clampi(int(round(6.0 + (float(raw_score) / 100.0) * 9.0)), 6, 15)
		var mult: float = 1.0
		if snap_count == 2:
			mult = 0.5
		elif snap_count >= 3:
			mult = 0.15
		xp_gain = maxi(1, int(round(float(base_xp) * mult)))
	if xp_gain > 0:
		photo_skill_xp += xp_gain
		EventBus.skills_changed.emit()

	EventBus.photo_captured.emit(entry)
	_check_photo_quests(tag_str)
	return entry


func set_photo_primary_tag(photo_id: String, new_tag: String) -> bool:
	if not is_valid_photo_category(new_tag):
		return false
	var idx: int = _find_photo_index(photo_id)
	if idx == -1:
		return false
	var entry: Dictionary = photo_album[idx]
	var old_tag: String = String(entry.get("primary_tag", ""))
	if old_tag == new_tag:
		return true
	entry["primary_tag"] = new_tag
	EventBus.photo_updated.emit(photo_id)
	if not old_tag.is_empty():
		EventBus.portfolio_changed.emit(old_tag)
	EventBus.portfolio_changed.emit(new_tag)
	return true


func evaluate_photo_edit(photo_id: String, params: Dictionary) -> Dictionary:
	var entry: Dictionary = get_photo_by_id(photo_id)
	if entry.is_empty():
		return {"match_pct": 0.0, "over_edited": false, "delta": 0, "new_score": 0, "new_grade": "F"}
	var raw_score: int = clampi(int(entry.get("raw_score", entry.get("score", 0))), 0, 100)
	var ideal: Dictionary = Dictionary(entry.get("ideal_grade", {"exp": 0.58, "con": 0.62, "sat": 0.60, "warm": 0.54}))
	var exp_v: float = clampf(float(params.get("exp", 0.50)), 0.0, 1.0)
	var con_v: float = clampf(float(params.get("con", 0.50)), 0.0, 1.0)
	var sat_v: float = clampf(float(params.get("sat", 0.50)), 0.0, 1.0)
	var warm_v: float = clampf(float(params.get("warm", 0.50)), 0.0, 1.0)

	var over_edited: bool = (
		con_v > 0.90
		or sat_v > 0.92
		or exp_v > 0.92
		or exp_v < 0.08
		or (absf(con_v - 0.5) + absf(sat_v - 0.5) + absf(exp_v - 0.5) > 1.15)
	)

	var avg_err: float = (
		absf(exp_v - float(ideal.get("exp", 0.58)))
		+ absf(con_v - float(ideal.get("con", 0.62)))
		+ absf(sat_v - float(ideal.get("sat", 0.60)))
		+ absf(warm_v - float(ideal.get("warm", 0.54)))
	) * 0.25

	var edit_lvl: int = get_editing_skill_level()
	var err_divisor: float = 0.42 + float(edit_lvl) * 0.018
	var match_pct: float = clampf(1.0 - (avg_err / err_divisor), 0.0, 1.0)
	var max_boost: float = 8.0 + float(edit_lvl) * 1.6

	var delta: int = 0
	if over_edited:
		var excess: float = clampf((absf(con_v - 0.5) + absf(sat_v - 0.5) + absf(exp_v - 0.5)) - 0.95, 0.0, 0.55)
		delta = -clampi(int(round(8.0 + excess * 12.0)), 8, 15)
	elif match_pct >= 0.50:
		var norm: float = clampf((match_pct - 0.50) / 0.50, 0.0, 1.0)
		delta = int(round(4.0 + norm * (max_boost - 4.0)))
	elif match_pct >= 0.35:
		delta = 0
	else:
		var miss: float = clampf((0.35 - match_pct) / 0.35, 0.0, 1.0)
		delta = -clampi(int(round(5.0 + miss * 10.0)), 5, 15)

	var new_score: int = clampi(raw_score + delta, 0, 100)
	return {
		"match_pct": match_pct,
		"over_edited": over_edited,
		"delta": delta,
		"new_score": new_score,
		"new_grade": get_photo_grade(new_score),
	}


func apply_photo_edit(photo_id: String, params: Dictionary, edited_file_path: String = "") -> Dictionary:
	var idx: int = _find_photo_index(photo_id)
	if idx == -1:
		return {"ok": false, "reason": "Photo not found"}
	if not spend_energy(8):
		return {"ok": false, "reason": "Low energy"}
	advance_minutes(20)

	var eval_res: Dictionary = evaluate_photo_edit(photo_id, params)
	var entry: Dictionary = photo_album[idx]
	entry["edit_params"] = {
		"exp": clampf(float(params.get("exp", 0.50)), 0.0, 1.0),
		"con": clampf(float(params.get("con", 0.50)), 0.0, 1.0),
		"sat": clampf(float(params.get("sat", 0.50)), 0.0, 1.0),
		"warm": clampf(float(params.get("warm", 0.50)), 0.0, 1.0),
	}
	entry["edited_score"] = int(eval_res["new_score"])
	entry["score"] = int(eval_res["new_score"])
	entry["is_edited"] = true
	if not edited_file_path.is_empty():
		entry["edited_path"] = edited_file_path

	var xp_gained: int = 0
	if not bool(entry.get("edit_xp_awarded", false)):
		entry["edit_xp_awarded"] = true
		var mp: float = float(eval_res["match_pct"])
		xp_gained = clampi(int(round(12.0 + mp * 12.0)), 12, 24)
		editing_skill_xp += xp_gained
		EventBus.skills_changed.emit()

	EventBus.photo_updated.emit(photo_id)
	for cat_id: String in portfolios.keys():
		var ids: Array = portfolios[cat_id] as Array
		if ids.has(photo_id):
			EventBus.portfolio_changed.emit(cat_id)

	var delta_val: int = int(eval_res["delta"])
	var sign_prefix: String = "+" if delta_val >= 0 else ""
	var toast_col: Color = Color(0.37, 0.95, 0.70) if delta_val >= 0 else Color(1.0, 0.45, 0.55)
	if xp_gained > 0:
		EventBus.toast_requested.emit("Edit saved: %s%d pts (%s)  +%d Edit XP" % [sign_prefix, delta_val, String(eval_res["new_grade"]), xp_gained], toast_col)
	else:
		EventBus.toast_requested.emit("Edit saved: %s%d pts (%s)" % [sign_prefix, delta_val, String(eval_res["new_grade"])], toast_col)

	var result: Dictionary = eval_res.duplicate(true)
	result["ok"] = true
	result["xp_gained"] = xp_gained
	return result


func toggle_photo_in_portfolio(category: String, photo_id: String) -> Dictionary:
	if not portfolios.has(category):
		return {"ok": false, "added": false, "message": "Invalid portfolio category."}
	if _find_photo_index(photo_id) == -1:
		return {"ok": false, "added": false, "message": "Photo not found."}
	var list: Array = portfolios[category] as Array
	var pos: int = list.find(photo_id)
	if pos >= 0:
		list.remove_at(pos)
		EventBus.portfolio_changed.emit(category)
		return {"ok": true, "added": false, "message": "Removed from %s portfolio." % category.capitalize()}
	if list.size() >= PORTFOLIO_MAX_SLOTS:
		return {"ok": false, "added": false, "message": "Portfolio full (%d/%d). Remove a photo first." % [PORTFOLIO_MAX_SLOTS, PORTFOLIO_MAX_SLOTS]}
	list.append(photo_id)
	EventBus.portfolio_changed.emit(category)
	return {"ok": true, "added": true, "message": "Added to %s portfolio!" % category.capitalize()}


func get_portfolio_summary(category: String) -> Dictionary:
	var empty_ids: Array[String] = []
	if not portfolios.has(category):
		return {"score": 0, "rank": "—", "count": 0, "verified_count": 0, "unique_subjects": 0, "photo_ids": empty_ids}
	var raw_list: Array = portfolios[category] as Array
	var valid_ids: Array[String] = []
	var seen_subjects: Dictionary = {}
	var weighted_sum: float = 0.0
	var weight_total: float = 0.0
	var verified_count: int = 0

	for pid_v: Variant in raw_list:
		var pid: String = String(pid_v)
		var p: Dictionary = get_photo_by_id(pid)
		if p.is_empty():
			continue
		valid_ids.append(pid)
		var eff: float = float(get_photo_effective_score(p))
		var verified: bool = is_photo_tag_verified(p, category)
		if verified:
			verified_count += 1
		var weight: float = 1.0 if verified else 0.35
		var subj: String = String(p.get("subject_id", p.get("subject_tag", "")))
		var dup_mult: float = 0.85 if seen_subjects.has(subj) else 1.0
		seen_subjects[subj] = true
		weighted_sum += eff * weight * dup_mult
		weight_total += weight

	var count: int = valid_ids.size()
	if count == 0:
		return {"score": 0, "rank": "—", "count": 0, "verified_count": 0, "unique_subjects": 0, "photo_ids": valid_ids}

	var unique_subjects: int = seen_subjects.size()
	var weighted_avg: float = weighted_sum / maxf(weight_total, 0.001)
	var comp_mult: float = 1.00
	match count:
		1: comp_mult = 0.55
		2: comp_mult = 0.78
		3: comp_mult = 0.94
		_: comp_mult = 1.00
	var diversity_bonus: float = 5.0 if unique_subjects >= 2 else 0.0
	var final_score: int = clampi(int(round(weighted_avg * comp_mult + diversity_bonus)), 0, 100)
	return {
		"score": final_score,
		"rank": get_photo_grade(final_score),
		"count": count,
		"verified_count": verified_count,
		"unique_subjects": unique_subjects,
		"photo_ids": valid_ids,
	}


func get_photo_gig_def(gig_id: String) -> Dictionary:
	for g: Dictionary in PHOTO_GIG_CATALOG:
		if String(g["id"]) == gig_id:
			return g
	return {}


func _is_photo_gig_active(gig_id: String) -> bool:
	for g: Dictionary in active_photo_gigs:
		if String(g.get("id", "")) == gig_id:
			return true
	return false


func get_available_photo_gigs() -> Array[Dictionary]:
	var fresh: Array[Dictionary] = []
	var repeats: Array[Dictionary] = []
	for g: Dictionary in PHOTO_GIG_CATALOG:
		var gid: String = String(g["id"])
		if _is_photo_gig_active(gid) or pitched_rejected_today.has(gid):
			continue
		var copy: Dictionary = g.duplicate(true)
		var is_done: bool = completed_photo_gigs.has(gid)
		copy["completed_before"] = is_done
		copy["rejected_today"] = false
		if is_done:
			repeats.append(copy)
		else:
			fresh.append(copy)
	var out: Array[Dictionary] = []
	out.append_array(fresh)
	out.append_array(repeats)
	return out


func evaluate_gig_pitch(gig_id: String, portfolio_category: String) -> Dictionary:
	var gig: Dictionary = get_photo_gig_def(gig_id)
	if gig.is_empty():
		return {"ok": false, "genre_match": false, "accept_chance": 0.0, "portfolio_score": 0, "min_score": 0, "offered_payout": 0, "camera_multiplier": 1.0, "reason": "Gig not found."}
	var cam: CameraRes = get_equipped_camera()
	var cam_mult: float = cam.payout_multiplier if cam != null else 1.0
	var offered_payout: int = int(round(float(int(gig.get("base_payout", 0))) * cam_mult))
	var required_tag: String = String(gig["required_tag"])
	var min_score: int = int(gig["min_portfolio_score"])
	var summary: Dictionary = get_portfolio_summary(portfolio_category)
	var p_score: int = int(summary["score"])
	var genre_match: bool = (portfolio_category == required_tag)
	if not genre_match:
		return {
			"ok": false,
			"genre_match": false,
			"accept_chance": 0.0,
			"portfolio_score": p_score,
			"min_score": min_score,
			"offered_payout": offered_payout,
			"camera_multiplier": cam_mult,
			"reason": "Wrong portfolio! Client wants %s." % required_tag.capitalize(),
		}
	if int(summary["count"]) == 0:
		return {
			"ok": false,
			"genre_match": true,
			"accept_chance": 0.0,
			"portfolio_score": 0,
			"min_score": min_score,
			"offered_payout": offered_payout,
			"camera_multiplier": cam_mult,
			"reason": "Portfolio is empty! Add photos first.",
		}
	var diff: float = float(p_score - min_score)
	var client_id: String = String(gig.get("client_id", ""))
	var heart_bonus: float = float(int(npc_hearts.get(client_id, 0))) * 0.03
	var rep_bonus: float = float(reputation) * 0.002
	var net_bonus: float = float(networking) * 0.002
	var chance: float = clampf(0.55 + diff * 0.025 + heart_bonus + rep_bonus + net_bonus, 0.08, 0.98)
	return {
		"ok": true,
		"genre_match": true,
		"accept_chance": chance,
		"portfolio_score": p_score,
		"min_score": min_score,
		"offered_payout": offered_payout,
		"camera_multiplier": cam_mult,
		"reason": "Ready to pitch (%d%% chance)." % int(round(chance * 100.0)),
	}


func pitch_photo_gig(gig_id: String, portfolio_category: String, force_roll: float = -1.0) -> Dictionary:
	if _is_photo_gig_active(gig_id):
		return {"ok": false, "accepted": false, "accept_chance": 0.0, "reason": "Gig already active."}
	if pitched_rejected_today.has(gig_id):
		return {"ok": false, "accepted": false, "accept_chance": 0.0, "reason": "Already rejected today. Try again tomorrow!"}

	var eval_res: Dictionary = evaluate_gig_pitch(gig_id, portfolio_category)
	if not bool(eval_res["genre_match"]) or not bool(eval_res["ok"]):
		return {"ok": false, "accepted": false, "accept_chance": 0.0, "reason": String(eval_res["reason"])}

	if not spend_energy(5):
		return {"ok": false, "accepted": false, "accept_chance": float(eval_res["accept_chance"]), "reason": "Low energy"}
	advance_minutes(15)

	var gig: Dictionary = get_photo_gig_def(gig_id)
	var chance: float = float(eval_res["accept_chance"])
	var roll: float = force_roll if force_roll >= 0.0 else randf()
	if roll <= chance:
		var active_entry: Dictionary = {
			"id": gig_id,
			"tier": int(gig["tier"]),
			"title": String(gig["title"]),
			"required_tag": String(gig["required_tag"]),
			"client_id": String(gig["client_id"]),
			"client_name": String(gig["client_name"]),
			"target_score": int(gig["target_score"]),
			"base_payout": int(gig["base_payout"]),
			"offered_payout": int(eval_res.get("offered_payout", int(gig["base_payout"]))),
			"accepted_day": day,
			"deadline_day": day + int(gig["duration_days"]),
			"brief": String(gig["brief"]),
		}
		active_photo_gigs.append(active_entry)
		EventBus.photo_gigs_changed.emit()
		EventBus.toast_requested.emit("Booked: %s! Due Day %d." % [String(gig["title"]), int(active_entry["deadline_day"])], Color(0.37, 0.95, 0.70))
		return {"ok": true, "accepted": true, "accept_chance": chance, "roll": roll, "gig": active_entry, "reason": "Client booked you!"}

	pitched_rejected_today[gig_id] = true
	EventBus.photo_gigs_changed.emit()
	EventBus.toast_requested.emit("%s passed on your pitch. Retry tomorrow!" % String(gig["client_name"]), Color(1.0, 0.60, 0.45))
	return {"ok": true, "accepted": false, "accept_chance": chance, "roll": roll, "reason": "Client passed today. Improve your portfolio & retry tomorrow!"}


func deliver_photo_gig(gig_id: String, photo_id: String) -> Dictionary:
	var gig_idx: int = -1
	for i: int in range(active_photo_gigs.size()):
		if String(active_photo_gigs[i].get("id", "")) == gig_id:
			gig_idx = i
			break
	if gig_idx == -1:
		return {"ok": false, "reason": "Gig not active."}
	var photo: Dictionary = get_photo_by_id(photo_id)
	if photo.is_empty():
		return {"ok": false, "reason": "Photo not found."}

	var gig: Dictionary = active_photo_gigs[gig_idx]
	var req_tag: String = String(gig.get("required_tag", ""))
	if not is_photo_tag_verified(photo, req_tag):
		return {"ok": false, "reason": "Photo doesn't match the %s brief!" % req_tag.capitalize()}

	var eff: int = get_photo_effective_score(photo)
	var target: int = int(gig.get("target_score", 50))
	var base_payout: int = int(gig.get("base_payout", 150))
	var cam: CameraRes = get_equipped_camera()
	var cam_mult: float = cam.payout_multiplier if cam != null else 1.0
	var offered_payout: int = int(round(float(base_payout) * cam_mult))
	var client_id: String = String(gig.get("client_id", ""))
	var title: String = String(gig.get("title", gig_id))

	active_photo_gigs.remove_at(gig_idx)

	var verdict: String = "REJECTED"
	var payout: int = 0
	var rep_delta: int = 0
	var net_delta: int = 0
	var heart_delta: int = 0
	var net_mult: float = get_networking_payout_multiplier()

	if eff >= target + 15:
		verdict = "CRISP"
		payout = int(round(float(offered_payout) * 1.35 * net_mult))
		rep_delta = 15
		net_delta = 12
		heart_delta = 1
		if not completed_photo_gigs.has(gig_id):
			completed_photo_gigs.append(gig_id)
	elif eff >= target:
		verdict = "PASS"
		payout = int(round(float(offered_payout) * 1.0 * net_mult))
		rep_delta = 8
		net_delta = 6
		if not completed_photo_gigs.has(gig_id):
			completed_photo_gigs.append(gig_id)
	elif eff >= target - 15:
		verdict = "WEAK"
		payout = int(round(float(offered_payout) * 0.30))
		rep_delta = -5
		net_delta = -4
		pitched_rejected_today[gig_id] = true
	else:
		verdict = "REJECTED"
		payout = 0
		rep_delta = -8
		net_delta = -6
		heart_delta = -1
		pitched_rejected_today[gig_id] = true

	add_reputation(rep_delta, "%s (%s)" % [title, verdict])
	add_networking(net_delta)
	if heart_delta != 0:
		adjust_npc_hearts(client_id, heart_delta)
	if payout > 0:
		_record_earning("photography", payout)
		add_money(payout, "Gig (%s): %s" % [verdict, title])

	EventBus.photo_gigs_changed.emit()
	return {
		"ok": true,
		"verdict": verdict,
		"score": eff,
		"target_score": target,
		"payout": payout,
		"offered_payout": offered_payout,
		"camera_multiplier": cam_mult,
		"rep_delta": rep_delta,
		"net_delta": net_delta,
		"heart_delta": heart_delta,
	}


func abandon_photo_gig(gig_id: String) -> bool:
	for i: int in range(active_photo_gigs.size()):
		if String(active_photo_gigs[i].get("id", "")) == gig_id:
			var gig: Dictionary = active_photo_gigs[i]
			active_photo_gigs.remove_at(i)
			add_reputation(-10, "Abandoned %s" % String(gig.get("title", gig_id)))
			add_networking(-8, "Dropped client")
			adjust_npc_hearts(String(gig.get("client_id", "")), -1)
			EventBus.photo_gigs_changed.emit()
			return true
	return false


func _check_expired_photo_gigs() -> void:
	var changed: bool = false
	for i: int in range(active_photo_gigs.size() - 1, -1, -1):
		var gig: Dictionary = active_photo_gigs[i]
		if day > int(gig.get("deadline_day", day)):
			active_photo_gigs.remove_at(i)
			add_reputation(-10, "Missed deadline: %s" % String(gig.get("title", "Gig")))
			add_networking(-8, "Late delivery")
			adjust_npc_hearts(String(gig.get("client_id", "")), -1)
			changed = true
	if changed:
		EventBus.photo_gigs_changed.emit()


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
		"editing_skill_xp": editing_skill_xp,
		"selected_hotbar_slot": selected_hotbar_slot,
		"portfolios": portfolios.duplicate(true),
		"active_photo_gigs": active_photo_gigs.duplicate(true),
		"completed_photo_gigs": completed_photo_gigs.duplicate(),
		"pitched_rejected_today": pitched_rejected_today.duplicate(true),
		"_daily_subject_snaps": _daily_subject_snaps.duplicate(true),
		"daily_gifts_given": daily_gifts_given.duplicate(true),
		"mochi_petted_today": mochi_petted_today,
		"npc_hearts": npc_hearts.duplicate(true),
		"current_apartment_id": current_apartment_id,
		"owned_apartments": owned_apartments.duplicate(),
		"owned_furniture_ids": owned_furniture_ids.duplicate(),
		"stored_furniture_ids": stored_furniture_ids.duplicate(),
		"cay_skill_xp": cay_skill_xp,
		"music_skill_xp": music_skill_xp,
		"cay_buff_mins": cay_buff_mins,
		"lofi_buff_mins": lofi_buff_mins,
		"plant_watered_today": plant_watered_today,
		"books_studied_today": books_studied_today,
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


func select_hotbar_slot(idx: int) -> void:
	selected_hotbar_slot = clampi(idx, 0, 7)
	EventBus.hotbar_slot_changed.emit(selected_hotbar_slot)


func cycle_hotbar_slot(delta: int) -> void:
	selected_hotbar_slot = posmod(selected_hotbar_slot + delta, 8)
	EventBus.hotbar_slot_changed.emit(selected_hotbar_slot)


func get_held_item() -> Dictionary:
	if selected_hotbar_slot >= 0 and selected_hotbar_slot < inventory.size():
		return inventory[selected_hotbar_slot]
	return {}


func get_held_item_def() -> Dictionary:
	var held: Dictionary = get_held_item()
	if held.is_empty():
		return {}
	var iid: String = String(held.get("id", ""))
	if ITEM_CATALOG.has(iid):
		return ITEM_CATALOG[iid] as Dictionary
	return {}


func use_held_item(nearby_npc_id: String = "") -> bool:
	var held: Dictionary = get_held_item()
	if held.is_empty():
		return false
	var iid: String = String(held.get("id", ""))
	if not ITEM_CATALOG.has(iid):
		return false
	var def: Dictionary = ITEM_CATALOG[iid] as Dictionary
	var kind: String = String(def.get("kind", ""))
	var item_name: String = String(def.get("name", iid))
	if kind == "food":
		hunger = clampi(hunger + int(def.get("hunger", 0)), 0, max_hunger)
		health = clampi(health + int(def.get("health", 0)), 0, max_health)
		energy = clampi(energy + int(def.get("energy", 0)), 0, max_energy)
		var cur_q: int = int(held.get("qty", 1))
		if cur_q > 1:
			held["qty"] = cur_q - 1
		else:
			inventory.remove_at(selected_hotbar_slot)
		EventBus.hunger_changed.emit(hunger, max_hunger)
		EventBus.health_changed.emit(health, max_health)
		EventBus.energy_changed.emit(energy, max_energy)
		EventBus.inventory_changed.emit()
		EventBus.hotbar_slot_changed.emit(selected_hotbar_slot)
		var verb: String = "Drank" if iid == "cay_cup" else "Ate"
		EventBus.toast_requested.emit("%s %s!" % [verb, item_name], Color(0.37, 0.95, 0.70))
		return true
	elif kind == "gift":
		if nearby_npc_id.is_empty() or not npc_hearts.has(nearby_npc_id):
			EventBus.toast_requested.emit("Walk closer to Mochi or an NPC to gift %s!" % item_name, Color(1.0, 0.77, 0.36))
			return false
		var gifted: bool = give_gift(iid, nearby_npc_id)
		if gifted:
			EventBus.hotbar_slot_changed.emit(selected_hotbar_slot)
		return gifted
	elif kind == "gear":
		if iid == "film_roll":
			EventBus.toast_requested.emit("Press [C] to raise your camera!", Color(0.28, 0.96, 1.0))
		else:
			EventBus.toast_requested.emit("%s — equip or use in camera mode." % item_name, Color(0.60, 0.85, 1.0))
		return false
	elif kind == "key":
		if iid == "usb_drive":
			EventBus.toast_requested.emit("Code backup USB — use PC Desk [E] for gigs.", Color(0.72, 0.59, 1.0))
		else:
			EventBus.toast_requested.emit("%s (key item)" % item_name, Color(0.60, 0.85, 1.0))
		return false
	return false


func use_item(slot_index: int, nearby_npc_id: String = "") -> bool:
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
		if nearby_npc_id.is_empty() or not npc_hearts.has(nearby_npc_id):
			EventBus.toast_requested.emit("Walk near Mochi or an NPC to gift!", Color(1.0, 0.77, 0.36))
			return false
		return give_gift(iid, nearby_npc_id)
	EventBus.toast_requested.emit("%s (WIP / key item)" % String(def.get("name", iid)), Color(0.60, 0.85, 1.0))
	return false


func give_gift(item_id: String, npc_id: String) -> bool:
	if not npc_hearts.has(npc_id):
		return false
	if bool(daily_gifts_given.get(npc_id, false)):
		EventBus.toast_requested.emit("Already gifted %s today! Try again tomorrow." % npc_id.capitalize(), Color(1.0, 0.77, 0.36))
		return false
	if not remove_item(item_id, 1):
		EventBus.toast_requested.emit("No %s in your Bag!" % item_id, Color(1.0, 0.45, 0.65))
		return false
	daily_gifts_given[npc_id] = true
	var cur: int = int(npc_hearts.get(npc_id, 0))
	var gained_heart: bool = cur < 5
	if gained_heart:
		npc_hearts[npc_id] = clampi(cur + 1, 0, 5)
	add_networking(5)
	var raw_def: Variant = ITEM_CATALOG.get(item_id, null)
	var item_label: String = String((raw_def as Dictionary).get("name", item_id)) if raw_def is Dictionary else item_id
	if gained_heart:
		EventBus.toast_requested.emit("Gave %s to %s! (+1 Heart, +5 Net)" % [item_label, npc_id.capitalize()], Color(1.0, 0.62, 0.82))
	else:
		EventBus.toast_requested.emit("Gave %s to %s! (Max Hearts, +5 Net)" % [item_label, npc_id.capitalize()], Color(1.0, 0.62, 0.82))
	return true


func load_from_dict(data: Dictionary) -> bool:
	if int(data.get("schema_version", 0)) != SAVE_SCHEMA_VERSION:
		EventBus.toast_requested.emit("Incompatible save version — starting fresh.", Color(1.0, 0.45, 0.65))
		return false
	money = int(data.get("money", 250))
	max_energy = int(data.get("max_energy", 100))
	energy = clampi(int(data.get("energy", max_energy)), 0, max_energy)
	max_health = int(data.get("max_health", 100))
	health = clampi(int(data.get("health", max_health)), 0, max_health)
	max_hunger = int(data.get("max_hunger", 100))
	hunger = clampi(int(data.get("hunger", max_hunger)), 0, max_hunger)
	reputation = maxi(0, int(data.get("reputation", 0)))
	networking = maxi(0, int(data.get("networking", 0)))
	day = int(data.get("day", 1))
	hour = int(data.get("hour", 20))
	minute = int(data.get("minute", 30))

	owned_cameras.clear()
	var saved_cams: Variant = data.get("owned_cameras", null)
	if saved_cams is Array:
		for cam_id: Variant in (saved_cams as Array):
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

	var saved_active_quests: Variant = data.get("active_quests", null)
	if saved_active_quests is Dictionary:
		active_quests = (saved_active_quests as Dictionary).duplicate(true)
	else:
		active_quests = {}

	completed_quests.clear()
	var saved_completed_quests: Variant = data.get("completed_quests", null)
	if saved_completed_quests is Array:
		for q: Variant in (saved_completed_quests as Array):
			completed_quests.append(String(q))

	photo_album.clear()
	var saved_album: Variant = data.get("photo_album", null)
	if saved_album is Array:
		for p: Variant in (saved_album as Array):
			if p is Dictionary:
				photo_album.append(_normalize_photo_entry(p as Dictionary))

	var saved_activities: Variant = data.get("completed_activities", null)
	if saved_activities is Dictionary:
		completed_activities = (saved_activities as Dictionary).duplicate(true)
	else:
		completed_activities = {}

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
	editing_skill_xp = maxi(0, int(data.get("editing_skill_xp", 0)))
	selected_hotbar_slot = clampi(int(data.get("selected_hotbar_slot", 0)), 0, 7)

	portfolios = {
		"cozy": [],
		"landscape": [],
		"portrait": [],
		"street": [],
		"event": [],
		"editorial": [],
	}
	var saved_portfolios: Variant = data.get("portfolios", null)
	if saved_portfolios is Dictionary:
		for cat: Dictionary in PHOTO_CATEGORIES:
			var cat_id: String = String(cat["id"])
			var arr_v: Variant = (saved_portfolios as Dictionary).get(cat_id, [])
			if arr_v is Array:
				var cleaned: Array[String] = []
				for pid_v: Variant in (arr_v as Array):
					var pid: String = String(pid_v)
					if not cleaned.has(pid) and cleaned.size() < PORTFOLIO_MAX_SLOTS:
						cleaned.append(pid)
				portfolios[cat_id] = cleaned

	active_photo_gigs.clear()
	var saved_active_gigs: Variant = data.get("active_photo_gigs", null)
	if saved_active_gigs is Array:
		for g_v: Variant in (saved_active_gigs as Array):
			if g_v is Dictionary:
				active_photo_gigs.append((g_v as Dictionary).duplicate(true))

	completed_photo_gigs.clear()
	var saved_done_gigs: Variant = data.get("completed_photo_gigs", null)
	if saved_done_gigs is Array:
		for gid_v: Variant in (saved_done_gigs as Array):
			var gid_s: String = String(gid_v)
			if not completed_photo_gigs.has(gid_s):
				completed_photo_gigs.append(gid_s)

	pitched_rejected_today.clear()
	var saved_rejected: Variant = data.get("pitched_rejected_today", null)
	if saved_rejected is Dictionary:
		for rk: Variant in (saved_rejected as Dictionary).keys():
			if bool((saved_rejected as Dictionary)[rk]):
				pitched_rejected_today[String(rk)] = true

	_daily_subject_snaps.clear()
	var saved_snaps: Variant = data.get("_daily_subject_snaps", null)
	if saved_snaps is Dictionary:
		for sk: Variant in (saved_snaps as Dictionary).keys():
			var snap_cnt: int = int((saved_snaps as Dictionary)[sk])
			if snap_cnt > 0:
				_daily_subject_snaps[String(sk)] = snap_cnt

	daily_gifts_given.clear()
	var saved_gifts: Variant = data.get("daily_gifts_given", null)
	if saved_gifts is Dictionary:
		for gk: Variant in (saved_gifts as Dictionary).keys():
			if bool((saved_gifts as Dictionary)[gk]):
				daily_gifts_given[String(gk)] = true

	mochi_petted_today = bool(data.get("mochi_petted_today", false))

	if not npc_hearts.has("promoter"):
		npc_hearts["promoter"] = 0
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

	owned_apartments.clear()
	var saved_apts: Variant = data.get("owned_apartments", null)
	if saved_apts is Array:
		for apt_v: Variant in (saved_apts as Array):
			var aid: String = String(apt_v)
			if not get_apartment_def(aid).is_empty() and not owned_apartments.has(aid):
				owned_apartments.append(aid)
	if not owned_apartments.has("starter_lofi"):
		owned_apartments.insert(0, "starter_lofi")
	var saved_cur_apt: String = String(data.get("current_apartment_id", "starter_lofi"))
	current_apartment_id = saved_cur_apt if owned_apartments.has(saved_cur_apt) else "starter_lofi"

	owned_furniture_ids.clear()
	var saved_owned_furn: Variant = data.get("owned_furniture_ids", null)
	if saved_owned_furn is Array:
		for fid_v: Variant in (saved_owned_furn as Array):
			var fid: String = String(fid_v)
			if not get_furniture_shop_def(fid).is_empty() and not owned_furniture_ids.has(fid):
				owned_furniture_ids.append(fid)

	stored_furniture_ids.clear()
	var saved_stored_furn: Variant = data.get("stored_furniture_ids", null)
	if saved_stored_furn is Array:
		for sfid_v: Variant in (saved_stored_furn as Array):
			var sfid: String = String(sfid_v)
			if owned_furniture_ids.has(sfid) and not stored_furniture_ids.has(sfid):
				stored_furniture_ids.append(sfid)

	cay_skill_xp = maxi(0, int(data.get("cay_skill_xp", 0)))
	music_skill_xp = maxi(0, int(data.get("music_skill_xp", 0)))
	cay_buff_mins = maxi(0, int(data.get("cay_buff_mins", 0)))
	lofi_buff_mins = maxi(0, int(data.get("lofi_buff_mins", 0)))
	plant_watered_today = bool(data.get("plant_watered_today", false))
	books_studied_today = bool(data.get("books_studied_today", false))

	EventBus.furniture_inventory_changed.emit()
	EventBus.inventory_changed.emit()
	EventBus.hotbar_slot_changed.emit(selected_hotbar_slot)
	EventBus.money_changed.emit(money, 0)
	EventBus.energy_changed.emit(energy, max_energy)
	EventBus.health_changed.emit(health, max_health)
	EventBus.hunger_changed.emit(hunger, max_hunger)
	EventBus.reputation_changed.emit(reputation, 0)
	EventBus.networking_changed.emit(networking, get_networking_tier())
	EventBus.skills_changed.emit()
	EventBus.photo_gigs_changed.emit()
	for cat: Dictionary in PHOTO_CATEGORIES:
		EventBus.portfolio_changed.emit(String(cat["id"]))
	EventBus.appearance_changed.emit(appearance.duplicate(true))
	EventBus.day_time_changed.emit(day, hour, minute)
	return true


func save_game(path: String = DEFAULT_SAVE_PATH) -> Error:
	var json_text: String = JSON.stringify(to_save_dict(), "\t")
	var tmp_path: String = path + ".tmp"
	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file != null:
		tmp_file.store_string(json_text)
		var write_err: Error = tmp_file.get_error()
		tmp_file.close()
		if write_err == OK:
			var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
			var abs_dst: String = ProjectSettings.globalize_path(path)
			var ren_err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
			if ren_err == OK:
				EventBus.toast_requested.emit("Progress saved!", Color(0.28, 0.96, 1.0))
				return OK
			DirAccess.remove_absolute(abs_tmp)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(json_text)
	var direct_err: Error = file.get_error()
	file.close()
	if direct_err != OK:
		return direct_err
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
