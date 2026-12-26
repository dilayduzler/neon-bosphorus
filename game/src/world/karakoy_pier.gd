extends Node2D
## Starter playable vertical-slice zone: Karakoy Neon Waterfront (Neo-Istanbul x Tokyo Lights).
## Builds a 16x16 TileMapLayer with Bosphorus water, cobbled street, glowing CAY & CODE cafe,
## wooden ferry pier, Tokyo-style PointLight2D neon pools, rain shimmer, Istanbul street cat,
## coding laptop station, and Barista Deniz NPC.

const TILE_SIZE: int = 16
const MAP_W: int = 30
const MAP_H: int = 17

const TILESET_TEXTURE: Texture2D = preload("res://assets/textures/neo_istanbul_tiles.png")
const LIGHT_TEXTURE: Texture2D = preload("res://assets/textures/light_radial.png")
const CAT_TEXTURE: Texture2D = preload("res://assets/textures/istanbul_cat.png")
const BARISTA_TEXTURE: Texture2D = preload("res://assets/textures/barista_npc.png")
const CAY_CART_TEXTURE: Texture2D = preload("res://assets/textures/cay_cart.png")
const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")
const CODING_GIG: ActivityRes = preload("res://data/activities/freelance_sprint.tres")
const CAT_QUEST: QuestRes = preload("res://data/quests/ferry_cat_photo.tres")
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
		light.energy = 1.25 + 0.14 * sin(time_elapsed * (2.2 + float(i) * 0.7))


func _build_tilemap() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set.add_physics_layer()

	var atlas := TileSetAtlasSource.new()
	atlas.texture = TILESET_TEXTURE
	atlas.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)

	for y: int in range(2):
		for x: int in range(6):
			atlas.create_tile(Vector2i(x, y))

	tile_set.add_source(atlas, 0)

	# Add solid collision to café brick walls & windows
	for wall_coord: Vector2i in [Vector2i(4, 0), Vector2i(5, 0)]:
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
			if y <= 3:
				# Neo-Istanbul historic brick & warm café façade along north side
				var is_window: bool = (y == 2 and x in [4, 5, 7, 8, 17, 18, 21, 22])
				ground.set_cell(Vector2i(x, y), 0, Vector2i(5, 0) if is_window else Vector2i(4, 0))
			elif y <= 10:
				# Rain-wet Karaköy cobblestone street
				ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
			elif y == 11:
				# Stone Bosphorus waterfront quay edge
				ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 0))
			else:
				# Deep twilight Bosphorus water
				ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))

	# Wooden ferry pier jutting out over the Bosphorus (x = 18..22, y = 11..15)
	for y: int in range(11, 16):
		for x: int in range(18, 23):
			ground.set_cell(Vector2i(x, y), 0, Vector2i(2, 0))

	# Neon signage panels & Turkish streetlamps & outdoor coding desk
	for sx: int in [6, 19, 20]:
		props.set_cell(Vector2i(sx, 1), 0, Vector2i(1, 1))
	for lx: int in [3, 11, 16, 25]:
		props.set_cell(Vector2i(lx, 4), 0, Vector2i(3, 1))
	props.set_cell(Vector2i(13, 5), 0, Vector2i(2, 1))  # Outdoor café laptop desk


func _build_lighting_and_atmosphere() -> void:
	# Twilight cyberpunk dusk tint so PointLight2D neon pools truly shine
	var dusk := CanvasModulate.new()
	dusk.name = "TwilightModulate"
	dusk.color = Color(0.46, 0.50, 0.72, 1.0)
	add_child(dusk)

	# Warm Turkish amber lamps + Tokyo cyan/magenta neon pools
	var light_specs: Array[Dictionary] = [
		{"pos": Vector2(104, 40), "color": Color(0.28, 0.96, 1.0), "scale": 1.6, "energy": 1.45},  # CAY & CODE cyan sign
		{"pos": Vector2(312, 42), "color": Color(1.0, 0.25, 0.72), "scale": 1.7, "energy": 1.50},  # Neon Kadikoy ferry magenta sign
		{"pos": Vector2(56, 72), "color": Color(1.0, 0.74, 0.34), "scale": 1.25, "energy": 1.35},  # Turkish amber streetlamp
		{"pos": Vector2(184, 72), "color": Color(1.0, 0.74, 0.34), "scale": 1.25, "energy": 1.35}, # Streetlamp near coding desk
		{"pos": Vector2(264, 72), "color": Color(1.0, 0.74, 0.34), "scale": 1.25, "energy": 1.35}, # Streetlamp near pier
		{"pos": Vector2(408, 72), "color": Color(0.35, 0.95, 0.72), "scale": 1.3, "energy": 1.25}, # Mint neon alley accent
		{"pos": Vector2(328, 224), "color": Color(0.28, 0.96, 1.0), "scale": 1.4, "energy": 1.20}, # Ferry pier cyan beacon
		{"pos": Vector2(216, 88), "color": Color(0.37, 0.95, 0.70), "scale": 0.95, "energy": 1.10}, # Laptop screen glow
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

	# Subtle Tokyo/Istanbul neon rain drizzle
	var rain := CPUParticles2D.new()
	rain.name = "NeonRain"
	rain.position = Vector2(240, -10)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(250, 4)
	rain.direction = Vector2(-0.18, 1.0)
	rain.spread = 3.0
	rain.gravity = Vector2(0, 0)
	rain.initial_velocity_min = 120.0
	rain.initial_velocity_max = 165.0
	rain.lifetime = 2.0
	rain.amount = 48
	rain.color = Color(0.55, 0.92, 1.0, 0.28)
	rain.scale_amount_min = 1.0
	rain.scale_amount_max = 1.5
	add_child(rain)


func _build_neon_signage() -> void:
	_add_neon_sign(Vector2(68, 44), "CAY & CODE", Color(0.28, 0.96, 1.0))
	_add_neon_sign(Vector2(266, 44), "VAPUR // NEON", Color(1.0, 0.30, 0.70))
	_add_neon_sign(Vector2(304, 178), "PIER 07", Color(1.0, 0.77, 0.36))
	_add_neon_sign(Vector2(378, 92), "METRO -> GALATA", Color(0.37, 0.95, 0.70))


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
	# 1. Barista Deniz (Networking NPC giving first photography side quest)
	var deniz := _make_interactable(
		"BaristaDeniz",
		Vector2(104, 86),
		BARISTA_TEXTURE,
		"[E] Network with Deniz"
	)
	deniz.set("kind", 1) # NETWORKING_NPC
	deniz.set("npc_name", "Deniz (Cay & Code Cafe)")
	deniz.set("quest_to_offer", CAT_QUEST)
	deniz.set("dialogue_lines", PackedStringArray([
		"Hos geldin! Late night in Karakoy, neon reflecting off the Bosphorus...",
		"An indie magazine editor just stopped by looking for a crisp shot of our orange tabby on Pier 07.",
		"Press [C] to pull up your camera and [SPACE] to snap the cat! Pays $300 toward your $1M goal."
	]))
	deniz.set_meta("npc_id", "barista")
	deniz.set_meta("subject_tag", &"deniz_barista")
	deniz.set_meta("subject_id", "deniz_barista")
	deniz.set_meta("subject_label", "Barista Deniz")
	deniz.set_meta("photo_tags", ["portrait", "street"])
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(deniz, {
			"subject_id": "deniz_barista",
			"subject_label": "Barista Deniz",
			"subject_tag": &"deniz_barista",
			"photo_tags": ["portrait", "street"],
		})

	# 2. Freelance Coding Desk (Real-time cozy coding gig station)
	var desk := _make_interactable(
		"CodingStation",
		Vector2(216, 88),
		null,
		"[E] Code Sprint (+$180+)"
	)
	desk.set("kind", 0) # ACTIVITY_STATION
	desk.set("activity", CODING_GIG)

	# 3. Turkish Cay Cart (Energy Refill)
	var cay_cart := _make_interactable(
		"KarakoyCayCart",
		Vector2(304, 90),
		CAY_CART_TEXTURE,
		"[E] Drink Hot Cay (+35 Energy)"
	)
	cay_cart.set("kind", 2) # ENERGY_REFILL

	# 4. Metro / Tram Portal to Galata Neon Rooftop
	var metro := _make_interactable(
		"MetroToGalata",
		Vector2(422, 128),
		null,
		"[E] Take Metro to Galata Rooftop"
	)
	metro.set("kind", 3) # ZONE_PORTAL
	metro.set("target_scene_path", "res://scenes/galata_rooftop.tscn")
	metro.set("target_spawn_pos", Vector2(96, 168))

	# 4b. Visual neon pad for Metro portal
	var pad := ColorRect.new()
	pad.position = Vector2(414, 120)
	pad.size = Vector2(16, 16)
	pad.color = Color(0.37, 0.95, 0.70, 0.35)
	pad.z_index = -4
	add_child(pad)

	var portal_border := ReferenceRect.new()
	portal_border.position = Vector2(414, 120)
	portal_border.size = Vector2(16, 16)
	portal_border.border_color = Color(0.28, 0.96, 1.0, 0.95)
	portal_border.border_width = 1.0
	portal_border.editor_only = false
	add_child(portal_border)

	# 5. Iconic Istanbul Orange Tabby Cat on the Neon Ferry Pier (Photo Subject!)
	var cat := Node2D.new()
	cat.name = "IstanbulCat"
	cat.position = Vector2(328, 224)
	cat.set_meta("subject_tag", &"istanbul_cat")
	cat.set_meta("subject_id", "pier_cat")
	cat.set_meta("subject_label", "Pier 07 Tabby")
	cat.set_meta("photo_tags", ["cozy", "street"])
	var cat_sprite := Sprite2D.new()
	cat_sprite.texture = CAT_TEXTURE
	cat.add_child(cat_sprite)
	add_child(cat)
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(cat, {
			"subject_id": "pier_cat",
			"subject_label": "Pier 07 Tabby",
			"subject_tag": &"istanbul_cat",
			"photo_tags": ["cozy", "street"],
		})

	# 6. Karaköy Neon Sign photo subject marker
	var neon_marker := Node2D.new()
	neon_marker.name = "PierNeonSign"
	neon_marker.position = Vector2(290, 52)
	neon_marker.set_meta("subject_tag", &"pier_neon")
	neon_marker.set_meta("subject_id", "pier_neon")
	neon_marker.set_meta("subject_label", "Karaköy Neon Sign")
	neon_marker.set_meta("photo_tags", ["street", "landscape"])
	add_child(neon_marker)
	if photography_system != null and photography_system.has_method("register_subject"):
		photography_system.register_subject(neon_marker, {
			"subject_id": "pier_neon",
			"subject_label": "Karaköy Neon Sign",
			"subject_tag": &"pier_neon",
			"photo_tags": ["street", "landscape"],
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
