extends CanvasLayer
## Crisp HD pixel HUD for Neon Bosphorus (640x360).
## Shows Road to $1,000,000 progress, Zone/Day/Time, Survival/Networking,
## Clickable Quick-Dock pixel buttons (Bag, Look, Skills, NPCs, Map, Phone),
## VA-11 Hall-A style 96x96 Portrait Dialogue Box, and top-layer Toasts.

const DOCK_ITEMS: Array[Dictionary] = [
	{"tab": 0, "icon": "res://assets/ui/icons/tab_bag.png", "tip": "Bag [I]", "key": "I"},
	{"tab": 1, "icon": "res://assets/ui/icons/tab_wardrobe.png", "tip": "Wardrobe / Look [O]", "key": "O"},
	{"tab": 2, "icon": "res://assets/ui/icons/tab_skills.png", "tip": "Skills [H]", "key": "H"},
	{"tab": 3, "icon": "res://assets/ui/icons/tab_npcs.png", "tip": "NPCs [N]", "key": "N"},
	{"tab": 4, "icon": "res://assets/ui/icons/tab_map.png", "tip": "Map [M]", "key": "M"},
	{"tab": 5, "icon": "res://assets/ui/icons/tab_phone.png", "tip": "Phone [TAB]", "key": "P"},
]

var hud_chrome: Control
var toast_layer: CanvasLayer
var money_label: Label
var goal_bar: ProgressBar
var stats_label: Label
var quest_label: Label
var hint_label: Label
var toast_label: Label
var toast_panel: PanelContainer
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
	EventBus.input_mode_changed.connect(_on_input_mode_changed)
	_refresh_all()


func _on_input_mode_changed(mode_int: int) -> void:
	var hide_chrome: bool = (mode_int == int(GameState.InputMode.HUB) or mode_int == int(GameState.InputMode.PC_DESKTOP))
	if hud_chrome != null:
		hud_chrome.visible = not hide_chrome
	if toast_panel != null:
		toast_panel.position = Vector2(170, 326) if hide_chrome else Vector2(170, 42)


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	hud_chrome = Control.new()
	hud_chrome.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud_chrome)

	# Top-left: Road to $1M wallet card
	var wallet_panel := _make_card(Color(0.06, 0.05, 0.14, 0.90), Color("#45f0ff"))
	wallet_panel.position = Vector2(10, 8)
	wallet_panel.custom_minimum_size = Vector2(210, 32)
	hud_chrome.add_child(wallet_panel)

	var wbox := VBoxContainer.new()
	wbox.add_theme_constant_override("separation", 3)
	wallet_panel.add_child(wbox)

	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 10)
	money_label.add_theme_color_override("font_color", Color("#5ef2b3"))
	wbox.add_child(money_label)

	goal_bar = ProgressBar.new()
	goal_bar.max_value = 100.0
	goal_bar.show_percentage = false
	goal_bar.custom_minimum_size = Vector2(194, 5)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#18132e")
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#45f0ff")
	goal_bar.add_theme_stylebox_override("background", bar_bg)
	goal_bar.add_theme_stylebox_override("fill", bar_fill)
	wbox.add_child(goal_bar)

	# Top-right: Zone clock, survival & networking card
	var stats_panel := _make_card(Color(0.06, 0.05, 0.14, 0.90), Color("#ff529d"))
	stats_panel.position = Vector2(416, 8)
	stats_panel.custom_minimum_size = Vector2(214, 32)
	hud_chrome.add_child(stats_panel)

	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 9)
	stats_label.add_theme_color_override("font_color", Color("#fff4fc"))
	stats_panel.add_child(stats_label)

	# Bottom-left quest tracker pill
	var quest_pill := _make_card(Color(0.06, 0.05, 0.14, 0.85), Color("#ffd166"))
	quest_pill.position = Vector2(10, 312)
	hud_chrome.add_child(quest_pill)

	quest_label = Label.new()
	quest_label.add_theme_font_size_override("font_size", 8)
	quest_label.add_theme_color_override("font_color", Color("#ffd166"))
	quest_pill.add_child(quest_label)

	# Bottom-right CLICKABLE Quick-Dock (pixel icons for Bag / Look / Skills / NPCs / Map / Phone!)
	var dock_card := PanelContainer.new()
	dock_card.position = Vector2(422, 304)
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(0.09, 0.07, 0.20, 0.94)
	ds.border_color = Color("#ff529d")
	ds.set_border_width_all(1)
	ds.content_margin_left = 4
	ds.content_margin_right = 4
	ds.content_margin_top = 3
	ds.content_margin_bottom = 3
	dock_card.add_theme_stylebox_override("panel", ds)
	hud_chrome.add_child(dock_card)

	var dock_row := HBoxContainer.new()
	dock_row.add_theme_constant_override("separation", 3)
	dock_card.add_child(dock_row)

	for d: Dictionary in DOCK_ITEMS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(31, 28)
		btn.tooltip_text = String(d["tip"])
		var b_norm := StyleBoxFlat.new()
		b_norm.bg_color = Color("#241a42")
		b_norm.border_color = Color("#704ca8")
		b_norm.set_border_width_all(1)
		var b_hov := StyleBoxFlat.new()
		b_hov.bg_color = Color("#3e286b")
		b_hov.border_color = Color("#45f0ff")
		b_hov.set_border_width_all(1)
		btn.add_theme_stylebox_override("normal", b_norm)
		btn.add_theme_stylebox_override("hover", b_hov)
		btn.add_theme_stylebox_override("pressed", b_hov)
		btn.add_theme_stylebox_override("focus", b_hov)
		var p: String = String(d["icon"])
		if ResourceLoader.exists(p):
			var ir := TextureRect.new()
			ir.texture = load(p) as Texture2D
			ir.position = Vector2(7, 2)
			ir.size = Vector2(16, 16)
			ir.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ir.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(ir)
		var kl := Label.new()
		kl.text = String(d["key"])
		kl.position = Vector2(1, 16)
		kl.size = Vector2(29, 11)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kl.add_theme_font_size_override("font_size", 6)
		kl.add_theme_color_override("font_color", Color("#ffd166"))
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(kl)
		var target_tab: int = int(d["tab"])
		btn.pressed.connect(func() -> void: EventBus.hub_toggled.emit(target_tab))
		dock_row.add_child(btn)

	# Bottom bar: compact controls hint
	var hint_bg := ColorRect.new()
	hint_bg.position = Vector2(0, 340)
	hint_bg.size = Vector2(640, 20)
	hint_bg.color = Color(0.04, 0.03, 0.10, 0.80)
	hint_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_chrome.add_child(hint_bg)

	hint_label = Label.new()
	hint_label.position = Vector2(12, 343)
	hint_label.text = "[WASD] Move  [E] Use  [B] Arrange  [C] Camera   •   Click icons → Bag [I] / Look [O] / Hub [H] / NPCs [N] / Map [M]"
	hint_label.add_theme_font_size_override("font_size", 8)
	hint_label.add_theme_color_override("font_color", Color(0.86, 0.88, 0.98, 0.95))
	hud_chrome.add_child(hint_label)

	# Separate high-layer Toast Banner so feedback shows cleanly ABOVE HubUI & PCDesktopUI!
	toast_layer = CanvasLayer.new()
	toast_layer.layer = 30
	add_child(toast_layer)

	toast_panel = _make_card(Color(0.08, 0.05, 0.18, 0.95), Color("#ff529d"))
	toast_panel.position = Vector2(170, 42)
	toast_panel.custom_minimum_size = Vector2(300, 22)
	toast_panel.visible = false
	toast_layer.add_child(toast_panel)

	toast_label = Label.new()
	toast_label.custom_minimum_size = Vector2(284, 14)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 9)
	toast_panel.add_child(toast_label)

	# Bottom dialogue box (VA-11 Hall-A / Stardew style with 96x96 portrait)
	dialogue_panel = _make_card(Color(0.06, 0.05, 0.14, 0.96), Color("#45f0ff"))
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
	dialogue_speaker.add_theme_color_override("font_color", Color("#ff529d"))
	dcol.add_child(dialogue_speaker)

	dialogue_text = Label.new()
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_text.add_theme_font_size_override("font_size", 10)
	dialogue_text.add_theme_color_override("font_color", Color("#fff4fc"))
	dcol.add_child(dialogue_text)

	var cont_lbl := Label.new()
	cont_lbl.text = "[E / SPACE] Continue   [ESC] Close"
	cont_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cont_lbl.add_theme_font_size_override("font_size", 8)
	cont_lbl.add_theme_color_override("font_color", Color("#45f0ff"))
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
		if toast_timer <= 0.0 and toast_panel != null:
			toast_panel.visible = false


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
	stats_label.text = "%s  Day %d  %02d:%02d  Net T%d\nHP %d  Food %d  EN %d  Bag %d/%d" % [
		zone_name,
		GameState.day,
		GameState.hour,
		GameState.minute,
		GameState.get_networking_tier(),
		GameState.health,
		GameState.hunger,
		GameState.energy,
		GameState.inventory.size(),
		GameState.bag_slots,
	]


func _on_quests_updated(_a: Variant = null, _b: Variant = null) -> void:
	_refresh_quest_label()
	_update_stats_label()


func _refresh_quest_label() -> void:
	if GameState.active_quests.is_empty():
		quest_label.text = "Walk to PC desk [E] or click icons →"
	else:
		var first_key: String = String(GameState.active_quests.keys()[0])
		var q: Dictionary = GameState.active_quests[first_key]
		quest_label.text = "Quest: %s ($%d)" % [String(q.get("title", "")), int(q.get("reward_money", 0))]


func _show_toast(message: String, accent_color: Color) -> void:
	toast_label.text = message
	toast_label.add_theme_color_override("font_color", accent_color)
	toast_panel.visible = true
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
