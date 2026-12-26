extends CharacterBody2D
## Autonomous wandering cat (Mochi) with solid collision + dynamic BFS grid pathfinding.
## Moves across BOTH the main room and kitchen (through the open doorway at rows 4..5),
## avoids all solid furniture dynamically even after the player rearranges them,
## pauses to sit/nap with floating "zZ", and purrs when petted with [E]!

const CAT_TEX: Texture2D = preload("res://assets/sprites_v2/obj_cat_mochi.png")

enum CatState {
	SLEEP,
	IDLE_SIT,
	WANDER,
}

@export var walk_speed: float = 42.0

var room_grid: RefCounted = null
var state: CatState = CatState.IDLE_SIT
var state_timer: float = 2.2
var path_cells: Array[Vector2i] = []
var walk_bob_t: float = 0.0
var rng := RandomNumberGenerator.new()

const HEART_DURATION: float = 1.4

var sprite: Sprite2D
var zzz_label: Label
var heart_label: Label
var _heart_timer: float = 0.0


func _ready() -> void:
	rng.randomize()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	# Layer 4 (8) = npcs_pets; collides with walls (1), furniture (2), and player (4)
	collision_layer = 8
	collision_mask = 1 | 2 | 4

	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(20, 12)
	col.shape = box
	col.position = Vector2(0, -4)
	add_child(col)

	sprite = Sprite2D.new()
	sprite.name = "CatSprite"
	sprite.texture = CAT_TEX
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(0.55, 0.55)
	sprite.offset = Vector2(0, -14)
	add_child(sprite)

	zzz_label = Label.new()
	zzz_label.text = "zZ"
	zzz_label.position = Vector2(6, -28)
	zzz_label.add_theme_font_size_override("font_size", 8)
	zzz_label.add_theme_color_override("font_color", Color(0.58, 0.93, 1.0, 0.9))
	zzz_label.visible = false
	add_child(zzz_label)

	heart_label = Label.new()
	heart_label.text = "♥"
	heart_label.position = Vector2(-4, -30)
	heart_label.add_theme_font_size_override("font_size", 10)
	heart_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.72, 1.0))
	heart_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.10, 0.9))
	heart_label.add_theme_constant_override("shadow_offset_y", 1)
	heart_label.visible = false
	add_child(heart_label)


func setup(grid_manager: RefCounted, start_cell: Vector2i) -> void:
	room_grid = grid_manager
	position = _cell_center(start_cell)
	_enter_state(CatState.IDLE_SIT)


func get_current_cell() -> Vector2i:
	return Vector2i(int(floor(position.x / 32.0)), int(floor(position.y / 32.0)))


func notify_layout_changed() -> void:
	if room_grid == null:
		return
	var cur: Vector2i = get_current_cell()
	# If furniture was somehow placed on Mochi (blocked normally, extra safety), hop to nearest free tile
	if not room_grid.call("is_cell_walkable", cur):
		var free_cell: Vector2i = room_grid.call("get_random_reachable_cell", cur, rng)
		position = _cell_center(free_cell)
	path_cells.clear()
	if state == CatState.WANDER:
		_enter_state(CatState.IDLE_SIT)


func pet() -> void:
	var gained: bool = GameState.pet_mochi()
	if not gained:
		EventBus.toast_requested.emit("Mochi purrs softly and blinks at you.", Color(1.0, 0.68, 0.86))
	_trigger_heart()
	_enter_state(CatState.IDLE_SIT)
	state_timer = 3.5


func _trigger_heart() -> void:
	_heart_timer = HEART_DURATION
	if heart_label != null:
		heart_label.visible = true
		heart_label.position = Vector2(-4.0, -30.0)
		heart_label.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _physics_process(delta: float) -> void:
	if _heart_timer > 0.0:
		_heart_timer = maxf(0.0, _heart_timer - delta)
		if heart_label != null:
			var t: float = 1.0 - (_heart_timer / HEART_DURATION)
			heart_label.position.y = -30.0 - t * 18.0
			heart_label.modulate.a = clampf(_heart_timer / HEART_DURATION, 0.0, 1.0)
			if _heart_timer <= 0.0:
				heart_label.visible = false
	state_timer -= delta
	match state:
		CatState.SLEEP:
			velocity = Vector2.ZERO
			sprite.position.y = sin(Time.get_ticks_msec() * 0.003) * 0.6
			zzz_label.visible = true
			zzz_label.position.y = -28.0 - fmod(Time.get_ticks_msec() * 0.008, 6.0)
			if state_timer <= 0.0:
				_pick_next_behavior()
		CatState.IDLE_SIT:
			velocity = Vector2.ZERO
			sprite.position.y = 0.0
			zzz_label.visible = false
			if state_timer <= 0.0:
				_pick_next_behavior()
		CatState.WANDER:
			zzz_label.visible = false
			_process_wander(delta)


func _process_wander(delta: float) -> void:
	if path_cells.is_empty():
		_enter_state(CatState.IDLE_SIT if rng.randf() < 0.6 else CatState.SLEEP)
		return
	var target_cell: Vector2i = path_cells[0]
	if room_grid != null and not room_grid.call("is_cell_walkable", target_cell):
		path_cells.clear()
		_enter_state(CatState.IDLE_SIT)
		return
	var target_pos: Vector2 = _cell_center(target_cell)
	var diff: Vector2 = target_pos - position
	if diff.length() <= 3.0:
		position = target_pos
		path_cells.pop_front()
		if path_cells.is_empty():
			_enter_state(CatState.IDLE_SIT if rng.randf() < 0.55 else CatState.SLEEP)
		return

	var dir: Vector2 = diff.normalized()
	velocity = dir * walk_speed
	move_and_slide()
	if absf(dir.x) > 0.1:
		sprite.flip_h = (dir.x < 0.0)
	walk_bob_t += delta * 12.0
	sprite.position.y = -absf(sin(walk_bob_t)) * 2.5

	# If player bumps Mochi for long enough, stop cleanly instead of jittering
	if get_slide_collision_count() > 0 and state_timer <= 0.0:
		velocity = Vector2.ZERO
		path_cells.clear()
		_enter_state(CatState.IDLE_SIT)


func _pick_next_behavior() -> void:
	if room_grid == null:
		_enter_state(CatState.IDLE_SIT)
		return
	var roll: float = rng.randf()
	if roll < 0.62:
		var start: Vector2i = get_current_cell()
		var goal: Vector2i = room_grid.call("get_random_reachable_cell", start, rng)
		var new_path: Array = room_grid.call("find_path", start, goal)
		if not new_path.is_empty():
			path_cells.clear()
			for c_var: Variant in new_path:
				path_cells.append(c_var as Vector2i)
			_enter_state(CatState.WANDER)
			return
	if roll < 0.85:
		_enter_state(CatState.SLEEP)
	else:
		_enter_state(CatState.IDLE_SIT)


func _enter_state(next: CatState) -> void:
	state = next
	match next:
		CatState.SLEEP:
			state_timer = rng.randf_range(4.0, 6.5)
		CatState.IDLE_SIT:
			state_timer = rng.randf_range(1.6, 3.6)
		CatState.WANDER:
			state_timer = 10.0


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 32.0 + 16.0, cell.y * 32.0 + 16.0)
