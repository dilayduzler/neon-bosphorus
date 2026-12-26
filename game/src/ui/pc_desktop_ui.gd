extends CanvasLayer
## Bosphorus OS v4.0 — Retro Y2K Cyberpunk PC Desktop (640x360)
## Styled faithfully after Dilay's refs:
##   - image_3.png : 32x32 shaded lavender/sakura/blue pixel-art desktop icons
##   - image_4.png : hot-pink CRT monitor window chrome, scanlines, _,□,× buttons, ticker bar
## Features:
##   - Neo-Istanbul x Tokyo animated-feel wallpaper (Galata + Bosphorus Bridge + Sakura Moon)
##   - Subtle CRT scanline & vignette shader overlay
##   - Live desktop widgets (Neon Clock, Sticky Note $1M tracker, System Monitor)
##   - Working [ START ] popup menu & bottom taskbar
##   - Apps: TERMINAL (Coding Sprint v2), NEONLAB (4-slider Photo Editor), BROWSER (Shop w/ icons),
##           GALLERY, NOTES, CONTACTS (with portraits), LO-FI (WIP), RECYCLE (easter egg)

const ActivityRes = preload("res://src/resources/activity_resource.gd")
const CameraRes = preload("res://src/resources/camera_resource.gd")
const CODING_GIG: ActivityRes = preload("res://data/activities/freelance_sprint.tres")
const AI_GIG_PATH: String = "res://data/activities/ai_prototype_gig.tres"

const WALLPAPER: Texture2D = preload("res://assets/ui/bg/pc_wallpaper_istanbul.png")
const CRT_SHADER: Shader = preload("res://assets/ui/crt_scanlines.gdshader")
const KAAN_PORTRAIT: Texture2D = preload("res://assets/textures/portrait_kaan.png")
const BARISTA_PORTRAIT: Texture2D = preload("res://assets/textures/portrait_barista.png")
const MOCHI_PORTRAIT: Texture2D = preload("res://assets/ui/icons/portrait_mochi.png")

const DESK_ICONS: Dictionary = {
	"terminal": "res://assets/ui/desktop/desk_terminal.png",
	"neonlab": "res://assets/ui/desktop/desk_neonlab.png",
	"gallery": "res://assets/ui/desktop/desk_gallery.png",
	"browser": "res://assets/ui/desktop/desk_browser.png",
	"notes": "res://assets/ui/desktop/desk_notes.png",
	"contacts": "res://assets/ui/desktop/desk_contacts.png",
	"music": "res://assets/ui/desktop/desk_music.png",
	"trash": "res://assets/ui/desktop/desk_trash.png",
}

const ITEM_ICONS: Dictionary = {
	"simit": "res://assets/ui/items/item_simit.png",
	"cay_cup": "res://assets/ui/items/item_cay_cup.png",
	"midnight_ramen": "res://assets/ui/items/item_midnight_ramen.png",
	"film_roll": "res://assets/ui/items/item_film_roll.png",
	"mochi_treat": "res://assets/ui/items/item_mochi_treat.png",
	"usb_drive": "res://assets/ui/items/item_usb_drive.png",
}

const COL_BEZEL: Color = Color("#0c0818")
const COL_DESK: Color = Color("#120c26")
const COL_WIN: Color = Color("#1d1336")
const COL_CARD: Color = Color("#281a4a")
const COL_PINK: Color = Color("#ff3c8c")
const COL_SAKURA: Color = Color("#ff99c8")
const COL_VIOLET: Color = Color("#6b46a3")
const COL_CYAN: Color = Color("#45f0ff")
const COL_GOLD: Color = Color("#ffd166")
const COL_MINT: Color = Color("#5ef2b3")
const COL_TEXT: Color = Color("#fff4fc")
const COL_MUTED: Color = Color("#a896cc")

const PHOTO_BRIEFS: Array[Dictionary] = [
	{"name": "Cyber Midnight", "exp": 0.38, "con": 0.80, "sat": 0.85, "warm": 0.25, "hint": "Deep twilight sky, punchy neon cyan!"},
	{"name": "Warm Golden Hour", "exp": 0.72, "con": 0.54, "sat": 0.70, "warm": 0.82, "hint": "Bright, soft & rich Bosphorus sunset."},
	{"name": "Editorial Noir", "exp": 0.50, "con": 0.88, "sat": 0.08, "warm": 0.45, "hint": "Crisp high-contrast monochrome."},
]

var root_ctrl: Control
var bezel: PanelContainer
var app_window: PanelContainer
var app_title_lbl: Label
var app_body: VBoxContainer
var app_ticker_lbl: Label
var start_menu: PanelContainer
var active_app_pill: Button
var widget_clock: Label
var widget_day: Label
var widget_note: Label
var widget_sys: Label
var task_bag: Label
var task_money: Label
var task_clock: Label
var top_vitals: Label

var active_app_name: String = ""
var shop_tab: int = 0 # 0=Bags, 1=Snacks, 2=Cameras
var active_brief_idx: int = 0
var sl_exp: HSlider
var sl_con: HSlider
var sl_sat: HSlider
var sl_warm: HSlider
var pv_sky: ColorRect
var pv_moon: Panel
var pv_moon_style: StyleBoxFlat
var pv_neon_a: ColorRect
var pv_neon_b: ColorRect
var pv_water: ColorRect
var match_lbl: Label
var match_bar: ProgressBar
var est_lbl: Label
var _tex: Dictionary = {}

# Inline Coding Sprint v2 state (runs directly inside TERMINAL CRT window!)
const FREELANCE_GIGS: Array[Dictionary] = [
	{"ticket": "TICKET #104: client says 'make the logo pop'", "lines": ["print(\"hello world\")", "if vibes == \"mid\": vibes = \"neon\""], "push_cmd": "$ git push --force origin main"},
	{"ticket": "PR #44: rename 'data' -> 'data2' (0 tests)", "lines": ["print(\"fixed bug\") # trust me", "LGTM! squash merge"], "push_cmd": "$ npm run ship-and-pray"},
	{"ticket": "TICKET #207: center a div before sunrise", "lines": ["display: please-center;", "print(\"works on my machine\")"], "push_cmd": "$ git push --no-verify origin main"},
]
const AI_GIGS: Array[Dictionary] = [
	{"ticket": "KAAN: 'add AI to the navbar before pitch'", "lines": ["title = \"App (AI-Powered)\"", "sleep(3) # feels enterprise"], "push_cmd": "$ python neural_core_v4.py --demo"},
	{"ticket": "PR #404: replace if-statement with LLM prompt", "lines": ["ask_llm(\"what is 2 + 2?\")", "LGTM! scales to 1B users"], "push_cmd": "$ git commit -m \"final tweaks lol\""},
	{"ticket": "DEMO DAY: VC staring at your terminal...", "lines": ["hardcoded_backup = True", "print(\"calibrating neon tensors\")"], "push_cmd": "$ deploy --friday-23:58"},
]
const TERM_BAR_W: float = 382.0

enum CodingPhase { IDLE, TYPING, PUSH, RECEIPT }
var coding_phase: CodingPhase = CodingPhase.IDLE
var coding_activity: ActivityRes = null
var coding_gig: Dictionary = {}
var coding_line_idx: int = 0
var coding_typed_len: int = 0
var coding_typos: int = 0
var coding_typo_flash: float = 0.0
var coding_any_key: bool = true
var coding_mochi_avail: bool = false
var coding_mochi_bonus: int = 0
var coding_cursor_t: float = 0.0
var coding_cursor_dir: float = 1.0
var coding_cursor_speed: float = 1.05
var coding_cyan_w: float = 0.24
var coding_gold_w: float = 0.075
var coding_jitter: float = 0.0

var term_code_lbl: RichTextLabel
var term_mochi_lbl: Label
var term_feedback_lbl: Label
var term_hint_lbl: Label
var term_bar_wrap: Control
var term_cyan_zone: ColorRect
var term_gold_zone: ColorRect
var term_cursor: ColorRect


func _ready() -> void:
	layer = 21
	_preload_tex()
	_build_desktop()
	root_ctrl.visible = false
	EventBus.pc_desktop_toggled.connect(_set_open)
	EventBus.day_time_changed.connect(func(_d: int, _h: int, _m: int) -> void: _refresh_widgets())
	EventBus.money_changed.connect(func(_t: int, _d: int) -> void: _refresh_widgets())
	EventBus.inventory_changed.connect(func() -> void: _refresh_widgets())
	EventBus.energy_changed.connect(func(_c: int, _m: int) -> void: _refresh_widgets())


func _preload_tex() -> void:
	for k: String in DESK_ICONS.keys():
		var p: String = String(DESK_ICONS[k])
		if ResourceLoader.exists(p):
			_tex["d_" + k] = load(p) as Texture2D
	for k: String in ITEM_ICONS.keys():
		var p: String = String(ITEM_ICONS[k])
		if ResourceLoader.exists(p):
			_tex["i_" + k] = load(p) as Texture2D


func _process(delta: float) -> void:
	if not root_ctrl.visible or coding_phase == CodingPhase.IDLE:
		return
	if coding_typo_flash > 0.0:
		coding_typo_flash = maxf(0.0, coding_typo_flash - delta)
		if coding_phase == CodingPhase.TYPING:
			_refresh_term_code()
	if coding_phase == CodingPhase.PUSH and term_cursor != null:
		coding_cursor_t += coding_cursor_dir * coding_cursor_speed * delta
		if coding_cursor_t >= 1.0:
			coding_cursor_t = 1.0
			coding_cursor_dir = -1.0
		elif coding_cursor_t <= 0.0:
			coding_cursor_t = 0.0
			coding_cursor_dir = 1.0
		var j: float = randf_range(-coding_jitter, coding_jitter) if coding_jitter > 0.0 else 0.0
		var vt: float = clampf(coding_cursor_t + j, 0.0, 1.0)
		term_cursor.position.x = vt * (TERM_BAR_W - term_cursor.size.x)


func _unhandled_input(event: InputEvent) -> void:
	if not root_ctrl.visible:
		return
	if coding_phase != CodingPhase.IDLE and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			var k: Key = ke.keycode if ke.keycode != KEY_NONE else ke.physical_keycode
			if k == KEY_ESCAPE:
				coding_phase = CodingPhase.IDLE
				_open_terminal()
				get_viewport().set_input_as_handled()
				return
			if coding_phase == CodingPhase.RECEIPT:
				if k == KEY_SPACE or k == KEY_ENTER:
					coding_phase = CodingPhase.IDLE
					_open_terminal()
					get_viewport().set_input_as_handled()
				return
			if k == KEY_F2 and coding_phase == CodingPhase.TYPING:
				coding_any_key = not coding_any_key
				if term_hint_lbl != null:
					term_hint_lbl.text = "Mode: %s [F2]   [ESC] Back" % ("Any Key" if coding_any_key else "Exact")
				get_viewport().set_input_as_handled()
				return
			if coding_mochi_avail and k == KEY_E:
				coding_mochi_avail = false
				coding_mochi_bonus = 25
				if term_mochi_lbl != null:
					term_mochi_lbl.visible = false
				if term_feedback_lbl != null:
					term_feedback_lbl.text = "Mochi committed purr-fect code! +$25 bonus!"
				get_viewport().set_input_as_handled()
				return
			if coding_phase == CodingPhase.TYPING:
				if ke.unicode >= 32 and ke.unicode <= 126:
					_handle_term_char(char(ke.unicode))
					get_viewport().set_input_as_handled()
				return
			elif coding_phase == CodingPhase.PUSH:
				if k == KEY_SPACE or k == KEY_ENTER:
					_submit_term_commit()
					get_viewport().set_input_as_handled()
				return
		return
	if event.is_action_pressed("ui_cancel"):
		if start_menu.visible:
			start_menu.visible = false
		elif app_window.visible:
			_close_app()
		else:
			_set_open(false)
		get_viewport().set_input_as_handled()


func _set_open(open: bool) -> void:
	root_ctrl.visible = open
	coding_phase = CodingPhase.IDLE
	if open:
		GameState.set_input_mode(GameState.InputMode.PC_DESKTOP)
		app_window.visible = false
		start_menu.visible = false
		active_app_name = ""
		_refresh_widgets()
	elif GameState.input_mode == GameState.InputMode.PC_DESKTOP:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _refresh_widgets() -> void:
	if task_clock != null:
		task_clock.text = "%02d:%02d" % [GameState.hour, GameState.minute]
	if task_money != null:
		task_money.text = "$%d" % GameState.money
	if task_bag != null:
		task_bag.text = "BAG %d/%d" % [GameState.inventory.size(), GameState.bag_slots]
	if top_vitals != null:
		top_vitals.text = "HP %d  EN %d  NEON-5G" % [GameState.health, GameState.energy]
	if widget_clock != null:
		widget_clock.text = "%02d:%02d" % [GameState.hour, GameState.minute]
	if widget_day != null:
		widget_day.text = "DAY %d  •  NEO-ISTANBUL" % GameState.day
	if widget_note != null:
		var next_c: int = GameState.get_bag_next_cost()
		var goal_s: String = "Next: Bag +8 ($%d)" % next_c if next_c > 0 else "Bag MAXED (24/24)!"
		widget_note.text = "GOAL: $1,000,000\nNOW:  $%d\n\n%s\nPics: %d" % [GameState.money, goal_s, GameState.photo_album.size()]
	if widget_sys != null:
		widget_sys.text = "CODE LV.%d  •  PHOTO LV.%d\nNET TIER: T%d\nCAT: Mochi (online)" % [
			GameState.get_coding_skill_level(),
			1 + int(GameState.photo_skill_xp / 50),
			GameState.get_networking_tier(),
		]
	if app_ticker_lbl != null:
		app_ticker_lbl.text = "  BALANCE: $%d   //   ENERGY: %d/%d   //   %s" % [GameState.money, GameState.energy, GameState.max_energy, active_app_name.to_upper()]


func _box(bg: Color, border: Color, bw: int = 1, ph: int = 5, pv: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = ph
	s.content_margin_right = ph
	s.content_margin_top = pv
	s.content_margin_bottom = pv
	return s


func _style_btn(btn: Button, bg: Color, border: Color, text_col: Color = COL_TEXT, bw: int = 1) -> void:
	btn.add_theme_stylebox_override("normal", _box(bg, border, bw, 5, 3))
	btn.add_theme_stylebox_override("hover", _box(bg.lightened(0.20), COL_CYAN, bw, 5, 3))
	btn.add_theme_stylebox_override("pressed", _box(bg.darkened(0.20), COL_PINK, bw, 5, 3))
	btn.add_theme_stylebox_override("focus", _box(bg, COL_CYAN, bw, 5, 3))
	btn.add_theme_stylebox_override("disabled", _box(Color("#150f26"), Color("#362854"), 1, 5, 3))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", COL_TEXT)
	btn.add_theme_color_override("font_disabled_color", Color("#605282"))


func _lbl(txt: String, fs: int = 8, col: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	return l


func _icon_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = sz
	r.size = sz
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# ---------------------------------------------------------------------------
# Build CRT Desktop Shell
# ---------------------------------------------------------------------------

func _build_desktop() -> void:
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_ctrl)

	# Full dark monitor outer housing
	var desk_outer := ColorRect.new()
	desk_outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	desk_outer.color = COL_BEZEL
	root_ctrl.add_child(desk_outer)

	bezel = PanelContainer.new()
	bezel.position = Vector2(8, 6)
	bezel.custom_minimum_size = Vector2(624, 348)
	bezel.size = Vector2(624, 348)
	bezel.add_theme_stylebox_override("panel", _box(COL_DESK, COL_PINK, 2, 0, 0))
	root_ctrl.add_child(bezel)

	var screen := Control.new()
	screen.custom_minimum_size = Vector2(620, 344)
	screen.size = Vector2(620, 344)
	screen.clip_contents = true
	bezel.add_child(screen)

	# Wallpaper: Neo-Istanbul x Tokyo Midnight Skyline!
	var wp := TextureRect.new()
	wp.texture = WALLPAPER
	wp.position = Vector2(0, 18)
	wp.size = Vector2(620, 298)
	wp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	screen.add_child(wp)

	# Top OS Status Strip (image_4.png hot-pink chrome — HBox guarantees zero overlap!)
	var top_bar := ColorRect.new()
	top_bar.size = Vector2(620, 20)
	top_bar.color = Color("#241545")
	screen.add_child(top_bar)
	var stripe := ColorRect.new()
	stripe.position = Vector2(0, 19)
	stripe.size = Vector2(620, 1)
	stripe.color = COL_PINK
	screen.add_child(stripe)

	var top_row := HBoxContainer.new()
	top_row.position = Vector2(6, 2)
	top_row.size = Vector2(608, 16)
	top_row.add_theme_constant_override("separation", 8)
	screen.add_child(top_row)

	var os_title := _lbl("/// BOSPHORUS OS v4.0  •  MIDNIGHT WORKSTATION", 8, COL_PINK)
	os_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(os_title)

	top_vitals = _lbl("HP 100  EN 100  NEON-5G", 7, COL_CYAN)
	top_vitals.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(top_vitals)

	var top_x := Button.new()
	top_x.text = "×"
	top_x.custom_minimum_size = Vector2(20, 15)
	top_x.add_theme_font_size_override("font_size", 8)
	_style_btn(top_x, COL_PINK, COL_DESK, COL_DESK, 1)
	top_x.add_theme_stylebox_override("normal", _box(COL_PINK, COL_DESK, 1, 2, 0))
	top_x.add_theme_stylebox_override("hover", _box(COL_CYAN, COL_DESK, 1, 2, 0))
	top_x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_x.pressed.connect(func() -> void: _set_open(false))
	top_row.add_child(top_x)

	# 8 Y2K 32x32 Pixel-Art Desktop Icons (2 columns x 4 rows — image_3.png!)
	var icon_defs: Array[Dictionary] = [
		{"k": "terminal", "lbl": "TERMINAL", "fn": _open_terminal},
		{"k": "neonlab", "lbl": "NEONLAB", "fn": _open_photo_editor},
		{"k": "gallery", "lbl": "GALLERY", "fn": _open_gallery},
		{"k": "browser", "lbl": "BROWSER", "fn": _open_shop},
		{"k": "notes", "lbl": "NOTES", "fn": _open_notes},
		{"k": "contacts", "lbl": "CONTACTS", "fn": _open_contacts},
		{"k": "music", "lbl": "LO-FI", "fn": _open_lofi},
		{"k": "trash", "lbl": "RECYCLE", "fn": _open_trash},
	]
	for idx: int in range(icon_defs.size()):
		var col_i: int = idx % 2
		var row_i: int = idx / 2
		var d: Dictionary = icon_defs[idx]
		var bx: float = 14.0 + float(col_i) * 72.0
		var by: float = 30.0 + float(row_i) * 68.0
		_add_desk_icon(screen, Vector2(bx, by), String(d["k"]), String(d["lbl"]), d["fn"] as Callable)

	# Live Desktop Widgets (right edge — crisp high-contrast dark backing!)
	var clock_w := PanelContainer.new()
	clock_w.position = Vector2(436, 30)
	clock_w.size = Vector2(168, 56)
	clock_w.add_theme_stylebox_override("panel", _box(Color(0.09, 0.06, 0.21, 0.92), COL_CYAN, 1, 8, 5))
	screen.add_child(clock_w)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 1)
	clock_w.add_child(cv)
	widget_clock = _lbl("20:30", 16, COL_CYAN)
	widget_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(widget_clock)
	widget_day = _lbl("DAY 1  •  NEO-ISTANBUL", 7, COL_SAKURA)
	widget_day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(widget_day)

	var note_w := PanelContainer.new()
	note_w.position = Vector2(436, 96)
	note_w.size = Vector2(168, 86)
	note_w.add_theme_stylebox_override("panel", _box(Color(0.24, 0.17, 0.08, 0.94), COL_GOLD, 1, 8, 6))
	screen.add_child(note_w)
	widget_note = _lbl("", 8, Color("#fff1bf"))
	note_w.add_child(widget_note)

	var sys_w := PanelContainer.new()
	sys_w.position = Vector2(436, 192)
	sys_w.size = Vector2(168, 58)
	sys_w.add_theme_stylebox_override("panel", _box(Color(0.09, 0.06, 0.21, 0.92), COL_PINK, 1, 8, 5))
	screen.add_child(sys_w)
	widget_sys = _lbl("", 7, COL_MINT)
	sys_w.add_child(widget_sys)

	# Retro Hot-Pink CRT App Window (keeps BOTH desktop icon columns cleanly visible!)
	app_window = PanelContainer.new()
	app_window.position = Vector2(164, 26)
	app_window.custom_minimum_size = Vector2(442, 282)
	app_window.size = Vector2(442, 282)
	app_window.add_theme_stylebox_override("panel", _box(COL_WIN, COL_PINK, 2, 0, 0))
	app_window.visible = false
	screen.add_child(app_window)

	var win_v := VBoxContainer.new()
	win_v.add_theme_constant_override("separation", 0)
	app_window.add_child(win_v)

	# Window Title Bar with diagonal accent & _,□,× buttons (image_4.png!)
	var tb := PanelContainer.new()
	tb.add_theme_stylebox_override("panel", _box(COL_PINK, COL_PINK, 0, 6, 3))
	win_v.add_child(tb)
	var tb_row := HBoxContainer.new()
	tb_row.add_theme_constant_override("separation", 3)
	tb.add_child(tb_row)
	app_title_lbl = _lbl("APP", 8, COL_DESK)
	app_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tb_row.add_child(app_title_lbl)
	for g: String in ["_", "□"]:
		var db := Label.new()
		db.text = g
		db.custom_minimum_size = Vector2(14, 14)
		db.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		db.add_theme_font_size_override("font_size", 8)
		db.add_theme_color_override("font_color", COL_DESK)
		tb_row.add_child(db)
	var wx := Button.new()
	wx.text = "×"
	wx.custom_minimum_size = Vector2(18, 15)
	wx.add_theme_font_size_override("font_size", 8)
	_style_btn(wx, Color("#401433"), COL_DESK, COL_TEXT, 1)
	wx.pressed.connect(_close_app)
	tb_row.add_child(wx)

	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 9)
	body_pad.add_theme_constant_override("margin_right", 9)
	body_pad.add_theme_constant_override("margin_top", 7)
	body_pad.add_theme_constant_override("margin_bottom", 6)
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	win_v.add_child(body_pad)

	app_body = VBoxContainer.new()
	app_body.add_theme_constant_override("separation", 5)
	body_pad.add_child(app_body)

	# Bottom CRT Status Ticker inside Window (image_4.png!)
	var ticker_bg := PanelContainer.new()
	ticker_bg.add_theme_stylebox_override("panel", _box(Color("#120a24"), COL_VIOLET, 1, 4, 2))
	win_v.add_child(ticker_bg)
	app_ticker_lbl = _lbl("  BALANCE: $250", 7, COL_SAKURA)
	ticker_bg.add_child(app_ticker_lbl)

	# Bottom Taskbar
	var task_bg := ColorRect.new()
	task_bg.position = Vector2(0, 316)
	task_bg.size = Vector2(620, 28)
	task_bg.color = Color("#241545")
	screen.add_child(task_bg)
	var task_line := ColorRect.new()
	task_line.position = Vector2(0, 316)
	task_line.size = Vector2(620, 1)
	task_line.color = COL_CYAN
	screen.add_child(task_line)

	var t_row := HBoxContainer.new()
	t_row.position = Vector2(6, 320)
	t_row.size = Vector2(608, 20)
	t_row.add_theme_constant_override("separation", 6)
	screen.add_child(t_row)

	var start_btn := Button.new()
	start_btn.text = "✦ START"
	start_btn.custom_minimum_size = Vector2(68, 20)
	start_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(start_btn, COL_PINK, COL_GOLD, COL_DESK, 1)
	start_btn.pressed.connect(func() -> void: start_menu.visible = not start_menu.visible)
	t_row.add_child(start_btn)

	active_app_pill = Button.new()
	active_app_pill.text = "Desktop"
	active_app_pill.custom_minimum_size = Vector2(98, 20)
	active_app_pill.add_theme_font_size_override("font_size", 7)
	_style_btn(active_app_pill, Color("#34215e"), COL_CYAN, COL_CYAN, 1)
	active_app_pill.visible = false
	active_app_pill.pressed.connect(func() -> void: app_window.visible = not app_window.visible)
	t_row.add_child(active_app_pill)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_row.add_child(sp)

	task_bag = _lbl("BAG 5/8", 7, COL_SAKURA)
	t_row.add_child(task_bag)
	task_money = _lbl("$250", 8, COL_GOLD)
	t_row.add_child(task_money)
	task_clock = _lbl("20:30", 8, COL_TEXT)
	t_row.add_child(task_clock)

	var off_btn := Button.new()
	off_btn.text = "Log Off [ESC]"
	off_btn.add_theme_font_size_override("font_size", 7)
	_style_btn(off_btn, Color("#3b1c4f"), COL_PINK, COL_TEXT, 1)
	off_btn.pressed.connect(func() -> void: _set_open(false))
	t_row.add_child(off_btn)

	# Working [ START ] Popup Menu!
	start_menu = PanelContainer.new()
	start_menu.position = Vector2(6, 152)
	start_menu.size = Vector2(158, 162)
	start_menu.add_theme_stylebox_override("panel", _box(Color("#1f143b"), COL_PINK, 2, 6, 6))
	start_menu.visible = false
	screen.add_child(start_menu)

	var smv := VBoxContainer.new()
	smv.add_theme_constant_override("separation", 2)
	start_menu.add_child(smv)
	smv.add_child(_lbl("BOSPHORUS MENU", 8, COL_GOLD))
	var menu_items: Array[Array] = [
		["Terminal (Coding)", func() -> void: _open_terminal()],
		["NeonLab (Photo Edit)", func() -> void: _open_photo_editor()],
		["Browser (Shop)", func() -> void: _open_shop()],
		["Open Hub / Bag [H]", func() -> void: _set_open(false); EventBus.hub_toggled.emit(0)],
		["Save Game (JSON)", func() -> void: GameState.save_game(); start_menu.visible = false],
		["Log Off", func() -> void: _set_open(false)],
	]
	for mi: Array in menu_items:
		var mb := Button.new()
		mb.text = String(mi[0])
		mb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		mb.add_theme_font_size_override("font_size", 8)
		_style_btn(mb, COL_CARD, COL_VIOLET, COL_TEXT, 1)
		mb.pressed.connect(mi[1] as Callable)
		smv.add_child(mb)

	# Subtle CRT Scanline + Vignette Overlay (image_4.png — mouse_filter IGNORE!)
	var crt := ColorRect.new()
	crt.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = CRT_SHADER
	crt.material = mat
	screen.add_child(crt)


func _add_desk_icon(parent: Control, pos: Vector2, key: String, label_txt: String, on_press: Callable) -> void:
	var btn := Button.new()
	btn.position = pos
	btn.size = Vector2(64, 58)
	btn.tooltip_text = label_txt
	_style_btn(btn, Color(0.10, 0.07, 0.22, 0.45), Color(0.76, 0.60, 1.0, 0.35), COL_TEXT, 1)

	var col := VBoxContainer.new()
	col.position = Vector2(2, 3)
	col.size = Vector2(60, 52)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)

	var ir := _icon_rect(_tex.get("d_" + key, null) as Texture2D, Vector2(32, 32))
	ir.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ir)

	var lbl := _lbl(label_txt, 7, COL_TEXT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	col.add_child(lbl)
	btn.add_child(col)
	btn.pressed.connect(func() -> void:
		start_menu.visible = false
		on_press.call()
	)
	parent.add_child(btn)


func _open_app(title_text: String, short_name: String) -> void:
	start_menu.visible = false
	active_app_name = short_name
	app_title_lbl.text = "/// " + title_text
	for c: Node in app_body.get_children():
		c.queue_free()
	app_window.visible = true
	active_app_pill.text = short_name
	active_app_pill.visible = true
	_refresh_widgets()


func _close_app() -> void:
	coding_phase = CodingPhase.IDLE
	app_window.visible = false
	active_app_pill.visible = false
	active_app_name = ""


# ---------------------------------------------------------------------------
# APP 1: TERMINAL — Coding Sprint v2 Runs DIRECTLY Inside This Window!
# ---------------------------------------------------------------------------

func _open_terminal() -> void:
	coding_phase = CodingPhase.IDLE
	_open_app("TERMINAL // DEV WORKSTATION", "TERMINAL")
	var lv: int = GameState.get_coding_skill_level()
	var cd: int = GameState.coding_cooldown_remaining_mins
	var console := PanelContainer.new()
	console.add_theme_stylebox_override("panel", _box(Color("#0d091c"), COL_CYAN, 1, 8, 6))
	app_body.add_child(console)
	var txt := _lbl("> bosphorus@midnight:~$ whoami\ndilay — Coding Lv.%d  (XP: %d)\nCooldown: %s   |   Energy: %d/%d\nSelect a gig below to start Flow-State Sprint v2:" % [
		lv, GameState.coding_skill_xp,
		("READY!" if cd <= 0 else "%d game min" % cd),
		GameState.energy, GameState.max_energy
	], 8, COL_MINT)
	console.add_child(txt)

	var gigs: Array[Array] = [
		["Freelance Sprint  (Base $%d • -%d EN)" % [CODING_GIG.base_payout, CODING_GIG.energy_cost], CODING_GIG],
	]
	if ResourceLoader.exists(AI_GIG_PATH):
		var ai_g := load(AI_GIG_PATH) as ActivityRes
		if ai_g != null:
			gigs.append(["AI Prototype Gig  (Base $%d • -%d EN)" % [ai_g.base_payout, ai_g.energy_cost], ai_g])

	for pair: Array in gigs:
		var act := pair[1] as ActivityRes
		var gb := Button.new()
		gb.text = "▶ RUN: " + String(pair[0])
		gb.custom_minimum_size = Vector2(0, 30)
		gb.add_theme_font_size_override("font_size", 8)
		_style_btn(gb, Color("#1b333a"), COL_MINT, COL_MINT, 1)
		gb.pressed.connect(func() -> void: _start_term_sprint(act))
		app_body.add_child(gb)


func _start_term_sprint(activity: ActivityRes) -> void:
	if activity == null:
		return
	if GameState.coding_cooldown_remaining_mins > 0:
		EventBus.toast_requested.emit(
			"Brain cooldown: wait %d game min before coding again!" % GameState.coding_cooldown_remaining_mins,
			COL_GOLD
		)
		return
	if GameState.energy < activity.energy_cost:
		EventBus.toast_requested.emit(
			"Too tired (%d/%d EN)! Rest or eat from Bag." % [GameState.energy, activity.energy_cost],
			COL_PINK
		)
		return
	if get_viewport() != null:
		get_viewport().gui_release_focus()

	coding_activity = activity
	var pool: Array[Dictionary] = AI_GIGS if String(activity.id) == "ai_prototype_gig" else FREELANCE_GIGS
	coding_gig = pool[randi() % pool.size()]
	coding_line_idx = 0
	coding_typed_len = 0
	coding_typos = 0
	coding_typo_flash = 0.0
	coding_mochi_avail = false
	coding_mochi_bonus = 0
	coding_cursor_t = 0.0
	coding_cursor_dir = 1.0
	coding_phase = CodingPhase.TYPING

	var lv: int = GameState.get_coding_skill_level()
	var sb: float = float(lv - 1) * 0.025
	if GameState.energy < 30:
		coding_cyan_w = 0.19 + sb
		coding_gold_w = 0.055 + sb * 0.4
		coding_cursor_speed = maxf(0.85, 1.25 - float(lv - 1) * 0.05)
		coding_jitter = 0.012
	else:
		coding_cyan_w = 0.24 + sb
		coding_gold_w = 0.075 + sb * 0.4
		coding_cursor_speed = maxf(0.80, 1.05 - float(lv - 1) * 0.05)
		coding_jitter = 0.0

	_open_app("TERMINAL // %s (LV.%d)" % [activity.display_name.to_upper(), lv], "TERMINAL")

	var console := PanelContainer.new()
	console.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console.add_theme_stylebox_override("panel", _box(Color("#0c0819"), COL_MINT, 1, 10, 8))
	app_body.add_child(console)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	console.add_child(cv)

	cv.add_child(_lbl("> " + String(coding_gig["ticket"]), 8, COL_CYAN))

	term_code_lbl = RichTextLabel.new()
	term_code_lbl.bbcode_enabled = true
	term_code_lbl.fit_content = false
	term_code_lbl.scroll_active = false
	term_code_lbl.custom_minimum_size = Vector2(TERM_BAR_W, 56)
	term_code_lbl.add_theme_font_size_override("normal_font_size", 11)
	cv.add_child(term_code_lbl)

	term_mochi_lbl = _lbl("MOCHI ON KEYBOARD: \"asdfghjkl;;\"  [E] Commit (+$25)", 8, COL_GOLD)
	term_mochi_lbl.visible = false
	cv.add_child(term_mochi_lbl)

	term_bar_wrap = Control.new()
	term_bar_wrap.custom_minimum_size = Vector2(TERM_BAR_W, 24)
	term_bar_wrap.size = Vector2(TERM_BAR_W, 24)
	term_bar_wrap.visible = false
	cv.add_child(term_bar_wrap)

	var bg := ColorRect.new(); bg.size = Vector2(TERM_BAR_W, 24); bg.color = Color("#18122d"); term_bar_wrap.add_child(bg)
	var cw: float = clampf(coding_cyan_w, 0.14, 0.48) * TERM_BAR_W
	var gw: float = clampf(coding_gold_w, 0.04, 0.18) * TERM_BAR_W
	term_cyan_zone = ColorRect.new(); term_cyan_zone.position = Vector2((TERM_BAR_W - cw) * 0.5, 0); term_cyan_zone.size = Vector2(cw, 24); term_cyan_zone.color = Color(0.27, 0.94, 1.0, 0.45); term_bar_wrap.add_child(term_cyan_zone)
	term_gold_zone = ColorRect.new(); term_gold_zone.position = Vector2((TERM_BAR_W - gw) * 0.5, 0); term_gold_zone.size = Vector2(gw, 24); term_gold_zone.color = Color(1.0, 0.85, 0.35, 0.88); term_bar_wrap.add_child(term_gold_zone)
	term_cursor = ColorRect.new(); term_cursor.size = Vector2(6, 24); term_cursor.color = COL_PINK; term_bar_wrap.add_child(term_cursor)

	term_feedback_lbl = _lbl("Type the ghost code line to ship!  (Low EN = shaky bar)", 8, COL_TEXT)
	term_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(term_feedback_lbl)

	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; cv.add_child(sp)
	term_hint_lbl = _lbl("Mode: %s [F2]   [ESC] Back to prompt" % ("Any Key" if coding_any_key else "Exact"), 7, COL_MUTED)
	cv.add_child(term_hint_lbl)
	_refresh_term_code()


func _refresh_term_code() -> void:
	if term_code_lbl == null:
		return
	var lines: Array = Array(coding_gig.get("lines", ["print(\"hi\")"]))
	var target: String = String(lines[coding_line_idx])
	var typed: String = target.substr(0, coding_typed_len)
	var caret_ch: String = target.substr(coding_typed_len, 1) if coding_typed_len < target.length() else " "
	var rest: String = target.substr(coding_typed_len + 1) if coding_typed_len + 1 < target.length() else ""
	var ccol: String = "#ff4d6d" if coding_typo_flash > 0.0 else "#ff4db2"
	term_code_lbl.text = "[color=#5ef2b3]%s[/color][bgcolor=%s][color=#0d091c]%s[/color][/bgcolor][color=#a5bce660]%s[/color]" % [typed, ccol, caret_ch, rest]


func _handle_term_char(ch: String) -> void:
	var lines: Array = Array(coding_gig.get("lines", ["print(\"hi\")"]))
	var target: String = String(lines[coding_line_idx])
	if coding_typed_len >= target.length():
		return
	var expected: String = target.substr(coding_typed_len, 1)
	if coding_any_key or ch == expected:
		coding_typed_len += 1
		if coding_typed_len >= target.length():
			if coding_line_idx + 1 < lines.size():
				coding_line_idx += 1
				coding_typed_len = 0
				if randf() < 0.42:
					coding_mochi_avail = true
					if term_mochi_lbl != null:
						term_mochi_lbl.visible = true
			else:
				coding_phase = CodingPhase.PUSH
				if term_bar_wrap != null:
					term_bar_wrap.visible = true
				if term_mochi_lbl != null:
					term_mochi_lbl.visible = false
				coding_mochi_avail = false
				if term_code_lbl != null:
					term_code_lbl.text = "[color=#45f0ff]%s[/color]" % String(coding_gig.get("push_cmd", "$ git push"))
				if term_feedback_lbl != null:
					term_feedback_lbl.text = "Hit [SPACE] in CYAN (+$35) or GOLD (+$60)! Miss = 35% kill-fee."
				if term_hint_lbl != null:
					term_hint_lbl.text = "[SPACE] Deploy to prod!   [ESC] Cancel"
				return
		_refresh_term_code()
	else:
		coding_typos += 1
		coding_typo_flash = 0.16
		_refresh_term_code()


func _submit_term_commit() -> void:
	var dist: float = absf(coding_cursor_t - 0.5)
	var clean_b: int = 25 if coding_typos == 0 else 0
	var push_b: int = 0
	var flow_b: int = 0
	var failed: bool = false
	var verdict: String = ""
	if dist <= coding_gold_w * 0.5:
		push_b = 60; flow_b = 50 if coding_typos == 0 else 0
		verdict = "10x DEV! CI turned green. Nobody knows why."
	elif dist <= coding_cyan_w * 0.5:
		push_b = 35; flow_b = 50 if coding_typos == 0 else 0
		verdict = "SHIPPED! Works on my machine."
	else:
		failed = true
		verdict = "HOTFIX / FAIL! Pushed to main. 35% kill-fee only."

	var bonus: int = 0 if failed else (push_b + clean_b + coding_mochi_bonus + flow_b)
	var paid: int = GameState.complete_coding_sprint_v2(coding_activity, bonus, failed)
	coding_phase = CodingPhase.RECEIPT
	if term_bar_wrap != null:
		term_bar_wrap.visible = false
	if term_code_lbl != null:
		term_code_lbl.text = "[color=%s]%s[/color]\nPaid: [color=#ffd166]$%d[/color]  •  Cooldown: %d game min" % [
			("#ff529d" if failed else "#5ef2b3"), verdict, paid, GameState.coding_cooldown_remaining_mins
		]
	if term_feedback_lbl != null:
		term_feedback_lbl.text = "Skill Lv.%d (XP %d)  •  Typos: %d  •  Bonus: $%d" % [
			GameState.get_coding_skill_level(), GameState.coding_skill_xp, coding_typos, bonus
		]
	if term_hint_lbl != null:
		term_hint_lbl.text = "[SPACE / ENTER / ESC] Back to Terminal"
	_refresh_widgets()


# ---------------------------------------------------------------------------
# APP 2: NEONLAB — Upgraded 4-Slider Photo Editing Studio (image_4.png!)
# ---------------------------------------------------------------------------

func _open_photo_editor() -> void:
	_open_app("NEONLAB // PHOTO EDITING STUDIO", "NEONLAB")
	var brief: Dictionary = PHOTO_BRIEFS[active_brief_idx]

	# Brief switcher strip
	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 4)
	app_body.add_child(b_row)
	for i: int in range(PHOTO_BRIEFS.size()):
		var bt := Button.new()
		bt.text = String(PHOTO_BRIEFS[i]["name"])
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.add_theme_font_size_override("font_size", 7)
		_style_btn(bt, COL_PINK if i == active_brief_idx else COL_CARD, COL_GOLD if i == active_brief_idx else COL_VIOLET, COL_DESK if i == active_brief_idx else COL_TEXT, 1)
		var bi: int = i
		bt.pressed.connect(func() -> void:
			active_brief_idx = bi
			_open_photo_editor()
		)
		b_row.add_child(bt)

	app_body.add_child(_lbl("Brief: " + String(brief["hint"]), 8, COL_GOLD))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	app_body.add_child(row)

	# Stylized Galata x Bosphorus live preview
	var pframe := PanelContainer.new()
	pframe.custom_minimum_size = Vector2(194, 134)
	pframe.add_theme_stylebox_override("panel", _box(Color("#0c091a"), COL_CYAN, 2, 2, 2))
	row.add_child(pframe)

	var pv := Control.new()
	pv.custom_minimum_size = Vector2(186, 126)
	pv.clip_contents = true
	pframe.add_child(pv)

	pv_sky = ColorRect.new(); pv_sky.size = Vector2(186, 94); pv.add_child(pv_sky)
	pv_moon = Panel.new()
	pv_moon.position = Vector2(128, 14)
	pv_moon.size = Vector2(26, 26)
	pv_moon_style = StyleBoxFlat.new()
	pv_moon_style.set_corner_radius_all(13)
	pv_moon.add_theme_stylebox_override("panel", pv_moon_style)
	pv.add_child(pv_moon)
	# Towers + Galata silhouette
	for rect_def: Array in [
		[Rect2(10, 48, 26, 46), Color("#130d24")],
		[Rect2(44, 34, 22, 60), Color("#19102e")],
		[Rect2(80, 22, 24, 72), Color("#110b21")],
		[Rect2(116, 52, 28, 42), Color("#160f2b")],
		[Rect2(152, 42, 26, 52), Color("#130d24")],
	]:
		var r := ColorRect.new()
		r.position = (rect_def[0] as Rect2).position
		r.size = (rect_def[0] as Rect2).size
		r.color = rect_def[1] as Color
		pv.add_child(r)
	pv_neon_a = ColorRect.new(); pv_neon_a.position = Vector2(84, 36); pv_neon_a.size = Vector2(16, 6); pv.add_child(pv_neon_a)
	pv_neon_b = ColorRect.new(); pv_neon_b.position = Vector2(14, 60); pv_neon_b.size = Vector2(18, 5); pv.add_child(pv_neon_b)
	pv_water = ColorRect.new(); pv_water.position = Vector2(0, 94); pv_water.size = Vector2(186, 32); pv.add_child(pv_water)

	# 4 Sliders + Match Meter
	var sv := VBoxContainer.new()
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_theme_constant_override("separation", 2)
	row.add_child(sv)
	sl_exp = _make_slider(sv, "Exposure", 0.50)
	sl_con = _make_slider(sv, "Contrast", 0.50)
	sl_sat = _make_slider(sv, "Saturation", 0.50)
	sl_warm = _make_slider(sv, "Warmth / Tint", 0.50)

	match_bar = ProgressBar.new()
	match_bar.max_value = 100.0
	match_bar.show_percentage = false
	match_bar.custom_minimum_size = Vector2(0, 7)
	match_bar.add_theme_stylebox_override("background", _box(Color("#100c20"), Color("#3e2e66"), 0, 0, 0))
	match_bar.add_theme_stylebox_override("fill", _box(COL_MINT, COL_MINT, 0, 0, 0))
	sv.add_child(match_bar)

	var mrow := HBoxContainer.new()
	match_lbl = _lbl("Match: 0%", 8, COL_CYAN)
	match_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	est_lbl = _lbl("+$0", 8, COL_GOLD)
	mrow.add_child(match_lbl)
	mrow.add_child(est_lbl)
	sv.add_child(mrow)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	app_body.add_child(action_row)
	var rst := Button.new()
	rst.text = "RESET"
	rst.custom_minimum_size = Vector2(74, 24)
	rst.add_theme_font_size_override("font_size", 8)
	_style_btn(rst, COL_CARD, COL_VIOLET, COL_TEXT, 1)
	rst.pressed.connect(func() -> void:
		sl_exp.value = 0.50; sl_con.value = 0.50; sl_sat.value = 0.50; sl_warm.value = 0.50
	)
	action_row.add_child(rst)

	var exp_btn := Button.new()
	exp_btn.text = "EXPORT & SELL (-10 EN)"
	exp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_btn.custom_minimum_size = Vector2(0, 24)
	exp_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(exp_btn, COL_PINK, COL_CYAN, COL_DESK, 1)
	exp_btn.pressed.connect(func() -> void:
		var pct: float = _compute_photo_match()
		var paid: int = GameState.complete_photo_edit(pct)
		if paid > 0:
			_close_app()
	)
	action_row.add_child(exp_btn)
	_update_photo_preview()


func _make_slider(parent: VBoxContainer, txt: String, v: float) -> HSlider:
	parent.add_child(_lbl(txt, 7, COL_SAKURA))
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.02
	sl.value = v
	sl.value_changed.connect(func(_nv: float) -> void: _update_photo_preview())
	parent.add_child(sl)
	return sl


func _compute_photo_match() -> float:
	var b: Dictionary = PHOTO_BRIEFS[active_brief_idx]
	var d: float = absf(sl_exp.value - float(b["exp"])) + absf(sl_con.value - float(b["con"])) + absf(sl_sat.value - float(b["sat"])) + absf(sl_warm.value - float(b["warm"]))
	return clampf(1.0 - d / 2.0, 0.0, 1.0)


func _update_photo_preview() -> void:
	if pv_sky == null:
		return
	var e: float = sl_exp.value
	var c: float = sl_con.value
	var s: float = sl_sat.value
	var w: float = sl_warm.value
	var hue: float = lerpf(0.72, 0.93, w)
	pv_sky.color = Color.from_hsv(hue, s * 0.72, clampf(0.16 + e * 0.68, 0.1, 0.96))
	if pv_moon_style != null:
		pv_moon_style.bg_color = Color.from_hsv(lerpf(0.90, 0.11, w), s * 0.42, clampf(0.72 + e * 0.28, 0.5, 1.0))
	pv_neon_a.color = Color.from_hsv(0.92, s, clampf(0.50 + c * 0.50, 0.25, 1.0))
	pv_neon_b.color = Color.from_hsv(0.52, s, clampf(0.50 + c * 0.50, 0.25, 1.0))
	pv_water.color = pv_sky.color.darkened(0.45)
	var m: float = _compute_photo_match()
	var pct: int = int(round(m * 100.0))
	var est: int = int(round(30.0 + m * 110.0)) + int(GameState.photo_skill_xp / 50) * 12
	match_bar.value = float(pct)
	match_lbl.text = "Match: %d%%" % pct
	match_lbl.add_theme_color_override("font_color", COL_MINT if pct >= 82 else COL_CYAN)
	est_lbl.text = "Est. +$%d" % est


# ---------------------------------------------------------------------------
# APP 3: BROWSER — https://neon-market.ist (Bags / Snacks / Cameras!)
# ---------------------------------------------------------------------------

func _open_shop() -> void:
	_open_app("BROWSER // neon-market.ist", "BROWSER")
	# Fake URL bar
	var url_bar := PanelContainer.new()
	url_bar.add_theme_stylebox_override("panel", _box(Color("#120d26"), COL_CYAN, 1, 6, 3))
	url_bar.add_child(_lbl("←  →  ↻    https://neon-market.ist/shop", 7, COL_CYAN))
	app_body.add_child(url_bar)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	app_body.add_child(tabs)
	for i: int in range(3):
		var tb := Button.new()
		tb.text = ["Bags", "Snacks & Items", "Cameras"][i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 8)
		_style_btn(tb, COL_PINK if i == shop_tab else COL_CARD, COL_GOLD if i == shop_tab else COL_VIOLET, COL_DESK if i == shop_tab else COL_TEXT, 1)
		var ti: int = i
		tb.pressed.connect(func() -> void:
			shop_tab = ti
			_open_shop()
		)
		tabs.add_child(tb)

	if shop_tab == 0:
		var cost: int = GameState.get_bag_next_cost()
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(COL_CARD, COL_GOLD, 1, 10, 10))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		cv.add_child(_lbl("Current Bag: %d / 24 slots" % GameState.bag_slots, 10, COL_GOLD))
		var bb := Button.new()
		if cost > 0:
			bb.text = "Order +8 Slots (→ %d)  [$%d]" % [GameState.get_bag_next_slots(), cost]
			bb.pressed.connect(func() -> void:
				if not GameState.upgrade_bag():
					EventBus.toast_requested.emit("Need $%d!" % cost, COL_PINK)
				_open_shop()
			)
		else:
			bb.text = "MAXED OUT (24/24 Slots!)"
			bb.disabled = true
		bb.custom_minimum_size = Vector2(0, 28)
		bb.add_theme_font_size_override("font_size", 9)
		_style_btn(bb, Color("#3f2a66"), COL_GOLD, COL_GOLD, 1)
		cv.add_child(bb)
		card.add_child(cv)
		app_body.add_child(card)
	elif shop_tab == 1:
		for iid: String in ["simit", "cay_cup", "midnight_ramen", "film_roll", "mochi_treat"]:
			var def: Dictionary = GameState.ITEM_CATALOG[iid] as Dictionary
			var price: int = int(def["price"])
			var b := Button.new()
			b.text = " %s  [$%d]  —  %s" % [String(def["name"]), price, String(def["desc"])]
			b.icon = _tex.get("i_" + iid, null) as Texture2D
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 24)
			b.add_theme_font_size_override("font_size", 7)
			_style_btn(b, COL_CARD, COL_VIOLET, COL_TEXT, 1)
			b.pressed.connect(func() -> void:
				if GameState.money < price:
					EventBus.toast_requested.emit("Need $%d!" % price, COL_PINK)
					return
				if GameState.add_item(iid, 1):
					GameState.money -= price
					EventBus.money_changed.emit(GameState.money, -price)
					EventBus.toast_requested.emit("Delivered %s to Bag!" % String(def["name"]), COL_CYAN)
			)
			app_body.add_child(b)
	else:
		for cid: String in GameState.CAMERA_CATALOG.keys():
			var cam := load(String(GameState.CAMERA_CATALOG[cid])) as CameraRes
			if cam == null:
				continue
			var owned: bool = GameState.owned_cameras.has(cid)
			var eq: bool = (GameState.equipped_camera_id == cid)
			var cb := Button.new()
			cb.text = "%s — %s" % [cam.display_name, "EQUIPPED" if eq else ("OWNED" if owned else "$%d" % cam.price)]
			cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			cb.custom_minimum_size = Vector2(0, 26)
			cb.add_theme_font_size_override("font_size", 8)
			_style_btn(cb, COL_CARD, COL_MINT if eq else COL_CYAN, COL_MINT if eq else COL_TEXT, 1)
			var tid: String = cid
			cb.pressed.connect(func() -> void:
				GameState.buy_or_equip_camera(tid)
				_open_shop()
			)
			app_body.add_child(cb)


# ---------------------------------------------------------------------------
# APPS 4-8: GALLERY, NOTES, CONTACTS, LO-FI, RECYCLE
# ---------------------------------------------------------------------------

func _open_gallery() -> void:
	_open_app("GALLERY // PHOTO ALBUM (%d)" % GameState.photo_album.size(), "GALLERY")
	if GameState.photo_album.is_empty():
		app_body.add_child(_lbl("No shots saved yet.\nClose PC and press [C] near the window to snap Istanbul!", 9, COL_MUTED))
		return
	for p: Dictionary in GameState.photo_album:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(COL_CARD, COL_VIOLET, 1, 6, 4))
		card.add_child(_lbl("Day %d  •  %s   |   Score: %d   |   +$%d" % [int(p.get("day", 1)), String(p.get("subject_tag", "photo")), int(p.get("score", 0)), int(p.get("payout", 0))], 8, COL_TEXT))
		app_body.add_child(card)


func _open_notes() -> void:
	_open_app("NOTES // QUESTS & REMINDERS", "NOTES")
	app_body.add_child(_lbl("★ ACTIVE QUESTS (%d)" % GameState.active_quests.size(), 9, COL_GOLD))
	if GameState.active_quests.is_empty():
		app_body.add_child(_lbl("No active quests yet — check Phone [TAB] or Hub [H]!", 8, COL_MUTED))
	else:
		for k: Variant in GameState.active_quests.keys():
			var q: Dictionary = GameState.active_quests[k] as Dictionary
			app_body.add_child(_lbl("• %s  (+$%d)" % [String(q.get("title", k)), int(q.get("reward_money", 0))], 8, COL_TEXT))
	app_body.add_child(_lbl("\nTIPS:\n- Eat Simit / Hot Çay from your Bag [I] when hungry.\n- Give Cat Treats to Mochi for hearts + Networking.\n- Use NeonLab daily for Photo XP bonuses!", 8, COL_SAKURA))


func _open_contacts() -> void:
	_open_app("CONTACTS // DMs", "CONTACTS")
	for pair: Array in [
		[MOCHI_PORTRAIT, "Mochi", "meow (bring salmon treats)"],
		[KAAN_PORTRAIT, "Kaan", "yo golden hour shots from Galata pay well!"],
		[BARISTA_PORTRAIT, "Barista", "fresh çay ready at Karaköy pier."],
	]:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(COL_CARD, COL_PINK, 1, 6, 5))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(_icon_rect(pair[0] as Texture2D, Vector2(28, 28)))
		var v := VBoxContainer.new()
		v.add_child(_lbl(String(pair[1]), 9, COL_GOLD))
		v.add_child(_lbl(String(pair[2]), 8, COL_TEXT))
		h.add_child(v)
		card.add_child(h)
		app_body.add_child(card)
	var jump := Button.new()
	jump.text = "Open Full NPC Scrapbook [N]"
	jump.custom_minimum_size = Vector2(0, 26)
	jump.add_theme_font_size_override("font_size", 8)
	_style_btn(jump, COL_PINK, COL_CYAN, COL_DESK, 1)
	jump.pressed.connect(func() -> void:
		_set_open(false)
		EventBus.hub_toggled.emit(3)
	)
	app_body.add_child(jump)


func _open_lofi() -> void:
	_open_app("LO-FI DECK // WIP", "LO-FI")
	app_body.add_child(_lbl("♪  Now Playing: Rain Over Kadıköy (24/7 Loop)", 9, COL_PINK))
	app_body.add_child(_lbl("Audio mixer & collectible vinyl records coming soon (WIP).", 8, COL_MUTED))
	# Fake retro equalizer bars
	var eq := HBoxContainer.new()
	eq.add_theme_constant_override("separation", 4)
	for h_v: int in [14, 28, 42, 22, 38, 18, 46, 30, 16, 34, 26, 40]:
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(18, h_v)
		bar.size_flags_vertical = Control.SIZE_SHRINK_END
		bar.color = COL_CYAN if h_v % 4 == 0 else COL_PINK
		eq.add_child(bar)
	app_body.add_child(eq)


func _open_trash() -> void:
	_open_app("RECYCLE BIN (3 items)", "RECYCLE")
	for nm: String in [
		"final_project_v2_REAL_FINAL.psd  (420 MB)",
		"blurry_simit_photo_2am.jpg  (1.2 MB)",
		"todo_sleep_before_3am.txt  (0 KB)",
	]:
		app_body.add_child(_lbl("• " + nm, 8, COL_MUTED))
