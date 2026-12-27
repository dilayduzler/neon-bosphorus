extends CanvasLayer
## Cozy Domestic Hobby Minigames UI (640x360, Sakura-Moon / Cyber-Lofi modal)
## Modes:
##   - "cay":   Tavşan Kanı Çay Brewing (2-step Hold-to-Steep + Oscillating Pour Ratio)
##   - "cook":  Stove Cooking (Menemen, Midnight Noodles, Börek Plate)
##   - "music": Drums / Vinyl Lofi Beat Loop (3-layer downbeat drops + Vinyl Skip catch)
##   - "books": Bookshelf Daily Skill Study (5 skills, -10 EN, 30m -> +22 XP)

const COL_BG: Color = Color("#18102e")
const COL_CARD: Color = Color("#241744")
const COL_BORDER: Color = Color("#ff5fa2")
const COL_CYAN: Color = Color("#45f0ff")
const COL_GOLD: Color = Color("#ffd166")
const COL_MINT: Color = Color("#5ef2b3")
const COL_RED: Color = Color("#ff4d6d")
const COL_TEXT: Color = Color("#fff4fc")
const COL_MUTED: Color = Color("#b4a2d6")

const RECIPE_ORDER: Array[String] = ["menemen", "midnight_noodles", "borek_plate"]
const STUDY_SKILLS: Array[Dictionary] = [
	{"key": "coding", "name": "Coding", "desc": "Higher freelance sprint payouts"},
	{"key": "photo", "name": "Photography", "desc": "Sharper framing & composition"},
	{"key": "editing", "name": "Editing", "desc": "Stronger NeonLab grade boosts"},
	{"key": "cay", "name": "Çay Craft", "desc": "Master Tavşan Kanı & cooking"},
	{"key": "music", "name": "Music / Lofi", "desc": "Bigger synth jam payouts"},
]
const MUSIC_TRACKS: Array[String] = ["KICK", "SYNTH", "RAIN"]

var is_open: bool = false
var current_kind: String = ""

# Core UI nodes
var backdrop: ColorRect
var modal: PanelContainer
var title_lbl: Label
var sub_lbl: Label
var body_box: VBoxContainer
var footer_lbl: Label

# Mode: "cay"
var cay_step: int = 0 # 0=STEEP, 1=POUR, 2=RECEIPT
var cay_holding: bool = false
var cay_steep_val: float = 0.0
var cay_pour_val: float = 10.0
var cay_pour_dir: float = 1.0
var cay_canvas: Control
var cay_action_btn: Button
var cay_status_lbl: Label

# Mode: "cook"
var cook_selected: int = 0
var cook_status_lbl: Label
var cook_row_panels: Array[PanelContainer] = []

# Mode: "music"
var music_step: int = 0 # 0=PLAYING, 1=RECEIPT, 2=LOW_ENERGY
var music_track_idx: int = 0
var music_phase: float = 0.0
var music_results: Array[String] = ["", "", ""]
var music_skip_active: bool = false
var music_skip_triggered: bool = false
var music_skip_caught: bool = false
var music_skip_timer: float = 0.0
var music_skip_trigger_track: int = 1
var music_canvas: Control
var music_drop_btn: Button
var music_skip_btn: Button
var music_status_lbl: Label

# Mode: "books"
var books_selected: int = 0
var books_row_panels: Array[PanelContainer] = []
var books_status_lbl: Label


func _ready() -> void:
	layer = 22
	visible = false
	_build_shell()

	EventBus.hobby_minigame_requested.connect(_on_hobby_requested)
	EventBus.player_fainted.connect(_on_player_fainted)
	EventBus.input_mode_changed.connect(_on_input_mode_changed)


func _build_shell() -> void:
	backdrop = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.position = Vector2.ZERO
	backdrop.size = Vector2(640, 360)
	backdrop.color = Color(0.04, 0.02, 0.10, 0.72)
	add_child(backdrop)

	modal = PanelContainer.new()
	modal.name = "HobbyModal"
	modal.position = Vector2(110, 55)
	modal.size = Vector2(420, 250)
	modal.add_theme_stylebox_override("panel", _make_box(COL_BG, COL_BORDER, 2, 6, 10))
	add_child(modal)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 6)
	modal.add_child(root_vbox)

	# Header bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	root_vbox.add_child(hdr)

	title_lbl = Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", COL_GOLD)
	hdr.add_child(title_lbl)

	sub_lbl = Label.new()
	sub_lbl.add_theme_font_size_override("font_size", 8)
	sub_lbl.add_theme_color_override("font_color", COL_CYAN)
	hdr.add_child(sub_lbl)

	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.custom_minimum_size = Vector2(22, 18)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 10)
	close_btn.add_theme_stylebox_override("normal", _make_box(Color("#381e54"), COL_BORDER, 1, 3, 2))
	close_btn.add_theme_stylebox_override("hover", _make_box(Color("#542878"), COL_CYAN, 1, 3, 2))
	close_btn.pressed.connect(func() -> void: _close(true))
	hdr.add_child(close_btn)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(1.0, 0.37, 0.64, 0.40)
	root_vbox.add_child(sep)

	body_box = VBoxContainer.new()
	body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_box.add_theme_constant_override("separation", 5)
	root_vbox.add_child(body_box)

	footer_lbl = Label.new()
	footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_lbl.add_theme_font_size_override("font_size", 8)
	footer_lbl.add_theme_color_override("font_color", COL_MUTED)
	root_vbox.add_child(footer_lbl)


func _make_box(bg: Color, border: Color, bw: int = 1, radius: int = 4, pad: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _make_btn(label_text: String, accent: Color = COL_CYAN, min_w: float = 84.0) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_w, 22)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 9)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_stylebox_override("normal", _make_box(Color("#2f1f56"), accent, 1, 4, 4))
	btn.add_theme_stylebox_override("hover", _make_box(Color("#442b78"), COL_GOLD, 1, 4, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(Color("#5c3599"), COL_MINT, 1, 4, 4))
	return btn


func _clear_body() -> void:
	for child: Node in body_box.get_children():
		child.queue_free()
	cay_canvas = null
	cay_action_btn = null
	cay_status_lbl = null
	cook_status_lbl = null
	cook_row_panels.clear()
	music_canvas = null
	music_drop_btn = null
	music_skip_btn = null
	music_status_lbl = null
	books_row_panels.clear()
	books_status_lbl = null


func _on_hobby_requested(kind: String) -> void:
	if not ["cay", "cook", "music", "books"].has(kind):
		return
	current_kind = kind
	is_open = true
	visible = true
	GameState.set_input_mode(GameState.InputMode.CODING)
	match kind:
		"cay":
			_start_cay_mode()
		"cook":
			_start_cook_mode()
		"music":
			_start_music_mode()
		"books":
			_start_books_mode()


func _on_player_fainted(_fee: int) -> void:
	if is_open:
		_close(false)


func _on_input_mode_changed(new_mode: int) -> void:
	if is_open and new_mode != int(GameState.InputMode.CODING):
		_close(false)


func _close(restore_explore: bool) -> void:
	is_open = false
	visible = false
	cay_holding = false
	current_kind = ""
	if restore_explore and GameState.input_mode == GameState.InputMode.CODING:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _process(delta: float) -> void:
	if not is_open:
		return
	if current_kind == "cay":
		_process_cay(delta)
	elif current_kind == "music":
		_process_music(delta)


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and (kev.physical_keycode == KEY_ESCAPE or kev.keycode == KEY_ESCAPE):
			_close(true)
			get_viewport().set_input_as_handled()
			return
		match current_kind:
			"cay":
				_input_cay(kev)
			"cook":
				_input_cook(kev)
			"music":
				_input_music(kev)
			"books":
				_input_books(kev)


# ---------------------------------------------------------------------------
# MODE 1: Çay Brewing (Tavşan Kanı)
# ---------------------------------------------------------------------------

func _start_cay_mode() -> void:
	_clear_body()
	cay_step = 0
	cay_holding = false
	cay_steep_val = 0.0
	cay_pour_val = 12.0
	cay_pour_dir = 1.0

	title_lbl.text = "ÇAY BREWING — TAVŞAN KANI"
	sub_lbl.text = "Çay Lv.%d  |  EN %d/%d" % [GameState.get_cay_skill_level(), GameState.energy, GameState.max_energy]
	footer_lbl.text = "Step 1: Hold [SPACE] to steep amber | Step 2: [SPACE] to pour | [ESC] Close"

	cay_status_lbl = Label.new()
	cay_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cay_status_lbl.add_theme_font_size_override("font_size", 9)
	cay_status_lbl.add_theme_color_override("font_color", COL_TEXT)
	cay_status_lbl.text = "STEP 1: Hold [SPACE] or button to steep tea to rich amber (62..82)!"
	body_box.add_child(cay_status_lbl)

	cay_canvas = Control.new()
	cay_canvas.custom_minimum_size = Vector2(390, 120)
	cay_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cay_canvas.draw.connect(_draw_cay_canvas)
	body_box.add_child(cay_canvas)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	body_box.add_child(btn_row)

	cay_action_btn = _make_btn("HOLD TO STEEP [SPACE]", COL_GOLD, 180.0)
	cay_action_btn.button_down.connect(_on_cay_btn_down)
	cay_action_btn.button_up.connect(_on_cay_btn_up)
	btn_row.add_child(cay_action_btn)


func _on_cay_btn_down() -> void:
	if cay_step == 0:
		cay_holding = true
	elif cay_step == 1:
		_finish_cay_pour()
	elif cay_step == 2:
		_close(true)


func _on_cay_btn_up() -> void:
	if cay_step == 0 and cay_holding:
		cay_holding = false
		if cay_steep_val > 2.0:
			_enter_cay_pour_step()


func _input_cay(kev: InputEventKey) -> void:
	var is_space: bool = kev.physical_keycode == KEY_SPACE or kev.keycode == KEY_SPACE
	var is_enter: bool = kev.physical_keycode == KEY_ENTER or kev.keycode == KEY_ENTER
	if cay_step == 0:
		if is_space:
			if kev.pressed and not kev.echo:
				cay_holding = true
			elif not kev.pressed and cay_holding:
				cay_holding = false
				if cay_steep_val > 2.0:
					_enter_cay_pour_step()
			get_viewport().set_input_as_handled()
	elif cay_step == 1:
		if (is_space or is_enter) and kev.pressed and not kev.echo:
			_finish_cay_pour()
			get_viewport().set_input_as_handled()
	elif cay_step == 2:
		if (is_space or is_enter) and kev.pressed and not kev.echo:
			_close(true)
			get_viewport().set_input_as_handled()


func _process_cay(delta: float) -> void:
	if cay_step == 0:
		if cay_holding:
			cay_steep_val = minf(100.0, cay_steep_val + 46.0 * delta)
			if cay_steep_val >= 100.0:
				cay_holding = false
				_enter_cay_pour_step()
	elif cay_step == 1:
		cay_pour_val += cay_pour_dir * 112.0 * delta
		if cay_pour_val >= 100.0:
			cay_pour_val = 100.0
			cay_pour_dir = -1.0
		elif cay_pour_val <= 0.0:
			cay_pour_val = 0.0
			cay_pour_dir = 1.0
	if cay_canvas != null:
		cay_canvas.queue_redraw()


func _enter_cay_pour_step() -> void:
	cay_step = 1
	cay_holding = false
	cay_pour_val = 8.0
	cay_pour_dir = 1.0
	if cay_status_lbl != null:
		cay_status_lbl.text = "STEP 2: Press [SPACE] on GOLD (44..58) for Tavşan Kanı pour ratio!"
		cay_status_lbl.add_theme_color_override("font_color", COL_GOLD)
	if cay_action_btn != null:
		cay_action_btn.text = "POUR! [SPACE]"
	if is_instance_valid(SfxManager):
		SfxManager.play("click")


func _finish_cay_pour() -> void:
	cay_step = 2
	var steep_crisp: bool = cay_steep_val >= 62.0 and cay_steep_val <= 82.0
	var steep_pass: bool = cay_steep_val >= 48.0 and cay_steep_val <= 90.0
	var pour_crisp: bool = cay_pour_val >= 44.0 and cay_pour_val <= 58.0
	var pour_pass: bool = cay_pour_val >= 32.0 and cay_pour_val <= 68.0

	var tier: String = "FAIL"
	if steep_crisp and pour_crisp:
		tier = "CRISP"
	elif steep_pass and pour_pass:
		tier = "PASS"

	var res: Dictionary = GameState.complete_cay_brew(tier)
	if is_instance_valid(SfxManager):
		SfxManager.play("cay" if tier != "FAIL" else "fail")

	_show_cay_receipt(tier, res)


func _show_cay_receipt(tier: String, res: Dictionary) -> void:
	_clear_body()
	sub_lbl.text = "Çay Lv.%d  |  EN %d/%d" % [GameState.get_cay_skill_level(), GameState.energy, GameState.max_energy]
	footer_lbl.text = "[SPACE / ENTER / ESC] Close Receipt"

	var card := PanelContainer.new()
	var accent: Color = COL_GOLD if tier == "CRISP" else (COL_CYAN if tier == "PASS" else COL_RED)
	card.add_theme_stylebox_override("panel", _make_box(COL_CARD, accent, 2, 6, 10))
	body_box.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	card.add_child(cv)

	var headline := Label.new()
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	headline.add_theme_font_size_override("font_size", 12)
	headline.add_theme_color_override("font_color", accent)
	if tier == "CRISP":
		headline.text = "★ TAVŞAN KANI! (CRISP) ★"
	elif tier == "PASS":
		headline.text = "COZY ÇAY BREWED (PASS)"
	else:
		headline.text = "BURNT / WATERY ÇAY (FAIL)"
	cv.add_child(headline)

	var stats := Label.new()
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 9)
	stats.add_theme_color_override("font_color", COL_TEXT)
	stats.text = "Steep: %d%% (Target 62-82)   |   Pour Ratio: %d%% (Target 44-58)" % [int(round(cay_steep_val)), int(round(cay_pour_val))]
	cv.add_child(stats)

	var reward_lbl := Label.new()
	reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_lbl.add_theme_font_size_override("font_size", 9)
	reward_lbl.add_theme_color_override("font_color", COL_MINT if tier != "FAIL" else COL_RED)
	if tier == "CRISP":
		reward_lbl.text = "+%d Energy  |  +%d Food  |  +%d Çay XP  |  Hot Çay Buff (2h)" % [
			int(res.get("energy", 50)), int(res.get("hunger", 12)), int(res.get("xp", 25))
		]
	elif tier == "PASS":
		reward_lbl.text = "+%d Energy  |  +%d Food  |  +%d Çay XP" % [
			int(res.get("energy", 35)), int(res.get("hunger", 10)), int(res.get("xp", 14))
		]
	else:
		reward_lbl.text = "+%d Energy  |  %d HP  |  -$%d wasted leaves  |  +%d XP" % [
			int(res.get("energy", 10)), int(res.get("hp", -5)), int(res.get("cost", 8)), int(res.get("xp", 4))
		]
	cv.add_child(reward_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	body_box.add_child(btn_row)
	var done_btn := _make_btn("DRINK & CLOSE [SPACE]", accent, 170.0)
	done_btn.pressed.connect(func() -> void: _close(true))
	btn_row.add_child(done_btn)


func _tea_color_for_steep(v: float) -> Color:
	var t: float = clampf(v / 100.0, 0.0, 1.0)
	if t < 0.62:
		return Color("#f7e58d").lerp(Color("#d94c2e"), t / 0.62)
	elif t <= 0.82:
		return Color("#d94c2e").lerp(Color("#9e1f1c"), (t - 0.62) / 0.20)
	else:
		return Color("#9e1f1c").lerp(Color("#291014"), (t - 0.82) / 0.18)


func _draw_cay_canvas() -> void:
	if cay_canvas == null:
		return
	var sz: Vector2 = cay_canvas.size
	var font: Font = ThemeDB.fallback_font

	# Draw tulip tea glass on the left
	var glass_x: float = 44.0
	var glass_y: float = 16.0
	var glass_w: float = 54.0
	var glass_h: float = 78.0
	var tea_col: Color = _tea_color_for_steep(cay_steep_val)

	# Glass silhouette + glowing tea fill
	var fill_ratio: float = clampf(0.18 + (cay_steep_val / 100.0) * 0.72, 0.18, 0.90)
	var fill_h: float = glass_h * fill_ratio
	var glass_rect := Rect2(glass_x, glass_y, glass_w, glass_h)
	cay_canvas.draw_rect(glass_rect, Color("#150d26"), true)
	cay_canvas.draw_rect(Rect2(glass_x + 3.0, glass_y + glass_h - fill_h, glass_w - 6.0, fill_h - 3.0), tea_col, true)
	# Amber glow ring when in sweet spot
	if cay_steep_val >= 62.0 and cay_steep_val <= 82.0:
		cay_canvas.draw_rect(glass_rect.grow(2.0), Color(1.0, 0.72, 0.25, 0.85), false, 2.0)
	cay_canvas.draw_rect(glass_rect, Color("#d4c4f0"), false, 2.0)

	# Saucer
	cay_canvas.draw_rect(Rect2(glass_x - 10.0, glass_y + glass_h + 2.0, glass_w + 20.0, 6.0), Color("#ff7ab8"), true)
	if font != null:
		var state_txt: String = "PALE"
		if cay_steep_val >= 83.0:
			state_txt = "BURNT!"
		elif cay_steep_val >= 62.0:
			state_txt = "AMBER!"
		elif cay_steep_val >= 40.0:
			state_txt = "WARMING"
		cay_canvas.draw_string(font, Vector2(glass_x - 8.0, glass_y + glass_h + 20.0), state_txt, HORIZONTAL_ALIGNMENT_CENTER, glass_w + 16.0, 8, COL_GOLD if state_txt == "AMBER!" else COL_MUTED)

	# Right side: Step 1 Steep Meter + Step 2 Pour Ratio Bar
	var bar_x: float = 128.0
	var bar_w: float = sz.x - bar_x - 18.0

	# Step 1 bar (fades slightly past 55 so player watches the glowing tea color!)
	var steep_alpha: float = 1.0
	if cay_step == 0 and cay_steep_val > 55.0:
		steep_alpha = clampf(1.0 - ((cay_steep_val - 55.0) / 45.0) * 0.72, 0.24, 1.0)
	elif cay_step > 0:
		steep_alpha = 0.55

	if font != null:
		cay_canvas.draw_string(font, Vector2(bar_x, 22.0), "1. STEEP (watch tea glow past 55%!)", HORIZONTAL_ALIGNMENT_LEFT, bar_w, 8, Color(COL_TEXT.r, COL_TEXT.g, COL_TEXT.b, steep_alpha))
	var s_rect := Rect2(bar_x, 28.0, bar_w, 20.0)
	cay_canvas.draw_rect(s_rect, Color(0.10, 0.06, 0.20, steep_alpha), true)
	# Sweet spot hint 62..82
	cay_canvas.draw_rect(Rect2(bar_x + bar_w * 0.62, 28.0, bar_w * 0.20, 20.0), Color(1.0, 0.78, 0.30, 0.28 * steep_alpha), true)
	cay_canvas.draw_rect(Rect2(bar_x, 28.0, bar_w * (cay_steep_val / 100.0), 20.0), Color(tea_col.r, tea_col.g, tea_col.b, steep_alpha), true)
	cay_canvas.draw_rect(s_rect, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, steep_alpha), false, 1.5)

	# Step 2 Pour Ratio Bar
	var pour_alpha: float = 1.0 if cay_step == 1 else 0.35
	if font != null:
		cay_canvas.draw_string(font, Vector2(bar_x, 72.0), "2. POUR RATIO (Cyan 32-68 / Gold 44-58)", HORIZONTAL_ALIGNMENT_LEFT, bar_w, 8, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, pour_alpha))
	var p_rect := Rect2(bar_x, 78.0, bar_w, 22.0)
	cay_canvas.draw_rect(p_rect, Color(0.10, 0.06, 0.20, pour_alpha), true)
	# Cyan PASS zone (32..68)
	cay_canvas.draw_rect(Rect2(bar_x + bar_w * 0.32, 78.0, bar_w * 0.36, 22.0), Color(0.27, 0.94, 1.0, 0.32 * pour_alpha), true)
	# Gold CRISP zone (44..58)
	cay_canvas.draw_rect(Rect2(bar_x + bar_w * 0.44, 78.0, bar_w * 0.14, 22.0), Color(1.0, 0.82, 0.40, 0.65 * pour_alpha), true)
	cay_canvas.draw_rect(p_rect, Color(COL_BORDER.r, COL_BORDER.g, COL_BORDER.b, pour_alpha), false, 1.5)
	# Moving needle
	var nx: float = bar_x + bar_w * (cay_pour_val / 100.0)
	cay_canvas.draw_line(Vector2(nx, 74.0), Vector2(nx, 104.0), Color(1.0, 1.0, 1.0, pour_alpha), 3.0)


# ---------------------------------------------------------------------------
# MODE 2: Stove Cooking
# ---------------------------------------------------------------------------

func _start_cook_mode() -> void:
	cook_selected = 0
	_rebuild_cook_ui("")


func _rebuild_cook_ui(status_msg: String) -> void:
	_clear_body()
	title_lbl.text = "MIDNIGHT STOVE — HOME COOKING"
	sub_lbl.text = "$%d  |  Food %d  HP %d  EN %d" % [GameState.money, GameState.hunger, GameState.health, GameState.energy]
	footer_lbl.text = "[W/S] Select  |  [ENTER/SPACE] or Click COOK  |  [ESC] Close"

	cook_status_lbl = Label.new()
	cook_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cook_status_lbl.add_theme_font_size_override("font_size", 9)
	cook_status_lbl.add_theme_color_override("font_color", COL_MINT if not status_msg.is_empty() else COL_MUTED)
	cook_status_lbl.text = status_msg if not status_msg.is_empty() else "Pick a cozy homemade recipe (+8 Çay/Kitchen XP):"
	body_box.add_child(cook_status_lbl)

	for i: int in range(RECIPE_ORDER.size()):
		var rid: String = RECIPE_ORDER[i]
		if not GameState.COOK_RECIPES.has(rid):
			continue
		var rec: Dictionary = GameState.COOK_RECIPES[rid] as Dictionary
		var is_sel: bool = (i == cook_selected)
		var can_afford: bool = GameState.money >= int(rec["cost"])

		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_box(
			Color("#311f59") if is_sel else COL_CARD,
			COL_GOLD if is_sel else Color("#583d8a"),
			2 if is_sel else 1, 5, 6
		))
		body_box.add_child(row_panel)
		cook_row_panels.append(row_panel)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		row_panel.add_child(hbox)

		var info_box := VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_box.add_theme_constant_override("separation", 1)
		hbox.add_child(info_box)

		var name_lbl := Label.new()
		name_lbl.text = "%s  ($%d • %dm)" % [String(rec["name"]), int(rec["cost"]), int(rec["mins"])]
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.add_theme_color_override("font_color", COL_GOLD if is_sel else COL_TEXT)
		info_box.add_child(name_lbl)

		var eff_lbl := Label.new()
		eff_lbl.text = "+%d Food   +%d HP   +%d EN" % [int(rec["hunger"]), int(rec["health"]), int(rec["energy"])]
		eff_lbl.add_theme_font_size_override("font_size", 8)
		eff_lbl.add_theme_color_override("font_color", COL_MINT)
		info_box.add_child(eff_lbl)

		var cook_btn := _make_btn("COOK" if can_afford else "NEED $%d" % int(rec["cost"]), COL_MINT if can_afford else COL_RED, 76.0)
		var captured_rid: String = rid
		var captured_idx: int = i
		cook_btn.pressed.connect(func() -> void:
			cook_selected = captured_idx
			_do_cook(captured_rid)
		)
		hbox.add_child(cook_btn)


func _do_cook(recipe_id: String) -> void:
	var res: Dictionary = GameState.cook_recipe(recipe_id)
	if bool(res.get("ok", false)):
		if is_instance_valid(SfxManager):
			SfxManager.play("eat")
		_rebuild_cook_ui("Cooked %s! +%d Food, +%d HP, +%d EN" % [
			String(res.get("name", recipe_id)),
			int(res.get("hunger", 0)),
			int(res.get("health", 0)),
			int(res.get("energy", 0)),
		])
	else:
		if is_instance_valid(SfxManager):
			SfxManager.play("fail")
		_rebuild_cook_ui("Not enough cash for that recipe!")


func _input_cook(kev: InputEventKey) -> void:
	if not kev.pressed or kev.echo:
		return
	var code: Key = kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
	if code == KEY_W or code == KEY_UP:
		cook_selected = posmod(cook_selected - 1, RECIPE_ORDER.size())
		_rebuild_cook_ui("")
		get_viewport().set_input_as_handled()
	elif code == KEY_S or code == KEY_DOWN:
		cook_selected = posmod(cook_selected + 1, RECIPE_ORDER.size())
		_rebuild_cook_ui("")
		get_viewport().set_input_as_handled()
	elif code == KEY_ENTER or code == KEY_SPACE:
		_do_cook(RECIPE_ORDER[cook_selected])
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# MODE 3: Drums / Vinyl Lofi Beat Loop
# ---------------------------------------------------------------------------

func _start_music_mode() -> void:
	_clear_body()
	title_lbl.text = "LOFI BEAT JAM — DRUMS & VINYL"
	sub_lbl.text = "Music Lv.%d  |  EN %d/%d (-15 EN)" % [GameState.get_music_skill_level(), GameState.energy, GameState.max_energy]

	if GameState.energy < 15:
		music_step = 2
		footer_lbl.text = "[SPACE / ESC] Close"
		var msg := Label.new()
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		msg.size_flags_vertical = Control.SIZE_EXPAND_FILL
		msg.add_theme_font_size_override("font_size", 10)
		msg.add_theme_color_override("font_color", COL_RED)
		msg.text = "Need at least 15 Energy to jam!\nBrew some çay or grab a snack first."
		body_box.add_child(msg)
		var btn_row := HBoxContainer.new()
		btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		body_box.add_child(btn_row)
		var ok_btn := _make_btn("CLOSE [ESC]", COL_BORDER, 120.0)
		ok_btn.pressed.connect(func() -> void: _close(true))
		btn_row.add_child(ok_btn)
		return

	music_step = 0
	music_track_idx = 0
	music_phase = 0.0
	music_results = ["", "", ""]
	music_skip_active = false
	music_skip_triggered = false
	music_skip_caught = false
	music_skip_timer = 0.0
	music_skip_trigger_track = 1 if randf() < 0.5 else 2

	footer_lbl.text = "[SPACE] Drop Layer on glowing downbeat  |  [E] Catch Vinyl Skip  |  [ESC] Cancel"

	music_status_lbl = Label.new()
	music_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	music_status_lbl.add_theme_font_size_override("font_size", 9)
	music_status_lbl.add_theme_color_override("font_color", COL_CYAN)
	music_status_lbl.text = "Drop Track 1/3 (KICK) when the neon cursor hits the glowing center!"
	body_box.add_child(music_status_lbl)

	music_canvas = Control.new()
	music_canvas.custom_minimum_size = Vector2(390, 118)
	music_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	music_canvas.draw.connect(_draw_music_canvas)
	body_box.add_child(music_canvas)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	body_box.add_child(btn_row)

	music_drop_btn = _make_btn("DROP LAYER! [SPACE]", COL_CYAN, 150.0)
	music_drop_btn.pressed.connect(_attempt_music_drop)
	btn_row.add_child(music_drop_btn)

	music_skip_btn = _make_btn("CATCH VINYL SKIP! [E]", COL_GOLD, 150.0)
	music_skip_btn.visible = false
	music_skip_btn.pressed.connect(_catch_vinyl_skip)
	btn_row.add_child(music_skip_btn)


func _process_music(delta: float) -> void:
	if music_step != 0:
		return
	var speed: float = 0.78 + float(music_track_idx) * 0.14
	music_phase = fmod(music_phase + delta * speed, 1.0)

	if not music_skip_triggered and music_track_idx == music_skip_trigger_track and music_phase > 0.15 and music_phase < 0.30:
		music_skip_triggered = true
		music_skip_active = true
		music_skip_timer = 1.8
		if music_skip_btn != null:
			music_skip_btn.visible = true
		if music_status_lbl != null:
			music_status_lbl.text = "⚡ VINYL SKIP! Press [E] quickly to catch it for a bonus!"
			music_status_lbl.add_theme_color_override("font_color", COL_GOLD)

	if music_skip_active:
		music_skip_timer -= delta
		if music_skip_timer <= 0.0:
			music_skip_active = false
			if music_skip_btn != null:
				music_skip_btn.visible = false

	if music_canvas != null:
		music_canvas.queue_redraw()


func _input_music(kev: InputEventKey) -> void:
	if not kev.pressed or kev.echo:
		return
	var code: Key = kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
	if music_step == 0:
		if code == KEY_SPACE or code == KEY_ENTER:
			_attempt_music_drop()
			get_viewport().set_input_as_handled()
		elif code == KEY_E and music_skip_active:
			_catch_vinyl_skip()
			get_viewport().set_input_as_handled()
	else:
		if code == KEY_SPACE or code == KEY_ENTER:
			_close(true)
			get_viewport().set_input_as_handled()


func _catch_vinyl_skip() -> void:
	if not music_skip_active:
		return
	music_skip_active = false
	music_skip_caught = true
	if music_skip_btn != null:
		music_skip_btn.visible = false
	if is_instance_valid(SfxManager):
		SfxManager.play("cay")
	if music_status_lbl != null:
		music_status_lbl.text = "★ Caught Vinyl Skip! (+1 Bonus Save) — drop %s!" % MUSIC_TRACKS[music_track_idx]
		music_status_lbl.add_theme_color_override("font_color", COL_MINT)


func _attempt_music_drop() -> void:
	if music_step != 0 or music_track_idx >= 3:
		return
	var in_zone: bool = music_phase >= 0.38 and music_phase <= 0.62
	music_results[music_track_idx] = "HIT" if in_zone else "MISS"
	if is_instance_valid(SfxManager):
		SfxManager.play("beat" if in_zone else "fail")
	music_track_idx += 1

	if music_track_idx >= 3:
		_finish_music_session()
	else:
		music_phase = 0.05
		if music_status_lbl != null:
			var prev_txt: String = "CLEAN!" if in_zone else "OFF-BEAT!"
			music_status_lbl.text = "%s Now drop Track %d/3 (%s)!" % [prev_txt, music_track_idx + 1, MUSIC_TRACKS[music_track_idx]]
			music_status_lbl.add_theme_color_override("font_color", COL_MINT if in_zone else COL_RED)


func _finish_music_session() -> void:
	music_step = 1
	music_skip_active = false
	var hits: int = 0
	for r: String in music_results:
		if r == "HIT":
			hits += 1
	if music_skip_caught and hits < 3:
		hits += 1

	var tier: String = "FAIL"
	if hits >= 3:
		tier = "CRISP"
	elif hits == 2:
		tier = "PASS"

	var res: Dictionary = GameState.complete_lofi_session(tier)
	if is_instance_valid(SfxManager):
		SfxManager.play("beat" if tier != "FAIL" else "fail")

	_clear_body()
	sub_lbl.text = "Music Lv.%d  |  EN %d/%d" % [GameState.get_music_skill_level(), GameState.energy, GameState.max_energy]
	footer_lbl.text = "[SPACE / ENTER / ESC] Close Receipt"

	var accent: Color = COL_MINT if tier == "CRISP" else (COL_CYAN if tier == "PASS" else COL_RED)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(COL_CARD, accent, 2, 6, 10))
	body_box.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	card.add_child(cv)

	var head := Label.new()
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", accent)
	head.text = "★ LOFI SESSION: %s (%d/3) ★" % [tier, hits]
	cv.add_child(head)

	var track_summary := Label.new()
	track_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	track_summary.add_theme_font_size_override("font_size", 9)
	track_summary.add_theme_color_override("font_color", COL_TEXT)
	var skip_txt: String = "  |  Vinyl Skip: CAUGHT!" if music_skip_caught else ""
	track_summary.text = "KICK: %s  •  SYNTH: %s  •  RAIN: %s%s" % [music_results[0], music_results[1], music_results[2], skip_txt]
	cv.add_child(track_summary)

	var rew := Label.new()
	rew.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rew.add_theme_font_size_override("font_size", 9)
	rew.add_theme_color_override("font_color", COL_GOLD if tier != "FAIL" else COL_MUTED)
	if tier != "FAIL":
		rew.text = "+$%d Stream Tips  |  +%d Rep  |  +%d Music XP  |  Lofi Chill (%dm)" % [
			int(res.get("payout", 0)), int(res.get("rep", 0)), int(res.get("xp", 0)), int(res.get("buff_mins", 0))
		]
	else:
		rew.text = "Rough beat! (+%d Music XP — try again for stream tips & Lofi Chill)" % int(res.get("xp", 5))
	cv.add_child(rew)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	body_box.add_child(btn_row)
	var close_btn := _make_btn("NICE! [SPACE]", accent, 150.0)
	close_btn.pressed.connect(func() -> void: _close(true))
	btn_row.add_child(close_btn)


func _draw_music_canvas() -> void:
	if music_canvas == null:
		return
	var sz: Vector2 = music_canvas.size
	var font: Font = ThemeDB.fallback_font

	# 3 Track pills along the top
	var pill_w: float = 112.0
	var gap: float = 14.0
	var start_x: float = (sz.x - (pill_w * 3.0 + gap * 2.0)) * 0.5
	for i: int in range(3):
		var px: float = start_x + float(i) * (pill_w + gap)
		var prect := Rect2(px, 8.0, pill_w, 26.0)
		var st: String = music_results[i]
		var bg_c: Color = Color("#2e1c52")
		var bd_c: Color = Color("#5a3f91")
		if st == "HIT":
			bg_c = Color("#1c4a40")
			bd_c = COL_MINT
		elif st == "MISS":
			bg_c = Color("#4f1c2e")
			bd_c = COL_RED
		elif i == music_track_idx:
			bg_c = Color("#3e2470")
			bd_c = COL_CYAN
		music_canvas.draw_rect(prect, bg_c, true)
		music_canvas.draw_rect(prect, bd_c, false, 2.0)
		if font != null:
			var lbl_t: String = "%s%s" % [MUSIC_TRACKS[i], (" ✓" if st == "HIT" else (" ✗" if st == "MISS" else (" ◄" if i == music_track_idx else "")))]
			music_canvas.draw_string(font, Vector2(px, 25.0), lbl_t, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 9, COL_TEXT)

	# 4-Beat Pulse Lane
	var lane_x: float = 20.0
	var lane_w: float = sz.x - 40.0
	var lane_y: float = 54.0
	var lane_h: float = 34.0
	var lane_rect := Rect2(lane_x, lane_y, lane_w, lane_h)
	music_canvas.draw_rect(lane_rect, Color("#120b24"), true)

	# 4-beat divider ticks
	for b: int in range(1, 4):
		var bx: float = lane_x + lane_w * (float(b) / 4.0)
		music_canvas.draw_line(Vector2(bx, lane_y), Vector2(bx, lane_y + lane_h), Color(0.6, 0.5, 0.85, 0.28), 1.0)

	# Glowing downbeat target zone (0.38..0.62)
	var zone_rect := Rect2(lane_x + lane_w * 0.38, lane_y, lane_w * 0.24, lane_h)
	music_canvas.draw_rect(zone_rect, Color(0.27, 0.94, 1.0, 0.30), true)
	music_canvas.draw_rect(zone_rect, COL_CYAN, false, 2.0)
	music_canvas.draw_rect(lane_rect, COL_BORDER, false, 1.5)

	# Moving beat cursor
	var cx: float = lane_x + lane_w * music_phase
	var on_target: bool = music_phase >= 0.38 and music_phase <= 0.62
	var cursor_col: Color = COL_MINT if on_target else COL_GOLD
	music_canvas.draw_rect(Rect2(cx - 4.0, lane_y - 4.0, 8.0, lane_h + 8.0), cursor_col, true)

	# Vinyl skip flash banner
	if music_skip_active and font != null:
		var flash_rect := Rect2(lane_x + 40.0, lane_y + lane_h + 6.0, lane_w - 80.0, 18.0)
		music_canvas.draw_rect(flash_rect, Color(1.0, 0.82, 0.25, 0.28), true)
		music_canvas.draw_rect(flash_rect, COL_GOLD, false, 1.5)
		music_canvas.draw_string(font, Vector2(flash_rect.position.x, flash_rect.position.y + 13.0), "⚡ VINYL SKIP! PRESS [E] NOW! ⚡", HORIZONTAL_ALIGNMENT_CENTER, flash_rect.size.x, 9, COL_GOLD)


# ---------------------------------------------------------------------------
# MODE 4: Bookshelf Skill Study
# ---------------------------------------------------------------------------

func _start_books_mode() -> void:
	books_selected = 0
	_rebuild_books_ui("")


func _skill_level_for_key(skill_key: String) -> int:
	match skill_key:
		"coding": return GameState.get_coding_skill_level()
		"photo": return GameState.get_photo_skill_level()
		"editing": return GameState.get_editing_skill_level()
		"cay": return GameState.get_cay_skill_level()
		"music": return GameState.get_music_skill_level()
	return 0


func _rebuild_books_ui(status_msg: String) -> void:
	_clear_body()
	title_lbl.text = "BOOKSHELF — DAILY SKILL STUDY"
	sub_lbl.text = "EN %d/%d  |  Cost: 10 EN • 30m" % [GameState.energy, GameState.max_energy]
	footer_lbl.text = "[W/S] Select  |  [ENTER/SPACE] or Click STUDY  |  [ESC] Close"

	if GameState.books_studied_today:
		var done_card := PanelContainer.new()
		done_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		done_card.add_theme_stylebox_override("panel", _make_box(COL_CARD, COL_MINT, 2, 6, 12))
		body_box.add_child(done_card)

		var dv := VBoxContainer.new()
		dv.alignment = BoxContainer.ALIGNMENT_CENTER
		dv.add_theme_constant_override("separation", 6)
		done_card.add_child(dv)

		var l1 := Label.new()
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l1.add_theme_font_size_override("font_size", 11)
		l1.add_theme_color_override("font_color", COL_GOLD)
		l1.text = status_msg if not status_msg.is_empty() else "Already studied today!"
		dv.add_child(l1)

		var l2 := Label.new()
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l2.add_theme_font_size_override("font_size", 9)
		l2.add_theme_color_override("font_color", COL_MUTED)
		l2.text = "Rest your eyes and come back tomorrow for +22 XP."
		dv.add_child(l2)

		var btn_row := HBoxContainer.new()
		btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		body_box.add_child(btn_row)
		var cbtn := _make_btn("CLOSE [ESC]", COL_CYAN, 130.0)
		cbtn.pressed.connect(func() -> void: _close(true))
		btn_row.add_child(cbtn)
		return

	books_status_lbl = Label.new()
	books_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	books_status_lbl.add_theme_font_size_override("font_size", 8)
	books_status_lbl.add_theme_color_override("font_color", COL_RED if not status_msg.is_empty() else COL_MUTED)
	books_status_lbl.text = status_msg if not status_msg.is_empty() else "Pick 1 skill book to study today (-10 EN, 30m -> +22 XP):"
	body_box.add_child(books_status_lbl)

	for i: int in range(STUDY_SKILLS.size()):
		var sk: Dictionary = STUDY_SKILLS[i]
		var skey: String = String(sk["key"])
		var is_sel: bool = (i == books_selected)

		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_box(
			Color("#311f59") if is_sel else COL_CARD,
			COL_CYAN if is_sel else Color("#4c347a"),
			2 if is_sel else 1, 4, 4
		))
		body_box.add_child(row_panel)
		books_row_panels.append(row_panel)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		row_panel.add_child(hbox)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (Lv.%d) — %s" % [String(sk["name"]), _skill_level_for_key(skey), String(sk["desc"])]
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", COL_GOLD if is_sel else COL_TEXT)
		hbox.add_child(lbl)

		var sbtn := _make_btn("STUDY +22", COL_MINT, 74.0)
		sbtn.custom_minimum_size = Vector2(74.0, 18.0)
		var cap_key: String = skey
		var cap_name: String = String(sk["name"])
		var cap_idx: int = i
		sbtn.pressed.connect(func() -> void:
			books_selected = cap_idx
			_do_study(cap_key, cap_name)
		)
		hbox.add_child(sbtn)


func _do_study(skill_key: String, skill_name: String) -> void:
	var res: Dictionary = GameState.study_bookshelf(skill_key)
	if bool(res.get("ok", false)):
		if is_instance_valid(SfxManager):
			SfxManager.play("levelup")
		_rebuild_books_ui("Studied %s! (+22 XP)" % skill_name)
	else:
		if is_instance_valid(SfxManager):
			SfxManager.play("fail")
		var reason: String = String(res.get("reason", ""))
		if reason == "low_energy":
			_rebuild_books_ui("Need 10 Energy to study!")
		else:
			_rebuild_books_ui("Already studied today!")


func _input_books(kev: InputEventKey) -> void:
	if not kev.pressed or kev.echo:
		return
	var code: Key = kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
	if GameState.books_studied_today:
		if code == KEY_SPACE or code == KEY_ENTER:
			_close(true)
			get_viewport().set_input_as_handled()
		return
	if code == KEY_W or code == KEY_UP:
		books_selected = posmod(books_selected - 1, STUDY_SKILLS.size())
		_rebuild_books_ui("")
		get_viewport().set_input_as_handled()
	elif code == KEY_S or code == KEY_DOWN:
		books_selected = posmod(books_selected + 1, STUDY_SKILLS.size())
		_rebuild_books_ui("")
		get_viewport().set_input_as_handled()
	elif code == KEY_ENTER or code == KEY_SPACE:
		var sk: Dictionary = STUDY_SKILLS[books_selected]
		_do_study(String(sk["key"]), String(sk["name"]))
		get_viewport().set_input_as_handled()
