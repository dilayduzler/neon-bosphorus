extends Node2D
## Deep Cyberpunk Midnight Lofi Apartment (640x360 HD pixel art).
## Features a panoramic rain-streaked window over a Tokyo-meets-Istanbul neon skyline,
## pulsing cyan/magenta/amber neon lighting, clean walkable room bounds,
## dual-monitor coding desk, cozy rest bed, window skyline photography quest, and fluffy lofi cat.

const BG_TEXTURE: Texture2D = preload("res://assets/textures/lofi_apartment_bg.png")
const LIGHT_TEXTURE: Texture2D = preload("res://assets/textures/light_radial.png")
const CAT_TEXTURE: Texture2D = preload("res://assets/textures/lofi_cat.png")
const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")
const CODING_GIG: ActivityRes = preload("res://data/activities/freelance_sprint.tres")
const SKYLINE_QUEST: QuestRes = preload("res://data/quests/apartment_skyline_photo.tres")
const INTERACTABLE_SCRIPT: Script = preload("res://src/activities/interactable_spot.gd")

@onready var photography_system: CanvasLayer = $PhotographySystem
@onready var player: CharacterBody2D = $Player

var neon_lights: Array[PointLight2D] = []
var time_elapsed: float = 0.0


func _ready() -> void:
	GameState.set_input_mode(GameState.InputMode.EXPLORE)
	if GameState.has_pending_spawn and player != null:
		player.position = GameState.pending_spawn_pos
		GameState.has_pending_spawn = false
	_build_background()
	_build_room_boundaries()
	_build_atmosphere_and_lights()
	_spawn_interactables()


func _process(delta: float) -> void:
	time_elapsed += delta
	for i: int in range(neon_lights.size()):
		var light: PointLight2D = neon_lights[i]
		light.energy = float(light.get_meta("base_energy", 0.5)) + 0.08 * sin(time_elapsed * (1.5 + float(i) * 0.55))


func _build_background() -> void:
	var bg := Sprite2D.new()
	bg.name = "ApartmentBackground"
	bg.texture = BG_TEXTURE
	bg.centered = false
	bg.z_index = -20
	add_child(bg)


func _build_room_boundaries() -> void:
	var walls := StaticBody2D.new()
	walls.name = "RoomBounds"
	add_child(walls)

	# Keep player strictly on the walkable wood floor & Persian rug
	_add_wall(walls, Rect2(0, 0, 640, 212))     # Back window / shelves wall
	_add_wall(walls, Rect2(0, 326, 640, 34))    # Bottom camera edge
	_add_wall(walls, Rect2(0, 0, 146, 360))     # Left coding desk wall
	_add_wall(walls, Rect2(448, 0, 192, 360))   # Right bed / nightstand wall


func _add_wall(parent_body: StaticBody2D, rect: Rect2) -> void:
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	col.shape = box
	col.position = rect.position + rect.size * 0.5
	parent_body.add_child(col)


func _build_atmosphere_and_lights() -> void:
	# Gentle tint keeps painted room colors rich and vivid while neon lights breathe
	var mood := CanvasModulate.new()
	mood.name = "MidnightMood"
	mood.color = Color(0.90, 0.90, 0.98, 1.0)
	add_child(mood)

	var light_specs: Array[Dictionary] = [
		{"pos": Vector2(105, 190), "color": Color(0.28, 0.96, 1.0), "scale": 1.65, "energy": 0.55}, # Dual-monitor cyan glow
		{"pos": Vector2(320, 100), "color": Color(0.32, 0.90, 1.0), "scale": 2.40, "energy": 0.42}, # Window neon skyline wash
		{"pos": Vector2(215, 105), "color": Color(1.0, 0.30, 0.72), "scale": 1.80, "energy": 0.38}, # Magenta skyscraper bounce
		{"pos": Vector2(540, 175), "color": Color(1.0, 0.74, 0.38), "scale": 1.45, "energy": 0.52}, # Cozy fairy string lights
		{"pos": Vector2(372, 268), "color": Color(0.28, 0.96, 1.0), "scale": 0.75, "energy": 0.32}, # Soft cat eye glow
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

	# Subtle animated rain streaks across the panoramic window pane
	var rain := CPUParticles2D.new()
	rain.name = "WindowRain"
	rain.position = Vector2(320, 22)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(185, 6)
	rain.direction = Vector2(-0.22, 1.0)
	rain.spread = 2.0
	rain.gravity = Vector2(0, 0)
	rain.initial_velocity_min = 120.0
	rain.initial_velocity_max = 175.0
	rain.lifetime = 0.9
	rain.amount = 42
	rain.color = Color(0.58, 0.93, 1.0, 0.34)
	rain.scale_amount_min = 1.0
	rain.scale_amount_max = 1.6
	rain.z_index = -15
	add_child(rain)


func _spawn_interactables() -> void:
	# 1. Dual-Monitor Coding Desk (opens Coding Sprint mini-game!)
	var desk := _make_interactable(
		"CodingDesk",
		Vector2(170, 236),
		null,
		"[E] Code Sprint (+$180+)"
	)
	desk.set("kind", 0) # ACTIVITY_STATION
	desk.set("activity", CODING_GIG)

	# 2. Panoramic City Window (skyline reflection + photo quest + photo subject!)
	var window_spot := _make_interactable(
		"CityWindow",
		Vector2(305, 222),
		null,
		"[E] Admire City Skyline"
	)
	window_spot.set("kind", 1) # NETWORKING_NPC (self-reflection dialogue)
	window_spot.set("npc_name", "You")
	window_spot.set("portrait_path", "res://assets/textures/portrait_hero.png")
	window_spot.set("quest_to_offer", SKYLINE_QUEST)
	window_spot.set("dialogue_lines", PackedStringArray([
		"Rain tapping on the glass, neon towers reflecting off the water like Tokyo met Istanbul...",
		"Still feels surreal living up here. First step toward $1,000,000 starts tonight.",
		"I should press [C] and snap this midnight skyline with [SPACE], then knock out a coding sprint!"
	]))

	var skyline_marker := Node2D.new()
	skyline_marker.name = "CyberSkylineSubject"
	skyline_marker.position = Vector2(320, 120)
	skyline_marker.set_meta("subject_tag", &"cyber_skyline")
	add_child(skyline_marker)
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(skyline_marker)

	# 3. Cozy Bed (full rest + auto-save)
	var bed := _make_interactable(
		"CozyBed",
		Vector2(428, 252),
		null,
		"[E] Rest & Save Game"
	)
	bed.set("kind", 2) # ENERGY_REFILL
	bed.set("full_rest", true)
	bed.set("refill_message", "Rested up & saved! Full energy restored.")

	# 4. Fluffy Lofi Cat curled up on the Persian rug (pettable + photo subject!)
	var cat := _make_interactable(
		"LofiCat",
		Vector2(368, 272),
		CAT_TEXTURE,
		"[E] Pet Cat"
	)
	cat.set("kind", 1) # NETWORKING_NPC
	cat.set("npc_name", "Mochi")
	cat.set("portrait_path", "res://assets/textures/lofi_cat.png")
	cat.set("dialogue_lines", PackedStringArray([
		"Mrrr... *soft cyan eyes blink sleepily in the neon glow*",
		"Mochi seems very proud of your aesthetic."
	]))
	cat.set_meta("subject_tag", &"apartment_cat")
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(cat)


func _make_interactable(node_name: String, pos: Vector2, tex: Texture2D, prompt: String) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	node.position = pos
	node.set_script(INTERACTABLE_SCRIPT)
	node.set("prompt_label", prompt)

	if tex != null:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.z_index = -2
		node.add_child(sprite)

	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 28.0
	shape.shape = circle
	area.add_child(shape)
	node.add_child(area)

	add_child(node)
	return node
