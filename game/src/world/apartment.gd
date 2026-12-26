extends Node2D
## Starter Apartment — True-Scale Placeholder Blockout + Stardew-Style Grid Physics
## Main room: 16x12 tiles (32px/tile = 512x384)
## Kitchen:    6x7  tiles (32px/tile = 192x224)
## Shared wall gap (doorway): rows 4..5 between col 15 and col 16
##
## Features:
## - Every object is a labeled placeholder matching its EXACT tile footprint
## - Solid StaticBody2D covers 100% of every FLOOR_SOLID footprint (cannot stand on tables!)
## - [B] Arrange / Carry Mode: pick up ([E]/Click), carry ghost, [R] rotate,
##   green/red tile validation, [ESC]/Right-click cancel, autosaves room_layouts
## - Facing-tile [E] interaction parented to each furniture object (moves with it!)
## - Autonomous wandering Mochi cat (BFS pathing around moved furniture + solid collision)

const FurnitureRes = preload("res://src/resources/furniture_resource.gd")
const RoomGridScript = preload("res://src/world/room_grid_manager.gd")
const MochiScript = preload("res://src/world/mochi_cat.gd")
const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")

const CODING_GIG: ActivityRes = preload("res://data/activities/freelance_sprint.tres")
const SKYLINE_QUEST: QuestRes = preload("res://data/quests/apartment_skyline_photo.tres")
const LIGHT_TEXTURE: Texture2D = preload("res://assets/textures/light_radial.png")

const TILE: int = 32
const WORLD_W: int = 22 * TILE # 704px
const WORLD_H: int = 12 * TILE # 384px

const PHOTO_SUBJECT_DEFS: Dictionary = {
	"drums": {
		"subject_id": "apt_drums",
		"subject_label": "Midnight Jam Kit",
		"subject_tag": &"drums_jam",
		"photo_tags": ["event", "cozy"],
	},
	"wardrobe": {
		"subject_id": "apt_wardrobe",
		"subject_label": "Goth-Cyber Lookbook",
		"subject_tag": &"wardrobe_fit",
		"photo_tags": ["editorial", "portrait"],
	},
	"pc_desk": {
		"subject_id": "apt_desk",
		"subject_label": "Bosphorus Desk Setup",
		"subject_tag": &"lofi_desk",
		"photo_tags": ["cozy", "editorial"],
	},
}

@onready var photography_system: CanvasLayer = $PhotographySystem
@onready var player: CharacterBody2D = $Player
@onready var cam: Camera2D = $Camera2D

var grid: RefCounted
var room_sort: Node2D
var rug_layer: Node2D
var overlay_node: Node2D
var mochi: CharacterBody2D

var catalog: Dictionary = {}        # id -> FurnitureResource
var furniture_nodes: Dictionary = {} # id -> Node2D
var lamp_light: PointLight2D
var lamp_on: bool = true

## Carry / Arrange Mode state
var build_mode: bool = false
var carrying_id: String = ""
var carry_origin_prev: Vector2i = Vector2i.ZERO
var carry_rot_prev: int = 0
var carry_rot: int = 0
var hover_cell: Vector2i = Vector2i(-1, -1)
var use_mouse_cursor: bool = false
var layout_dirty: bool = false


func _ready() -> void:
	grid = RoomGridScript.new()
	GameState.set_input_mode(GameState.InputMode.EXPLORE)

	_build_catalog()
	_build_static_architecture()
	_build_camera_and_lights()
	_load_or_init_layout()
	_spawn_mochi()
	_setup_player()
	_build_overlay()
	_register_skyline_photo_subject()


func _process(_delta: float) -> void:
	if cam != null and player != null and not bool(cam.get_meta("photo_override", false)):
		# Smoothly clamp camera within the 22x12 tile apartment bounds
		var half_w: float = 320.0
		var half_h: float = 180.0
		var target_x: float = clampf(player.global_position.x, half_w, float(WORLD_W) - half_w)
		var target_y: float = clampf(player.global_position.y - 16.0, half_h, float(WORLD_H) - half_h)
		cam.position = cam.position.lerp(Vector2(target_x, target_y), 0.14)
	if overlay_node != null:
		overlay_node.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("build_toggle"):
		if GameState.input_mode == GameState.InputMode.EXPLORE:
			_enter_build_mode()
			get_viewport().set_input_as_handled()
			return
		elif GameState.input_mode == GameState.InputMode.BUILD:
			_exit_build_mode(true)
			get_viewport().set_input_as_handled()
			return

	if GameState.input_mode != GameState.InputMode.BUILD:
		return

	if event is InputEventMouseMotion:
		var world_m: Vector2 = get_global_mouse_position()
		hover_cell = RoomGridScript.world_to_cell(world_m)
		use_mouse_cursor = true
	elif event is InputEventKey and event.pressed:
		if event.is_action_pressed("move_left") or event.is_action_pressed("move_right") or event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
			use_mouse_cursor = false

	if event.is_action_pressed("rotate_item") and not carrying_id.is_empty():
		var res: Resource = catalog.get(carrying_id, null) as Resource
		if res != null and bool(res.get("can_rotate")):
			carry_rot = (carry_rot + 1) % 2
			EventBus.toast_requested.emit("Rotated %s" % String(res.get("display_name")), Color(0.28, 0.96, 1.0))
		else:
			EventBus.toast_requested.emit("This item cannot rotate", Color(1.0, 0.77, 0.36))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cancel_action"):
		if not carrying_id.is_empty():
			_cancel_carry()
		else:
			_exit_build_mode(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if not carrying_id.is_empty():
				_cancel_carry()
			else:
				_exit_build_mode(false)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			hover_cell = RoomGridScript.world_to_cell(get_global_mouse_position())
			use_mouse_cursor = true
			_handle_build_confirm()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		_handle_build_confirm()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# Catalog & Starter Room Layout (Exact match to floor plan sketch!)
# ---------------------------------------------------------------------------

func _make_item(
	id: String,
	display_name: String,
	fp: Vector2i,
	layer: int,
	fill_col: Color,
	border_col: Color,
	can_rot: bool = true,
	blocks: bool = true,
	interaction_kind: String = "",
	prompt: String = "",
	wip_msg: String = "",
	rounded: bool = false,
	pillow: bool = false,
	accent_col: Color = Color(0, 0, 0, 0),
	overhang: int = 10
) -> Resource:
	var r := FurnitureRes.new()
	r.id = id
	r.display_name = display_name
	r.footprint = fp
	r.placement_layer = layer
	r.fill_color = fill_col
	r.border_color = border_col
	r.can_rotate = can_rot
	r.blocks_walk = blocks
	r.interaction_kind = interaction_kind
	r.prompt_label = prompt
	r.wip_message = wip_msg
	r.is_rounded = rounded
	r.has_pillow = pillow
	r.accent_color = accent_col
	r.visual_overhang_px = overhang
	catalog[id] = r
	return r


func _build_catalog() -> void:
	var SOLID: int = FurnitureRes.PlacementLayer.FLOOR_SOLID
	var RUG: int = FurnitureRes.PlacementLayer.RUG

	# Main Room (16x12)
	_make_item("pc_desk", "PC desk", Vector2i(3, 1), SOLID,
		Color("#6b4938"), Color("#2c1d18"), true, true,
		"coding", "[E] Open PC Desktop", "", false, false, Color("#24d2f5"), 16)
	_make_item("speaker", "Speaker", Vector2i(1, 2), SOLID,
		Color("#2e3148"), Color("#181928"), true, true,
		"wip", "[E] Lo-Fi Speaker (WIP)", "Music player minigame coming soon! (WIP)", false, false, Color("#606890"), 14)
	_make_item("vinyl", "Vinyl", Vector2i(2, 1), SOLID,
		Color("#282d44"), Color("#161826"), true, true,
		"wip", "[E] Vinyl Turntable (WIP)", "Vinyl records & lofi playlist coming soon! (WIP)", false, false, Color("#c84eff"), 10)
	_make_item("plant", "Plant", Vector2i(1, 1), SOLID,
		Color("#3f7b62"), Color("#1e4033"), false, true,
		"wip", "[E] Water Plant (WIP)", "Plant care coming soon! (WIP)", true, false, Color("#6cc99b"), 14)
	_make_item("books", "Books", Vector2i(2, 1), SOLID,
		Color("#694632"), Color("#2b1c14"), true, true,
		"wip", "[E] Bookshelf (WIP)", "Lore & skill books coming soon! (WIP)", false, false, Color("#b88a62"), 22)
	_make_item("wardrobe", "Wardrobe", Vector2i(1, 2), SOLID,
		Color("#644434"), Color("#2b1c16"), true, true,
		"wardrobe", "[E] Open Wardrobe", "", false, false, Color("#d49a6a"), 18)
	_make_item("drums", "Drums", Vector2i(3, 3), SOLID,
		Color("#8d3c65"), Color("#3e182d"), false, true,
		"wip", "[E] Play Drums (WIP)", "Rhythm drum minigame coming soon! (WIP)", true, false, Color("#d98bb3"), 10)
	_make_item("rug", "Rug + spawn", Vector2i(5, 4), RUG,
		Color("#40315a"), Color("#b88ab3"), true, false,
		"", "", "", false, false, Color(0, 0, 0, 0), 0)
	_make_item("lamp", "Lamp", Vector2i(1, 1), SOLID,
		Color("#6e4d3a"), Color("#2f2018"), false, true,
		"lamp", "[E] Toggle Lamp", "", false, false, Color("#ffbd61"), 12)
	_make_item("bed", "Bed", Vector2i(3, 4), SOLID,
		Color("#7c5784"), Color("#33213a"), true, true,
		"sleep", "[E] Sleep & Save", "", false, true, Color("#d69cb2"), 12)

	# Kitchen (6x7)
	_make_item("fridge", "Fridge", Vector2i(1, 1), SOLID,
		Color("#54968f"), Color("#234240"), false, true,
		"fridge", "[E] Grab Snack ($16)", "", false, false, Color("#98e0d8"), 20)
	_make_item("stove", "Stove", Vector2i(1, 1), SOLID,
		Color("#90546e"), Color("#3e202e"), false, true,
		"wip", "[E] Cook Meal (WIP)", "Cooking & recipes coming soon! (WIP)", false, false, Color("#f2a6c4"), 12)
	_make_item("sink_cay", "Sink, çay", Vector2i(3, 1), SOLID,
		Color("#8a4e67"), Color("#3d1f2d"), true, true,
		"wip", "[E] Brew Çay (WIP)", "Çay Brewing (Tavşan Kanı) minigame coming soon! (WIP)", false, false, Color("#ff7070"), 12)
	_make_item("table", "Table", Vector2i(2, 1), SOLID,
		Color("#664336"), Color("#2d1c16"), true, true,
		"wip", "[E] Kitchen Table (WIP)", "Eat & invite friends over! (WIP)", false, false, Color("#966854"), 6)


func _default_layout() -> Array[Dictionary]:
	return [
		{"id": "pc_desk", "cell": [0, 3], "rot": 0},
		{"id": "speaker", "cell": [3, 3], "rot": 0},
		{"id": "vinyl", "cell": [4, 3], "rot": 0},
		{"id": "plant", "cell": [11, 3], "rot": 0},
		{"id": "books", "cell": [13, 3], "rot": 0},
		{"id": "wardrobe", "cell": [0, 5], "rot": 0},
		{"id": "drums", "cell": [0, 8], "rot": 0},
		{"id": "rug", "cell": [5, 5], "rot": 0},
		{"id": "lamp", "cell": [11, 7], "rot": 0},
		{"id": "bed", "cell": [12, 7], "rot": 0},
		{"id": "fridge", "cell": [16, 3], "rot": 0},
		{"id": "stove", "cell": [17, 3], "rot": 0},
		{"id": "sink_cay", "cell": [18, 3], "rot": 0},
		{"id": "table", "cell": [18, 5], "rot": 0},
	]


func _load_or_init_layout() -> void:
	var saved_var: Variant = GameState.room_layouts.get("apartment", null)
	var layout: Array = saved_var if (saved_var is Array and not (saved_var as Array).is_empty()) else _default_layout()

	for entry_var: Variant in layout:
		if not (entry_var is Dictionary):
			continue
		var entry: Dictionary = entry_var as Dictionary
		var iid: String = String(entry.get("id", ""))
		if not catalog.has(iid):
			continue
		var cell_arr: Array = Array(entry.get("cell", [0, 3]))
		if cell_arr.size() < 2:
			continue
		var origin := Vector2i(int(cell_arr[0]), int(cell_arr[1]))
		var rot: int = int(entry.get("rot", 0))
		var res: Resource = catalog[iid] as Resource
		if grid.call("can_place", res, origin, rot, iid):
			grid.call("place_item", res, origin, rot)
			_spawn_furniture_node(res, origin, rot)
		else:
			push_warning("Skipped invalid saved furniture placement: %s at %s" % [iid, str(origin)])

	# Ensure any newly added catalog item gets placed at its default slot if missing
	for def_entry: Dictionary in _default_layout():
		var did: String = String(def_entry["id"])
		if not grid.placed.has(did) and catalog.has(did):
			var dorig := Vector2i(int(def_entry["cell"][0]), int(def_entry["cell"][1]))
			var dres: Resource = catalog[did] as Resource
			if grid.call("can_place", dres, dorig, int(def_entry["rot"]), did):
				grid.call("place_item", dres, dorig, int(def_entry["rot"]))
				_spawn_furniture_node(dres, dorig, int(def_entry["rot"]))


# ---------------------------------------------------------------------------
# Static Room Architecture (Main 16x12 + Kitchen 6x7 + Window + Shared Doorway)
# ---------------------------------------------------------------------------

func _build_static_architecture() -> void:
	# Dark outer backdrop for empty space below kitchen (cols 16..21, rows 7..11)
	var bg := ColorRect.new()
	bg.color = Color("#0c0c14")
	bg.position = Vector2(-200, -100)
	bg.size = Vector2(WORLD_W + 400, WORLD_H + 200)
	bg.z_index = -50
	add_child(bg)

	# Back walls (rows 0..2)
	_make_rect("MainWall", Rect2(0, 0, 16 * TILE, 3 * TILE), Color("#26223e"), -35)
	_make_rect("KitchenWall", Rect2(16 * TILE, 0, 6 * TILE, 3 * TILE), Color("#23203b"), -35)

	# Walkable floors
	_make_rect("MainFloor", Rect2(0, 3 * TILE, 16 * TILE, 9 * TILE), Color("#4a3339"), -34)
	_make_rect("KitchenFloor", Rect2(16 * TILE, 3 * TILE, 6 * TILE, 4 * TILE), Color("#4f3840"), -34)

	# Panoramic Window: Istanbul skyline, moon, rain (cols 2..12, rows 0..2)
	var win_rect := Rect2(2 * TILE, 14, 11 * TILE, 3 * TILE - 22)
	var win_panel := _make_rect("IstanbulWindow", win_rect, Color("#604474"), -30)
	var win_border := ReferenceRect.new()
	win_border.position = win_rect.position
	win_border.size = win_rect.size
	win_border.border_color = Color("#8ee6f5")
	win_border.border_width = 2.0
	win_border.editor_only = false
	win_border.z_index = -29
	add_child(win_border)
	win_panel.z_index = -30

	var win_lbl := Label.new()
	win_lbl.text = "Window: Istanbul skyline, moon, rain"
	win_lbl.position = win_rect.position + Vector2(0, win_rect.size.y * 0.5 - 8)
	win_lbl.size = Vector2(win_rect.size.x, 16)
	win_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_lbl.add_theme_font_size_override("font_size", 10)
	win_lbl.add_theme_color_override("font_color", Color(0.95, 0.94, 1.0))
	win_lbl.z_index = -28
	add_child(win_lbl)

	# Rain streaks over window
	var rain := CPUParticles2D.new()
	rain.name = "WindowRain"
	rain.position = win_rect.position + Vector2(win_rect.size.x * 0.5, 4)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(win_rect.size.x * 0.48, 4)
	rain.direction = Vector2(-0.2, 1.0)
	rain.spread = 2.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 95.0
	rain.initial_velocity_max = 135.0
	rain.lifetime = 0.55
	rain.amount = 28
	rain.color = Color(0.65, 0.94, 1.0, 0.35)
	rain.z_index = -27
	add_child(rain)

	# Kitchen label (below top-right HUD card)
	var k_lbl := Label.new()
	k_lbl.text = "Kitchen"
	k_lbl.position = Vector2(16 * TILE, 54)
	k_lbl.size = Vector2(6 * TILE, 18)
	k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k_lbl.add_theme_font_size_override("font_size", 11)
	k_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 1.0))
	k_lbl.z_index = -28
	add_child(k_lbl)

	# Front door visual (cols 7..8, bottom edge row 11)
	var door_rect := Rect2(7 * TILE + 2, 12 * TILE - 10, 2 * TILE - 4, 10)
	_make_rect("FrontDoor", door_rect, Color("#c79b5b"), -22)
	var door_lbl := Label.new()
	door_lbl.text = "Front door"
	door_lbl.position = Vector2(6 * TILE, 12 * TILE - 38)
	door_lbl.size = Vector2(4 * TILE, 14)
	door_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	door_lbl.add_theme_font_size_override("font_size", 9)
	door_lbl.add_theme_color_override("font_color", Color(0.96, 0.92, 0.85))
	door_lbl.z_index = -21
	add_child(door_lbl)

	# Shared wall dividers visual (gap on rows 4..5!)
	_make_rect("SharedWallTop", Rect2(16 * TILE - 4, 0, 8, 4 * TILE), Color("#141322"), -18)
	_make_rect("SharedWallBot", Rect2(16 * TILE - 4, 6 * TILE, 8, 6 * TILE), Color("#141322"), -18)
	# Subtle outer room walls visual
	_make_rect("OuterBotKitchen", Rect2(16 * TILE, 7 * TILE, 6 * TILE, 8), Color("#141322"), -18)
	_make_rect("OuterRightKitchen", Rect2(22 * TILE, 0, 8, 7 * TILE + 8), Color("#141322"), -18)
	_make_rect("OuterLeftMain", Rect2(-8, 0, 8, 12 * TILE + 8), Color("#141322"), -18)
	_make_rect("OuterBotMain", Rect2(0, 12 * TILE, 16 * TILE, 8), Color("#141322"), -18)

	# Layer 1 (1) = world_walls StaticBody2D colliders matching EXACT grid walls
	var walls := StaticBody2D.new()
	walls.name = "RoomWalls"
	walls.collision_layer = 1
	walls.collision_mask = 0
	add_child(walls)
	_add_wall_rect(walls, Rect2(-16, -16, WORLD_W + 32, 3 * TILE + 16))      # Back wall (rows 0..2)
	_add_wall_rect(walls, Rect2(-16, 0, 16, 12 * TILE + 16))                 # Left wall
	_add_wall_rect(walls, Rect2(0, 12 * TILE, 16 * TILE, 16))                # Main room bottom wall
	_add_wall_rect(walls, Rect2(16 * TILE, 7 * TILE, 6 * TILE + 16, 16))     # Kitchen bottom wall
	_add_wall_rect(walls, Rect2(22 * TILE, 0, 16, 7 * TILE + 16))            # Kitchen right wall
	# Shared wall with OPEN 2-tile doorway on rows 4..5!
	_add_wall_rect(walls, Rect2(16 * TILE - 4, 3 * TILE, 8, TILE))           # Wall segment at row 3
	_add_wall_rect(walls, Rect2(16 * TILE - 4, 6 * TILE, 8, 6 * TILE + 16))  # Wall segment rows 6..11

	# Floor-grid decorative lines (always faint, brighter in BUILD mode!)
	var floor_grid := Node2D.new()
	floor_grid.name = "FloorGrid"
	floor_grid.z_index = -26
	floor_grid.draw.connect(func() -> void:
		var line_col := Color(0.85, 0.80, 0.96, 0.08)
		for x: int in range(0, 17):
			floor_grid.draw_line(Vector2(x * TILE, 0), Vector2(x * TILE, 12 * TILE), line_col, 1.0)
		for y: int in range(0, 13):
			floor_grid.draw_line(Vector2(0, y * TILE), Vector2(16 * TILE, y * TILE), line_col, 1.0)
		for x: int in range(16, 23):
			floor_grid.draw_line(Vector2(x * TILE, 0), Vector2(x * TILE, 7 * TILE), line_col, 1.0)
		for y: int in range(0, 8):
			floor_grid.draw_line(Vector2(16 * TILE, y * TILE), Vector2(22 * TILE, y * TILE), line_col, 1.0)
	)
	add_child(floor_grid)

	rug_layer = Node2D.new()
	rug_layer.name = "RugLayer"
	rug_layer.z_index = -20
	add_child(rug_layer)

	room_sort = Node2D.new()
	room_sort.name = "RoomYSort"
	room_sort.y_sort_enabled = true
	add_child(room_sort)


func _make_rect(node_name: String, rect: Rect2, col: Color, z: int) -> ColorRect:
	var cr := ColorRect.new()
	cr.name = node_name
	cr.position = rect.position
	cr.size = rect.size
	cr.color = col
	cr.z_index = z
	add_child(cr)
	return cr


func _add_wall_rect(parent_body: StaticBody2D, rect: Rect2) -> void:
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	col.shape = box
	col.position = rect.position + rect.size * 0.5
	parent_body.add_child(col)


func _build_camera_and_lights() -> void:
	var mood := CanvasModulate.new()
	mood.name = "MidnightMood"
	mood.color = Color(0.95, 0.94, 1.0, 1.0)
	add_child(mood)

	lamp_light = PointLight2D.new()
	lamp_light.texture = LIGHT_TEXTURE
	lamp_light.position = Vector2(11.5 * TILE, 7.5 * TILE)
	lamp_light.color = Color(1.0, 0.78, 0.42)
	lamp_light.texture_scale = 1.55
	lamp_light.energy = 0.48
	add_child(lamp_light)

	if cam != null:
		cam.position = Vector2(320, 192)
		cam.zoom = Vector2.ONE


func _setup_player() -> void:
	if player == null:
		return
	if player.get_parent() == self:
		remove_child(player)
		room_sort.add_child(player)
	player.set("tile_handler", self)
	if GameState.has_pending_spawn:
		player.position = GameState.pending_spawn_pos
		GameState.has_pending_spawn = false
	else:
		# Spawn right on the rug center: tile (7, 6)
		player.position = RoomGridScript.cell_to_world_center(Vector2i(7, 6))


func _spawn_mochi() -> void:
	mochi = CharacterBody2D.new()
	mochi.name = "MochiCat"
	mochi.set_script(MochiScript)
	mochi.set_meta("npc_id", "mochi")
	mochi.set_meta("subject_tag", &"istanbul_cat")
	mochi.set_meta("subject_id", "mochi_cat")
	mochi.set_meta("subject_label", "Mochi the Cat")
	mochi.set_meta("photo_tags", ["cozy", "portrait"])
	room_sort.add_child(mochi)
	mochi.call("setup", grid, Vector2i(8, 7))
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(mochi, {
			"subject_id": "mochi_cat",
			"subject_label": "Mochi the Cat",
			"subject_tag": &"istanbul_cat",
			"photo_tags": ["cozy", "portrait"],
		})


func _register_skyline_photo_subject() -> void:
	var skyline_marker := Node2D.new()
	skyline_marker.name = "CyberSkylineSubject"
	skyline_marker.position = Vector2(7.5 * TILE, 1.5 * TILE)
	skyline_marker.set_meta("subject_tag", &"cyber_skyline")
	skyline_marker.set_meta("subject_id", "apt_skyline")
	skyline_marker.set_meta("subject_label", "Istanbul Rain Skyline")
	skyline_marker.set_meta("photo_tags", ["landscape", "street"])
	add_child(skyline_marker)
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(skyline_marker, {
			"subject_id": "apt_skyline",
			"subject_label": "Istanbul Rain Skyline",
			"subject_tag": &"cyber_skyline",
			"photo_tags": ["landscape", "street"],
		})


# ---------------------------------------------------------------------------
# Furniture Node Spawner (True-Size Labeled Placeholder + Exact Footprint Collider)
# ---------------------------------------------------------------------------

func _spawn_furniture_node(res: Resource, origin: Vector2i, rot: int) -> Node2D:
	var iid: String = String(res.get("id"))
	if furniture_nodes.has(iid):
		var old_n: Node = furniture_nodes[iid]
		if is_instance_valid(old_n):
			old_n.queue_free()
		furniture_nodes.erase(iid)

	var fp: Vector2i = res.get_rotated_footprint(rot)
	var size_px := Vector2(fp.x * TILE, fp.y * TILE)
	var layer: int = int(res.get("placement_layer"))
	var blocks: bool = bool(res.get("blocks_walk"))

	# Anchor at bottom-center of footprint so RoomYSort sorts strictly at the front floor edge!
	var anchor_pos := Vector2(origin.x * TILE + size_px.x * 0.5, (origin.y + fp.y) * TILE)

	var node: Node2D
	if blocks:
		var body := StaticBody2D.new()
		body.collision_layer = 2 # Layer 2 = furniture_solid
		body.collision_mask = 0
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		# Covers 100% of the tile footprint (tiny 1px bevel avoids corner snagging)
		box.size = Vector2(maxf(4.0, size_px.x - 2.0), maxf(4.0, size_px.y - 2.0))
		col.shape = box
		col.position = Vector2(0, -size_px.y * 0.5)
		body.add_child(col)
		node = body
	else:
		node = Node2D.new()

	node.name = "Furn_" + iid
	node.position = anchor_pos

	# Visual placeholder body (exact footprint + subtle upward 2.5D lip)
	var vis := Node2D.new()
	vis.name = "Visual"
	var fill_col: Color = res.get("fill_color")
	var border_col: Color = res.get("border_color")
	var accent_col: Color = res.get("accent_color")
	var is_rounded: bool = bool(res.get("is_rounded"))
	var has_pillow: bool = bool(res.get("has_pillow"))
	var overhang: float = float(res.get("visual_overhang_px"))
	var draw_rect := Rect2(-size_px.x * 0.5 + 1.0, -size_px.y - overhang * 0.45, size_px.x - 2.0, size_px.y + overhang * 0.45 - 1.0)

	vis.draw.connect(func() -> void:
		if blocks and not is_rounded:
			# Soft drop shadow on the floor footprint
			vis.draw_rect(Rect2(-size_px.x * 0.5, -size_px.y, size_px.x, size_px.y), Color(0, 0, 0, 0.22), true)
		if is_rounded:
			var r_rad: float = minf(draw_rect.size.x, draw_rect.size.y) * 0.35
			var style := StyleBoxFlat.new()
			style.bg_color = fill_col
			style.border_color = border_col
			style.set_border_width_all(2)
			style.set_corner_radius_all(int(r_rad))
			vis.draw_style_box(style, draw_rect)
		else:
			vis.draw_rect(draw_rect, fill_col, true)
			vis.draw_rect(draw_rect, border_col, false, 2.0)
			if accent_col.a > 0.01 and not has_pillow:
				vis.draw_rect(Rect2(draw_rect.position + Vector2(3, 3), Vector2(draw_rect.size.x - 6, 4)), accent_col, true)
			if has_pillow:
				vis.draw_rect(Rect2(draw_rect.position + Vector2(6, 8), Vector2(draw_rect.size.x - 12, 18)), accent_col, true)
	)
	node.add_child(vis)

	var lbl := Label.new()
	lbl.text = String(res.get("display_name"))
	var pad_x: float = 16.0 if size_px.x <= 40.0 else 0.0
	lbl.position = Vector2(-size_px.x * 0.5 - pad_x, -size_px.y * 0.5 - 8.0)
	lbl.size = Vector2(size_px.x + pad_x * 2.0, 16.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 7 if size_px.x <= 40.0 else 8)
	lbl.add_theme_color_override("font_color", Color(0.97, 0.96, 1.0))
	lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.09, 0.92))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	node.add_child(lbl)

	if layer == FurnitureRes.PlacementLayer.RUG:
		rug_layer.add_child(node)
	else:
		room_sort.add_child(node)

	furniture_nodes[iid] = node
	if iid == "lamp" and lamp_light != null:
		lamp_light.position = Vector2(origin.x * TILE + size_px.x * 0.5, origin.y * TILE + size_px.y * 0.5)
	if PHOTO_SUBJECT_DEFS.has(iid) and photography_system != null and photography_system.has_method("register_subject"):
		var sdef: Dictionary = PHOTO_SUBJECT_DEFS[iid] as Dictionary
		node.set_meta("subject_tag", sdef["subject_tag"])
		node.set_meta("subject_id", sdef["subject_id"])
		node.set_meta("subject_label", sdef["subject_label"])
		node.set_meta("photo_tags", sdef["photo_tags"])
		photography_system.register_subject(node, sdef)
	return node


# ---------------------------------------------------------------------------
# Facing-Tile [E] Interaction (Moves Automatically With Furniture!)
# ---------------------------------------------------------------------------

func get_facing_npc_id(facing_cell: Vector2i, player_cell: Vector2i) -> String:
	if mochi != null and is_instance_valid(mochi):
		var mcell: Vector2i = mochi.call("get_current_cell")
		if mcell == facing_cell or player_cell.distance_squared_to(mcell) <= 1:
			return "mochi"
	return ""


func _get_target_info(facing_cell: Vector2i, player_cell: Vector2i) -> Dictionary:
	# 1. Check Mochi first if she's on the facing tile (or overlapping)
	if mochi != null:
		var mcell: Vector2i = mochi.call("get_current_cell")
		if mcell == facing_cell:
			return {"kind": "mochi", "prompt": "[E] Pet Mochi"}
	# 2. Check solid furniture on facing tile (or standing tile for rugs)
	var iid: String = String(grid.call("get_item_at", FurnitureRes.PlacementLayer.FLOOR_SOLID, facing_cell))
	if not iid.is_empty() and catalog.has(iid):
		var res: Resource = catalog[iid] as Resource
		var pr: String = String(res.get("prompt_label"))
		if not pr.is_empty():
			return {"kind": "furniture", "id": iid, "prompt": pr, "res": res}
	# Fallback: allow interacting with Mochi if directly adjacent at diagonal/side
	if mochi != null and player_cell.distance_squared_to(mochi.call("get_current_cell")) <= 1:
		return {"kind": "mochi", "prompt": "[E] Pet Mochi"}
	return {}


func get_facing_prompt_text(facing_cell: Vector2i, player_cell: Vector2i) -> String:
	var info: Dictionary = _get_target_info(facing_cell, player_cell)
	return String(info.get("prompt", ""))


func try_facing_interact(facing_cell: Vector2i, player_cell: Vector2i) -> bool:
	var info: Dictionary = _get_target_info(facing_cell, player_cell)
	if info.is_empty():
		return false
	if String(info.get("kind", "")) == "mochi":
		if mochi != null:
			mochi.call("pet")
		return true
	var res: Resource = info.get("res") as Resource
	if res == null:
		return false
	var ik: String = String(res.get("interaction_kind"))
	match ik:
		"coding":
			EventBus.pc_desktop_toggled.emit(true)
			return true
		"sleep":
			GameState.sleep_to_next_day()
			return true
		"wardrobe":
			EventBus.hub_toggled.emit(1)
			return true
		"fridge":
			GameState.eat_food(35, 8, 16, "Late-Night Snack")
			return true
		"lamp":
			lamp_on = not lamp_on
			if lamp_light != null:
				lamp_light.visible = lamp_on
			EventBus.toast_requested.emit("Lamp %s" % ("ON" if lamp_on else "OFF"), Color(1.0, 0.80, 0.44))
			return true
		"wip":
			EventBus.toast_requested.emit(String(res.get("wip_message")), Color(0.68, 0.85, 1.0))
			return true
	return false


# ---------------------------------------------------------------------------
# Carry / Arrange Room Mode ([B] Toggle, [E]/Click Pick Up & Place, [R] Rotate)
# ---------------------------------------------------------------------------

func _enter_build_mode() -> void:
	build_mode = true
	carrying_id = ""
	layout_dirty = false
	GameState.set_input_mode(GameState.InputMode.BUILD)
	EventBus.toast_requested.emit("Arrange Mode: [E]/Click Pick Up, [R] Rotate, [ESC]/[B] Done", Color(0.28, 0.96, 1.0))


func _exit_build_mode(save_now: bool) -> void:
	if not carrying_id.is_empty():
		_cancel_carry()
	build_mode = false
	GameState.set_input_mode(GameState.InputMode.EXPLORE)
	if save_now and layout_dirty:
		_save_layout()


func get_build_prompt_text() -> String:
	var cell: Vector2i = _active_build_cell()
	if not carrying_id.is_empty():
		var res: Resource = catalog.get(carrying_id, null) as Resource
		var fp: Vector2i = res.get_rotated_footprint(carry_rot)
		var ok: bool = _can_place_carried(cell)
		var state_txt: String = "Place" if ok else "BLOCKED"
		return "[E] %s (%dx%d) [R] Rot [ESC]" % [state_txt, fp.x, fp.y]
	var hit_id: String = String(grid.call("get_solid_or_rug_at", cell))
	if not hit_id.is_empty() and catalog.has(hit_id):
		return "[E] Move %s  [B] Done" % String(catalog[hit_id].get("display_name"))
	return "Arrange Mode — face/click item  [B] Done"


func _active_build_cell() -> Vector2i:
	if use_mouse_cursor and grid.call("is_floor_cell", hover_cell):
		return hover_cell
	if player != null:
		return player.call("get_facing_tile", TILE)
	return Vector2i(7, 6)


func _can_place_carried(origin: Vector2i) -> bool:
	if carrying_id.is_empty() or not catalog.has(carrying_id):
		return false
	var res: Resource = catalog[carrying_id] as Resource
	var pcell: Vector2i = player.call("get_current_cell", TILE) if player != null else Vector2i(-99, -99)
	var mcell: Vector2i = mochi.call("get_current_cell") if mochi != null else Vector2i(-99, -99)
	return bool(grid.call("can_place", res, origin, carry_rot, carrying_id, pcell, mcell))


func _handle_build_confirm() -> void:
	var cell: Vector2i = _active_build_cell()
	if carrying_id.is_empty():
		var hit_id: String = String(grid.call("get_solid_or_rug_at", cell))
		if hit_id.is_empty() or not grid.placed.has(hit_id):
			return
		var entry: Dictionary = grid.placed[hit_id]
		carrying_id = hit_id
		carry_origin_prev = entry["origin"]
		carry_rot_prev = int(entry["rot"])
		carry_rot = carry_rot_prev
		grid.call("remove_item", hit_id)
		if furniture_nodes.has(hit_id):
			(furniture_nodes[hit_id] as Node2D).visible = false
		EventBus.toast_requested.emit("Carrying %s" % String(catalog[hit_id].get("display_name")), Color(0.28, 0.96, 1.0))
	else:
		var res: Resource = catalog[carrying_id] as Resource
		if not _can_place_carried(cell):
			var fp: Vector2i = res.get_rotated_footprint(carry_rot)
			EventBus.toast_requested.emit("Need %dx%d free tiles!" % [fp.x, fp.y], Color(1.0, 0.42, 0.45))
			return
		grid.call("place_item", res, cell, carry_rot)
		_spawn_furniture_node(res, cell, carry_rot)
		carrying_id = ""
		if mochi != null:
			mochi.call("notify_layout_changed")
		layout_dirty = true
		_save_layout()
		EventBus.toast_requested.emit("Placed %s!" % String(res.get("display_name")), Color(0.37, 0.95, 0.70))


func _cancel_carry() -> void:
	if carrying_id.is_empty():
		return
	var res: Resource = catalog[carrying_id] as Resource
	grid.call("place_item", res, carry_origin_prev, carry_rot_prev)
	_spawn_furniture_node(res, carry_origin_prev, carry_rot_prev)
	carrying_id = ""
	EventBus.toast_requested.emit("Move canceled", Color(1.0, 0.77, 0.36))


func _save_layout() -> void:
	GameState.room_layouts["apartment"] = grid.call("serialize_layout")
	GameState.save_game()
	layout_dirty = false


# ---------------------------------------------------------------------------
# Overlay Drawing (Facing-tile highlight + Build Mode grid & ghost preview)
# ---------------------------------------------------------------------------

func _build_overlay() -> void:
	overlay_node = Node2D.new()
	overlay_node.name = "TileOverlay"
	overlay_node.z_index = 85
	overlay_node.draw.connect(_draw_overlay)
	add_child(overlay_node)


func _draw_overlay() -> void:
	if GameState.input_mode == GameState.InputMode.EXPLORE and player != null:
		var fcell: Vector2i = player.call("get_facing_tile", TILE)
		var info: Dictionary = _get_target_info(fcell, player.call("get_current_cell", TILE))
		if not info.is_empty():
			var r := Rect2(Vector2(fcell * TILE), Vector2(TILE, TILE))
			overlay_node.draw_rect(r, Color(0.28, 0.96, 1.0, 0.14), true)
			overlay_node.draw_rect(r, Color(0.28, 0.96, 1.0, 0.85), false, 1.5)
		return

	if GameState.input_mode != GameState.InputMode.BUILD:
		return

	# Brighter build grid overlay + red-tinted protected doorway tiles
	var gc := Color(0.45, 0.90, 1.0, 0.22)
	for r_rect: Rect2i in [RoomGridScript.MAIN_FLOOR_RECT, RoomGridScript.KITCHEN_FLOOR_RECT]:
		for x: int in range(r_rect.position.x, r_rect.end.x + 1):
			overlay_node.draw_line(
				Vector2(x * TILE, r_rect.position.y * TILE),
				Vector2(x * TILE, r_rect.end.y * TILE), gc, 1.0
			)
		for y: int in range(r_rect.position.y, r_rect.end.y + 1):
			overlay_node.draw_line(
				Vector2(r_rect.position.x * TILE, y * TILE),
				Vector2(r_rect.end.x * TILE, y * TILE), gc, 1.0
			)

	for pc: Vector2i in RoomGridScript.PROTECTED_CELLS:
		overlay_node.draw_rect(Rect2(Vector2(pc * TILE), Vector2(TILE, TILE)), Color(1.0, 0.78, 0.30, 0.16), true)

	var cell: Vector2i = _active_build_cell()
	if not carrying_id.is_empty() and catalog.has(carrying_id):
		var res: Resource = catalog[carrying_id] as Resource
		var fp: Vector2i = res.get_rotated_footprint(carry_rot)
		var valid: bool = _can_place_carried(cell)
		var fill_c: Color = Color(0.24, 0.96, 0.72, 0.32) if valid else Color(1.0, 0.28, 0.34, 0.38)
		var line_c: Color = Color(0.28, 1.0, 0.82, 0.95) if valid else Color(1.0, 0.32, 0.38, 0.98)
		var ghost_rect := Rect2(Vector2(cell * TILE), Vector2(fp * TILE))
		overlay_node.draw_rect(ghost_rect, fill_c, true)
		overlay_node.draw_rect(ghost_rect, line_c, false, 2.0)
		var font: Font = ThemeDB.fallback_font
		if font != null:
			var label_name: String = String(res.get("display_name"))
			var label_dims: String = "%dx%d" % [fp.x, fp.y]
			var font_sz: int = 8 if ghost_rect.size.x >= 48.0 else 7
			var text_col: Color = Color(0.95, 1.0, 0.98, 0.98) if valid else Color(1.0, 0.90, 0.92, 0.98)
			var shadow_col := Color(0.05, 0.04, 0.10, 0.90)
			var name_pos := Vector2(ghost_rect.position.x, ghost_rect.position.y + ghost_rect.size.y * 0.5 - 2.0)
			var dims_pos := Vector2(ghost_rect.position.x, ghost_rect.position.y + ghost_rect.size.y * 0.5 + 8.0)
			overlay_node.draw_string(font, name_pos + Vector2(0, 1), label_name, HORIZONTAL_ALIGNMENT_CENTER, ghost_rect.size.x, font_sz, shadow_col)
			overlay_node.draw_string(font, name_pos, label_name, HORIZONTAL_ALIGNMENT_CENTER, ghost_rect.size.x, font_sz, text_col)
			overlay_node.draw_string(font, dims_pos + Vector2(0, 1), label_dims, HORIZONTAL_ALIGNMENT_CENTER, ghost_rect.size.x, font_sz - 1, shadow_col)
			overlay_node.draw_string(font, dims_pos, label_dims, HORIZONTAL_ALIGNMENT_CENTER, ghost_rect.size.x, font_sz - 1, line_c)
	else:
		var sel := Rect2(Vector2(cell * TILE), Vector2(TILE, TILE))
		overlay_node.draw_rect(sel, Color(0.28, 0.96, 1.0, 0.20), true)
		overlay_node.draw_rect(sel, Color(0.28, 0.96, 1.0, 0.95), false, 2.0)
