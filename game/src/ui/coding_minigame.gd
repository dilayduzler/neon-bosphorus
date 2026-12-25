extends CanvasLayer
## Real-time cozy Coding Sprint mini-game for Neon Bosphorus (640x360).
## Triggered by EventBus.coding_minigame_requested.
## Strictly isolated via GameState.InputMode.

const ActivityRes = preload("res://src/resources/activity_resource.gd")

const TOTAL_ROUNDS: int = 3
const BONUS_PER_HIT: int = 35
const BAR_WIDTH: float = 260.0
const SWEET_WIDTH: float = 54.0

var active: bool = false
var current_activity: ActivityRes = null
var current_round: int = 1
var clean_commits: int = 0
var cursor_t: float = 0.0
var cursor_dir: float = 1.0
var cursor_speed: float = 1.20
var sweet_start: float = 0.4

var panel: PanelContainer
var title_label: Label
var round_label: Label
var sweet_zone: ColorRect
var cursor_rect: ColorRect
var feedback_label: Label


func _ready() -> void:
	layer = 18
	_build_ui()
	panel.visible = false
	EventBus.coding_minigame_requested.connect(_start_sprint)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	panel = PanelContainer.new()
	panel.position = Vector2(170, 105)
	panel.custom_minimum_size = Vector2(300, 150)
	panel.size = Vector2(300, 150)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.13, 0.96)
	style.border_color = Color(0.37, 0.95, 0.70, 0.95)
	style.set_border_width_all(2)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)

	title_label = Label.new()
	title_label.text = "> CODING SPRINT"
	title_label.add_theme_font_size_override("font_size", 11)
	title_label.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	col.add_child(title_label)

	round_label = Label.new()
	round_label.add_theme_font_size_override("font_size", 9)
	round_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	col.add_child(round_label)

	var bar_bg := ColorRect.new()
	bar_bg.custom_minimum_size = Vector2(BAR_WIDTH, 22)
	bar_bg.size = Vector2(BAR_WIDTH, 22)
	bar_bg.color = Color(0.12, 0.14, 0.25, 1.0)
	col.add_child(bar_bg)

	sweet_zone = ColorRect.new()
	sweet_zone.size = Vector2(SWEET_WIDTH, 22)
	sweet_zone.color = Color(0.28, 0.96, 1.0, 0.45)
	bar_bg.add_child(sweet_zone)

	cursor_rect = ColorRect.new()
	cursor_rect.size = Vector2(6, 22)
	cursor_rect.color = Color(1.0, 0.30, 0.70, 1.0)
	bar_bg.add_child(cursor_rect)

	feedback_label = Label.new()
	feedback_label.text = "[SPACE] Commit in cyan zone   [ESC] Cancel"
	feedback_label.add_theme_font_size_override("font_size", 9)
	feedback_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.94))
	col.add_child(feedback_label)


func _start_sprint(activity: ActivityRes) -> void:
	if activity == null or active or GameState.input_mode != GameState.InputMode.EXPLORE:
		return
	current_activity = activity
	current_round = 1
	clean_commits = 0
	cursor_t = 0.0
	cursor_dir = 1.0
	cursor_speed = 1.15
	active = true
	panel.visible = true
	GameState.set_input_mode(GameState.InputMode.CODING)
	title_label.text = "> %s" % activity.display_name.to_upper()
	feedback_label.text = "[SPACE] Commit in cyan zone   [ESC] Cancel"
	feedback_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.94))
	_setup_round()


func _setup_round() -> void:
	sweet_start = randf_range(0.18, 0.60)
	sweet_zone.position.x = sweet_start * BAR_WIDTH
	round_label.text = "Commit %d/%d  •  Clean Commits: %d (+$%d)" % [
		current_round,
		TOTAL_ROUNDS,
		clean_commits,
		clean_commits * BONUS_PER_HIT,
	]


func _process(delta: float) -> void:
	if not active:
		return
	cursor_t += cursor_dir * cursor_speed * delta
	if cursor_t >= 1.0:
		cursor_t = 1.0
		cursor_dir = -1.0
	elif cursor_t <= 0.0:
		cursor_t = 0.0
		cursor_dir = 1.0
	cursor_rect.position.x = cursor_t * (BAR_WIDTH - cursor_rect.size.x)


func _unhandled_input(event: InputEvent) -> void:
	if not active or GameState.input_mode != GameState.InputMode.CODING:
		return
	if event.is_action_pressed("ui_cancel"):
		_close_minigame()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_shutter"):
		_submit_commit()
		get_viewport().set_input_as_handled()


func _close_minigame() -> void:
	active = false
	panel.visible = false
	current_activity = null
	if GameState.input_mode == GameState.InputMode.CODING:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _submit_commit() -> void:
	var zone_end: float = sweet_start + (SWEET_WIDTH / BAR_WIDTH)
	if cursor_t >= sweet_start and cursor_t <= zone_end:
		clean_commits += 1
		feedback_label.text = "CLEAN COMMIT! +$%d bonus!" % BONUS_PER_HIT
		feedback_label.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	else:
		feedback_label.text = "Merged with lint warning (no bonus)."
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.77, 0.36))

	if current_round >= TOTAL_ROUNDS:
		var finished_activity: ActivityRes = current_activity
		var bonus: int = clean_commits * BONUS_PER_HIT
		_close_minigame()
		GameState.complete_coding_sprint(finished_activity, bonus)
	else:
		current_round += 1
		cursor_speed += 0.22
		_setup_round()
