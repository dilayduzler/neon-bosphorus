extends CharacterBody2D
## Smooth 8-direction top-down controller for Neon Bosphorus.
## Supports Stardew-style exploration, interaction prompts, and Camera Mode toggle.

@export var move_speed: float = 84.0

var camera_mode: bool = false
var nearby_interactables: Array[Node] = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var interact_area: Area2D = $InteractArea
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	interact_area.area_entered.connect(_on_area_entered)
	interact_area.area_exited.connect(_on_area_exited)
	EventBus.camera_mode_toggled.connect(_on_camera_mode_toggled)
	prompt_label.visible = false


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var current_speed: float = move_speed * (0.55 if camera_mode else 1.0)
	velocity = direction * current_speed
	move_and_slide()

	if direction.x != 0.0:
		sprite.flip_h = direction.x < 0.0

	_update_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_toggle"):
		camera_mode = not camera_mode
		EventBus.camera_mode_toggled.emit(camera_mode)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not camera_mode:
		var target: Node = _get_nearest_interactable()
		if target != null and target.has_method("interact"):
			target.interact(self)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_save"):
		GameState.save_game()
		get_viewport().set_input_as_handled()


func _on_camera_mode_toggled(active: bool) -> void:
	camera_mode = active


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
	var target: Node = _get_nearest_interactable()
	if target != null and not camera_mode:
		prompt_label.visible = true
		var label_text: String = "[E] Interact"
		if target.has_method("get_prompt_text"):
			label_text = String(target.get_prompt_text())
		prompt_label.text = label_text
	else:
		prompt_label.visible = false
