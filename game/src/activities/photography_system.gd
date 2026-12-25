extends CanvasLayer
## Real-time Photography Viewfinder system for Neon Bosphorus (640x360).
## Press [C] to raise the camera viewfinder and [SPACE] to snap a live cropped PNG
## into user://photos/, detect photogenic subjects in frame, and earn money + quest credit.

const VIEWFINDER_SIZE := Vector2i(200, 130)
const PHOTO_ENERGY_COST: int = 4

var active: bool = false
var flash_alpha: float = 0.0
var tracked_subjects: Array[Node2D] = []

var viewfinder_panel: Panel
var shutter_flash: ColorRect
var status_label: Label


func _ready() -> void:
	layer = 20
	_build_overlay()
	EventBus.camera_mode_toggled.connect(_set_active)
	_set_active(false)


func register_subject(node: Node2D) -> void:
	if not tracked_subjects.has(node):
		tracked_subjects.append(node)


func _build_overlay() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	viewfinder_panel = Panel.new()
	viewfinder_panel.custom_minimum_size = Vector2(VIEWFINDER_SIZE)
	viewfinder_panel.size = Vector2(VIEWFINDER_SIZE)
	viewfinder_panel.position = Vector2(
		(640 - VIEWFINDER_SIZE.x) / 2.0,
		(360 - VIEWFINDER_SIZE.y) / 2.0
	)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = Color(0.28, 0.96, 1.0, 0.95)
	style.set_border_width_all(2)
	viewfinder_panel.add_theme_stylebox_override("panel", style)
	viewfinder_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(viewfinder_panel)

	status_label = Label.new()
	status_label.position = Vector2(viewfinder_panel.position.x, viewfinder_panel.position.y - 18)
	status_label.text = "REC  [SPACE] SNAP   [C / ESC] EXIT"
	status_label.add_theme_font_size_override("font_size", 10)
	status_label.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	root.add_child(status_label)

	shutter_flash = ColorRect.new()
	shutter_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	shutter_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	shutter_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shutter_flash)


func _set_active(is_active: bool) -> void:
	if is_active and GameState.input_mode != GameState.InputMode.EXPLORE and GameState.input_mode != GameState.InputMode.CAMERA:
		return
	active = is_active
	viewfinder_panel.visible = active
	status_label.visible = active
	if active:
		GameState.set_input_mode(GameState.InputMode.CAMERA)
	elif GameState.input_mode == GameState.InputMode.CAMERA:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _process(delta: float) -> void:
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 3.5)
		shutter_flash.color.a = flash_alpha


func _unhandled_input(event: InputEvent) -> void:
	if not active or GameState.input_mode != GameState.InputMode.CAMERA:
		return
	if event.is_action_pressed("ui_cancel"):
		_set_active(false)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_shutter"):
		take_photo()
		get_viewport().set_input_as_handled()


func take_photo() -> void:
	if not GameState.spend_energy(PHOTO_ENERGY_COST):
		return

	var subject_tag: StringName = &"cyber_midnight"
	var score: int = 70
	var center_screen := Vector2(320.0, 180.0)
	var half_frame := Vector2(VIEWFINDER_SIZE) * 0.5

	for node: Node2D in tracked_subjects:
		if not is_instance_valid(node):
			continue
		var screen_pos: Vector2 = node.get_global_transform_with_canvas().origin
		var delta_vec: Vector2 = (screen_pos - center_screen).abs()
		if delta_vec.x <= half_frame.x and delta_vec.y <= half_frame.y:
			if node.has_meta("subject_tag"):
				subject_tag = StringName(node.get_meta("subject_tag"))
			var centering_bonus: int = int(clampf(1.0 - (delta_vec.length() / half_frame.length()), 0.0, 1.0) * 30.0)
			score = 70 + centering_bonus
			break

	var saved_path: String = _save_cropped_snapshot(String(subject_tag))
	flash_alpha = 0.85
	shutter_flash.color.a = flash_alpha
	GameState.advance_minutes(10)
	GameState.record_photo(subject_tag, score, saved_path)


func _save_cropped_snapshot(tag: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://photos"))
	var file_path: String = "user://photos/snap_%d_%s.png" % [Time.get_unix_time_from_system(), tag]
	var tex: Texture2D = get_viewport().get_texture()
	if tex != null:
		var img: Image = tex.get_image()
		if img != null and not img.is_empty():
			var rect := Rect2i(
				int((img.get_width() - VIEWFINDER_SIZE.x) / 2.0),
				int((img.get_height() - VIEWFINDER_SIZE.y) / 2.0),
				min(VIEWFINDER_SIZE.x, img.get_width()),
				min(VIEWFINDER_SIZE.y, img.get_height())
			)
			var cropped: Image = img.get_region(rect)
			cropped.save_png(file_path)
	return file_path
