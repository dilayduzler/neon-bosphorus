extends Node2D
## Modular Cyberpunk Midnight Lofi Apartment (640x360).
## Built from individual Y-sorted furniture object sprites (game/assets/sprites_v2/)
## with real StaticBody2D collision shapes on every piece of furniture so the player
## walks cleanly in front of / behind objects and never walks through them.

const WINDOW_BACKDROP: Texture2D = preload("res://assets/sprites_v2/room_window_backdrop.png")
const FLOOR_TILE: Texture2D = preload("res://assets/sprites_v2/tile_dark_wood_floor.png")
const RUG_TEX: Texture2D = preload("res://assets/sprites_v2/obj_persian_rug.png")
const DESK_TEX: Texture2D = preload("res://assets/sprites_v2/obj_coding_desk.png")
const CHAIR_TEX: Texture2D = preload("res://assets/sprites_v2/obj_desk_chair.png")
const BOOKSHELF_TEX: Texture2D = preload("res://assets/sprites_v2/obj_bookshelf.png")
const VINYL_TEX: Texture2D = preload("res://assets/sprites_v2/obj_vinyl_cabinet.png")
const SPEAKER_TEX: Texture2D = preload("res://assets/sprites_v2/obj_speaker.png")
const BED_TEX: Texture2D = preload("res://assets/sprites_v2/obj_bed.png")
const NIGHTSTAND_TEX: Texture2D = preload("res://assets/sprites_v2/obj_nightstand.png")
const PLANT_TEX: Texture2D = preload("res://assets/sprites_v2/obj_monstera_plant.png")
const CAT_TEX: Texture2D = preload("res://assets/sprites_v2/obj_cat_mochi.png")
const LIGHT_TEXTURE: Texture2D = preload("res://assets/textures/light_radial.png")

const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")
const CODING_GIG: ActivityRes = preload("res://data/activities/freelance_sprint.tres")
const SKYLINE_QUEST: QuestRes = preload("res://data/quests/apartment_skyline_photo.tres")
const INTERACTABLE_SCRIPT: Script = preload("res://src/activities/interactable_spot.gd")

@onready var photography_system: CanvasLayer = $PhotographySystem
@onready var player: CharacterBody2D = $Player

var room_sort: Node2D
var neon_lights: Array[PointLight2D] = []
var time_elapsed: float = 0.0


func _ready() -> void:
	GameState.set_input_mode(GameState.InputMode.EXPLORE)
	if GameState.has_pending_spawn and player != null:
		player.position = GameState.pending_spawn_pos
		GameState.has_pending_spawn = false

	_build_layers()
	_build_room_boundaries()
	_build_furniture_and_physics()
	_build_atmosphere_and_lights()
	_spawn_interactables()


func _process(delta: float) -> void:
	time_elapsed += delta
	for i: int in range(neon_lights.size()):
		var light: PointLight2D = neon_lights[i]
		light.energy = float(light.get_meta("base_energy", 0.48)) + 0.07 * sin(time_elapsed * (1.4 + float(i) * 0.5))


func _build_layers() -> void:
	# Back wall panoramic Tokyo x Istanbul window backdrop
	var backdrop := Sprite2D.new()
	backdrop.name = "WindowBackdrop"
	backdrop.texture = WINDOW_BACKDROP
	backdrop.centered = false
	backdrop.z_index = -30
	add_child(backdrop)

	# Tiled dark wood floor across the walkable lower half (y=170..360)
	var floor_rect := TextureRect.new()
	floor_rect.name = "WoodFloor"
	floor_rect.texture = FLOOR_TILE
	floor_rect.stretch_mode = TextureRect.STRETCH_TILE
	floor_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_rect.position = Vector2(0, 178)
	floor_rect.size = Vector2(640, 182)
	floor_rect.z_index = -25
	add_child(floor_rect)

	# Flat Persian rug (walkable, no collision)
	var rug := Sprite2D.new()
	rug.name = "PersianRug"
	rug.texture = RUG_TEX
	rug.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rug.position = Vector2(320, 272)
	rug.scale = Vector2(1.05, 0.85)
	rug.z_index = -20
	add_child(rug)

	# Shared Y-sorted world layer containing modular furniture + player
	room_sort = Node2D.new()
	room_sort.name = "RoomYSort"
	room_sort.y_sort_enabled = true
	add_child(room_sort)

	if player != null and player.get_parent() == self:
		remove_child(player)
		room_sort.add_child(player)
		player.position = Vector2(320, 268)


func _build_room_boundaries() -> void:
	var walls := StaticBody2D.new()
	walls.name = "RoomOuterBounds"
	add_child(walls)
	_add_wall(walls, Rect2(0, 0, 640, 186))    # Back window wall
	_add_wall(walls, Rect2(0, 336, 640, 24))   # Bottom wall
	_add_wall(walls, Rect2(0, 0, 18, 360))     # Left wall
	_add_wall(walls, Rect2(622, 0, 18, 360))   # Right wall


func _add_wall(parent_body: StaticBody2D, rect: Rect2) -> void:
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	col.shape = box
	col.position = rect.position + rect.size * 0.5
	parent_body.add_child(col)


func _add_prop(prop_name: String, tex: Texture2D, foot_pos: Vector2,
		sprite_offset: Vector2, col_size: Vector2, col_offset: Vector2 = Vector2.ZERO,
		sprite_scale: float = 1.0) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = prop_name
	body.position = foot_pos

	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.offset = sprite_offset
	sp.scale = Vector2(sprite_scale, sprite_scale)
	body.add_child(sp)

	if col_size.x > 0.0 and col_size.y > 0.0:
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = col_size
		col.shape = box
		col.position = col_offset
		body.add_child(col)

	room_sort.add_child(body)
	return body


func _build_furniture_and_physics() -> void:
	# Left wall: Coding desk, chair, vinyl cabinet & speaker
	_add_prop("CodingDesk", DESK_TEX, Vector2(96, 232), Vector2(0, -34), Vector2(108, 28), Vector2(0, -8), 0.95)
	_add_prop("DeskChair", CHAIR_TEX, Vector2(104, 258), Vector2(0, -24), Vector2(30, 18), Vector2(0, -6), 0.72)
	_add_prop("LeftSpeaker", SPEAKER_TEX, Vector2(182, 206), Vector2(0, -26), Vector2(32, 20), Vector2(0, -6), 0.75)

	# Back/right shelves & plant
	_add_prop("Bookshelf", BOOKSHELF_TEX, Vector2(422, 204), Vector2(0, -46), Vector2(68, 24), Vector2(0, -8), 0.82)
	_add_prop("VinylCabinet", VINYL_TEX, Vector2(214, 294), Vector2(0, -32), Vector2(56, 24), Vector2(0, -8), 0.78)
	_add_prop("MonsteraPlant", PLANT_TEX, Vector2(468, 224), Vector2(0, -36), Vector2(34, 20), Vector2(0, -6), 0.80)

	# Right side: Cozy bed & nightstand
	_add_prop("CozyBed", BED_TEX, Vector2(544, 272), Vector2(0, -42), Vector2(94, 58), Vector2(0, -22), 0.95)
	_add_prop("Nightstand", NIGHTSTAND_TEX, Vector2(578, 322), Vector2(0, -24), Vector2(36, 20), Vector2(0, -8), 0.78)


func _build_atmosphere_and_lights() -> void:
	var mood := CanvasModulate.new()
	mood.name = "MidnightMood"
	mood.color = Color(0.92, 0.92, 0.99, 1.0)
	add_child(mood)

	var light_specs: Array[Dictionary] = [
		{"pos": Vector2(98, 198), "color": Color(0.28, 0.96, 1.0), "scale": 1.60, "energy": 0.50},
		{"pos": Vector2(320, 96), "color": Color(0.32, 0.90, 1.0), "scale": 2.40, "energy": 0.40},
		{"pos": Vector2(220, 100), "color": Color(1.0, 0.30, 0.72), "scale": 1.75, "energy": 0.36},
		{"pos": Vector2(540, 215), "color": Color(1.0, 0.74, 0.38), "scale": 1.45, "energy": 0.46},
	]
	for spec: Dictionary in light_specs:
		var light := PointLight2D.new()
		light.texture = LIGHT_TEXTURE
		light.position = spec["pos"]
		light.color = spec["color"]
		light.texture_scale = float(spec["scale"])
		light.energy = float(spec["energy"])
		light.set_meta("base_energy", float(spec["energy"]))
		add_child(light)
		neon_lights.append(light)

	var rain := CPUParticles2D.new()
	rain.name = "WindowRain"
	rain.position = Vector2(320, 20)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(220, 6)
	rain.direction = Vector2(-0.22, 1.0)
	rain.spread = 2.0
	rain.gravity = Vector2(0, 0)
	rain.initial_velocity_min = 120.0
	rain.initial_velocity_max = 175.0
	rain.lifetime = 0.9
	rain.amount = 44
	rain.color = Color(0.58, 0.93, 1.0, 0.32)
	rain.scale_amount_min = 1.0
	rain.scale_amount_max = 1.6
	rain.z_index = -26
	add_child(rain)


func _spawn_interactables() -> void:
	# 1. Coding Desk (opens Flow-State Terminal v2!)
	var desk_spot := _make_interactable("CodingDeskSpot", Vector2(126, 256), null, "[E] Code Sprint v2")
	desk_spot.set("kind", 0)
	desk_spot.set("activity", CODING_GIG)

	# 2. Panoramic City Window (skyline reflection + photo subject)
	var window_spot := _make_interactable("CityWindowSpot", Vector2(310, 200), null, "[E] Admire City Skyline")
	window_spot.set("kind", 1)
	window_spot.set("npc_name", "You")
	window_spot.set("portrait_path", "res://assets/textures/portrait_hero.png")
	window_spot.set("quest_to_offer", SKYLINE_QUEST)
	window_spot.set("dialogue_lines", PackedStringArray([
		"Rain tapping on the glass, neon towers reflecting off the water like Tokyo met Istanbul...",
		"Press [C] to snap the skyline ([Q/E] ISO, [Z/X] Focus), [O] for Wardrobe, [E] at the desk to code!"
	]))

	var skyline_marker := Node2D.new()
	skyline_marker.name = "CyberSkylineSubject"
	skyline_marker.position = Vector2(320, 108)
	skyline_marker.set_meta("subject_tag", &"cyber_skyline")
	add_child(skyline_marker)
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(skyline_marker)

	# 3. Cozy Bed (sleep to next day + full rest + save)
	var bed_spot := _make_interactable("CozyBedSpot", Vector2(490, 268), null, "[E] Sleep & Save Game")
	bed_spot.set("kind", 2)
	bed_spot.set("full_rest", true)
	bed_spot.set("refill_message", "Slept soundly! Next morning + saved.")

	# 4. Mochi the cat (modular Y-sorted sprite + gentle collision + pettable + photo subject)
	var cat_spot := _make_interactable("LofiCat", Vector2(374, 274), CAT_TEX, "[E] Pet Mochi")
	cat_spot.set("kind", 1)
	cat_spot.set("npc_name", "Mochi")
	cat_spot.set("portrait_path", "res://assets/sprites_v2/obj_cat_mochi.png")
	cat_spot.set("dialogue_lines", PackedStringArray([
		"Mrrr... *cyan eyes blink sleepily on the Persian rug*"
	]))
	cat_spot.set_meta("subject_tag", &"apartment_cat")
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(cat_spot)


func _make_interactable(node_name: String, pos: Vector2, tex: Texture2D, prompt: String) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	node.position = pos
	node.set_script(INTERACTABLE_SCRIPT)
	node.set("prompt_label", prompt)

	if tex != null:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.offset = Vector2(0, -14)
		sprite.scale = Vector2(0.75, 0.75)
		node.add_child(sprite)

	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	area.add_child(shape)
	node.add_child(area)

	room_sort.add_child(node)
	return node
