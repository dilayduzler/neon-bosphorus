extends CharacterBody2D
## Smooth 8-direction top-down controller with InputMode isolation, subtle walk bobbing,
## crisp interaction prompts, and clean Camera Mode toggle.

@export var move_speed: float = 128.0

var nearby_interactables: Array[Node] = []
var walk_phase: float = 0.0
var base_sprite_offset: Vector2 = Vector2(0, -18)

@onready var sprite: Sprite2D = $Sprite2D
@onready var interact_area: Area2D = $InteractArea
@onready var prompt_panel: PanelContainer = $PromptPanel
@onready var prompt_label: Label = $PromptPanel/PromptLabel


func _ready() -> void:
	base_sprite_offset = sprite.offset
	interact_area.area_entered.connect(_on_area_entered)
	interact_area.area_exited.connect(_on_area_exited)
	EventBus.input_mode_changed.connect(_on_input_mode_changed)
	prompt_panel.visible = false


func _physics_process(delta: float) -> void:
	var mode: int = GameState.input_mode
	var can_move: bool = (mode == GameState.InputMode.EXPLORE or mode == GameState.InputMode.CAMERA)
	if not can_move:
		velocity = Vector2.ZERO
		sprite.offset = base_sprite_offset
		sprite.rotation = 0.0
		prompt_panel.visible = false
		return

	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed_mult: float = 0.6 if mode == GameState.InputMode.CAMERA else 1.0
	velocity = direction * move_speed * speed_mult
	move_and_slide()

	if direction.length() > 0.05:
		if direction.x != 0.0:
			sprite.flip_h = direction.x < 0.0
		walk_phase += delta * 12.0
		sprite.offset = base_sprite_offset + Vector2(0, -absf(sin(walk_phase)) * 3.0)
		sprite.rotation = sin(walk_phase) * 0.035
	else:
		walk_phase = 0.0
		sprite.offset = base_sprite_offset
		sprite.rotation = 0.0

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
	if GameState.input_mode != GameState.InputMode.EXPLORE:
		prompt_panel.visible = false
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
