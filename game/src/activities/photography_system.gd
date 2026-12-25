extends CanvasLayer
## Real-time Manual Photography Physics system for Neon Bosphorus (640x360).
## Press [C] to raise the viewfinder.
## - [Q] / [E]: Adjust ISO (exposure brightness vs. sensor grain)
## - [Z] / [X]: Adjust Focus Ring to match subject distance
## - [SPACE]: Snap live cropped PNG into user://photos/
## - [C] / [ESC]: Exit camera mode
## Better cameras reduce hand sway & noise, widen the focus sweet spot, and boost payouts.

const CameraRes = preload("res://src/resources/camera_resource.gd")

const VIEWFINDER_SIZE := Vector2i(200, 130)
const PHOTO_ENERGY_COST: int = 4

var active: bool = false
var flash_alpha: float = 0.0
var sway_time: float = 0.0
var current_sway: Vector2 = Vector2.ZERO
var tracked_subjects: Array[Node2D] = []

var current_iso: int = 200
var focus_value: float = 0.25
var target_focus: float = 0.65
var ideal_iso: float = 800.0

var viewfinder_panel: Panel
var exposure_tint: ColorRect
var grain_overlay: Control
var shutter_flash: ColorRect
var status_label: Label
var telemetry_label: Label
var focus_bar: ProgressBar


func _ready() -> void:
	layer = 20
	_build_overlay()
	EventBus.camera_mode_toggled.connect(_set_active)
	EventBus.camera_equipped.connect(_on_camera_equipped)
	_sync_from_camera()
	_set_active(false)


func register_subject(node: Node2D) -> void:
	if not tracked_subjects.has(node):
		tracked_subjects.append(node)


func _on_camera_equipped(_camera_id: StringName) -> void:
	_sync_from_camera()


func _sync_from_camera() -> void:
	var cam: CameraRes = GameState.get_equipped_camera()
	if cam != null:
		current_iso = cam.default_iso
	else:
		current_iso = 200


func _build_overlay() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	viewfinder_panel = Panel.new()
	viewfinder_panel.custom_minimum_size = Vector2(VIEWFINDER_SIZE)
	viewfinder_panel.size = Vector2(VIEWFINDER_SIZE)
	viewfinder_panel.position = _base_viewfinder_pos()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = Color(0.28, 0.96, 1.0, 0.95)
	style.set_border_width_all(2)
	viewfinder_panel.add_theme_stylebox_override("panel", style)
	viewfinder_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(viewfinder_panel)

	# Exposure / darkness tint inside the viewfinder
	exposure_tint = ColorRect.new()
	exposure_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	exposure_tint.color = Color(0.02, 0.02, 0.06, 0.35)
	exposure_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder_panel.add_child(exposure_tint)

	# Subtle noise/grain specks indicator layer
	grain_overlay = Control.new()
	grain_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder_panel.add_child(grain_overlay)

	status_label = Label.new()
	status_label.position = _base_viewfinder_pos() + Vector2(0, -18)
	status_label.text = "REC  [SPACE] SNAP   [C/ESC] EXIT"
	status_label.add_theme_font_size_override("font_size", 9)
	status_label.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	root.add_child(status_label)

	telemetry_label = Label.new()
	telemetry_label.position = _base_viewfinder_pos() + Vector2(0, VIEWFINDER_SIZE.y + 4)
	telemetry_label.add_theme_font_size_override("font_size", 8)
	telemetry_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	root.add_child(telemetry_label)

	focus_bar = ProgressBar.new()
	focus_bar.position = _base_viewfinder_pos() + Vector2(0, VIEWFINDER_SIZE.y + 20)
	focus_bar.size = Vector2(VIEWFINDER_SIZE.x, 5)
	focus_bar.max_value = 100.0
	focus_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.12, 0.22, 0.92)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.28, 0.96, 1.0, 1.0)
	focus_bar.add_theme_stylebox_override("background", bg)
	focus_bar.add_theme_stylebox_override("fill", fill)
	root.add_child(focus_bar)

	shutter_flash = ColorRect.new()
	shutter_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	shutter_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	shutter_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shutter_flash)


func _base_viewfinder_pos() -> Vector2:
	return Vector2(
		(640 - VIEWFINDER_SIZE.x) / 2.0,
		(360 - VIEWFINDER_SIZE.y) / 2.0
	)


func _set_active(is_active: bool) -> void:
	if is_active and GameState.input_mode != GameState.InputMode.EXPLORE and GameState.input_mode != GameState.InputMode.CAMERA:
		return
	active = is_active
	viewfinder_panel.visible = active
	status_label.visible = active
	telemetry_label.visible = active
	focus_bar.visible = active
	if active:
		target_focus = randf_range(0.35, 0.85)
		focus_value = randf_range(0.15, 0.90)
		_sync_from_camera()
		GameState.set_input_mode(GameState.InputMode.CAMERA)
		_update_telemetry()
	elif GameState.input_mode == GameState.InputMode.CAMERA:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _process(delta: float) -> void:
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 3.5)
		shutter_flash.color.a = flash_alpha
	if not active or GameState.input_mode != GameState.InputMode.CAMERA:
		return

	var cam: CameraRes = GameState.get_equipped_camera()
	var amp: float = cam.sway_amplitude if cam != null else 10.0
	var spd: float = cam.sway_speed if cam != null else 2.4
	# Shaky hands worsen when low on energy or health!
	if GameState.energy < 35:
		amp *= 1.35
	if GameState.health < 40:
		amp *= 1.35

	sway_time += delta * spd
	current_sway = Vector2(sin(sway_time * 1.3), cos(sway_time * 1.9)) * amp
	viewfinder_panel.position = _base_viewfinder_pos() + current_sway
	status_label.position = viewfinder_panel.position + Vector2(0, -18)
	telemetry_label.position = viewfinder_panel.position + Vector2(0, VIEWFINDER_SIZE.y + 4)
	focus_bar.position = viewfinder_panel.position + Vector2(0, VIEWFINDER_SIZE.y + 20)

	# Continuous Focus Ring dial with [Z] / [X]
	if Input.is_physical_key_pressed(KEY_Z):
		focus_value = clampf(focus_value - delta * 0.55, 0.0, 1.0)
	if Input.is_physical_key_pressed(KEY_X):
		focus_value = clampf(focus_value + delta * 0.55, 0.0, 1.0)

	_update_telemetry()


func _unhandled_input(event: InputEvent) -> void:
	if not active or GameState.input_mode != GameState.InputMode.CAMERA:
		return
	if event.is_action_pressed("ui_cancel"):
		_set_active(false)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		var kev := event as InputEventKey
		var cam: CameraRes = GameState.get_equipped_camera()
		var min_i: int = cam.min_iso if cam != null else 100
		var max_i: int = cam.max_iso if cam != null else 1600
		if kev.physical_keycode == KEY_Q:
			current_iso = maxi(min_i, current_iso / 2 if current_iso > 200 else current_iso - 100)
			current_iso = maxi(min_i, current_iso)
			get_viewport().set_input_as_handled()
			return
		elif kev.physical_keycode == KEY_E:
			current_iso = mini(max_i, current_iso * 2 if current_iso >= 200 else current_iso + 100)
			current_iso = mini(max_i, current_iso)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("camera_shutter"):
		take_photo()
		get_viewport().set_input_as_handled()


func compute_exposure_score(cam: CameraRes) -> float:
	var sens: float = cam.sensor_sensitivity if cam != null else 0.7
	var effective_iso: float = float(current_iso) * sens
	var diff_ratio: float = absf(effective_iso - ideal_iso) / ideal_iso
	return clampf(1.0 - diff_ratio * 0.75, 0.15, 1.0)


func compute_focus_score(cam: CameraRes) -> float:
	var sweet_half: float = (cam.focus_sweet_width if cam != null else 0.16) * 0.5
	var err: float = absf(focus_value - target_focus)
	if err <= sweet_half:
		return 1.0
	return clampf(1.0 - ((err - sweet_half) / 0.55), 0.1, 0.99)


func _update_telemetry() -> void:
	var cam: CameraRes = GameState.get_equipped_camera()
	var cam_name: String = cam.display_name if cam != null else "Starter Cam"
	var sens: float = cam.sensor_sensitivity if cam != null else 0.7
	var noise: float = cam.noise_factor if cam != null else 0.75
	var focus_score: float = compute_focus_score(cam)
	var exp_score: float = compute_exposure_score(cam)

	var brightness: float = clampf((float(current_iso) * sens) / ideal_iso, 0.15, 1.6)
	var darkness: float = clampf(1.0 - brightness, 0.0, 0.68)
	var high_iso_grain: float = clampf((float(current_iso) / 1600.0) * noise * 0.35, 0.0, 0.35)
	exposure_tint.color = Color(0.03, 0.03, 0.07, maxf(darkness, high_iso_grain))

	var focus_state: String = "LOCKED!" if focus_score >= 0.99 else ("SOFT" if focus_score >= 0.65 else "BLUR")
	telemetry_label.text = "%s  |  ISO %d [Q/E]  |  Focus %s [Z/X]  |  Exp %d%%" % [
		cam_name,
		current_iso,
		focus_state,
		int(round(exp_score * 100.0)),
	]
	focus_bar.value = focus_score * 100.0


func take_photo() -> void:
	if not GameState.spend_energy(PHOTO_ENERGY_COST):
		return

	var cam: CameraRes = GameState.get_equipped_camera()
	var subject_tag: StringName = &"cyber_midnight"
	var framing_score: float = 18.0
	var frame_center: Vector2 = viewfinder_panel.position + Vector2(VIEWFINDER_SIZE) * 0.5
	var half_frame := Vector2(VIEWFINDER_SIZE) * 0.5

	for node: Node2D in tracked_subjects:
		if not is_instance_valid(node):
			continue
		var screen_pos: Vector2 = node.get_global_transform_with_canvas().origin
		var delta_vec: Vector2 = (screen_pos - frame_center).abs()
		if delta_vec.x <= half_frame.x and delta_vec.y <= half_frame.y:
			if node.has_meta("subject_tag"):
				subject_tag = StringName(node.get_meta("subject_tag"))
			framing_score = 15.0 + clampf(1.0 - (delta_vec.length() / half_frame.length()), 0.0, 1.0) * 20.0
			break

	var focus_pts: float = compute_focus_score(cam) * 35.0
	var exposure_pts: float = compute_exposure_score(cam) * 30.0
	var total_score: int = clampi(int(round(framing_score + focus_pts + exposure_pts)), 10, 100)
	var cam_mult: float = cam.payout_multiplier if cam != null else 0.85

	var saved_path: String = _save_cropped_snapshot(String(subject_tag))
	flash_alpha = 0.85
	shutter_flash.color.a = flash_alpha
	GameState.advance_minutes(10)
	GameState.record_photo(subject_tag, total_score, saved_path, cam_mult)
	# Next shot gets a fresh focus distance to keep photography tactile
	target_focus = randf_range(0.30, 0.85)


func _save_cropped_snapshot(tag: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://photos"))
	var file_path: String = "user://photos/snap_%d_%s.png" % [Time.get_unix_time_from_system(), tag]
	var tex: Texture2D = get_viewport().get_texture()
	if tex != null:
		var img: Image = tex.get_image()
		if img != null and not img.is_empty():
			var x: int = clampi(int(viewfinder_panel.position.x), 0, max(0, img.get_width() - VIEWFINDER_SIZE.x))
			var y: int = clampi(int(viewfinder_panel.position.y), 0, max(0, img.get_height() - VIEWFINDER_SIZE.y))
			var rect := Rect2i(
				x,
				y,
				min(VIEWFINDER_SIZE.x, img.get_width()),
				min(VIEWFINDER_SIZE.y, img.get_height())
			)
			var cropped: Image = img.get_region(rect)
			cropped.save_png(file_path)
	return file_path
