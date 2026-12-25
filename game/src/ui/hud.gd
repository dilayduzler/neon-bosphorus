extends CanvasLayer
## Crisp pixel HUD for Neon Bosphorus:
## Shows Road to $1,000,000 progress, Day/Time, Energy, Active Side Quest, Dialogue Box, and Toasts.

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

	# Top-left: Road to $1M wallet card (compact top bar)
	var wallet_panel := _make_card(Color(0.05, 0.06, 0.13, 0.90), Color(0.28, 0.96, 1.0, 0.85))
	wallet_panel.position = Vector2(6, 4)
	wallet_panel.custom_minimum_size = Vector2(180, 26)
	root.add_child(wallet_panel)

	var wbox := VBoxContainer.new()
	wbox.add_theme_constant_override("separation", 2)
	wallet_panel.add_child(wbox)

	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 9)
	money_label.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	wbox.add_child(money_label)

	goal_bar = ProgressBar.new()
	goal_bar.max_value = 100.0
	goal_bar.show_percentage = false
	goal_bar.custom_minimum_size = Vector2(166, 4)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.12, 0.15, 0.26, 1.0)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.28, 0.96, 1.0, 1.0)
	goal_bar.add_theme_stylebox_override("background", bar_bg)
	goal_bar.add_theme_stylebox_override("fill", bar_fill)
	wbox.add_child(goal_bar)

	# Top-right: Istanbul clock & energy
	var stats_panel := _make_card(Color(0.05, 0.06, 0.13, 0.90), Color(1.0, 0.30, 0.70, 0.85))
	stats_panel.position = Vector2(314, 4)
	stats_panel.custom_minimum_size = Vector2(160, 26)
	root.add_child(stats_panel)

	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 8)
	stats_label.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	stats_panel.add_child(stats_label)

	# Side quest tracker (bottom-left above control hints)
	quest_label = Label.new()
	quest_label.position = Vector2(8, 240)
	quest_label.add_theme_font_size_override("font_size", 8)
	quest_label.add_theme_color_override("font_color", Color(1.0, 0.77, 0.36))
	root.add_child(quest_label)

	# Toast banner
	toast_label = Label.new()
	toast_label.position = Vector2(120, 34)
	toast_label.custom_minimum_size = Vector2(240, 16)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 9)
	toast_label.visible = false
	root.add_child(toast_label)

	# Bottom bar: controls hint
	hint_label = Label.new()
	hint_label.position = Vector2(8, 254)
	hint_label.text = "[WASD] Move  [E] Interact  [C] Cam  [SPACE] Snap  [TAB] Phone  [F5] Save"
	hint_label.add_theme_font_size_override("font_size", 8)
	hint_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.94, 0.9))
	root.add_child(hint_label)

	# Bottom dialogue box (Stardew-style with 64x64 portrait)
	dialogue_panel = _make_card(Color(0.05, 0.06, 0.12, 0.95), Color(0.28, 0.96, 1.0, 0.95))
	dialogue_panel.position = Vector2(24, 176)
	dialogue_panel.custom_minimum_size = Vector2(432, 74)
	dialogue_panel.visible = false
	root.add_child(dialogue_panel)

	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 8)
	dialogue_panel.add_child(drow)

	dialogue_portrait = TextureRect.new()
	dialogue_portrait.custom_minimum_size = Vector2(64, 64)
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	drow.add_child(dialogue_portrait)

	var dcol := VBoxContainer.new()
	dcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drow.add_child(dcol)

	dialogue_speaker = Label.new()
	dialogue_speaker.add_theme_font_size_override("font_size", 10)
	dialogue_speaker.add_theme_color_override("font_color", Color(1.0, 0.30, 0.70))
	dcol.add_child(dialogue_speaker)

	dialogue_text = Label.new()
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.add_theme_font_size_override("font_size", 9)
	dialogue_text.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	dcol.add_child(dialogue_text)


func _make_card(bg: Color, border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = 6
	style.content_margin_right = 6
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
	if dialogue_panel.visible and (event.is_action_pressed("interact") or event.is_action_pressed("camera_shutter")):
		line_index += 1
		if line_index < queued_lines.size():
			dialogue_text.text = queued_lines[line_index]
		else:
			dialogue_panel.visible = false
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


func _on_day_time_changed(_d: int, _h: int, _m: int) -> void:
	_update_stats_label()


func _update_stats_label() -> void:
	var zone_name: String = "Karakoy"
	var cur_scene: Node = get_tree().current_scene if get_tree() != null else null
	if cur_scene == null and get_parent() != null:
		cur_scene = get_parent()
	if cur_scene != null and cur_scene.name.to_lower().contains("galata"):
		zone_name = "Galata"
	stats_label.text = "%s  Day %d  %02d:%02d\nEnergy %d/%d  Photos %d" % [
		zone_name,
		GameState.day,
		GameState.hour,
		GameState.minute,
		GameState.energy,
		GameState.max_energy,
		GameState.photo_album.size(),
	]


func _on_quests_updated(_a: Variant = null, _b: Variant = null) -> void:
	_refresh_quest_label()
	_update_stats_label()


func _refresh_quest_label() -> void:
	if GameState.active_quests.is_empty():
		quest_label.text = "Tip: Talk to Deniz at the neon cafe for a side quest!"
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
	queued_lines = lines
	line_index = 0
	dialogue_speaker.text = speaker
	dialogue_text.text = lines[0] if not lines.is_empty() else ""
	if ResourceLoader.exists(portrait_path):
		dialogue_portrait.texture = load(portrait_path) as Texture2D
	dialogue_panel.visible = true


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
