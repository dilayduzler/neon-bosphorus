extends Node2D
## Reusable Modular Paper-Doll Character (v3 HD — 96x128 frames, 384x512 4x4 sheets).
## Columns: 0=down, 1=left, 2=right, 3=up
## Rows:    0=idle, 1=walk_a, 2=walk_b, 3=walk_c
## True 2-layer runtime iris color tinting:
##   - eyes_base (z=21): un-tinted dark lashes, white sclera & specular shine
##   - eyes_iris (z=22): greyscale iris mask tinted by eye_color hex
## Direction-aware z-order: hair_back shifts from z=10 to z=65 on UP/back view.

## Runtime loads ONLY from sprites/new/ (canonical v4 true 4-dir assets).
## Older un-regenerated items are archived in sprites/legacy_ref/ (.gdignore)
## for reference when generating future AI 3-view sheets — never mix them here.
const BASE_SPRITE_DIR: String = "res://assets/paper_doll/sprites/new/"

const SLOT_FOLDER: Dictionary = {
	"hair_back": "hair_back",
	"body": "bodies",
	"eyes_base": "eyes_base",
	"eyes_iris": "eyes_iris",
	"mouth": "mouths",
	"footwear": "footwear",
	"bottom": "bottoms",
	"top": "tops",
	"gloves": "gloves",
	"accessory_body": "accessories",
	"hair_front": "hair_front",
	"headwear": "headwear",
}

const SLOT_Z: Dictionary = {
	"hair_back": 10,
	"body": 20,
	"eyes_base": 21,
	"eyes_iris": 22,
	"mouth": 23,
	"footwear": 30,
	"bottom": 40,
	"top": 50,
	"gloves": 55,
	"accessory_body": 60,
	"hair_front": 70,
	"headwear": 80,
}

const WALK_ROWS: Array[int] = [1, 2, 3, 2]

const ITEM_ICON_PATHS: Dictionary = {
	"simit": "res://assets/ui/items/item_simit.png",
	"cay_cup": "res://assets/ui/items/item_cay_cup.png",
	"midnight_ramen": "res://assets/ui/items/item_midnight_ramen.png",
	"film_roll": "res://assets/ui/items/item_film_roll.png",
	"mochi_treat": "res://assets/ui/items/item_mochi_treat.png",
	"usb_drive": "res://assets/ui/items/item_usb_drive.png",
}

@export var show_held_item: bool = true

var layers: Dictionary = {}
var held_item_sprite: Sprite2D = null
var _held_tex_cache: Dictionary = {}
var _held_bounce_tween: Tween = null
var current_dir: int = 0 # 0=down, 1=left, 2=right, 3=up
var current_row: int = 0
var _walk_timer: float = 0.0
var _walk_step: int = 0
var _eye_color: Color = Color("#FF1E8E")
var _built: bool = false


func _ready() -> void:
	_ensure_layers()
	if is_inside_tree() and has_node("/root/EventBus"):
		EventBus.appearance_changed.connect(_on_appearance_changed)
		if not EventBus.hotbar_slot_changed.is_connected(_on_hotbar_slot_changed):
			EventBus.hotbar_slot_changed.connect(_on_hotbar_slot_changed)
		if not EventBus.inventory_changed.is_connected(refresh_held_item):
			EventBus.inventory_changed.connect(refresh_held_item)
	if is_inside_tree() and has_node("/root/GameState"):
		apply_appearance(GameState.appearance)
		refresh_held_item()


func _ensure_layers() -> void:
	if _built:
		return
	_built = true
	for slot_name: String in SLOT_Z.keys():
		var sp := Sprite2D.new()
		sp.name = "Layer_" + slot_name
		sp.centered = true
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Anchor feet near (48, 120) inside 96x128 frame -> offset y = -56 centers soles at local (0, 0)
		sp.offset = Vector2(0, -56)
		sp.z_index = int(SLOT_Z[slot_name])
		add_child(sp)
		layers[slot_name] = sp

	held_item_sprite = Sprite2D.new()
	held_item_sprite.name = "HeldItemSprite"
	held_item_sprite.centered = true
	held_item_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	held_item_sprite.scale = Vector2(0.85, 0.85)
	held_item_sprite.z_index = 85
	held_item_sprite.position = Vector2(14.0, -34.0)
	add_child(held_item_sprite)


func _on_appearance_changed(new_appearance: Dictionary) -> void:
	apply_appearance(new_appearance)


func _on_hotbar_slot_changed(_slot_index: int) -> void:
	refresh_held_item()


func refresh_held_item() -> void:
	_ensure_layers()
	if held_item_sprite == null:
		return
	if not show_held_item:
		held_item_sprite.texture = null
		held_item_sprite.visible = false
		return
	if not is_inside_tree() or not has_node("/root/GameState"):
		held_item_sprite.texture = null
		held_item_sprite.visible = false
		return
	var held: Dictionary = GameState.get_held_item()
	var item_id: String = String(held.get("id", ""))
	if item_id.is_empty() or not ITEM_ICON_PATHS.has(item_id):
		held_item_sprite.texture = null
		held_item_sprite.visible = false
		return
	var tex: Texture2D = _held_tex_cache.get(item_id, null) as Texture2D
	if tex == null:
		var path: String = String(ITEM_ICON_PATHS[item_id])
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
			_held_tex_cache[item_id] = tex
	held_item_sprite.texture = tex
	held_item_sprite.visible = (tex != null)
	_update_held_item_transform()


func play_use_bounce() -> void:
	if not show_held_item or held_item_sprite == null or not is_inside_tree():
		return
	if _held_bounce_tween != null and _held_bounce_tween.is_valid():
		_held_bounce_tween.kill()
	_held_bounce_tween = create_tween()
	_held_bounce_tween.set_parallel(true)
	_held_bounce_tween.tween_property(held_item_sprite, "scale", Vector2(1.18, 1.18), 0.08)
	_held_bounce_tween.tween_property(held_item_sprite, "offset:y", -7.0, 0.08)
	_held_bounce_tween.chain().set_parallel(true)
	_held_bounce_tween.tween_property(held_item_sprite, "scale", Vector2(0.85, 0.85), 0.12)
	_held_bounce_tween.tween_property(held_item_sprite, "offset:y", 0.0, 0.12)


func apply_appearance(app: Dictionary) -> void:
	_ensure_layers()
	_equip_item("body", String(app.get("body", "body_female_neckless_slim")))

	var eyes_id: String = String(app.get("eyes", "eyes_round_anime"))
	_eye_color = Color(String(app.get("eye_color", "#FF1E8E")))
	_equip_eyes(eyes_id, _eye_color)

	_equip_item("mouth", String(app.get("mouth", "mouth_neutral")))

	var hair_id: String = String(app.get("hair", "hair_streaked_braids"))
	_equip_item("hair_back", hair_id)
	_equip_item("hair_front", hair_id)

	_equip_item("footwear", String(app.get("footwear", "")))
	_equip_item("bottom", String(app.get("bottom", "")))
	_equip_item("top", String(app.get("top", "")))
	_equip_item("gloves", String(app.get("gloves", "")))
	_equip_item("accessory_body", String(app.get("accessory_body", "")))
	_equip_item("headwear", String(app.get("headwear", "")))

	_apply_frame_and_z()


func _equip_eyes(eyes_id: String, color: Color) -> void:
	var base_sp: Sprite2D = layers.get("eyes_base", null) as Sprite2D
	var iris_sp: Sprite2D = layers.get("eyes_iris", null) as Sprite2D
	if base_sp == null or iris_sp == null:
		return
	if eyes_id.is_empty():
		base_sp.texture = null
		iris_sp.texture = null
		return

	var base_path: String = BASE_SPRITE_DIR + "eyes_base/" + eyes_id + "_tintmask.png"
	var iris_path: String = BASE_SPRITE_DIR + "eyes_iris/" + eyes_id + "_tintmask.png"
	if ResourceLoader.exists(base_path) and ResourceLoader.exists(iris_path):
		base_sp.texture = load(base_path) as Texture2D
		base_sp.hframes = 4
		base_sp.vframes = 4
		base_sp.modulate = Color.WHITE

		iris_sp.texture = load(iris_path) as Texture2D
		iris_sp.hframes = 4
		iris_sp.vframes = 4
		iris_sp.modulate = color
		return

	# Fallback for non-tintmask preset eye PNGs (un-tinted)
	var plain_path: String = BASE_SPRITE_DIR + "eyes/" + eyes_id + ".png"
	if ResourceLoader.exists(plain_path):
		base_sp.texture = load(plain_path) as Texture2D
		base_sp.hframes = 4
		base_sp.vframes = 4
		base_sp.modulate = Color.WHITE
		iris_sp.texture = null
	else:
		base_sp.texture = null
		iris_sp.texture = null


func _equip_item(slot: String, item_id: String) -> void:
	var sp: Sprite2D = layers.get(slot, null) as Sprite2D
	if sp == null:
		return
	if item_id.is_empty():
		sp.texture = null
		return
	var folder: String = String(SLOT_FOLDER.get(slot, ""))
	if folder.is_empty():
		return
	var path: String = BASE_SPRITE_DIR + folder + "/" + item_id + ".png"
	if not ResourceLoader.exists(path):
		sp.texture = null
		return
	var tex: Texture2D = load(path) as Texture2D
	sp.texture = tex
	sp.hframes = 4
	sp.vframes = 4


func set_facing_direction(dir_index: int) -> void:
	var clamped: int = clampi(dir_index, 0, 3)
	if clamped == current_dir:
		return
	current_dir = clamped
	_apply_frame_and_z()


func set_walking(moving: bool, delta: float) -> void:
	if not moving:
		_walk_timer = 0.0
		_walk_step = 0
		if current_row != 0:
			current_row = 0
			_apply_frame_and_z()
		return
	_walk_timer += delta
	if _walk_timer >= 0.14:
		_walk_timer = 0.0
		_walk_step = (_walk_step + 1) % WALK_ROWS.size()
		current_row = WALK_ROWS[_walk_step]
		_apply_frame_and_z()


func _update_held_item_transform() -> void:
	if held_item_sprite == null:
		return
	if not show_held_item:
		held_item_sprite.visible = false
		return
	var base_pos: Vector2 = Vector2(14.0, -34.0)
	var target_z: int = 85
	match current_dir:
		0: # DOWN
			base_pos = Vector2(14.0, -34.0)
			target_z = 85
		1: # LEFT
			base_pos = Vector2(-15.0, -34.0)
			target_z = 85
		2: # RIGHT
			base_pos = Vector2(15.0, -34.0)
			target_z = 85
		3: # UP
			base_pos = Vector2(12.0, -36.0)
			target_z = 5
	var bob_y: float = 0.0
	if current_row == 1 or current_row == 3:
		bob_y = -1.5
	elif current_row == 2:
		bob_y = 0.5
	held_item_sprite.position = base_pos + Vector2(0.0, bob_y)
	held_item_sprite.z_index = target_z


func _apply_frame_and_z() -> void:
	var is_back: bool = (current_dir == 3)
	for slot_name: String in layers.keys():
		var sp: Sprite2D = layers[slot_name] as Sprite2D
		if sp == null:
			continue
		if sp.texture != null:
			sp.frame_coords = Vector2i(current_dir, current_row)
		if slot_name == "eyes_base" or slot_name == "eyes_iris" or slot_name == "mouth":
			sp.visible = not is_back
		elif slot_name == "hair_back":
			sp.z_index = 65 if is_back else 10
	if held_item_sprite != null:
		if not show_held_item:
			held_item_sprite.visible = false
			return
		held_item_sprite.visible = (held_item_sprite.texture != null)
	_update_held_item_transform()
