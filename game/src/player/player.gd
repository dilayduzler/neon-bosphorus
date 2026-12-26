extends CharacterBody2D
## Smooth 8-direction top-down controller with MOTION_MODE_FLOATING,
## sole-anchored Y-sorting, InputMode isolation (incl. BUILD/Arrange Room mode),
## modular v4 PaperDoll 4-direction walk animation, and Stardew-style facing-tile interaction.

@export var move_speed: float = 128.0

var nearby_interactables: Array[Node] = []
var facing_dir_vec: Vector2i = Vector2i(0, 1) ## Default facing down (0=down,1=left,2=right,3=up)
var tile_handler: Node = null ## Optional room controller exposing facing-tile prompts & [E] actions

@onready var paper_doll: Node2D = $PaperDoll
@onready var interact_area: Area2D = $InteractArea
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/PromptLabel


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4 # Layer 3 = player
	collision_mask = 1 | 2 | 8 # Collide with walls (1), solid furniture (2), and NPCs/Mochi (8)
	interact_area.area_entered.connect(_on_area_entered)
	interact_area.area_exited.connect(_on_area_exited)
	EventBus.input_mode_changed.connect(_on_input_mode_changed)
	prompt_panel.visible = false


func get_current_cell(tile_size: int = 32) -> Vector2i:
	return Vector2i(int(floor(global_position.x / float(tile_size))), int(floor((global_position.y - 4.0) / float(tile_size))))


func get_facing_tile(tile_size: int = 32) -> Vector2i:
	return get_current_cell(tile_size) + facing_dir_vec


func _physics_process(delta: float) -> void:
	var mode: int = GameState.input_mode
	var can_move: bool = (
		mode == GameState.InputMode.EXPLORE
		or mode == GameState.InputMode.CAMERA
		or mode == GameState.InputMode.BUILD
	)
	if not can_move:
		velocity = Vector2.ZERO
		if paper_doll != null:
			paper_doll.call("set_walking", false, delta)
		prompt_panel.visible = false
		return

	var direction: Vector2 = Vector2.ZERO
	if mode == GameState.InputMode.CAMERA:
		var ix: float = 0.0
		var iy: float = 0.0
		if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_A):
			ix -= 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_D):
			ix += 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_W):
			iy -= 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_S):
			iy += 1.0
		direction = Vector2(ix, iy)
		if direction.length_squared() > 1.0:
			direction = direction.normalized()
	else:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed_mult: float = 0.5 if mode == GameState.InputMode.CAMERA else (0.9 if mode == GameState.InputMode.BUILD else 1.0)
	velocity = direction * move_speed * speed_mult
	move_and_slide()

	if direction.length() > 0.05:
		var dir_idx: int = 0
		if absf(direction.x) > absf(direction.y):
			dir_idx = 2 if direction.x > 0.0 else 1 # right=2, left=1
			facing_dir_vec = Vector2i(1, 0) if direction.x > 0.0 else Vector2i(-1, 0)
		else:
			dir_idx = 0 if direction.y > 0.0 else 3 # down=0, up=3
			facing_dir_vec = Vector2i(0, 1) if direction.y > 0.0 else Vector2i(0, -1)
		if paper_doll != null:
			paper_doll.call("set_facing_direction", dir_idx)
			paper_doll.call("set_walking", true, delta)
	elif paper_doll != null:
		paper_doll.call("set_walking", false, delta)

	_update_prompt()


func _unhandled_input(event: InputEvent) -> void:
	var mode: int = GameState.input_mode
	if event.is_action_pressed("camera_toggle"):
		if mode == GameState.InputMode.EXPLORE:
			EventBus.camera_mode_toggled.emit(true)
			get_viewport().set_input_as_handled()
		elif mode == GameState.InputMode.CAMERA:
			EventBus.camera_mode_toggled.emit(false)
			get_viewport().set_input_as_handled()
		return

	if mode == GameState.InputMode.EXPLORE:
		for i: int in range(8):
			if event.is_action_pressed("hotbar_%d" % (i + 1)):
				GameState.select_hotbar_slot(i)
				get_viewport().set_input_as_handled()
				return
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				GameState.cycle_hotbar_slot(-1)
				get_viewport().set_input_as_handled()
				return
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				GameState.cycle_hotbar_slot(1)
				get_viewport().set_input_as_handled()
				return
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_try_use_held_item()
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed("use_held_item"):
			_try_use_held_item()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("interact") and mode == GameState.InputMode.EXPLORE:
		if tile_handler != null and tile_handler.has_method("try_facing_interact"):
			if bool(tile_handler.call("try_facing_interact", get_facing_tile(), get_current_cell())):
				get_viewport().set_input_as_handled()
				return
		var target: Node = _get_nearest_interactable()
		if target != null and target.has_method("interact"):
			target.interact(self)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_save") and mode == GameState.InputMode.EXPLORE:
		GameState.save_game()
		get_viewport().set_input_as_handled()


func _get_nearby_npc_id() -> String:
	if tile_handler != null and tile_handler.has_method("get_facing_npc_id"):
		var tid: String = String(tile_handler.call("get_facing_npc_id", get_facing_tile(), get_current_cell()))
		if not tid.is_empty():
			return tid
	var best_id: String = ""
	var best_dist: float = INF
	for node: Node in nearby_interactables:
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var candidate_id: String = ""
		if node.has_meta("npc_id"):
			candidate_id = String(node.get_meta("npc_id"))
		else:
			var nlow: String = node.name.to_lower()
			if "mochi" in nlow:
				candidate_id = "mochi"
			elif "kaan" in nlow:
				candidate_id = "kaan"
			elif "barista" in nlow or "deniz" in nlow:
				candidate_id = "barista"
		if candidate_id.is_empty():
			continue
		var d: float = global_position.distance_squared_to((node as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best_id = candidate_id
	return best_id


func _try_use_held_item() -> void:
	var npc_id: String = _get_nearby_npc_id()
	var used: bool = GameState.use_held_item(npc_id)
	if used and paper_doll != null and paper_doll.has_method("play_use_bounce"):
		paper_doll.call("play_use_bounce")


func _on_input_mode_changed(_new_mode: int) -> void:
	_update_prompt()


func _on_area_entered(area: Area2D) -> void:
	var owner_node: Node = area.get_parent()
	if owner_node != null and owner_node.has_method("interact") and not nearby_interactables.has(owner_node):
		nearby_interactables.append(owner_node)


func _on_area_exited(area: Area2D) -> void:
	var owner_node: Node = area.get_parent()
	nearby_interactables.erase(owner_node)


func _get_nearest_interactable() -> Node:
	var best: Node = null
	var best_dist: float = INF
	for node: Node in nearby_interactables:
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var d: float = global_position.distance_squared_to((node as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best = node
	return best


func _update_prompt() -> void:
	var mode: int = GameState.input_mode
	if mode == GameState.InputMode.BUILD:
		if tile_handler != null and tile_handler.has_method("get_build_prompt_text"):
			var btxt: String = String(tile_handler.call("get_build_prompt_text"))
			prompt_panel.visible = not btxt.is_empty()
			prompt_label.text = btxt
		else:
			prompt_panel.visible = false
		return

	if mode != GameState.InputMode.EXPLORE:
		prompt_panel.visible = false
		return

	var base_prompt: String = ""
	if tile_handler != null and tile_handler.has_method("get_facing_prompt_text"):
		base_prompt = String(tile_handler.call("get_facing_prompt_text", get_facing_tile(), get_current_cell()))

	if base_prompt.is_empty():
		var target: Node = _get_nearest_interactable()
		if target != null:
			base_prompt = "[E] Interact"
			if target.has_method("get_prompt_text"):
				base_prompt = String(target.get_prompt_text())

	var gift_hint: String = ""
	var held_def: Dictionary = GameState.get_held_item_def()
	if String(held_def.get("kind", "")) == "gift" and not _get_nearby_npc_id().is_empty():
		gift_hint = "[F] Gift %s" % String(held_def.get("name", "Gift"))

	if not base_prompt.is_empty():
		prompt_panel.visible = true
		prompt_label.text = base_prompt + ("  |  " + gift_hint if not gift_hint.is_empty() else "")
	elif not gift_hint.is_empty():
		prompt_panel.visible = true
		prompt_label.text = gift_hint
	else:
		prompt_panel.visible = false
