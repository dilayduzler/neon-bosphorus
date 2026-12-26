extends Node2D
## Second playable zone: Galata Neon Rooftop (Neo-Istanbul x Tokyo Lights).
## Features a slate rooftop terrace, glowing Galata Tower skyline photo subject,
## startup founder Kaan (side quest), dual-monitor MVP coding desk, Turkish cay cart,
## tuxedo rooftop cat, ambient neon rain/glow, and Metro Portal back to Karakoy Pier.

const TILE_SIZE: int = 16
const MAP_W: int = 30
const MAP_H: int = 17

const GALATA_TILES: Texture2D = preload("res://assets/textures/galata_tiles.png")
const LIGHT_TEXTURE: Texture2D = preload("res://assets/textures/light_radial.png")
const KAAN_TEXTURE: Texture2D = preload("res://assets/textures/kaan_npc.png")
const TUXEDO_CAT_TEXTURE: Texture2D = preload("res://assets/textures/rooftop_cat.png")
const CAY_CART_TEXTURE: Texture2D = preload("res://assets/textures/cay_cart.png")
const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")
const MVP_GIG: ActivityRes = preload("res://data/activities/ai_prototype_gig.tres")
const SKYLINE_QUEST: QuestRes = preload("res://data/quests/rooftop_skyline_photo.tres")
const INTERACTABLE_SCRIPT: Script = preload("res://src/activities/interactable_spot.gd")

@onready var photography_system: CanvasLayer = $PhotographySystem
@onready var player: CharacterBody2D = $Player

var neon_lights: Array[PointLight2D] = []
var time_elapsed: float = 0.0


func _ready() -> void:
	if GameState.has_pending_spawn and player != null:
		player.position = GameState.pending_spawn_pos
		GameState.has_pending_spawn = false
	_build_tilemap()
	_build_lighting_and_atmosphere()
	_build_neon_signage()
	_spawn_world_entities()


func _process(delta: float) -> void:
	time_elapsed += delta
	for i: int in range(neon_lights.size()):
		var light: PointLight2D = neon_lights[i]
		light.energy = 1.25 + 0.14 * sin(time_elapsed * (2.0 + float(i) * 0.65))


func _build_tilemap() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set.add_physics_layer()

	var atlas := TileSetAtlasSource.new()
	atlas.texture = GALATA_TILES
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)

	for y: int in range(2):
		for x: int in range(6):
			atlas.create_tile(Vector2i(x, y))

	# Register source on TileSet before modifying TileData physics polygons
	tile_set.add_source(atlas, 0)

	# Solid collision along the neon glass railing and distant skyline edge
	for wall_coord: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]:
		var tile_data: TileData = atlas.get_tile_data(wall_coord, 0)
		tile_data.add_collision_polygon(0)
		tile_data.set_collision_polygon_points(0, 0, PackedVector2Array([
			Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
		]))

	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = tile_set
	ground.z_index = -10
	add_child(ground)

	var props := TileMapLayer.new()
	props.name = "PropsLayer"
	props.tile_set = tile_set
	props.z_index = -5
	add_child(props)

	for y: int in range(MAP_H):
		for x: int in range(MAP_W):
			if y <= 4:
				# Night skyline backdrop
				ground.set_cell(Vector2i(x, y), 0, Vector2i(2, 0))
			elif y == 5:
				# Glowing rooftop glass railing overlooking Istanbul
				ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))
			elif y >= 7 and y <= 11 and x >= 11 and x <= 19:
				# Warm cozy wood deck lounge area in center
				ground.set_cell(Vector2i(x, y), 0, Vector2i(5, 0))
			else:
				# Slate rooftop terrace
				ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))

	# Iconic glowing Galata Tower silhouette centered on the skyline (single clean spire + base at x=14)
	ground.set_cell(Vector2i(14, 1), 0, Vector2i(4, 0))
	ground.set_cell(Vector2i(14, 2), 0, Vector2i(3, 0))
	ground.set_cell(Vector2i(14, 3), 0, Vector2i(3, 0))
	ground.set_cell(Vector2i(14, 4), 0, Vector2i(3, 0))

	# Metro portal return pad on west side
	props.set_cell(Vector2i(3, 10), 0, Vector2i(0, 1))
	props.set_cell(Vector2i(3, 9), 0, Vector2i(3, 1))

	# Startup dual-monitor coding desk on warm wood deck
	props.set_cell(Vector2i(16, 8), 0, Vector2i(1, 1))

	# Cozy rooftop planters
	for px: int in [8, 12, 20, 24]:
		props.set_cell(Vector2i(px, 6), 0, Vector2i(2, 1))


func _build_lighting_and_atmosphere() -> void:
	var dusk := CanvasModulate.new()
	dusk.name = "RooftopModulate"
	dusk.color = Color(0.42, 0.46, 0.70, 1.0)
	add_child(dusk)

	var light_specs: Array[Dictionary] = [
		{"pos": Vector2(232, 36), "color": Color(0.28, 0.96, 1.0), "scale": 1.8, "energy": 1.50},  # Galata spire cyan beacon
		{"pos": Vector2(232, 64), "color": Color(1.0, 0.74, 0.34), "scale": 1.5, "energy": 1.35},  # Galata warm observation deck
		{"pos": Vector2(264, 136), "color": Color(1.0, 0.25, 0.72), "scale": 1.25, "energy": 1.40}, # Dual-monitor pink/cyan glow
		{"pos": Vector2(186, 142), "color": Color(1.0, 0.77, 0.36), "scale": 1.3, "energy": 1.30}, # Wood deck fairy glow near Kaan
		{"pos": Vector2(360, 136), "color": Color(1.0, 0.74, 0.34), "scale": 1.2, "energy": 1.35}, # Cay cart warm glow
		{"pos": Vector2(56, 168), "color": Color(0.37, 0.95, 0.70), "scale": 1.2, "energy": 1.35},  # Metro portal mint beacon
		{"pos": Vector2(392, 112), "color": Color(0.28, 0.96, 1.0), "scale": 1.1, "energy": 1.25}, # Rooftop cat cyan pool
	]

	for spec: Dictionary in light_specs:
		var light := PointLight2D.new()
		light.texture = LIGHT_TEXTURE
		light.position = spec["pos"]
		light.color = spec["color"]
		light.texture_scale = float(spec["scale"])
		light.energy = float(spec["energy"])
		add_child(light)
		neon_lights.append(light)

	var breeze := CPUParticles2D.new()
	breeze.name = "RooftopSparkles"
	breeze.position = Vector2(240, -10)
	breeze.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	breeze.emission_rect_extents = Vector2(250, 4)
	breeze.direction = Vector2(-0.14, 1.0)
	breeze.spread = 4.0
	breeze.gravity = Vector2(0, 0)
	breeze.initial_velocity_min = 95.0
	breeze.initial_velocity_max = 135.0
	breeze.lifetime = 2.2
	breeze.amount = 36
	breeze.color = Color(1.0, 0.55, 0.85, 0.24)
	breeze.scale_amount_min = 1.0
	breeze.scale_amount_max = 1.5
	add_child(breeze)


func _build_neon_signage() -> void:
	_add_neon_sign(Vector2(114, 52), "GALATA // STUDIO", Color(0.28, 0.96, 1.0))
	_add_neon_sign(Vector2(292, 52), "NIGHT ROOF", Color(1.0, 0.30, 0.70))
	_add_neon_sign(Vector2(16, 112), "METRO -> PIER", Color(0.37, 0.95, 0.70))


func _add_neon_sign(pos: Vector2, text_value: String, glow: Color) -> void:
	var panel := PanelContainer.new()
	panel.position = pos
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.14, 0.92)
	style.border_color = glow
	style.set_border_width_all(1)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	panel.add_theme_stylebox_override("panel", style)

	var lbl := Label.new()
	lbl.text = text_value
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", glow)
	panel.add_child(lbl)
	add_child(panel)


func _spawn_world_entities() -> void:
	# 1. Startup Founder Kaan (Networking NPC offering Galata Skyline photo quest)
	var kaan := _make_interactable(
		"FounderKaan",
		Vector2(196, 136),
		KAAN_TEXTURE,
		"[E] Network with Kaan"
	)
	kaan.set("kind", 1) # NETWORKING_NPC
	kaan.set("npc_name", "Kaan (Galata Studio)")
	kaan.set("portrait_path", "res://assets/textures/portrait_kaan.png")
	kaan.set("quest_to_offer", SKYLINE_QUEST)
	kaan.set("dialogue_lines", PackedStringArray([
		"Welcome up to the Galata terrace! Best view over the Golden Horn.",
		"We are pitching tomorrow and need a crisp neon photo of the Galata Tower spire.",
		"Press [C], frame the glowing tower above the railing, and hit [SPACE] for $450!"
	]))
	kaan.set_meta("npc_id", "kaan")
	kaan.set_meta("subject_tag", &"kaan_founder")
	kaan.set_meta("subject_id", "kaan_founder")
	kaan.set_meta("subject_label", "Kaan at Galata")
	kaan.set_meta("photo_tags", ["portrait", "editorial"])
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(kaan, {
			"subject_id": "kaan_founder",
			"subject_label": "Kaan at Galata",
			"subject_tag": &"kaan_founder",
			"photo_tags": ["portrait", "editorial"],
		})

	# 2. Startup Dual-Monitor Coding Desk (triggers Coding Mini-Game!)
	var desk := _make_interactable(
		"StartupCodingDesk",
		Vector2(264, 136),
		null,
		"[E] Code Startup MVP (+$320+)"
	)
	desk.set("kind", 0) # ACTIVITY_STATION
	desk.set("activity", MVP_GIG)

	# 3. Turkish Cay & Espresso Cart (Energy Refill)
	var cay_cart := _make_interactable(
		"RooftopCayCart",
		Vector2(360, 144),
		CAY_CART_TEXTURE,
		"[E] Drink Hot Cay (+35 Energy)"
	)
	cay_cart.set("kind", 2) # ENERGY_REFILL

	# 4. Metro / Tram Portal back to Karakoy Pier
	var portal := _make_interactable(
		"MetroToKarakoy",
		Vector2(56, 168),
		null,
		"[E] Metro to Karakoy Pier"
	)
	portal.set("kind", 3) # ZONE_PORTAL
	portal.set("target_scene_path", "res://scenes/main.tscn")
	portal.set("target_spawn_pos", Vector2(392, 128))

	# 5. Galata Tower photo subject marker on the skyline
	var tower_marker := Node2D.new()
	tower_marker.name = "GalataTowerSubject"
	tower_marker.position = Vector2(236, 48)
	tower_marker.set_meta("subject_tag", &"galata_tower")
	tower_marker.set_meta("subject_id", "galata_tower")
	tower_marker.set_meta("subject_label", "Galata Tower Spire")
	tower_marker.set_meta("photo_tags", ["landscape", "street"])
	add_child(tower_marker)
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(tower_marker, {
			"subject_id": "galata_tower",
			"subject_label": "Galata Tower Spire",
			"subject_tag": &"galata_tower",
			"photo_tags": ["landscape", "street"],
		})

	# 6. Tuxedo Rooftop Cat photo subject
	var cat := Node2D.new()
	cat.name = "RooftopTuxedoCat"
	cat.position = Vector2(392, 118)
	cat.set_meta("subject_tag", &"rooftop_cat")
	cat.set_meta("subject_id", "rooftop_cat")
	cat.set_meta("subject_label", "Rooftop Tuxedo Cat")
	cat.set_meta("photo_tags", ["cozy"])
	var cat_sprite := Sprite2D.new()
	cat_sprite.texture = TUXEDO_CAT_TEXTURE
	cat.add_child(cat_sprite)
	add_child(cat)
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(cat, {
			"subject_id": "rooftop_cat",
			"subject_label": "Rooftop Tuxedo Cat",
			"subject_tag": &"rooftop_cat",
			"photo_tags": ["cozy"],
		})

	# 7. Night Roof Stage vibe photo subject marker
	var stage_marker := Node2D.new()
	stage_marker.name = "NightRoofStage"
	stage_marker.position = Vector2(316, 62)
	stage_marker.set_meta("subject_tag", &"roof_night_stage")
	stage_marker.set_meta("subject_id", "roof_night_stage")
	stage_marker.set_meta("subject_label", "Night Roof Vibe")
	stage_marker.set_meta("photo_tags", ["event", "street"])
	add_child(stage_marker)
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(stage_marker, {
			"subject_id": "roof_night_stage",
			"subject_label": "Night Roof Vibe",
			"subject_tag": &"roof_night_stage",
			"photo_tags": ["event", "street"],
		})


func _make_interactable(node_name: String, pos: Vector2, tex: Texture2D, prompt: String) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	node.position = pos
	node.set_script(INTERACTABLE_SCRIPT)
	node.set("prompt_label", prompt)

	if tex != null:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		node.add_child(sprite)

	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	shape.shape = circle
	area.add_child(shape)
	node.add_child(area)

	add_child(node)
	return node
