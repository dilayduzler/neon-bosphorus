extends CanvasLayer
## Crisp HD pixel HUD for Neon Bosphorus (640x360).
## Shows Road to $1,000,000 progress, Zone/Day/Time, Energy, Active Side Quest,
## VA-11 Hall-A style 96x96 Portrait Dialogue Box, and Toasts.
## Strictly isolated via GameState.InputMode.

var money_label: Label
var goal_bar: ProgressBar
var stats_label: Label
var quest_label: Label
var hint_label: Label
var toast_label: Label
var toast_timer: float = 0.0

var dialogue_panel: PanelContainer
var dialogue_portrait: TextureRect
var dialogue_speaker: Label
var dialogue_text: Label
var queued_lines: PackedStringArray = PackedStringArray()
var line_index: int = 0


func _ready() -> void:
	layer = 10
	_build_hud()
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.energy_changed.connect(_on_energy_changed)
	EventBus.health_changed.connect(_on_survival_changed)
	EventBus.hunger_changed.connect(_on_survival_changed)
	EventBus.networking_changed.connect(_on_networking_changed)
	EventBus.day_time_changed.connect(_on_day_time_changed)
	EventBus.quest_accepted.connect(_on_quests_updated)
	EventBus.quest_completed.connect(_on_quests_updated)
	EventBus.toast_requested.connect(_show_toast)
	EventBus.dialogue_requested.connect(_open_dialogue)
	_refresh_all()


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left: Road to $1M wallet card
	var wallet_panel := _make_card(Color(0.05, 0.06, 0.13, 0.88), Color(0.28, 0.96, 1.0, 0.85))
	wallet_panel.position = Vector2(10, 8)
	wallet_panel.custom_minimum_size = Vector2(210, 32)
	root.add_child(wallet_panel)

	var wbox := VBoxContainer.new()
	wbox.add_theme_constant_override("separation", 3)
	wallet_panel.add_child(wbox)

	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 10)
	money_label.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	wbox.add_child(money_label)

	goal_bar = ProgressBar.new()
	goal_bar.max_value = 100.0
	goal_bar.show_percentage = false
	goal_bar.custom_minimum_size = Vector2(194, 5)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.12, 0.15, 0.26, 1.0)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.28, 0.96, 1.0, 1.0)
	goal_bar.add_theme_stylebox_override("background", bar_bg)
	goal_bar.add_theme_stylebox_override("fill", bar_fill)
	wbox.add_child(goal_bar)

	# Top-right: Zone clock, survival & networking card
	var stats_panel := _make_card(Color(0.05, 0.06, 0.13, 0.88), Color(1.0, 0.30, 0.70, 0.85))
	stats_panel.position = Vector2(416, 8)
	stats_panel.custom_minimum_size = Vector2(214, 32)
	root.add_child(stats_panel)

	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 9)
	stats_label.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	stats_panel.add_child(stats_label)

	# Bottom-left quest tracker pill
	var quest_pill := _make_card(Color(0.05, 0.06, 0.13, 0.78), Color(1.0, 0.77, 0.36, 0.75))
	quest_pill.position = Vector2(10, 314)
	root.add_child(quest_pill)

	quest_label = Label.new()
	quest_label.add_theme_font_size_override("font_size", 9)
	quest_label.add_theme_color_override("font_color", Color(1.0, 0.77, 0.36))
	quest_pill.add_child(quest_label)

	# Toast banner
	toast_label = Label.new()
	toast_label.position = Vector2(160, 44)
	toast_label.custom_minimum_size = Vector2(320, 18)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 10)
	toast_label.add_theme_color_override("font_shadow_color", Color(0.04, 0.05, 0.10, 0.95))
	toast_label.add_theme_constant_override("shadow_offset_y", 1)
	toast_label.visible = false
	root.add_child(toast_label)

	# Bottom bar: controls hint
	var hint_bg := ColorRect.new()
	hint_bg.position = Vector2(0, 340)
	hint_bg.size = Vector2(640, 20)
	hint_bg.color = Color(0.03, 0.04, 0.09, 0.76)
	hint_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_bg)

	hint_label = Label.new()
	hint_label.position = Vector2(12, 343)
	hint_label.text = "[WASD] Move   [E] Interact   [O] Wardrobe   [C] Camera   [SPACE] Snap   [TAB] Phone   [F5] Save"
	hint_label.add_theme_font_size_override("font_size", 9)
	hint_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98, 0.95))
	root.add_child(hint_label)

	# Bottom dialogue box (VA-11 Hall-A / Stardew style with 96x96 portrait)
	dialogue_panel = _make_card(Color(0.05, 0.06, 0.13, 0.96), Color(0.28, 0.96, 1.0, 0.95))
	dialogue_panel.position = Vector2(56, 224)
	dialogue_panel.custom_minimum_size = Vector2(528, 110)
	dialogue_panel.size = Vector2(528, 110)
	dialogue_panel.visible = false
	root.add_child(dialogue_panel)

	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 10)
	dialogue_panel.add_child(drow)

	dialogue_portrait = TextureRect.new()
	dialogue_portrait.custom_minimum_size = Vector2(96, 96)
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	drow.add_child(dialogue_portrait)

	var dcol := VBoxContainer.new()
	dcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dcol.add_theme_constant_override("separation", 4)
	drow.add_child(dcol)

	dialogue_speaker = Label.new()
	dialogue_speaker.add_theme_font_size_override("font_size", 11)
	dialogue_speaker.add_theme_color_override("font_color", Color(1.0, 0.30, 0.70))
	dcol.add_child(dialogue_speaker)

	dialogue_text = Label.new()
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_text.add_theme_font_size_override("font_size", 10)
	dialogue_text.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	dcol.add_child(dialogue_text)

	var cont_lbl := Label.new()
	cont_lbl.text = "[E / SPACE] Continue   [ESC] Close"
	cont_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cont_lbl.add_theme_font_size_override("font_size", 8)
	cont_lbl.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0, 0.85))
	dcol.add_child(cont_lbl)


func _make_card(bg: Color, border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not dialogue_panel.visible or GameState.input_mode != GameState.InputMode.DIALOGUE:
		return
	if event.is_action_pressed("ui_cancel"):
		_close_dialogue()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("camera_shutter"):
		line_index += 1
		if line_index < queued_lines.size():
			dialogue_text.text = queued_lines[line_index]
		else:
			_close_dialogue()
		get_viewport().set_input_as_handled()


func _refresh_all() -> void:
	_on_money_changed(GameState.money, 0)
	_on_energy_changed(GameState.energy, GameState.max_energy)
	_on_day_time_changed(GameState.day, GameState.hour, GameState.minute)
	_refresh_quest_label()


func _on_money_changed(new_total: int, _delta: int) -> void:
	money_label.text = "$%s / $1,000,000  (Rep %d)" % [_format_commas(new_total), GameState.reputation]
	goal_bar.value = maxf(GameState.get_goal_progress() * 100.0, 1.5 if new_total > 0 else 0.0)


func _on_energy_changed(_cur: int, _mx: int) -> void:
	_update_stats_label()


func _on_survival_changed(_cur: int, _mx: int) -> void:
	_update_stats_label()


func _on_networking_changed(_total: int, _tier: int) -> void:
	_update_stats_label()


func _on_day_time_changed(_d: int, _h: int, _m: int) -> void:
	_update_stats_label()


func _update_stats_label() -> void:
	var zone_name: String = "Lofi Apt"
	var cur_scene: Node = get_tree().current_scene if get_tree() != null else null
	if cur_scene == null and get_parent() != null:
		cur_scene = get_parent()
	if cur_scene != null:
		var lower_name: String = cur_scene.name.to_lower()
		if lower_name.contains("galata"):
			zone_name = "Galata"
		elif lower_name.contains("main") or lower_name.contains("karakoy"):
			zone_name = "Karakoy"
		else:
			zone_name = "Lofi Apt"
	stats_label.text = "%s  Day %d  %02d:%02d  Net T%d\nHP %d  Food %d  EN %d  Pic %d" % [
		zone_name,
		GameState.day,
		GameState.hour,
		GameState.minute,
		GameState.get_networking_tier(),
		GameState.health,
		GameState.hunger,
		GameState.energy,
		GameState.photo_album.size(),
	]


func _on_quests_updated(_a: Variant = null, _b: Variant = null) -> void:
	_refresh_quest_label()
	_update_stats_label()


func _refresh_quest_label() -> void:
	if GameState.active_quests.is_empty():
		quest_label.text = "Look out the window [E] or press [C] to snap the city skyline!"
	else:
		var first_key: String = String(GameState.active_quests.keys()[0])
		var q: Dictionary = GameState.active_quests[first_key]
		quest_label.text = "Quest: %s ($%d)" % [String(q.get("title", "")), int(q.get("reward_money", 0))]


func _show_toast(message: String, accent_color: Color) -> void:
	toast_label.text = message
	toast_label.add_theme_color_override("font_color", accent_color)
	toast_label.visible = true
	toast_timer = 3.2


func _open_dialogue(speaker: String, lines: PackedStringArray, portrait_path: String) -> void:
	if GameState.input_mode != GameState.InputMode.EXPLORE and GameState.input_mode != GameState.InputMode.DIALOGUE:
		return
	queued_lines = lines
	line_index = 0
	dialogue_speaker.text = speaker
	dialogue_text.text = lines[0] if not lines.is_empty() else ""
	if ResourceLoader.exists(portrait_path):
		dialogue_portrait.texture = load(portrait_path) as Texture2D
	dialogue_panel.visible = true
	GameState.set_input_mode(GameState.InputMode.DIALOGUE)


func _close_dialogue() -> void:
	dialogue_panel.visible = false
	if GameState.input_mode == GameState.InputMode.DIALOGUE:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _format_commas(value: int) -> String:
	var s: String = str(value)
	var out: String = ""
	var count: int = 0
	for i: int in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return out
