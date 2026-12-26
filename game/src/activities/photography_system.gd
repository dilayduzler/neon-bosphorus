extends CanvasLayer
## Real-time Manual Photography Physics system for Neon Bosphorus (640x360).
## Press [C] to raise the viewfinder.
## - Mouse / Arrow Keys: Move viewfinder frame (WASD walks slowly)
## - Wheel / [-][+] / Zoom Buttons: Live optical zoom
## - [Q] / [E]: Adjust ISO (exposure brightness vs. sensor grain)
## - [Z] / [X]: Adjust Focus Ring to match subject distance
## - [SHIFT]: Hold breath to steady handheld sway
## - [G]: Toggle Rule-of-Thirds grid
## - [SPACE] / Left-Click: Snap live cropped PNG into user://photos/
## - [C] / [ESC]: Exit camera mode
## Better cameras reduce hand sway & noise, widen the focus sweet spot, raise raw score cap, and boost client value.

const CameraRes = preload("res://src/resources/camera_resource.gd")

const VIEWFINDER_SIZE := Vector2i(220, 140)
const PHOTO_ENERGY_COST: int = 4
const VF_MIN_POS := Vector2(16.0, 22.0)
const VF_MAX_POS := Vector2(624.0 - 220.0, 336.0 - 140.0)
const BREATH_MAX: float = 2.5
const BREAKDOWN_AUTO_HIDE: float = 3.5

var active: bool = false
var flash_alpha: float = 0.0
var sway_time: float = 0.0
var current_sway: Vector2 = Vector2.ZERO
var tracked_subjects: Array[Node2D] = []
var subject_info: Dictionary = {} # instance_id -> Dictionary

var current_iso: int = 200
var focus_value: float = 0.25
var target_focus: float = 0.55
var ideal_iso: float = 800.0

var vf_center: Vector2 = Vector2(320.0, 180.0)
var aim_target: Vector2 = Vector2(320.0, 180.0)
var use_mouse_aim: bool = false
var current_zoom: float = 1.0
var show_grid: bool = false
var breath_meter: float = BREATH_MAX
var is_holding_breath: bool = false

var detected_subject: Node2D = null
var detected_info: Dictionary = {}
var detected_screen_pos: Vector2 = Vector2.ZERO
var detected_dist_m: float = 0.0
var current_grain_alpha: float = 0.0
var current_softness: float = 0.0

var breakdown_visible: bool = false
var breakdown_timer: float = 0.0
var _capturing_photo: bool = false
var _last_cam_ref: Camera2D = null
var _cached_player: Node2D = null
var _grain_rng := RandomNumberGenerator.new()

var vf_chrome_root: Control
var viewfinder_panel: Panel
var exposure_tint: ColorRect
var color_cast_tint: ColorRect
var vignette_overlay: Control
var grain_overlay: Control
var grid_overlay: Control
var af_lock_overlay: Control
var shutter_flash: ColorRect
var status_label: Label
var subject_label: Label
var telemetry_label: Label
var focus_bar: ProgressBar
var breath_bar: ProgressBar
var zoom_controls: HBoxContainer
var zoom_value_label: Label

var breakdown_panel: PanelContainer
var bd_title_label: Label
var bd_cap_badge: Label
var bd_bars: Dictionary = {}
var bd_val_labels: Dictionary = {}
var bd_meta_label: Label
var bd_footer_label: Label


func _ready() -> void:
	layer = 20
	_grain_rng.randomize()
	_build_overlay()
	if is_inside_tree() and has_node("/root/EventBus"):
		EventBus.camera_mode_toggled.connect(_set_active)
		EventBus.camera_equipped.connect(_on_camera_equipped)
		EventBus.player_fainted.connect(_on_player_fainted)
		EventBus.input_mode_changed.connect(_on_input_mode_changed)
	_sync_from_camera()
	_set_active(false)


func _exit_tree() -> void:
	_release_world_cam()


func register_subject(node: Node2D, info: Dictionary = {}) -> void:
	if node == null or not is_instance_valid(node):
		return
	if not tracked_subjects.has(node):
		tracked_subjects.append(node)
	var tag_val: StringName = StringName(info.get("subject_tag", node.get_meta("subject_tag", &"cyber_midnight")))
	var sid: String = String(info.get("subject_id", node.get_meta("subject_id", String(tag_val))))
	var slabel: String = String(info.get("subject_label", node.get_meta("subject_label", String(tag_val).replace("_", " ").capitalize())))
	var raw_tags: Variant = info.get("photo_tags", node.get_meta("photo_tags", []))
	var ptags: Array[String] = []
	if raw_tags is Array:
		for tv: Variant in (raw_tags as Array):
			var ts: String = String(tv)
			if not ts.is_empty() and not ptags.has(ts):
				ptags.append(ts)
	if ptags.is_empty():
		if is_inside_tree() and has_node("/root/GameState"):
			ptags = GameState._infer_detected_tags(String(tag_val))
		else:
			ptags = ["street"]
	subject_info[node.get_instance_id()] = {
		"subject_id": sid,
		"subject_label": slabel,
		"subject_tag": tag_val,
		"photo_tags": ptags,
	}


func _on_camera_equipped(_camera_id: StringName) -> void:
	_sync_from_camera()


func _get_cam_res() -> CameraRes:
	if is_inside_tree() and has_node("/root/GameState"):
		return GameState.get_equipped_camera()
	return null


func _sync_from_camera() -> void:
	var cam: CameraRes = _get_cam_res()
	if cam != null:
		current_iso = cam.default_iso
		current_zoom = clampf(current_zoom, cam.min_zoom, cam.max_zoom)
	else:
		current_iso = 200
		current_zoom = 1.0
	_update_zoom_label()


func _build_overlay() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	vf_chrome_root = Control.new()
	vf_chrome_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	vf_chrome_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vf_chrome_root)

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
	vf_chrome_root.add_child(viewfinder_panel)

	# Exposure / darkness tint inside the viewfinder
	exposure_tint = ColorRect.new()
	exposure_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	exposure_tint.color = Color(0.02, 0.02, 0.06, 0.25)
	exposure_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder_panel.add_child(exposure_tint)

	# Sensor color-cast tint (starter cam green-ish cheap lens vs pro neutral)
	color_cast_tint = ColorRect.new()
	color_cast_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	color_cast_tint.color = Color(1.0, 1.0, 1.0, 0.0)
	color_cast_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder_panel.add_child(color_cast_tint)

	# Soft edge vignette inside viewfinder
	vignette_overlay = Control.new()
	vignette_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_overlay.draw.connect(_draw_vignette)
	viewfinder_panel.add_child(vignette_overlay)

	# Procedural pixel grain specks layer
	grain_overlay = Control.new()
	grain_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grain_overlay.draw.connect(_draw_grain)
	viewfinder_panel.add_child(grain_overlay)

	# Rule-of-thirds grid overlay ([G])
	grid_overlay = Control.new()
	grid_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid_overlay.draw.connect(_draw_thirds_grid)
	viewfinder_panel.add_child(grid_overlay)

	# AF lock box drawn around detected subject
	af_lock_overlay = Control.new()
	af_lock_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	af_lock_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	af_lock_overlay.draw.connect(_draw_af_lock)
	viewfinder_panel.add_child(af_lock_overlay)

	# Subject readout badge inside top-left of viewfinder
	subject_label = Label.new()
	subject_label.position = Vector2(5, 4)
	subject_label.add_theme_font_size_override("font_size", 8)
	subject_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	subject_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	subject_label.add_theme_constant_override("shadow_offset_y", 1)
	subject_label.text = ""
	subject_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder_panel.add_child(subject_label)

	status_label = Label.new()
	status_label.position = _base_viewfinder_pos() + Vector2(0, -13)
	status_label.text = "[SPACE] SNAP  [G] GRID  [SHIFT]"
	status_label.add_theme_font_size_override("font_size", 6)
	status_label.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	status_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	status_label.add_theme_constant_override("shadow_offset_y", 1)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vf_chrome_root.add_child(status_label)

	# Compact clickable zoom controls tucked at top-right of viewfinder
	zoom_controls = HBoxContainer.new()
	zoom_controls.add_theme_constant_override("separation", 2)
	var btn_minus := _make_mini_zoom_btn("-")
	btn_minus.pressed.connect(func() -> void: _adjust_zoom(-0.2))
	zoom_controls.add_child(btn_minus)

	zoom_value_label = Label.new()
	zoom_value_label.text = "1.0x"
	zoom_value_label.custom_minimum_size = Vector2(24, 14)
	zoom_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	zoom_value_label.add_theme_font_size_override("font_size", 7)
	zoom_value_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	zoom_controls.add_child(zoom_value_label)

	var btn_plus := _make_mini_zoom_btn("+")
	btn_plus.pressed.connect(func() -> void: _adjust_zoom(0.2))
	zoom_controls.add_child(btn_plus)
	zoom_controls.custom_minimum_size = Vector2(56, 14)
	zoom_controls.size = Vector2(56, 14)
	vf_chrome_root.add_child(zoom_controls)

	telemetry_label = Label.new()
	telemetry_label.position = _base_viewfinder_pos() + Vector2(0, VIEWFINDER_SIZE.y + 3)
	telemetry_label.add_theme_font_size_override("font_size", 7)
	telemetry_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	telemetry_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	telemetry_label.add_theme_constant_override("shadow_offset_y", 1)
	telemetry_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vf_chrome_root.add_child(telemetry_label)

	focus_bar = ProgressBar.new()
	focus_bar.position = _base_viewfinder_pos() + Vector2(0, VIEWFINDER_SIZE.y + 15)
	focus_bar.custom_minimum_size = Vector2(VIEWFINDER_SIZE.x - 56, 5)
	focus_bar.size = Vector2(VIEWFINDER_SIZE.x - 56, 5)
	focus_bar.max_value = 100.0
	focus_bar.show_percentage = false
	focus_bar.add_theme_font_size_override("font_size", 1)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.12, 0.22, 0.92)
	bg.content_margin_left = 0.0
	bg.content_margin_right = 0.0
	bg.content_margin_top = 0.0
	bg.content_margin_bottom = 0.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.28, 0.96, 1.0, 1.0)
	fill.content_margin_left = 0.0
	fill.content_margin_right = 0.0
	fill.content_margin_top = 0.0
	fill.content_margin_bottom = 0.0
	focus_bar.add_theme_stylebox_override("background", bg)
	focus_bar.add_theme_stylebox_override("fill", fill)
	focus_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vf_chrome_root.add_child(focus_bar)

	breath_bar = ProgressBar.new()
	breath_bar.position = _base_viewfinder_pos() + Vector2(VIEWFINDER_SIZE.x - 52, VIEWFINDER_SIZE.y + 15)
	breath_bar.custom_minimum_size = Vector2(52, 5)
	breath_bar.size = Vector2(52, 5)
	breath_bar.max_value = 100.0
	breath_bar.value = 100.0
	breath_bar.show_percentage = false
	breath_bar.add_theme_font_size_override("font_size", 1)
	var b_bg := StyleBoxFlat.new()
	b_bg.bg_color = Color(0.10, 0.12, 0.22, 0.92)
	b_bg.content_margin_left = 0.0
	b_bg.content_margin_right = 0.0
	b_bg.content_margin_top = 0.0
	b_bg.content_margin_bottom = 0.0
	var b_fill := StyleBoxFlat.new()
	b_fill.bg_color = Color(1.0, 0.80, 0.34, 1.0)
	b_fill.content_margin_left = 0.0
	b_fill.content_margin_right = 0.0
	b_fill.content_margin_top = 0.0
	b_fill.content_margin_bottom = 0.0
	breath_bar.add_theme_stylebox_override("background", b_bg)
	breath_bar.add_theme_stylebox_override("fill", b_fill)
	breath_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	breath_bar.visible = false
	vf_chrome_root.add_child(breath_bar)

	_build_breakdown_card(root)

	shutter_flash = ColorRect.new()
	shutter_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	shutter_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	shutter_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shutter_flash)


func _make_mini_zoom_btn(txt: String) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(14, 14)
	btn.size = Vector2(14, 14)
	btn.size_flags_vertical = Control.SIZE_FILL
	btn.add_theme_font_size_override("font_size", 8)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.08, 0.18, 0.90)
	st.border_color = Color(0.28, 0.96, 1.0, 0.85)
	st.set_border_width_all(1)
	st.content_margin_left = 2.0
	st.content_margin_right = 2.0
	st.content_margin_top = 0.0
	st.content_margin_bottom = 0.0
	var st_h := st.duplicate() as StyleBoxFlat
	st_h.bg_color = Color(0.14, 0.22, 0.38, 0.95)
	var st_p := st.duplicate() as StyleBoxFlat
	st_p.bg_color = Color(0.20, 0.34, 0.52, 0.98)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_p)
	btn.add_theme_stylebox_override("hover_pressed", st_p)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_stylebox_override("disabled", st)
	btn.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	btn.focus_mode = Control.FOCUS_NONE
	return btn


func _build_breakdown_card(parent_root: Control) -> void:
	breakdown_panel = PanelContainer.new()
	breakdown_panel.position = Vector2(198, 92)
	breakdown_panel.custom_minimum_size = Vector2(244, 154)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.05, 0.13, 0.94)
	st.border_color = Color(0.28, 0.96, 1.0, 0.95)
	st.set_border_width_all(2)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	breakdown_panel.add_theme_stylebox_override("panel", st)
	breakdown_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	breakdown_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_hide_breakdown()
	)
	parent_root.add_child(breakdown_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	breakdown_panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	vbox.add_child(header)

	bd_title_label = Label.new()
	bd_title_label.text = "RAW SCORE: 44/100 (D)"
	bd_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bd_title_label.add_theme_font_size_override("font_size", 10)
	bd_title_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	header.add_child(bd_title_label)

	bd_cap_badge = Label.new()
	bd_cap_badge.text = "CAP"
	bd_cap_badge.add_theme_font_size_override("font_size", 7)
	bd_cap_badge.add_theme_color_override("font_color", Color(1.0, 0.45, 0.58))
	bd_cap_badge.visible = false
	header.add_child(bd_cap_badge)

	var specs: Array[Dictionary] = [
		{"key": "subject", "label": "SUBJ", "max": 25.0, "color": Color(1.0, 0.48, 0.72)},
		{"key": "framing", "label": "FRM", "max": 20.0, "color": Color(0.28, 0.96, 1.0)},
		{"key": "focus", "label": "FOC", "max": 25.0, "color": Color(0.37, 0.95, 0.70)},
		{"key": "exposure", "label": "EXP", "max": 20.0, "color": Color(1.0, 0.82, 0.40)},
		{"key": "skill", "label": "SKL", "max": 10.0, "color": Color(0.72, 0.59, 1.0)},
	]
	for sp: Dictionary in specs:
		var k: String = String(sp["key"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vbox.add_child(row)

		var lbl := Label.new()
		lbl.text = String(sp["label"])
		lbl.custom_minimum_size = Vector2(30, 10)
		lbl.add_theme_font_size_override("font_size", 7)
		lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.95))
		row.add_child(lbl)

		var bar := ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size = Vector2(130, 7)
		bar.max_value = float(sp["max"])
		bar.show_percentage = false
		var bbg := StyleBoxFlat.new()
		bbg.bg_color = Color(0.11, 0.12, 0.22, 1.0)
		var bfl := StyleBoxFlat.new()
		bfl.bg_color = sp["color"] as Color
		bar.add_theme_stylebox_override("background", bbg)
		bar.add_theme_stylebox_override("fill", bfl)
		row.add_child(bar)
		bd_bars[k] = bar

		var vlbl := Label.new()
		vlbl.custom_minimum_size = Vector2(32, 10)
		vlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vlbl.add_theme_font_size_override("font_size", 7)
		vlbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
		row.add_child(vlbl)
		bd_val_labels[k] = vlbl

	bd_meta_label = Label.new()
	bd_meta_label.add_theme_font_size_override("font_size", 8)
	bd_meta_label.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	vbox.add_child(bd_meta_label)

	bd_footer_label = Label.new()
	bd_footer_label.text = "$0 — Polish in NEONLAB & pitch to clients!"
	bd_footer_label.add_theme_font_size_override("font_size", 7)
	bd_footer_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.40))
	vbox.add_child(bd_footer_label)

	breakdown_panel.visible = false


func _base_viewfinder_pos() -> Vector2:
	return Vector2(
		(640 - VIEWFINDER_SIZE.x) / 2.0,
		(360 - VIEWFINDER_SIZE.y) / 2.0
	)


func _set_active(is_active: bool) -> void:
	if is_active and is_inside_tree() and has_node("/root/GameState"):
		if GameState.input_mode != GameState.InputMode.EXPLORE and GameState.input_mode != GameState.InputMode.CAMERA:
			return
	active = is_active
	if vf_chrome_root != null:
		vf_chrome_root.visible = active
	if not active:
		_hide_breakdown()
		_release_world_cam()
		if is_inside_tree() and has_node("/root/GameState") and GameState.input_mode == GameState.InputMode.CAMERA:
			GameState.set_input_mode(GameState.InputMode.EXPLORE)
		return

	vf_center = Vector2(320.0, 180.0)
	aim_target = vf_center
	use_mouse_aim = false
	breath_meter = BREATH_MAX
	is_holding_breath = false
	target_focus = 0.55
	focus_value = randf_range(0.25, 0.85)
	_sync_from_camera()
	if is_inside_tree() and has_node("/root/GameState"):
		GameState.set_input_mode(GameState.InputMode.CAMERA)
	_layout_chrome()
	_update_telemetry()


func _on_player_fainted(_hospital_fee: int) -> void:
	_force_close_camera()


func _on_input_mode_changed(new_mode: int) -> void:
	if active and is_inside_tree() and has_node("/root/GameState") and new_mode != int(GameState.InputMode.CAMERA):
		_force_close_camera()


func _force_close_camera() -> void:
	active = false
	flash_alpha = 0.0
	_capturing_photo = false
	if vf_chrome_root != null:
		vf_chrome_root.visible = false
	_hide_breakdown()
	if shutter_flash != null:
		shutter_flash.color.a = 0.0
	_release_world_cam()


func _get_active_world_cam() -> Camera2D:
	if not is_inside_tree() or get_viewport() == null:
		return null
	return get_viewport().get_camera_2d()


func _release_world_cam() -> void:
	if _last_cam_ref != null and is_instance_valid(_last_cam_ref):
		if _last_cam_ref.has_meta("photo_override"):
			_last_cam_ref.remove_meta("photo_override")
		_last_cam_ref.zoom = Vector2.ONE
		_last_cam_ref.offset = Vector2.ZERO
	var cur_cam: Camera2D = _get_active_world_cam()
	if cur_cam != null and cur_cam != _last_cam_ref and is_instance_valid(cur_cam):
		if cur_cam.has_meta("photo_override"):
			cur_cam.remove_meta("photo_override")
		cur_cam.zoom = Vector2.ONE
		cur_cam.offset = Vector2.ZERO
	_last_cam_ref = null


func _adjust_zoom(delta_zoom: float) -> void:
	var cam: CameraRes = _get_cam_res()
	var min_z: float = cam.min_zoom if cam != null else 1.0
	var max_z: float = cam.max_zoom if cam != null else 1.4
	current_zoom = clampf(current_zoom + delta_zoom, min_z, max_z)
	_update_zoom_label()


func _update_zoom_label() -> void:
	if zoom_value_label != null:
		zoom_value_label.text = "%.1fx" % current_zoom


func _process(delta: float) -> void:
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 3.5)
		shutter_flash.color.a = flash_alpha
	if breakdown_visible:
		breakdown_timer -= delta
		if breakdown_timer <= 0.0:
			_hide_breakdown()
	if _capturing_photo:
		return
	if not active or (is_inside_tree() and has_node("/root/GameState") and GameState.input_mode != GameState.InputMode.CAMERA):
		return

	# Arrow keys pan the viewfinder independently of WASD walking
	if not breakdown_visible:
		var arrow_dir := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_LEFT):
			arrow_dir.x -= 1.0
		if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_RIGHT):
			arrow_dir.x += 1.0
		if Input.is_physical_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_UP):
			arrow_dir.y -= 1.0
		if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_DOWN):
			arrow_dir.y += 1.0
		if arrow_dir.length_squared() > 0.0:
			use_mouse_aim = false
			aim_target += arrow_dir.normalized() * 200.0 * delta

	var half_vf := Vector2(VIEWFINDER_SIZE) * 0.5
	aim_target.x = clampf(aim_target.x, VF_MIN_POS.x + half_vf.x, VF_MAX_POS.x + half_vf.x)
	aim_target.y = clampf(aim_target.y, VF_MIN_POS.y + half_vf.y, VF_MAX_POS.y + half_vf.y)
	vf_center = vf_center.lerp(aim_target, clampf(delta * (18.0 if use_mouse_aim else 14.0), 0.0, 1.0))

	# Breath steady hold ([SHIFT] / camera_steady)
	var steady_pressed: bool = (
		Input.is_action_pressed("camera_steady")
		or Input.is_physical_key_pressed(KEY_SHIFT)
		or Input.is_key_pressed(KEY_SHIFT)
	)
	if steady_pressed and breath_meter > 0.0 and not breakdown_visible:
		is_holding_breath = true
		breath_meter = maxf(0.0, breath_meter - delta * 1.0)
	else:
		is_holding_breath = false
		breath_meter = minf(BREATH_MAX, breath_meter + delta * 0.6)

	var cam: CameraRes = _get_cam_res()
	var skill_lvl: int = GameState.get_photo_skill_level() if (is_inside_tree() and has_node("/root/GameState")) else 0
	var base_amp: float = cam.sway_amplitude if cam != null else 10.0
	var amp: float = base_amp * maxf(0.35, 1.0 - float(skill_lvl) * 0.06)
	var spd: float = cam.sway_speed if cam != null else 2.4
	if is_inside_tree() and has_node("/root/GameState"):
		if GameState.energy < 35:
			amp *= 1.35
		if GameState.health < 40:
			amp *= 1.35
	if is_holding_breath and breath_meter > 0.0:
		amp *= 0.45

	sway_time += delta * spd
	current_sway = Vector2(sin(sway_time * 1.3), cos(sway_time * 1.9)) * amp
	viewfinder_panel.position = (vf_center - half_vf + current_sway).clamp(VF_MIN_POS, VF_MAX_POS)
	_layout_chrome()

	# Live Camera2D zoom & subtle pan offset override
	var active_cam: Camera2D = _get_active_world_cam()
	if active_cam != null:
		active_cam.set_meta("photo_override", true)
		_last_cam_ref = active_cam
		var t_z: float = clampf(delta * 10.0, 0.0, 1.0)
		active_cam.zoom = active_cam.zoom.lerp(Vector2(current_zoom, current_zoom), t_z)
		var off_target: Vector2 = (vf_center - Vector2(320.0, 180.0)) * 0.45 * clampf(current_zoom - 1.0, 0.25, 1.0)
		active_cam.offset = active_cam.offset.lerp(off_target, clampf(delta * 8.0, 0.0, 1.0))

	# Continuous Focus Ring dial with [Z] / [X]
	if not breakdown_visible:
		if Input.is_physical_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_Z):
			focus_value = clampf(focus_value - delta * 0.55, 0.0, 1.0)
		if Input.is_physical_key_pressed(KEY_X) or Input.is_key_pressed(KEY_X):
			focus_value = clampf(focus_value + delta * 0.55, 0.0, 1.0)

	_scan_subject_in_viewfinder()
	_update_telemetry()
	if af_lock_overlay != null:
		af_lock_overlay.queue_redraw()
	if grain_overlay != null and (current_grain_alpha > 0.02 or current_softness > 0.2):
		grain_overlay.queue_redraw()


func _layout_chrome() -> void:
	if viewfinder_panel == null:
		return
	var p: Vector2 = viewfinder_panel.position
	if status_label != null:
		status_label.position = Vector2(p.x, maxf(4.0, p.y - 12.0))
	if zoom_controls != null:
		zoom_controls.size = Vector2(56.0, 14.0)
		for zc: Node in zoom_controls.get_children():
			if zc is Button:
				(zc as Button).size = Vector2(14.0, 14.0)
		zoom_controls.position = Vector2(p.x + float(VIEWFINDER_SIZE.x) - 56.0, maxf(2.0, p.y - 16.0))
		_update_zoom_label()
	if telemetry_label != null:
		telemetry_label.position = Vector2(p.x, minf(340.0, p.y + float(VIEWFINDER_SIZE.y) + 3.0))
	if focus_bar != null:
		focus_bar.position = Vector2(p.x, minf(351.0, p.y + float(VIEWFINDER_SIZE.y) + 15.0))
		focus_bar.size = Vector2(VIEWFINDER_SIZE.x - 56, 5)
	if breath_bar != null:
		breath_bar.position = Vector2(p.x + float(VIEWFINDER_SIZE.x) - 52.0, minf(351.0, p.y + float(VIEWFINDER_SIZE.y) + 15.0))
		breath_bar.size = Vector2(52, 5)
		breath_bar.value = (breath_meter / BREATH_MAX) * 100.0
		breath_bar.visible = is_holding_breath or breath_meter < BREATH_MAX - 0.02


func _find_player_node() -> Node2D:
	if _cached_player != null and is_instance_valid(_cached_player):
		return _cached_player
	if not is_inside_tree() or get_parent() == null:
		return null
	var p: Node = get_parent().get_node_or_null("Player")
	if p == null:
		p = get_parent().find_child("Player", true, false)
	if p is Node2D:
		_cached_player = p as Node2D
	return _cached_player


func _scan_subject_in_viewfinder() -> void:
	detected_subject = null
	detected_info = {}
	detected_dist_m = 0.0

	var vf_rect := Rect2(viewfinder_panel.position, Vector2(VIEWFINDER_SIZE))
	var frame_center: Vector2 = vf_rect.get_center()
	var best_dist_sq: float = INF
	var alive_subjects: Array[Node2D] = []

	for node: Node2D in tracked_subjects:
		if node == null or not is_instance_valid(node):
			continue
		alive_subjects.append(node)
		var sp: Vector2 = node.get_global_transform_with_canvas().origin
		if vf_rect.has_point(sp):
			var dsq: float = sp.distance_squared_to(frame_center)
			if dsq < best_dist_sq:
				best_dist_sq = dsq
				detected_subject = node
				detected_screen_pos = sp

	tracked_subjects = alive_subjects

	if detected_subject != null:
		var iid: int = detected_subject.get_instance_id()
		if subject_info.has(iid):
			detected_info = subject_info[iid] as Dictionary
		else:
			var fallback_tag: StringName = StringName(detected_subject.get_meta("subject_tag", &"cyber_midnight"))
			detected_info = {
				"subject_id": String(detected_subject.get_meta("subject_id", String(fallback_tag))),
				"subject_label": String(detected_subject.get_meta("subject_label", String(fallback_tag).replace("_", " ").capitalize())),
				"subject_tag": fallback_tag,
				"photo_tags": Array(detected_subject.get_meta("photo_tags", ["street"])),
			}
		var player_node: Node2D = _find_player_node()
		if player_node != null:
			var dist_px: float = player_node.global_position.distance_to(detected_subject.global_position)
			detected_dist_m = maxf(0.4, dist_px / 24.0)
			target_focus = clampf(dist_px / 260.0, 0.15, 0.92)
		else:
			detected_dist_m = 4.0
			target_focus = 0.55
		var ptags: Array = Array(detected_info.get("photo_tags", ["street"]))
		var pcat: String = String(ptags[0]) if not ptags.is_empty() else "street"
		var short_tag: String = pcat.to_upper()
		if is_inside_tree() and has_node("/root/GameState"):
			var cdef: Dictionary = GameState.get_photo_category_def(pcat)
			if not cdef.is_empty():
				short_tag = String(cdef.get("short", short_tag))
		subject_label.text = "[%s] %s • %.1fm" % [short_tag, String(detected_info.get("subject_label", "Subject")), detected_dist_m]
		subject_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	else:
		target_focus = 0.55
		subject_label.text = "NO SUBJECT"
		subject_label.add_theme_color_override("font_color", Color(0.68, 0.74, 0.88, 0.75))


func _draw_vignette() -> void:
	if vignette_overlay == null:
		return
	var sz: Vector2 = vignette_overlay.size
	var edge_c := Color(0.02, 0.02, 0.06, 0.24 + current_softness * 0.16)
	var b: float = 10.0
	vignette_overlay.draw_rect(Rect2(0, 0, sz.x, b), edge_c, true)
	vignette_overlay.draw_rect(Rect2(0, sz.y - b, sz.x, b), edge_c, true)
	vignette_overlay.draw_rect(Rect2(0, b, b, sz.y - b * 2.0), edge_c, true)
	vignette_overlay.draw_rect(Rect2(sz.x - b, b, b, sz.y - b * 2.0), edge_c, true)


func _draw_grain() -> void:
	if grain_overlay == null:
		return
	if current_grain_alpha <= 0.08 and current_softness <= 0.20:
		return
	var sz: Vector2 = grain_overlay.size
	var count: int = clampi(int(round(current_grain_alpha * 180.0 + current_softness * 55.0)), 0, 95)
	for _i: int in range(count):
		var gx: float = _grain_rng.randf_range(2.0, sz.x - 4.0)
		var gy: float = _grain_rng.randf_range(2.0, sz.y - 4.0)
		var bright: float = _grain_rng.randf_range(0.0, 1.0)
		var alpha: float = clampf(current_grain_alpha * 0.55 + 0.05, 0.04, 0.22)
		var col := Color(bright, bright, bright, alpha)
		grain_overlay.draw_rect(Rect2(gx, gy, 2.0, 1.0), col, true)


func _draw_thirds_grid() -> void:
	if grid_overlay == null or not show_grid:
		return
	var sz: Vector2 = grid_overlay.size
	var col := Color(0.85, 0.96, 1.0, 0.34)
	grid_overlay.draw_line(Vector2(sz.x / 3.0, 0.0), Vector2(sz.x / 3.0, sz.y), col, 1.0)
	grid_overlay.draw_line(Vector2(sz.x * 2.0 / 3.0, 0.0), Vector2(sz.x * 2.0 / 3.0, sz.y), col, 1.0)
	grid_overlay.draw_line(Vector2(0.0, sz.y / 3.0), Vector2(sz.x, sz.y / 3.0), col, 1.0)
	grid_overlay.draw_line(Vector2(0.0, sz.y * 2.0 / 3.0), Vector2(sz.x, sz.y * 2.0 / 3.0), col, 1.0)
	# Subtle center crosshair
	var c := sz * 0.5
	grid_overlay.draw_line(c + Vector2(-4, 0), c + Vector2(4, 0), col, 1.0)
	grid_overlay.draw_line(c + Vector2(0, -4), c + Vector2(0, 4), col, 1.0)


func _draw_af_lock() -> void:
	if af_lock_overlay == null or detected_subject == null:
		return
	var local_pos: Vector2 = detected_screen_pos - viewfinder_panel.position
	var cam: CameraRes = _get_cam_res()
	var fscore: float = compute_focus_score(cam)
	var box_col: Color = Color(0.28, 0.96, 1.0, 0.92) if fscore >= 0.99 else Color(1.0, 0.80, 0.34, 0.88)
	var r: float = 13.0
	var tl: Vector2 = local_pos - Vector2(r, r)
	var br: Vector2 = local_pos + Vector2(r, r)
	var seg: float = 5.0
	# Four crisp AF corner brackets
	af_lock_overlay.draw_line(tl, tl + Vector2(seg, 0), box_col, 1.5)
	af_lock_overlay.draw_line(tl, tl + Vector2(0, seg), box_col, 1.5)
	af_lock_overlay.draw_line(Vector2(br.x, tl.y), Vector2(br.x - seg, tl.y), box_col, 1.5)
	af_lock_overlay.draw_line(Vector2(br.x, tl.y), Vector2(br.x, tl.y + seg), box_col, 1.5)
	af_lock_overlay.draw_line(Vector2(tl.x, br.y), Vector2(tl.x + seg, br.y), box_col, 1.5)
	af_lock_overlay.draw_line(Vector2(tl.x, br.y), Vector2(tl.x, br.y - seg), box_col, 1.5)
	af_lock_overlay.draw_line(br, br - Vector2(seg, 0), box_col, 1.5)
	af_lock_overlay.draw_line(br, br - Vector2(0, seg), box_col, 1.5)


func _unhandled_input(event: InputEvent) -> void:
	if not active or (is_inside_tree() and has_node("/root/GameState") and GameState.input_mode != GameState.InputMode.CAMERA):
		return

	if breakdown_visible:
		if (
			event.is_action_pressed("ui_cancel")
			or event.is_action_pressed("camera_shutter")
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
		):
			_hide_breakdown()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion:
		use_mouse_aim = true
		aim_target = (event as InputEventMouseMotion).position
		return

	if event.is_action_pressed("ui_cancel"):
		_set_active(false)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("camera_grid_toggle"):
		show_grid = not show_grid
		if grid_overlay != null:
			grid_overlay.queue_redraw()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("camera_zoom_in"):
		_adjust_zoom(0.2)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_zoom_out"):
		_adjust_zoom(-0.2)
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_adjust_zoom(0.18)
			get_viewport().set_input_as_handled()
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_adjust_zoom(-0.18)
			get_viewport().set_input_as_handled()
			return
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			var vf_rect := Rect2(viewfinder_panel.position, Vector2(VIEWFINDER_SIZE))
			if vf_rect.has_point(mb.position):
				take_photo()
				get_viewport().set_input_as_handled()
				return

	if event is InputEventKey and (event as InputEventKey).pressed:
		var kev := event as InputEventKey
		var cam: CameraRes = _get_cam_res()
		var min_i: int = cam.min_iso if cam != null else 100
		var max_i: int = cam.max_iso if cam != null else 1600
		if kev.physical_keycode == KEY_Q or kev.keycode == KEY_Q:
			current_iso = maxi(min_i, current_iso / 2 if current_iso > 200 else current_iso - 100)
			current_iso = maxi(min_i, current_iso)
			get_viewport().set_input_as_handled()
			return
		elif kev.physical_keycode == KEY_E or kev.keycode == KEY_E:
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
	var cam: CameraRes = _get_cam_res()
	var cam_name: String = cam.display_name if cam != null else "Starter Cam"
	var sens: float = cam.sensor_sensitivity if cam != null else 0.7
	var noise: float = cam.noise_factor if cam != null else 0.75
	var cast: Color = cam.color_cast if cam != null else Color.WHITE
	current_softness = cam.lens_softness if cam != null else 0.35

	var focus_score: float = compute_focus_score(cam)
	var exp_score: float = compute_exposure_score(cam)

	var brightness: float = clampf((float(current_iso) * sens) / ideal_iso, 0.15, 1.6)
	var darkness: float = clampf(1.0 - brightness, 0.0, 0.68)
	var high_iso_grain: float = clampf((float(current_iso) / 1600.0) * noise * 0.35, 0.0, 0.35)
	current_grain_alpha = high_iso_grain
	exposure_tint.color = Color(0.03, 0.03, 0.07, maxf(darkness, high_iso_grain * 0.65))

	# Subtle tint representing cheap sensor color cast
	var cast_strength: float = clampf(current_softness * 0.22, 0.0, 0.14)
	color_cast_tint.color = Color(cast.r, cast.g, cast.b, cast_strength)

	var focus_state: String = "LOCK!" if focus_score >= 0.99 else ("SOFT" if focus_score >= 0.65 else "BLUR")
	telemetry_label.text = "%s | ISO %d [Q/E] | Foc %s [Z/X] | Exp %d%%" % [
		cam_name,
		current_iso,
		focus_state,
		int(round(exp_score * 100.0)),
	]
	focus_bar.value = focus_score * 100.0
	_update_zoom_label()


func _compute_ideal_grade(cam: CameraRes) -> Dictionary:
	var sens: float = cam.sensor_sensitivity if cam != null else 0.7
	var brightness: float = clampf((float(current_iso) * sens) / ideal_iso, 0.15, 1.6)
	var exp_target: float = clampf(0.50 + (1.0 - brightness) * 0.22, 0.28, 0.78)
	var soft: float = cam.lens_softness if cam != null else 0.4
	var con_target: float = clampf(0.54 + soft * 0.22, 0.50, 0.76)
	var sat_target: float = clampf(0.56 + (0.08 if brightness < 0.85 else 0.02), 0.48, 0.72)
	var cast: Color = cam.color_cast if cam != null else Color.WHITE
	var warm_bias: float = (cast.b - cast.r) * 0.45
	var warm_target: float = clampf(0.52 + warm_bias, 0.34, 0.72)
	return {
		"exp": snappedf(exp_target, 0.01),
		"con": snappedf(con_target, 0.01),
		"sat": snappedf(sat_target, 0.01),
		"warm": snappedf(warm_target, 0.01),
	}


func take_photo() -> void:
	if _capturing_photo or not active:
		return
	if is_inside_tree() and has_node("/root/GameState"):
		if not GameState.spend_energy(PHOTO_ENERGY_COST):
			return
		if not active or GameState.input_mode != GameState.InputMode.CAMERA:
			_force_close_camera()
			return

	_capturing_photo = true
	var cam: CameraRes = _get_cam_res()
	_scan_subject_in_viewfinder()

	var subject_tag: StringName = &"cyber_midnight"
	var subject_id: String = "ambient"
	var subject_label: String = "Ambient Night"
	var detected_tags: Array[String] = ["street"]
	var primary_tag: String = "street"
	var is_blank: bool = (detected_subject == null)

	var subject_pts: float = 5.0
	var framing_pts: float = 6.0

	var capture_pos: Vector2 = viewfinder_panel.position
	var vf_rect := Rect2(capture_pos, Vector2(VIEWFINDER_SIZE))
	if detected_subject != null:
		subject_tag = StringName(detected_info.get("subject_tag", &"cyber_midnight"))
		subject_id = String(detected_info.get("subject_id", String(subject_tag)))
		subject_label = String(detected_info.get("subject_label", String(subject_tag).replace("_", " ").capitalize()))
		detected_tags.clear()
		for tv: Variant in Array(detected_info.get("photo_tags", ["street"])):
			var ts: String = String(tv)
			if not ts.is_empty() and not detected_tags.has(ts):
				detected_tags.append(ts)
		if detected_tags.is_empty():
			detected_tags.append("street")
		primary_tag = detected_tags[0]

		subject_pts = 25.0
		var u: float = clampf((detected_screen_pos.x - vf_rect.position.x) / vf_rect.size.x, 0.0, 1.0)
		var v: float = clampf((detected_screen_pos.y - vf_rect.position.y) / vf_rect.size.y, 0.0, 1.0)
		var uv := Vector2(u, v)
		var best_comp_dist: float = uv.distance_to(Vector2(0.5, 0.5))
		var thirds_pts: Array[Vector2] = [
			Vector2(1.0 / 3.0, 1.0 / 3.0),
			Vector2(2.0 / 3.0, 1.0 / 3.0),
			Vector2(1.0 / 3.0, 2.0 / 3.0),
			Vector2(2.0 / 3.0, 2.0 / 3.0),
		]
		for tp: Vector2 in thirds_pts:
			best_comp_dist = minf(best_comp_dist, uv.distance_to(tp))
		var comp_q: float = clampf(1.0 - (best_comp_dist / 0.48), 0.25, 1.0)
		var zoom_bonus: float = clampf((current_zoom - 1.0) * 0.22, 0.0, 0.15)
		framing_pts = clampf(round((comp_q * 0.85 + zoom_bonus) * 20.0), 4.0, 20.0)

	var sway_penalty: float = 0.0
	if current_sway.length() > 5.5 and not is_holding_breath:
		sway_penalty = minf(4.0, (current_sway.length() - 5.5) * 0.45)
	var focus_pts: float = clampf(compute_focus_score(cam) * 25.0 - sway_penalty, 2.0, 25.0)

	var noise_f: float = cam.noise_factor if cam != null else 0.75
	var iso_noise_pen: float = noise_f * (float(current_iso) / 1600.0) * 3.0
	var exposure_pts: float = clampf(compute_exposure_score(cam) * 20.0 - iso_noise_pen, 2.0, 20.0)

	var skill_lvl: int = GameState.get_photo_skill_level() if (is_inside_tree() and has_node("/root/GameState")) else 0
	var skill_pts: float = clampf(float(skill_lvl), 0.0, 10.0)

	var raw_uncapped: int = int(round(subject_pts + framing_pts + focus_pts + exposure_pts + skill_pts))
	var cam_cap: int = cam.max_raw_score if cam != null else 52
	var total_score: int = clampi(raw_uncapped, 10, cam_cap)
	var was_capped: bool = raw_uncapped > cam_cap
	var cam_mult: float = cam.payout_multiplier if cam != null else 0.85

	var meta: Dictionary = {
		"subject_id": subject_id,
		"subject_label": subject_label,
		"detected_tags": detected_tags,
		"primary_tag": primary_tag,
		"camera_id": String(cam.id) if cam != null else "starter_potato_cam",
		"is_blank": is_blank,
		"breakdown": {
			"subject": int(round(subject_pts)),
			"framing": int(round(framing_pts)),
			"focus": int(round(focus_pts)),
			"exposure": int(round(exposure_pts)),
			"skill": int(round(skill_pts)),
			"uncapped": raw_uncapped,
			"cap": cam_cap,
			"capped": was_capped,
		},
		"ideal_grade": _compute_ideal_grade(cam),
	}

	var saved_path: String = await _save_cropped_snapshot(cam, capture_pos)
	_capturing_photo = false
	if not active or (is_inside_tree() and has_node("/root/GameState") and GameState.input_mode != GameState.InputMode.CAMERA):
		_force_close_camera()
		return
	flash_alpha = 0.85
	if shutter_flash != null:
		shutter_flash.color.a = flash_alpha

	if is_inside_tree() and has_node("/root/GameState"):
		GameState.advance_minutes(10)
		var prev_xp: int = GameState.photo_skill_xp
		var entry: Dictionary = GameState.record_photo(subject_tag, total_score, saved_path, cam_mult, meta)
		var gained_xp: int = GameState.photo_skill_xp - prev_xp
		_show_breakdown(entry, gained_xp, was_capped, cam_cap)


func _show_breakdown(entry: Dictionary, gained_xp: int, was_capped: bool, cam_cap: int) -> void:
	if breakdown_panel == null:
		return
	var raw_score: int = int(entry.get("raw_score", entry.get("score", 0)))
	var grade: String = GameState.get_photo_grade(raw_score) if (is_inside_tree() and has_node("/root/GameState")) else "D"
	bd_title_label.text = "RAW SCORE: %d/100 (%s)" % [raw_score, grade]
	bd_cap_badge.text = "CAP %d" % cam_cap
	bd_cap_badge.visible = was_capped

	var bd: Dictionary = Dictionary(entry.get("breakdown", {}))
	var max_map: Dictionary = {"subject": 25, "framing": 20, "focus": 25, "exposure": 20, "skill": 10}
	for k: String in max_map.keys():
		var v: int = int(bd.get(k, 0))
		if bd_bars.has(k):
			(bd_bars[k] as ProgressBar).value = float(v)
		if bd_val_labels.has(k):
			(bd_val_labels[k] as Label).text = "%d/%d" % [v, int(max_map[k])]

	var ptag: String = String(entry.get("primary_tag", "street"))
	var short_tag: String = ptag.to_upper()
	if is_inside_tree() and has_node("/root/GameState"):
		var cdef: Dictionary = GameState.get_photo_category_def(ptag)
		if not cdef.is_empty():
			short_tag = String(cdef.get("short", short_tag))
	bd_meta_label.text = "Tag: [%s]   +%d Photo XP" % [short_tag, gained_xp]
	bd_footer_label.text = "$0 — Polish in NEONLAB & pitch to clients!"

	breakdown_visible = true
	breakdown_timer = BREAKDOWN_AUTO_HIDE
	breakdown_panel.visible = true


func _hide_breakdown() -> void:
	breakdown_visible = false
	breakdown_timer = 0.0
	if breakdown_panel != null:
		breakdown_panel.visible = false


func _save_cropped_snapshot(cam: CameraRes, capture_pos: Vector2) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://photos"))
	var album_num: int = 1
	if is_inside_tree() and has_node("/root/GameState"):
		album_num = GameState.photo_album.size() + 1
	var file_path: String = "user://photos/snap_%d_%d.png" % [int(Time.get_unix_time_from_system()), album_num]
	var vp: Viewport = get_viewport() if is_inside_tree() else null
	if vp == null:
		return file_path

	var prev_chrome_vis: bool = vf_chrome_root.visible if vf_chrome_root != null else false
	var prev_bd_vis: bool = breakdown_panel.visible if breakdown_panel != null else false
	var prev_flash_a: float = shutter_flash.color.a if shutter_flash != null else 0.0
	if vf_chrome_root != null:
		vf_chrome_root.visible = false
	if breakdown_panel != null:
		breakdown_panel.visible = false
	if shutter_flash != null:
		shutter_flash.color.a = 0.0

	if is_inside_tree() and DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		await RenderingServer.frame_post_draw

	var tex: Texture2D = vp.get_texture()
	var img: Image = tex.get_image() if tex != null else null

	if active:
		if vf_chrome_root != null:
			vf_chrome_root.visible = prev_chrome_vis
		if breakdown_panel != null:
			breakdown_panel.visible = prev_bd_vis
		if shutter_flash != null:
			shutter_flash.color.a = prev_flash_a
	else:
		if vf_chrome_root != null:
			vf_chrome_root.visible = false
		if breakdown_panel != null:
			breakdown_panel.visible = false
		if shutter_flash != null:
			shutter_flash.color.a = 0.0

	if img == null or img.is_empty():
		return file_path

	var border_inset: int = 2
	var inner_w: int = maxi(8, VIEWFINDER_SIZE.x - border_inset * 2)
	var inner_h: int = maxi(8, VIEWFINDER_SIZE.y - border_inset * 2)
	var x: int = clampi(int(capture_pos.x) + border_inset, 0, maxi(0, img.get_width() - inner_w))
	var y: int = clampi(int(capture_pos.y) + border_inset, 0, maxi(0, img.get_height() - inner_h))
	var rect := Rect2i(
		x,
		y,
		mini(inner_w, img.get_width()),
		mini(inner_h, img.get_height())
	)
	var cropped: Image = img.get_region(rect)
	if cropped != null and not cropped.is_empty():
		if cropped.is_compressed():
			cropped.decompress()
		if cam != null and cam.lens_softness > 0.05:
			var orig_w: int = cropped.get_width()
			var orig_h: int = cropped.get_height()
			var shrink: float = clampf(1.0 - cam.lens_softness * 0.48, 0.55, 0.95)
			var sw: int = maxi(16, int(round(float(orig_w) * shrink)))
			var sh: int = maxi(16, int(round(float(orig_h) * shrink)))
			cropped.resize(sw, sh, Image.INTERPOLATE_BILINEAR)
			cropped.resize(orig_w, orig_h, Image.INTERPOLATE_NEAREST)

			var cast: Color = cam.color_cast
			var noise_amp: float = clampf(cam.noise_factor * (float(current_iso) / 1600.0) * 0.09, 0.0, 0.11)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(Time.get_ticks_usec())
			for py: int in range(cropped.get_height()):
				for px: int in range(cropped.get_width()):
					var c: Color = cropped.get_pixel(px, py)
					var grain: float = rng.randf_range(-noise_amp, noise_amp) if noise_amp > 0.005 else 0.0
					c.r = clampf(c.r * cast.r + grain, 0.0, 1.0)
					c.g = clampf(c.g * cast.g + grain, 0.0, 1.0)
					c.b = clampf(c.b * cast.b + grain, 0.0, 1.0)
					cropped.set_pixel(px, py, c)
		cropped.save_png(file_path)
	return file_path
