extends Node2D
## Reusable Modular Paper-Doll Character (v3 — 32x44 frames, 128x176 4x4 sheets).
## Columns: 0=down, 1=left, 2=right, 3=up
## Rows:    0=idle, 1=walk_a, 2=walk_b, 3=walk_c
## Supports runtime iris color tinting (*_tintmask.png) and direction-aware z-order
## (hair_back shifts from z=10 to z=65 on UP/back view).

const BASE_SPRITE_DIR: String = "res://assets/paper_doll/sprites/"

const SLOT_FOLDER: Dictionary = {
	"hair_back": "hair_back",
	"body": "bodies",
	"eyes": "eyes",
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
	"eyes": 21,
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

var layers: Dictionary = {}
var current_dir: int = 0 # 0=down, 1=left, 2=right, 3=up
var current_row: int = 0
var _walk_timer: float = 0.0
var _walk_step: int = 0
var _eye_is_tintmask: bool = false
var _eye_color: Color = Color("#FF1E8E")
var _built: bool = false


func _ready() -> void:
	_ensure_layers()
	if is_inside_tree() and has_node("/root/EventBus"):
		EventBus.appearance_changed.connect(_on_appearance_changed)
	if is_inside_tree() and has_node("/root/GameState"):
		apply_appearance(GameState.appearance)


func _ensure_layers() -> void:
	if _built:
		return
	_built = true
	for slot_name: String in SLOT_Z.keys():
		var sp := Sprite2D.new()
		sp.name = "Layer_" + slot_name
		sp.centered = true
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Anchor feet near (16, 41) inside 32x44 frame: offset y = -19 centers feet at local (0, 0)
		sp.offset = Vector2(0, -19)
		sp.z_index = int(SLOT_Z[slot_name])
		add_child(sp)
		layers[slot_name] = sp


func _on_appearance_changed(new_appearance: Dictionary) -> void:
	apply_appearance(new_appearance)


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
	var sp: Sprite2D = layers.get("eyes", null) as Sprite2D
	if sp == null:
		return
	if eyes_id.is_empty():
		sp.texture = null
		return
	# Prefer *_tintmask.png when present so runtime eye_color hex tinting works
	var mask_path: String = BASE_SPRITE_DIR + "eyes/" + eyes_id + "_tintmask.png"
	var plain_path: String = BASE_SPRITE_DIR + "eyes/" + eyes_id + ".png"
	var path: String = ""
	if ResourceLoader.exists(mask_path):
		path = mask_path
		_eye_is_tintmask = true
	elif ResourceLoader.exists(plain_path):
		path = plain_path
		_eye_is_tintmask = false

	if path.is_empty():
		sp.texture = null
		return
	var tex: Texture2D = load(path) as Texture2D
	sp.texture = tex
	sp.hframes = 4
	sp.vframes = 4
	sp.modulate = color if _eye_is_tintmask else Color.WHITE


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


func _apply_frame_and_z() -> void:
	var is_back: bool = (current_dir == 3)
	for slot_name: String in layers.keys():
		var sp: Sprite2D = layers[slot_name] as Sprite2D
		if sp == null:
			continue
		if sp.texture != null:
			sp.frame_coords = Vector2i(current_dir, current_row)
		if slot_name == "eyes" or slot_name == "mouth":
			sp.visible = not is_back
		elif slot_name == "hair_back":
			sp.z_index = 65 if is_back else 10
