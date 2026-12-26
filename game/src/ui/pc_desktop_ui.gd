extends CanvasLayer
## Bosphorus OS — Retro Y2K Cyberpunk PC Desktop (640x360)
## Styled after Dilay's refs (image_3.png icons & image_4.png hot-pink CRT window).
## Opens when pressing [E] at the PC desk.
## Apps:
##   - TERMINAL  -> Launches Coding Sprint v2 minigame
##   - NEONLAB   -> Photo Editing Minigame (Exposure / Contrast / Saturation client briefs)
##   - GALLERY   -> Captured photo album viewer
##   - SHOP      -> Bag expansion (+8 slots) & snack delivery to inventory
##   - NOTES     -> Active quests & tips
##   - MUSIC     -> WIP lofi player

const ActivityRes = preload("res://src/resources/activity_resource.gd")
const CODING_GIG: ActivityRes = preload("res://data/activities/freelance_sprint.tres")

const COL_DESK: Color = Color("#120d26")
const COL_WIN: Color = Color("#1d1433")
const COL_PINK: Color = Color("#ff3c8c")
const COL_VIOLET: Color = Color("#5d3e8f")
const COL_CYAN: Color = Color("#45f0ff")
const COL_GOLD: Color = Color("#ffd166")
const COL_TEXT: Color = Color("#f7f2ff")
const COL_MUTED: Color = Color("#a89cc7")

const PHOTO_BRIEFS: Array[Dictionary] = [
	{"name": "Cyber Midnight", "exp": 0.40, "con": 0.78, "sat": 0.85, "hint": "Moody dark sky, punchy neon!"},
	{"name": "Warm Golden Hour", "exp": 0.72, "con": 0.52, "sat": 0.70, "hint": "Bright, soft & rich sunset glow."},
	{"name": "Editorial Noir", "exp": 0.50, "con": 0.88, "sat": 0.08, "hint": "Crisp high-contrast monochrome."},
]

var root_panel: PanelContainer
var app_window: PanelContainer
var app_title_lbl: Label
var app_body: VBoxContainer
var task_clock: Label
var task_money: Label

## Photo Editing Minigame state
var active_brief_idx: int = 0
var sl_exp: HSlider
var sl_con: HSlider
var sl_sat: HSlider
var preview_sky: ColorRect
var preview_neon_a: ColorRect
var preview_neon_b: ColorRect
var match_lbl: Label


func _ready() -> void:
	layer = 17
	_build_desktop()
	root_panel.visible = false
	EventBus.pc_desktop_toggled.connect(_set_open)
	EventBus.day_time_changed.connect(func(_d: int, _h: int, _m: int) -> void: _refresh_taskbar())
	EventBus.money_changed.connect(func(_t: int, _d: int) -> void: _refresh_taskbar())


func _unhandled_input(event: InputEvent) -> void:
	if not root_panel.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if app_window.visible:
			app_window.visible = false
		else:
			_set_open(false)
		get_viewport().set_input_as_handled()


func _set_open(open: bool) -> void:
	root_panel.visible = open
	if open:
		GameState.set_input_mode(GameState.InputMode.PC_DESKTOP)
		app_window.visible = false
		_refresh_taskbar()
	elif GameState.input_mode == GameState.InputMode.PC_DESKTOP:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _refresh_taskbar() -> void:
	if task_clock != null:
		task_clock.text = "Day %d  %02d:%02d" % [GameState.day, GameState.hour, GameState.minute]
	if task_money != null:
		task_money.text = "$%d" % GameState.money


func _make_box(bg: Color, border: Color, bw: int = 2, pad: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_content_margin_all(pad)
	return s


func _build_desktop() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	root_panel = PanelContainer.new()
	root_panel.position = Vector2(20, 14)
	root_panel.custom_minimum_size = Vector2(600, 330)
	root_panel.size = Vector2(600, 330)
	root_panel.add_theme_stylebox_override("panel", _make_box(COL_DESK, COL_PINK, 2, 0))
	root.add_child(root_panel)

	var desk_ctrl := Control.new()
	desk_ctrl.custom_minimum_size = Vector2(596, 326)
	root_panel.add_child(desk_ctrl)

	# Subtle monitor header bar
	var top_bar := ColorRect.new()
	top_bar.size = Vector2(596, 18)
	top_bar.color = Color("#1b1338")
	desk_ctrl.add_child(top_bar)
	var os_lbl := Label.new()
	os_lbl.text = "  BOSPHORUS OS v4.0  //  MIDNIGHT WORKSTATION"
	os_lbl.position = Vector2(4, 2)
	os_lbl.add_theme_font_size_override("font_size", 8)
	os_lbl.add_theme_color_override("font_color", COL_PINK)
	desk_ctrl.add_child(os_lbl)

	# Desktop Icon Grid (image_3.png inspired violet/pink/cyan pixel tiles)
	var icons := GridContainer.new()
	icons.columns = 3
	icons.position = Vector2(26, 38)
	icons.add_theme_constant_override("h_separation", 24)
	icons.add_theme_constant_override("v_separation", 20)
	desk_ctrl.add_child(icons)

	_add_icon(icons, ">_", "TERMINAL\nCoding Gig", Color("#45f0ff"), func() -> void:
		_set_open(false)
		EventBus.coding_minigame_requested.emit(CODING_GIG)
	)
	_add_icon(icons, "FX", "NEONLAB\nPhoto Edit", COL_PINK, func() -> void:
		_open_photo_editor()
	)
	_add_icon(icons, "[]", "GALLERY\nAlbum", Color("#b478ff"), func() -> void:
		_open_gallery()
	)
	_add_icon(icons, "$+", "BROWSER\nOnline Shop", COL_GOLD, func() -> void:
		_open_shop()
	)
	_add_icon(icons, "!!", "NOTES\nQuests", Color("#5ff5b3"), func() -> void:
		_open_notes()
	)
	_add_icon(icons, "♪", "LO-FI\nMusic (WIP)", Color("#7e70a3"), func() -> void:
		_open_wip("LO-FI PLAYER (WIP)", "Vinyl & lofi beats mixer coming soon!")
	)

	# Bottom Taskbar
	var task_bg := ColorRect.new()
	task_bg.position = Vector2(0, 298)
	task_bg.size = Vector2(596, 28)
	task_bg.color = Color("#241740")
	desk_ctrl.add_child(task_bg)

	var task_row := HBoxContainer.new()
	task_row.position = Vector2(8, 302)
	task_row.size = Vector2(580, 20)
	task_row.add_theme_constant_override("separation", 10)
	desk_ctrl.add_child(task_row)

	var start_lbl := Label.new()
	start_lbl.text = "[ START ]"
	start_lbl.add_theme_font_size_override("font_size", 9)
	start_lbl.add_theme_color_override("font_color", COL_CYAN)
	task_row.add_child(start_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	task_row.add_child(sp)

	task_money = Label.new()
	task_money.add_theme_font_size_override("font_size", 9)
	task_money.add_theme_color_override("font_color", COL_GOLD)
	task_row.add_child(task_money)

	task_clock = Label.new()
	task_clock.add_theme_font_size_override("font_size", 9)
	task_clock.add_theme_color_override("font_color", COL_TEXT)
	task_row.add_child(task_clock)

	var off_btn := Button.new()
	off_btn.text = "Log Off [ESC]"
	off_btn.add_theme_font_size_override("font_size", 8)
	off_btn.add_theme_stylebox_override("normal", _make_box(COL_PINK, COL_TEXT, 1, 3))
	off_btn.add_theme_color_override("font_color", COL_DESK)
	off_btn.pressed.connect(func() -> void: _set_open(false))
	task_row.add_child(off_btn)

	# CRT Hot-Pink App Window (image_4.png inspired!)
	app_window = PanelContainer.new()
	app_window.position = Vector2(112, 30)
	app_window.custom_minimum_size = Vector2(440, 254)
	app_window.size = Vector2(440, 254)
	app_window.add_theme_stylebox_override("panel", _make_box(COL_WIN, COL_PINK, 2, 0))
	app_window.visible = false
	desk_ctrl.add_child(app_window)

	var win_v := VBoxContainer.new()
	win_v.add_theme_constant_override("separation", 0)
	app_window.add_child(win_v)

	var title_bar := PanelContainer.new()
	title_bar.add_theme_stylebox_override("panel", _make_box(COL_PINK, COL_PINK, 0, 4))
	win_v.add_child(title_bar)

	var tb_row := HBoxContainer.new()
	title_bar.add_child(tb_row)
	app_title_lbl = Label.new()
	app_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app_title_lbl.add_theme_font_size_override("font_size", 9)
	app_title_lbl.add_theme_color_override("font_color", COL_DESK)
	tb_row.add_child(app_title_lbl)

	var wx := Button.new()
	wx.text = "X"
	wx.custom_minimum_size = Vector2(20, 16)
	wx.add_theme_font_size_override("font_size", 8)
	wx.pressed.connect(func() -> void: app_window.visible = false)
	tb_row.add_child(wx)

	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 10)
	body_pad.add_theme_constant_override("margin_right", 10)
	body_pad.add_theme_constant_override("margin_top", 8)
	body_pad.add_theme_constant_override("margin_bottom", 8)
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win_v.add_child(body_pad)

	app_body = VBoxContainer.new()
	app_body.add_theme_constant_override("separation", 6)
	body_pad.add_child(app_body)


func _add_icon(parent: GridContainer, glyph: String, label_txt: String, accent: Color, on_press: Callable) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(88, 92)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)

	var btn := Button.new()
	btn.text = glyph
	btn.custom_minimum_size = Vector2(54, 54)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_stylebox_override("normal", _make_box(Color("#2a1d4a"), accent, 2, 4))
	btn.add_theme_stylebox_override("hover", _make_box(Color("#3d286e"), COL_TEXT, 2, 4))
	btn.add_theme_color_override("font_color", accent)
	btn.pressed.connect(on_press)
	box.add_child(btn)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", COL_TEXT)
	box.add_child(lbl)
	parent.add_child(box)


func _clear_app(title_text: String) -> void:
	app_title_lbl.text = "  " + title_text
	for c: Node in app_body.get_children():
		c.queue_free()
	app_window.visible = true


# ---------------------------------------------------------------------------
# App 1: NEONLAB — Photo Editing Minigame
# ---------------------------------------------------------------------------

func _open_photo_editor() -> void:
	_clear_app("NEONLAB // PHOTO EDITING STUDIO")
	active_brief_idx = (active_brief_idx + 1) % PHOTO_BRIEFS.size()
	var brief: Dictionary = PHOTO_BRIEFS[active_brief_idx]

	var b_lbl := Label.new()
	b_lbl.text = "Client Brief: %s — %s" % [String(brief["name"]), String(brief["hint"])]
	b_lbl.add_theme_font_size_override("font_size", 9)
	b_lbl.add_theme_color_override("font_color", COL_GOLD)
	app_body.add_child(b_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	app_body.add_child(row)

	# Stylized live skyline preview responding to sliders
	var prev_frame := PanelContainer.new()
	prev_frame.custom_minimum_size = Vector2(180, 120)
	prev_frame.add_theme_stylebox_override("panel", _make_box(Color("#0c091a"), COL_CYAN, 1, 2))
	row.add_child(prev_frame)

	var pv := Control.new()
	pv.custom_minimum_size = Vector2(174, 114)
	prev_frame.add_child(pv)

	preview_sky = ColorRect.new()
	preview_sky.size = Vector2(174, 114)
	pv.add_child(preview_sky)

	var tower_a := ColorRect.new()
	tower_a.position = Vector2(18, 44)
	tower_a.size = Vector2(30, 70)
	tower_a.color = Color("#120d21")
	pv.add_child(tower_a)
	var tower_b := ColorRect.new()
	tower_b.position = Vector2(68, 22)
	tower_b.size = Vector2(36, 92)
	tower_b.color = Color("#160f28")
	pv.add_child(tower_b)
	var tower_c := ColorRect.new()
	tower_c.position = Vector2(124, 52)
	tower_c.size = Vector2(32, 62)
	tower_c.color = Color("#120d21")
	pv.add_child(tower_c)

	preview_neon_a = ColorRect.new()
	preview_neon_a.position = Vector2(74, 34)
	preview_neon_a.size = Vector2(24, 6)
	pv.add_child(preview_neon_a)
	preview_neon_b = ColorRect.new()
	preview_neon_b.position = Vector2(24, 56)
	preview_neon_b.size = Vector2(18, 5)
	pv.add_child(preview_neon_b)

	# Sliders column
	var sv := VBoxContainer.new()
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_theme_constant_override("separation", 4)
	row.add_child(sv)

	sl_exp = _make_slider(sv, "Exposure", 0.50)
	sl_con = _make_slider(sv, "Contrast", 0.50)
	sl_sat = _make_slider(sv, "Saturation", 0.50)

	match_lbl = Label.new()
	match_lbl.add_theme_font_size_override("font_size", 10)
	match_lbl.add_theme_color_override("font_color", COL_CYAN)
	sv.add_child(match_lbl)

	var export_btn := Button.new()
	export_btn.text = "EXPORT & SELL (-10 EN)"
	export_btn.custom_minimum_size = Vector2(0, 28)
	export_btn.add_theme_font_size_override("font_size", 9)
	export_btn.add_theme_stylebox_override("normal", _make_box(COL_PINK, COL_CYAN, 1, 4))
	export_btn.add_theme_color_override("font_color", COL_DESK)
	export_btn.pressed.connect(func() -> void:
		var pct: float = _compute_photo_match()
		var paid: int = GameState.complete_photo_edit(pct)
		if paid > 0:
			app_window.visible = false
	)
	app_body.add_child(export_btn)
	_update_photo_preview()


func _make_slider(parent: VBoxContainer, label_txt: String, init_v: float) -> HSlider:
	var l := Label.new()
	l.text = label_txt
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", COL_TEXT)
	parent.add_child(l)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.02
	sl.value = init_v
	sl.value_changed.connect(func(_v: float) -> void: _update_photo_preview())
	parent.add_child(sl)
	return sl


func _compute_photo_match() -> float:
	var brief: Dictionary = PHOTO_BRIEFS[active_brief_idx]
	var de: float = absf(sl_exp.value - float(brief["exp"]))
	var dc: float = absf(sl_con.value - float(brief["con"]))
	var ds: float = absf(sl_sat.value - float(brief["sat"]))
	return clampf(1.0 - (de + dc + ds) / 1.5, 0.0, 1.0)


func _update_photo_preview() -> void:
	if preview_sky == null or sl_exp == null:
		return
	var e: float = sl_exp.value
	var c: float = sl_con.value
	var s: float = sl_sat.value
	var base_sky := Color.from_hsv(0.76, s * 0.72, clampf(0.18 + e * 0.65, 0.1, 0.95))
	preview_sky.color = base_sky
	preview_neon_a.color = Color.from_hsv(0.92, s, clampf(0.55 + c * 0.45, 0.2, 1.0))
	preview_neon_b.color = Color.from_hsv(0.52, s, clampf(0.55 + c * 0.45, 0.2, 1.0))
	var pct: int = int(round(_compute_photo_match() * 100.0))
	match_lbl.text = "Brief Match: %d%%" % pct
	match_lbl.add_theme_color_override("font_color", Color("#5ff5b3") if pct >= 80 else COL_CYAN)


# ---------------------------------------------------------------------------
# Apps 2-5: Gallery / Shop / Notes / WIP Music
# ---------------------------------------------------------------------------

func _open_gallery() -> void:
	_clear_app("GALLERY // PHOTO ALBUM (%d)" % GameState.photo_album.size())
	if GameState.photo_album.is_empty():
		var empty := Label.new()
		empty.text = "No shots yet! Press [C] in the room to snap the Istanbul skyline."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 9)
		empty.add_theme_color_override("font_color", COL_MUTED)
		app_body.add_child(empty)
		return
	for p: Dictionary in GameState.photo_album:
		var l := Label.new()
		l.text = "Day %d  —  %s  |  Score: %d  |  +$%d" % [
			int(p.get("day", 1)), String(p.get("subject_tag", "photo")),
			int(p.get("score", 0)), int(p.get("payout", 0))
		]
		l.add_theme_font_size_override("font_size", 9)
		l.add_theme_color_override("font_color", COL_TEXT)
		app_body.add_child(l)


func _open_shop() -> void:
	_clear_app("BROWSER // NEON ONLINE SHOP")
	var cost: int = GameState.get_bag_next_cost()
	var bag_btn := Button.new()
	if cost > 0:
		bag_btn.text = "Upgrade Bag (+8 Slots → %d)  [$%d]" % [GameState.get_bag_next_slots(), cost]
		bag_btn.pressed.connect(func() -> void:
			if not GameState.upgrade_bag():
				EventBus.toast_requested.emit("Need $%d!" % cost, COL_PINK)
			_open_shop()
		)
	else:
		bag_btn.text = "Bag MAXED (24/24 slots)"
		bag_btn.disabled = true
	bag_btn.add_theme_stylebox_override("normal", _make_box(COL_VIOLET, COL_GOLD, 1, 5))
	bag_btn.add_theme_font_size_override("font_size", 9)
	app_body.add_child(bag_btn)

	for iid: String in ["simit", "cay_cup", "midnight_ramen", "film_roll", "mochi_treat"]:
		var def: Dictionary = GameState.ITEM_CATALOG[iid] as Dictionary
		var price: int = int(def["price"])
		var b := Button.new()
		b.text = "Order %s  [$%d]  — %s" % [String(def["name"]), price, String(def["desc"])]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 8)
		b.add_theme_stylebox_override("normal", _make_box(Color("#2a1d4a"), COL_VIOLET, 1, 4))
		b.pressed.connect(func() -> void:
			if GameState.money < price:
				EventBus.toast_requested.emit("Need $%d!" % price, COL_PINK)
				return
			if GameState.add_item(iid, 1):
				GameState.money -= price
				EventBus.money_changed.emit(GameState.money, -price)
				EventBus.toast_requested.emit("Added %s to Bag!" % String(def["name"]), COL_CYAN)
		)
		app_body.add_child(b)


func _open_notes() -> void:
	_clear_app("NOTES // ACTIVE QUESTS (%d)" % GameState.active_quests.size())
	if GameState.active_quests.is_empty():
		var l := Label.new()
		l.text = "No active quests right now.\nLook out the window or visit the city soon!"
		l.add_theme_font_size_override("font_size", 9)
		l.add_theme_color_override("font_color", COL_MUTED)
		app_body.add_child(l)
		return
	for k: Variant in GameState.active_quests.keys():
		var q: Dictionary = GameState.active_quests[k] as Dictionary
		var l2 := Label.new()
		l2.text = "• %s  (+$%d)" % [String(q.get("title", k)), int(q.get("reward", 0))]
		l2.add_theme_font_size_override("font_size", 9)
		l2.add_theme_color_override("font_color", COL_TEXT)
		app_body.add_child(l2)


func _open_wip(t: String, msg: String) -> void:
	_clear_app(t)
	var l := Label.new()
	l.text = msg
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", COL_MUTED)
	app_body.add_child(l)
