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

	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed_mult: float = 0.6 if mode == GameState.InputMode.CAMERA else (0.9 if mode == GameState.InputMode.BUILD else 1.0)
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
	elif event.is_action_pressed("interact") and mode == GameState.InputMode.EXPLORE:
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

	if tile_handler != null and tile_handler.has_method("get_facing_prompt_text"):
		var ftxt: String = String(tile_handler.call("get_facing_prompt_text", get_facing_tile(), get_current_cell()))
		if not ftxt.is_empty():
			prompt_panel.visible = true
			prompt_label.text = ftxt
			return

	var target: Node = _get_nearest_interactable()
	if target != null:
		prompt_panel.visible = true
		var label_text: String = "[E] Interact"
		if target.has_method("get_prompt_text"):
			label_text = String(target.get_prompt_text())
		prompt_label.text = label_text
	else:
		prompt_panel.visible = false
