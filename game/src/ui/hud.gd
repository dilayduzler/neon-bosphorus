extends CanvasLayer
## Crisp HD pixel HUD for Neon Bosphorus (640x360) — UI v3
## - Bottom-center Stardew-style Inventory Hotbar (clickable live Bag slots!)
## - Minimal, non-distracting vertical quick-link list tucked under wallet
## - Clean world chrome hiding when Cyberpunk Phone Hub or Bosphorus OS is open
## - Top-layer Toasts (layer 30) and VA-11 Hall-A style Dialogue Box

const ITEM_ICON_PATHS: Dictionary = {
	"simit": "res://assets/ui/items/item_simit.png",
	"cay_cup": "res://assets/ui/items/item_cay_cup.png",
	"midnight_ramen": "res://assets/ui/items/item_midnight_ramen.png",
	"film_roll": "res://assets/ui/items/item_film_roll.png",
	"mochi_treat": "res://assets/ui/items/item_mochi_treat.png",
	"usb_drive": "res://assets/ui/items/item_usb_drive.png",
}

const PHONE_LINKS: Array[Dictionary] = [
	{"tab": 0, "label": "Bag [I]"},
	{"tab": 1, "label": "Look [O]"},
	{"tab": 2, "label": "Skills [H]"},
	{"tab": 3, "label": "NPCs [N]"},
	{"tab": 4, "label": "Gigs [Q]"},
	{"tab": 5, "label": "Album"},
	{"tab": 6, "label": "Map [M]"},
]

var hud_chrome: Control
var link_col: VBoxContainer
var toast_layer: CanvasLayer
var money_label: Label
var goal_bar: ProgressBar
var stats_label: Label
var buff_pill: PanelContainer
var buff_pill_label: Label
var quest_label: Label
var hotbar_row: HBoxContainer
var held_pill: PanelContainer
var held_pill_label: Label
var toast_label: Label
var toast_panel: PanelContainer
var toast_timer: float = 0.0
var _item_tex: Dictionary = {}

var dialogue_panel: PanelContainer
var dialogue_portrait: TextureRect
var dialogue_speaker: Label
var dialogue_text: Label
var queued_lines: PackedStringArray = PackedStringArray()
var line_index: int = 0


func _ready() -> void:
	layer = 10
	for k: String in ITEM_ICON_PATHS.keys():
		var p: String = String(ITEM_ICON_PATHS[k])
		if ResourceLoader.exists(p):
			_item_tex[k] = load(p) as Texture2D
	_build_hud()
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	EventBus.energy_changed.connect(_on_energy_changed)
	EventBus.health_changed.connect(_on_survival_changed)
	EventBus.hunger_changed.connect(_on_survival_changed)
	EventBus.networking_changed.connect(_on_networking_changed)
	EventBus.day_time_changed.connect(_on_day_time_changed)
	EventBus.apartment_changed.connect(_on_apartment_changed)
	EventBus.buffs_changed.connect(_update_stats_label)
	EventBus.quest_accepted.connect(_on_quests_updated)
	EventBus.quest_completed.connect(_on_quests_updated)
	EventBus.photo_gigs_changed.connect(_refresh_quest_label)
	EventBus.inventory_changed.connect(_refresh_hotbar)
	EventBus.hotbar_slot_changed.connect(_on_hotbar_slot_changed)
	EventBus.toast_requested.connect(_show_toast)
	EventBus.dialogue_requested.connect(_open_dialogue)
	EventBus.player_fainted.connect(func(_fee: int) -> void: _close_dialogue())
	EventBus.input_mode_changed.connect(_on_input_mode_changed)
	_refresh_all()


func _on_input_mode_changed(mode_int: int) -> void:
	if dialogue_panel != null and dialogue_panel.visible and mode_int != int(GameState.InputMode.DIALOGUE):
		dialogue_panel.visible = false
	var hide_chrome: bool = (
		mode_int == int(GameState.InputMode.HUB)
		or mode_int == int(GameState.InputMode.PC_DESKTOP)
		or mode_int == int(GameState.InputMode.CAMERA)
	)
	if hud_chrome != null:
		hud_chrome.visible = not hide_chrome
	if link_col != null:
		link_col.visible = (mode_int != int(GameState.InputMode.BUILD))
	if toast_panel != null:
		if mode_int == int(GameState.InputMode.HUB):
			toast_panel.position = Vector2(170, 2)
		elif mode_int == int(GameState.InputMode.PC_DESKTOP):
			toast_panel.position = Vector2(170, 22)
		elif mode_int == int(GameState.InputMode.CAMERA):
			toast_panel.position = Vector2(170, 326)
		else:
			toast_panel.position = Vector2(170, 42)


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
	var wallet_panel := _make_card(Color(0.06, 0.05, 0.14, 0.88), Color("#45f0ff"))
	wallet_panel.position = Vector2(10, 8)
	wallet_panel.custom_minimum_size = Vector2(206, 30)
	hud_chrome.add_child(wallet_panel)

	var wbox := VBoxContainer.new()
	wbox.add_theme_constant_override("separation", 3)
	wallet_panel.add_child(wbox)

	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 9)
	money_label.add_theme_color_override("font_color", Color("#5ef2b3"))
	wbox.add_child(money_label)

	goal_bar = ProgressBar.new()
	goal_bar.max_value = 100.0
	goal_bar.show_percentage = false
	goal_bar.custom_minimum_size = Vector2(190, 4)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#18132e")
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#45f0ff")
	goal_bar.add_theme_stylebox_override("background", bar_bg)
	goal_bar.add_theme_stylebox_override("fill", bar_fill)
	wbox.add_child(goal_bar)

	# Minimal, non-distracting vertical phone link list (left margin, whisper-clean!)
	link_col = VBoxContainer.new()
	link_col.position = Vector2(10, 42)
	link_col.add_theme_constant_override("separation", 1)
	hud_chrome.add_child(link_col)

	for entry: Dictionary in PHONE_LINKS:
		var lb := Button.new()
		lb.text = "› " + String(entry["label"])
		lb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lb.add_theme_font_size_override("font_size", 7)
		var norm := StyleBoxFlat.new()
		norm.bg_color = Color(0.05, 0.04, 0.13, 0.68)
		norm.content_margin_left = 4
		norm.content_margin_right = 6
		norm.content_margin_top = 1
		norm.content_margin_bottom = 1
		var hov := StyleBoxFlat.new()
		hov.bg_color = Color(0.18, 0.11, 0.34, 0.80)
		hov.border_color = Color("#45f0ff")
		hov.border_width_left = 2
		hov.content_margin_left = 4
		hov.content_margin_right = 6
		hov.content_margin_top = 1
		hov.content_margin_bottom = 1
		lb.add_theme_stylebox_override("normal", norm)
		lb.add_theme_stylebox_override("hover", hov)
		lb.add_theme_stylebox_override("pressed", hov)
		lb.add_theme_stylebox_override("focus", norm)
		lb.add_theme_color_override("font_color", Color(0.84, 0.80, 0.96, 0.78))
		lb.add_theme_color_override("font_hover_color", Color("#45f0ff"))
		var target_tab: int = int(entry["tab"])
		lb.pressed.connect(func() -> void: EventBus.hub_toggled.emit(target_tab))
		link_col.add_child(lb)

	# Top-right: Zone clock, survival & networking card
	var stats_panel := _make_card(Color(0.06, 0.05, 0.14, 0.88), Color("#ff529d"))
	stats_panel.position = Vector2(418, 8)
	stats_panel.custom_minimum_size = Vector2(212, 30)
	hud_chrome.add_child(stats_panel)

	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 9)
	stats_label.add_theme_color_override("font_color", Color("#fff4fc"))
	stats_panel.add_child(stats_label)

	# Compact buff pill right below stats_panel (right-aligned to x=630, clear of toast_panel)
	buff_pill = PanelContainer.new()
	var bps := StyleBoxFlat.new()
	bps.bg_color = Color(0.08, 0.06, 0.19, 0.90)
	bps.border_color = Color("#ffd166")
	bps.set_border_width_all(1)
	bps.set_corner_radius_all(3)
	bps.content_margin_left = 6
	bps.content_margin_right = 6
	bps.content_margin_top = 1
	bps.content_margin_bottom = 1
	buff_pill.add_theme_stylebox_override("panel", bps)
	buff_pill.position = Vector2(476, 42)
	buff_pill.custom_minimum_size = Vector2(154, 15)
	buff_pill.size = Vector2(154, 15)
	buff_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buff_pill.visible = false
	hud_chrome.add_child(buff_pill)

	buff_pill_label = Label.new()
	buff_pill_label.add_theme_font_size_override("font_size", 7)
	buff_pill_label.add_theme_color_override("font_color", Color("#ffd166"))
	buff_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buff_pill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buff_pill.add_child(buff_pill_label)

	# Subtle bottom-left quest / gig note (clipped cleanly left of hotbar)
	quest_label = Label.new()
	quest_label.position = Vector2(10, 336)
	quest_label.size = Vector2(174, 16)
	quest_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	quest_label.add_theme_font_size_override("font_size", 7)
	quest_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42, 0.85))
	quest_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.9))
	quest_label.add_theme_constant_override("shadow_offset_y", 1)
	hud_chrome.add_child(quest_label)

	# Held-item action pill centered directly above the hotbar
	var pill_center := CenterContainer.new()
	pill_center.position = Vector2(0, 293)
	pill_center.size = Vector2(640, 18)
	pill_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_chrome.add_child(pill_center)

	held_pill = PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.08, 0.06, 0.19, 0.90)
	ps.border_color = Color("#45f0ff")
	ps.set_border_width_all(1)
	ps.set_corner_radius_all(3)
	ps.content_margin_left = 8
	ps.content_margin_right = 8
	ps.content_margin_top = 2
	ps.content_margin_bottom = 2
	held_pill.add_theme_stylebox_override("panel", ps)
	held_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held_pill.visible = false
	pill_center.add_child(held_pill)

	held_pill_label = Label.new()
	held_pill_label.add_theme_font_size_override("font_size", 7)
	held_pill_label.add_theme_color_override("font_color", Color("#fff4fc"))
	held_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	held_pill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held_pill.add_child(held_pill_label)

	# Bottom-center Stardew-style Live Inventory Hotbar (centered horizontally at x=320!)
	var hotbar_panel := PanelContainer.new()
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color(0.08, 0.06, 0.19, 0.92)
	hs.border_color = Color("#ff529d")
	hs.set_border_width_all(1)
	hs.content_margin_left = 4
	hs.content_margin_right = 4
	hs.content_margin_top = 4
	hs.content_margin_bottom = 4
	hotbar_panel.add_theme_stylebox_override("panel", hs)
	hotbar_panel.position = Vector2(190, 314)
	hotbar_panel.size = Vector2(260, 38)
	hud_chrome.add_child(hotbar_panel)

	hotbar_row = HBoxContainer.new()
	hotbar_row.add_theme_constant_override("separation", 3)
	hotbar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar_panel.add_child(hotbar_row)

	# Subtle bottom-right controls micro-hint (wrapped cleanly right of hotbar x=450..640)
	var micro_hint := Label.new()
	micro_hint.position = Vector2(456, 326)
	micro_hint.size = Vector2(174, 24)
	micro_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	micro_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	micro_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	micro_hint.text = "[WASD] Move [E] Interact [1-8/F] Item [C] Cam [B] Move"
	micro_hint.add_theme_font_size_override("font_size", 6)
	micro_hint.add_theme_color_override("font_color", Color(0.76, 0.72, 0.90, 0.75))
	micro_hint.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.85))
	micro_hint.add_theme_constant_override("shadow_offset_y", 1)
	hud_chrome.add_child(micro_hint)

	# High-layer Toast Banner (layer 30 so feedback shows cleanly over Phone & PC OS)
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


func _on_hotbar_slot_changed(_slot_index: int) -> void:
	_refresh_hotbar()


func _refresh_hotbar() -> void:
	if hotbar_row == null:
		return
	for c: Node in hotbar_row.get_children():
		c.queue_free()
	var shown: int = 8
	var active_slot: int = GameState.selected_hotbar_slot
	for i: int in range(shown):
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(28, 28)
		var is_sel: bool = (i == active_slot)
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#34245e") if is_sel else Color("#1c1438")
		st.border_color = Color("#45f0ff") if is_sel else Color("#5e438f")
		st.set_border_width_all(2 if is_sel else 1)
		slot.add_theme_stylebox_override("normal", st)
		slot.add_theme_stylebox_override("hover", st)
		slot.add_theme_stylebox_override("pressed", st)
		slot.add_theme_stylebox_override("focus", st)

		if i < GameState.inventory.size():
			var entry: Dictionary = GameState.inventory[i]
			var iid: String = String(entry.get("id", ""))
			var qty: int = int(entry.get("qty", 1))
			var tex: Texture2D = _item_tex.get(iid, null) as Texture2D
			if tex != null:
				var ir := TextureRect.new()
				ir.texture = tex
				ir.position = Vector2(5, 5)
				ir.size = Vector2(18, 18)
				ir.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ir.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot.add_child(ir)
			if qty > 1:
				var ql := Label.new()
				ql.text = str(qty)
				ql.position = Vector2(13, 15)
				ql.size = Vector2(13, 11)
				ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				ql.add_theme_font_size_override("font_size", 7)
				ql.add_theme_color_override("font_color", Color("#ffd166"))
				ql.add_theme_color_override("font_shadow_color", Color.BLACK)
				ql.add_theme_constant_override("shadow_offset_x", 1)
				ql.add_theme_constant_override("shadow_offset_y", 1)
				ql.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot.add_child(ql)
			var def: Dictionary = Dictionary(GameState.ITEM_CATALOG.get(iid, {}))
			slot.tooltip_text = "%s (x%d) — [%d] Hold • [F/RMB] Use" % [String(def.get("name", iid)), qty, i + 1]
		else:
			slot.tooltip_text = "Slot %d — Empty" % (i + 1)

		var badge := Label.new()
		badge.text = str(i + 1)
		badge.position = Vector2(2, 1)
		badge.size = Vector2(10, 9)
		badge.add_theme_font_size_override("font_size", 6)
		badge.add_theme_color_override("font_color", Color("#45f0ff") if is_sel else Color("#9b8dbf"))
		badge.add_theme_color_override("font_shadow_color", Color.BLACK)
		badge.add_theme_constant_override("shadow_offset_x", 1)
		badge.add_theme_constant_override("shadow_offset_y", 1)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(badge)

		var idx: int = i
		slot.pressed.connect(func() -> void: GameState.select_hotbar_slot(idx))
		hotbar_row.add_child(slot)
	_refresh_held_pill()


func _refresh_held_pill() -> void:
	if held_pill == null or held_pill_label == null:
		return
	var held: Dictionary = GameState.get_held_item()
	if held.is_empty():
		held_pill.visible = false
		return
	var def: Dictionary = GameState.get_held_item_def()
	var iid: String = String(held.get("id", ""))
	var iname: String = String(def.get("name", iid))
	var qty: int = int(held.get("qty", 1))
	var kind: String = String(def.get("kind", ""))
	var action_hint: String = "[F / RMB] Inspect"
	if kind == "food":
		action_hint = "[F / RMB] Eat"
	elif kind == "gift":
		action_hint = "[F / RMB] Gift near Mochi"
	held_pill_label.text = "%s (x%d)  •  %s" % [iname, qty, action_hint]
	held_pill.visible = true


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
	_refresh_hotbar()


func _on_money_changed(new_total: int, _delta: int) -> void:
	money_label.text = "$%s / $1,000,000  (Rep %d)" % [_format_commas(new_total), GameState.reputation]
	goal_bar.value = maxf(GameState.get_goal_progress() * 100.0, 1.5 if new_total > 0 else 0.0)


func _on_reputation_changed(_new_total: int, _delta: int) -> void:
	_on_money_changed(GameState.money, 0)


func _on_energy_changed(_cur: int, _mx: int) -> void:
	_update_stats_label()


func _on_survival_changed(_cur: int, _mx: int) -> void:
	_update_stats_label()


func _on_networking_changed(_total: int, _tier: int) -> void:
	_update_stats_label()


func _on_day_time_changed(_d: int, _h: int, _m: int) -> void:
	_update_stats_label()


func _on_apartment_changed(_apt_id: String) -> void:
	_update_stats_label()


func _get_active_apartment_short_name() -> String:
	var apt_def: Dictionary = GameState.get_active_apartment_def()
	var apt_id: String = String(apt_def.get("id", "starter_lofi"))
	match apt_id:
		"starter_lofi":
			return "Starter Loft"
		"cihangir_loft":
			return "Cihangir Loft"
		"bosphorus_penthouse":
			return "Penthouse"
		_:
			return String(apt_def.get("name", "Starter Loft"))


func _update_stats_label() -> void:
	var zone_name: String = _get_active_apartment_short_name()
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
			zone_name = _get_active_apartment_short_name()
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
	if buff_pill != null and buff_pill_label != null:
		var tags: PackedStringArray = PackedStringArray()
		if GameState.cay_buff_mins > 0:
			tags.append("☕ Çay %dm" % GameState.cay_buff_mins)
		if GameState.lofi_buff_mins > 0:
			tags.append("♪ Lofi %dm" % GameState.lofi_buff_mins)
		if tags.is_empty():
			buff_pill.visible = false
		else:
			buff_pill_label.text = "  •  ".join(tags)
			buff_pill.visible = true


func _on_quests_updated(_a: Variant = null, _b: Variant = null) -> void:
	_refresh_quest_label()
	_update_stats_label()


func _refresh_quest_label() -> void:
	if not GameState.active_photo_gigs.is_empty():
		var first_gig: Dictionary = GameState.active_photo_gigs[0]
		quest_label.text = "★ %s (Due D%d)" % [String(first_gig.get("title", "")), int(first_gig.get("deadline_day", GameState.day))]
	elif not GameState.active_quests.is_empty():
		var first_key: String = String(GameState.active_quests.keys()[0])
		var q: Dictionary = GameState.active_quests[first_key]
		quest_label.text = "★ %s ($%d)" % [String(q.get("title", "")), int(q.get("reward_money", 0))]
	else:
		quest_label.text = "PC Desk [E] • [1-8] Hold • [F] Use"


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
