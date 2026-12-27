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
const SAAS_GIG_PATH: String = "res://data/activities/saas_backend_sprint.tres"
const RETAINER_GIG_PATH: String = "res://data/activities/neon_architecture_retainer.tres"

const WALLPAPER: Texture2D = preload("res://assets/ui/bg/pc_wallpaper_istanbul.png")
const CRT_SHADER: Shader = preload("res://assets/ui/crt_scanlines.gdshader")
const PHOTO_GRADE_SHADER: Shader = preload("res://assets/ui/photo_grade.gdshader")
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
var shop_tab: int = 0 # 0=Bags, 1=Snacks, 2=Cameras, 3=Furniture, 4=Homes

# NeonLab Photo Editing Studio state
var selected_photo_id: String = ""
var sl_exp: HSlider
var sl_con: HSlider
var sl_sat: HSlider
var sl_warm: HSlider
var sl_exp_val: Label
var sl_con_val: Label
var sl_sat_val: Label
var sl_warm_val: Label
var nl_preview_rect: TextureRect
var nl_preview_mat: ShaderMaterial
var nl_telemetry_lbl: Label
var nl_clip_lbl: Label
var nl_is_over_edited: bool = false
var nl_over_edit_flash: float = 0.0
var _syncing_photo_edit: bool = false
var pv_sky: ColorRect
var pv_moon: Panel
var pv_moon_style: StyleBoxFlat
var pv_neon_a: ColorRect
var pv_neon_b: ColorRect
var pv_water: ColorRect

# Portfolio & Gigs Studio state
var gallery_tab: int = 0 # 0=Album, 1=Portfolio, 2=Pitch & Gigs
var selected_portfolio_cat: String = "cozy"
var portfolio_picker_open: bool = false
var delivering_gig_id: String = ""
var pitching_gig_id: String = ""
var pitch_selected_cat: String = "cozy"

var _photo_tex_cache: Dictionary = {}
var _tex: Dictionary = {}
var _desk_icon_btns: Array[Button] = []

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
const SAAS_GIGS: Array[Dictionary] = [
	{"ticket": "FINTECH OPS: 'prod DB is a CSV in Dropbox'", "lines": ["migrate(\"ledger_final2.csv\")", "redis.set(\"vibes\", \"compliant\")"], "push_cmd": "$ kubectl rollout restart api-ist"},
	{"ticket": "PR #901: stop billing clients in Turkish Lira twice", "lines": ["idempotency_key = uuid4()", "assert balance >= 0 # hopefully"], "push_cmd": "$ helm upgrade --install fintech-prod"},
	{"ticket": "INCIDENT #77: webhook loops crashed Kadıköy node", "lines": ["rate_limit(100, per=\"cay_break\")", "return 200 # blame upstream"], "push_cmd": "$ terraform apply -auto-approve"},
]
const RETAINER_GIGS: Array[Dictionary] = [
	{"ticket": "TOKYO x ISTANBUL: zero-downtime Bosphorus mesh", "lines": ["route(\"tyo-01\", \"ist-02\", tls=True)", "failover_ms = 12 # neon speed"], "push_cmd": "$ neonctl deploy --global --canary"},
	{"ticket": "CTO DM: 'make the distributed cache feel cozy'", "lines": ["shard_ring.rebalance(replicas=5)", "metrics.emit(\"uptime\", 99.999)"], "push_cmd": "$ git tag v4.0-prod && neonctl ship"},
	{"ticket": "WAR ROOM: midnight traffic spike from Shibuya", "lines": ["autoscale(min=4, max=64)", "circuit_breaker.arm(\"bosphorus\")"], "push_cmd": "$ kubectl patch hpa neon-core --live"},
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
	EventBus.player_fainted.connect(func(_fee: int) -> void: _set_open(false))
	EventBus.input_mode_changed.connect(_on_input_mode_changed)
	EventBus.day_time_changed.connect(func(_d: int, _h: int, _m: int) -> void: _refresh_widgets())
	EventBus.money_changed.connect(func(_t: int, _d: int) -> void: _refresh_widgets())
	EventBus.inventory_changed.connect(func() -> void: _refresh_widgets())
	EventBus.energy_changed.connect(func(_c: int, _m: int) -> void: _refresh_widgets())
	EventBus.photo_captured.connect(func(_entry: Dictionary) -> void: _on_photo_state_changed(true))
	EventBus.photo_updated.connect(func(_id: String) -> void: _on_photo_state_changed(true))
	EventBus.portfolio_changed.connect(func(_cat: String) -> void: _on_photo_state_changed(false))
	EventBus.photo_gigs_changed.connect(func() -> void: _on_photo_state_changed(false))
	EventBus.skills_changed.connect(func() -> void: _on_photo_state_changed(false))
	EventBus.apartment_changed.connect(func(_apt_id: String) -> void: _on_domestic_state_changed())
	EventBus.furniture_inventory_changed.connect(func() -> void: _on_domestic_state_changed())
	EventBus.buffs_changed.connect(func() -> void: _on_buffs_state_changed())


func _on_input_mode_changed(new_mode: int) -> void:
	if root_ctrl.visible and new_mode != int(GameState.InputMode.PC_DESKTOP):
		root_ctrl.visible = false
		coding_phase = CodingPhase.IDLE


func _on_photo_state_changed(affects_neonlab: bool) -> void:
	_refresh_widgets()
	if _syncing_photo_edit or not root_ctrl.visible or not app_window.visible:
		return
	if active_app_name == "PORTFOLIO":
		_open_gallery()
	elif active_app_name == "NEONLAB" and affects_neonlab:
		_open_photo_editor()


func _on_domestic_state_changed() -> void:
	_refresh_widgets()
	if not root_ctrl.visible or not app_window.visible:
		return
	if active_app_name == "BROWSER":
		_open_shop()


func _on_buffs_state_changed() -> void:
	_refresh_widgets()
	if not root_ctrl.visible or not app_window.visible:
		return
	if active_app_name == "TERMINAL" and coding_phase == CodingPhase.IDLE:
		_open_terminal()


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
	if not root_ctrl.visible:
		return
	if active_app_name == "NEONLAB" and nl_is_over_edited and nl_telemetry_lbl != null:
		nl_over_edit_flash += delta * 6.5
		var pulse: float = sin(nl_over_edit_flash) * 0.5 + 0.5
		nl_telemetry_lbl.add_theme_color_override("font_color", Color("#ff2e63").lerp(Color("#ff99b5"), pulse))
	if coding_phase == CodingPhase.IDLE:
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
	if not root_ctrl.visible or GameState.input_mode != GameState.InputMode.PC_DESKTOP:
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
					term_hint_lbl.text = "Mode: %s [F2]   [ESC] Back" % ("Any Key" if coding_any_key else "Exact +25%")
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
		return
	if coding_phase == CodingPhase.IDLE:
		var vp: Viewport = get_viewport()
		var focused: Control = vp.gui_get_focus_owner() if vp != null else null
		if event is InputEventKey:
			var nav_ke := event as InputEventKey
			if nav_ke.pressed and not nav_ke.echo:
				var nk: Key = nav_ke.keycode if nav_ke.keycode != KEY_NONE else nav_ke.physical_keycode
				if nk == KEY_ENTER or nk == KEY_KP_ENTER or nk == KEY_SPACE:
					if focused is Button and focused.is_visible_in_tree() and not (focused as Button).disabled:
						(focused as Button).pressed.emit()
						vp.set_input_as_handled()
						return
		var dir: Vector2 = Vector2.ZERO
		if event.is_action_pressed("move_left"):
			dir = Vector2.LEFT
		elif event.is_action_pressed("move_right"):
			dir = Vector2.RIGHT
		elif event.is_action_pressed("move_up"):
			dir = Vector2.UP
		elif event.is_action_pressed("move_down"):
			dir = Vector2.DOWN
		if dir != Vector2.ZERO:
			# Preserve horizontal HSlider scrubbing when A/D/Left/Right is pressed on a slider.
			if focused is HSlider and absf(dir.x) > 0.5:
				return
			if _move_menu_focus(focused, dir):
				vp.set_input_as_handled()
				return


func _collect_focus_targets(node: Node, out: Array[Control]) -> void:
	for child: Node in node.get_children():
		if child is Control:
			var ctrl := child as Control
			if not ctrl.visible:
				continue
			if ctrl is Button:
				var btn := ctrl as Button
				if not btn.disabled and btn.focus_mode != Control.FOCUS_NONE:
					out.append(btn)
			elif ctrl is HSlider:
				var sl := ctrl as HSlider
				if sl.editable and sl.focus_mode != Control.FOCUS_NONE:
					out.append(sl)
		_collect_focus_targets(child, out)


func _get_active_focus_targets() -> Array[Control]:
	var targets: Array[Control] = []
	if start_menu != null and start_menu.visible:
		_collect_focus_targets(start_menu, targets)
	elif app_window != null and app_window.visible:
		_collect_focus_targets(app_window, targets)
	else:
		for btn: Button in _desk_icon_btns:
			if is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled:
				targets.append(btn)
	return targets


func _move_menu_focus(current: Control, dir: Vector2) -> bool:
	var targets: Array[Control] = _get_active_focus_targets()
	if targets.is_empty():
		return false
	if current == null or not targets.has(current):
		targets[0].grab_focus()
		return true
	var origin: Vector2 = current.get_global_rect().get_center()
	var best: Control = null
	var best_score: float = INF
	for cand: Control in targets:
		if cand == current:
			continue
		var delta: Vector2 = cand.get_global_rect().get_center() - origin
		var along: float = delta.dot(dir)
		if along <= 1.0:
			continue
		var perp: float = absf(delta.x * dir.y - delta.y * dir.x)
		var score: float = along + perp * 2.2
		if score < best_score:
			best_score = score
			best = cand
	if best != null:
		best.grab_focus()
		return true
	return false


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
		var line3: String = "CAT: Mochi (online)"
		if not GameState.active_photo_gigs.is_empty():
			var first_gig: Dictionary = GameState.active_photo_gigs[0]
			var g_title: String = String(first_gig.get("title", "Gig"))
			if g_title.length() > 16:
				g_title = g_title.substr(0, 15) + "…"
			line3 = "GIG: %s (D%d)" % [g_title, int(first_gig.get("deadline_day", GameState.day))]
		var buff_parts: PackedStringArray = PackedStringArray()
		if GameState.cay_buff_mins > 0:
			buff_parts.append("☕ Çay %dm" % GameState.cay_buff_mins)
		if GameState.lofi_buff_mins > 0:
			buff_parts.append("♪ Lofi %dm" % GameState.lofi_buff_mins)
		var buff_line: String = ("\n" + " • ".join(buff_parts)) if not buff_parts.is_empty() else ""
		widget_sys.text = "CODE LV.%d • PHOTO LV.%d • EDIT LV.%d\nNET TIER: T%d\n%s%s" % [
			GameState.get_coding_skill_level(),
			GameState.get_photo_skill_level(),
			GameState.get_editing_skill_level(),
			GameState.get_networking_tier(),
			line3,
			buff_line,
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
		{"k": "gallery", "lbl": "PORTFOLIO", "fn": _open_gallery},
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
	sys_w.size = Vector2(168, 68)
	sys_w.add_theme_stylebox_override("panel", _box(Color(0.09, 0.06, 0.21, 0.92), COL_PINK, 1, 6, 5))
	screen.add_child(sys_w)
	widget_sys = _lbl("", 6, COL_MINT)
	widget_sys.autowrap_mode = TextServer.AUTOWRAP_OFF
	widget_sys.clip_text = true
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
	start_menu.position = Vector2(6, 130)
	start_menu.size = Vector2(158, 184)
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
		["Portfolio & Gigs", func() -> void: _open_gallery()],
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
	_desk_icon_btns.append(btn)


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
	nl_is_over_edited = false
	portfolio_picker_open = false
	delivering_gig_id = ""
	pitching_gig_id = ""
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
	var net_tier: int = GameState.get_networking_tier()
	var cd: int = GameState.coding_cooldown_remaining_mins
	var console := PanelContainer.new()
	console.add_theme_stylebox_override("panel", _box(Color("#0d091c"), COL_CYAN, 1, 8, 5))
	app_body.add_child(console)
	var console_v := VBoxContainer.new()
	console_v.add_theme_constant_override("separation", 2)
	console.add_child(console_v)
	var txt := _lbl("> bosphorus@midnight:~$ whoami\ndilay — Coding Lv.%d (XP: %d)  •  Net T%d\nCooldown: %s   |   Energy: %d/%d" % [
		lv, GameState.coding_skill_xp, net_tier,
		("READY!" if cd <= 0 else "%d game min" % cd),
		GameState.energy, GameState.max_energy
	], 7, COL_MINT)
	console_v.add_child(txt)
	if GameState.cay_buff_mins > 0:
		console_v.add_child(_lbl("☕ Hot Çay Buff active (+focus!)  [%dm left]" % GameState.cay_buff_mins, 7, COL_GOLD))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 146)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app_body.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)

	var contract_defs: Array[Dictionary] = [
		{
			"tier": 0,
			"act": CODING_GIG,
			"unlocked": true,
			"lock_txt": "",
			"bg": Color("#1b333a"),
			"accent": COL_MINT,
		},
	]
	if ResourceLoader.exists(AI_GIG_PATH):
		var ai_g := load(AI_GIG_PATH) as ActivityRes
		if ai_g != null:
			contract_defs.append({
				"tier": 1,
				"act": ai_g,
				"unlocked": true,
				"lock_txt": "",
				"bg": Color("#182d3f"),
				"accent": COL_CYAN,
			})
	if ResourceLoader.exists(SAAS_GIG_PATH):
		var saas_g := load(SAAS_GIG_PATH) as ActivityRes
		if saas_g != null:
			contract_defs.append({
				"tier": 2,
				"act": saas_g,
				"unlocked": (lv >= 2 or net_tier >= 1),
				"lock_txt": "🔒 Need Code Lv.2",
				"bg": Color("#21264a"),
				"accent": COL_CYAN,
			})
	if ResourceLoader.exists(RETAINER_GIG_PATH):
		var ret_g := load(RETAINER_GIG_PATH) as ActivityRes
		if ret_g != null:
			contract_defs.append({
				"tier": 3,
				"act": ret_g,
				"unlocked": (lv >= 4 and net_tier >= 2),
				"lock_txt": "🔒 Need Code Lv.4 & Net T2",
				"bg": Color("#332345"),
				"accent": COL_GOLD,
			})

	for cdef: Dictionary in contract_defs:
		var act := cdef["act"] as ActivityRes
		var unlocked: bool = bool(cdef["unlocked"])
		var tier_i: int = int(cdef["tier"])
		var accent: Color = cdef["accent"] as Color
		var bg_col: Color = cdef["bg"] as Color
		var lock_txt: String = String(cdef["lock_txt"])
		var gb := Button.new()
		gb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		gb.custom_minimum_size = Vector2(0, 32)
		gb.add_theme_font_size_override("font_size", 7)
		if unlocked:
			gb.text = "▶ [T%d] %s  (Base $%d • -%d EN • %dm)" % [
				tier_i, act.display_name, act.base_payout, act.energy_cost, act.duration_minutes
			]
			_style_btn(gb, bg_col, accent, accent, 1)
			gb.pressed.connect(func() -> void: _start_term_sprint(act))
		else:
			gb.text = "[T%d] %s  ($%d • -%d EN)   %s" % [
				tier_i, act.display_name, act.base_payout, act.energy_cost, lock_txt
			]
			gb.disabled = true
			_style_btn(gb, Color("#171129"), Color("#433366"), COL_MUTED, 1)
		list.add_child(gb)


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
	var act_id: String = String(activity.id)
	var pool: Array[Dictionary] = FREELANCE_GIGS
	if act_id == "neon_architecture_retainer":
		pool = RETAINER_GIGS
	elif act_id == "saas_backend_sprint":
		pool = SAAS_GIGS
	elif act_id == "ai_prototype_gig":
		pool = AI_GIGS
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

	var cay_active: bool = GameState.cay_buff_mins > 0
	if cay_active:
		coding_cyan_w += 0.06
		coding_gold_w += 0.025

	_open_app("TERMINAL // %s (LV.%d)" % [activity.display_name.to_upper(), lv], "TERMINAL")

	var console := PanelContainer.new()
	console.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console.add_theme_stylebox_override("panel", _box(Color("#0c0819"), COL_MINT, 1, 10, 8))
	app_body.add_child(console)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	console.add_child(cv)

	cv.add_child(_lbl("> " + String(coding_gig["ticket"]), 8, COL_CYAN))
	if cay_active:
		cv.add_child(_lbl("☕ Hot Çay Buff active (+focus!)", 7, COL_GOLD))

	term_code_lbl = RichTextLabel.new()
	term_code_lbl.bbcode_enabled = true
	term_code_lbl.fit_content = false
	term_code_lbl.scroll_active = false
	term_code_lbl.custom_minimum_size = Vector2(TERM_BAR_W, 52)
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
	var cw: float = clampf(coding_cyan_w, 0.14, 0.52) * TERM_BAR_W
	var gw: float = clampf(coding_gold_w, 0.04, 0.20) * TERM_BAR_W
	term_cyan_zone = ColorRect.new(); term_cyan_zone.position = Vector2((TERM_BAR_W - cw) * 0.5, 0); term_cyan_zone.size = Vector2(cw, 24); term_cyan_zone.color = Color(0.27, 0.94, 1.0, 0.45); term_bar_wrap.add_child(term_cyan_zone)
	term_gold_zone = ColorRect.new(); term_gold_zone.position = Vector2((TERM_BAR_W - gw) * 0.5, 0); term_gold_zone.size = Vector2(gw, 24); term_gold_zone.color = Color(1.0, 0.85, 0.35, 0.88); term_bar_wrap.add_child(term_gold_zone)
	term_cursor = ColorRect.new(); term_cursor.size = Vector2(6, 24); term_cursor.color = COL_PINK; term_bar_wrap.add_child(term_cursor)

	term_feedback_lbl = _lbl("Type the ghost code line to ship!  (Low EN = shaky bar)", 8, COL_TEXT)
	term_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(term_feedback_lbl)

	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; cv.add_child(sp)
	term_hint_lbl = _lbl("Mode: %s [F2]   [ESC] Back to prompt" % ("Any Key" if coding_any_key else "Exact +25%"), 7, COL_MUTED)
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
	term_code_lbl.text = "[color=#5ef2b3]%s[/color][bgcolor=%s][color=#0d091c]%s[/color][/bgcolor][color=#c4d4f2bb]%s[/color]" % [typed, ccol, caret_ch, rest]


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

	if has_node("/root/SfxManager"):
		var sfx: Node = get_node("/root/SfxManager")
		sfx.call("play", "fail" if failed else "beat")

	var exact_b: int = 0
	if not failed and not coding_any_key and coding_activity != null:
		exact_b = int(round(float(coding_activity.base_payout) * 0.25))
	var bonus: int = 0 if failed else (push_b + clean_b + coding_mochi_bonus + flow_b + exact_b)
	var paid: int = GameState.complete_coding_sprint_v2(coding_activity, bonus, failed)
	coding_phase = CodingPhase.RECEIPT
	if term_bar_wrap != null:
		term_bar_wrap.visible = false
	if term_code_lbl != null:
		term_code_lbl.text = "[color=%s]%s[/color]\nPaid: [color=#ffd166]$%d[/color]  •  Cooldown: %d game min" % [
			("#ff529d" if failed else "#5ef2b3"), verdict, paid, GameState.coding_cooldown_remaining_mins
		]
	if term_feedback_lbl != null:
		var exact_s: String = ("  •  Exact +$%d" % exact_b) if exact_b > 0 else ""
		term_feedback_lbl.text = "Skill Lv.%d (XP %d)  •  Typos: %d  •  Bonus: $%d%s" % [
			GameState.get_coding_skill_level(), GameState.coding_skill_xp, coding_typos, bonus, exact_s
		]
	if term_hint_lbl != null:
		term_hint_lbl.text = "[SPACE / ENTER / ESC] Back to Terminal"
	_refresh_widgets()


# ---------------------------------------------------------------------------
# Photo Texture / Grading / Category Helpers
# ---------------------------------------------------------------------------

func _get_photo_display_path(entry: Dictionary) -> String:
	var ep: String = String(entry.get("edited_path", ""))
	if not ep.is_empty():
		return ep
	return String(entry.get("raw_path", entry.get("path", "")))


func _load_photo_texture(path: String, force_reload: bool = false) -> Texture2D:
	if path.is_empty():
		return null
	if not force_reload and _photo_tex_cache.has(path):
		return _photo_tex_cache[path] as Texture2D
	var abs_path: String = ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path):
		_photo_tex_cache.erase(path)
		return null
	var img: Image = Image.load_from_file(abs_path)
	if img == null or img.is_empty():
		_photo_tex_cache.erase(path)
		return null
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_photo_tex_cache[path] = tex
	return tex


func _compute_artifact_amt(params: Dictionary, over_edited: bool) -> float:
	if not over_edited:
		return 0.0
	var exp_v: float = clampf(float(params.get("exp", 0.50)), 0.0, 1.0)
	var con_v: float = clampf(float(params.get("con", 0.50)), 0.0, 1.0)
	var sat_v: float = clampf(float(params.get("sat", 0.50)), 0.0, 1.0)
	var mag: float = absf(con_v - 0.5) + absf(sat_v - 0.5) + absf(exp_v - 0.5)
	var excess: float = maxf(0.0, mag - 0.85)
	return clampf(0.42 + excess * 0.90, 0.42, 1.0)


func _save_graded_image_copy(src_path: String, photo_id: String, params: Dictionary, artifact_amt: float) -> String:
	if src_path.is_empty() or photo_id.is_empty():
		return ""
	var abs_src: String = ProjectSettings.globalize_path(src_path)
	if not FileAccess.file_exists(abs_src):
		return ""
	var img: Image = Image.load_from_file(abs_src)
	if img == null or img.is_empty():
		return ""
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)

	var exp_mul: float = 0.4 + clampf(float(params.get("exp", 0.50)), 0.0, 1.0) * 1.2
	var con_mul: float = 0.4 + clampf(float(params.get("con", 0.50)), 0.0, 1.0) * 1.4
	var sat_mul: float = clampf(float(params.get("sat", 0.50)), 0.0, 1.0) * 2.0
	var w_shift: float = (clampf(float(params.get("warm", 0.50)), 0.0, 1.0) - 0.5) * 0.36
	var do_art: bool = artifact_amt > 0.01
	var art_c: float = clampf(artifact_amt, 0.0, 1.0)
	var levels: float = lerpf(16.0, 4.0, art_c)

	var w: int = img.get_width()
	var h: int = img.get_height()
	for y: int in range(h):
		for x: int in range(w):
			var c: Color = img.get_pixel(x, y)
			var r: float = c.r * exp_mul
			var g: float = c.g * exp_mul
			var b: float = c.b * exp_mul
			r = (r - 0.5) * con_mul + 0.5
			g = (g - 0.5) * con_mul + 0.5
			b = (b - 0.5) * con_mul + 0.5
			var luma: float = r * 0.299 + g * 0.587 + b * 0.114
			r = lerpf(luma, r, sat_mul) + w_shift
			g = lerpf(luma, g, sat_mul)
			b = lerpf(luma, b, sat_mul) - w_shift
			r = clampf(r, 0.0, 1.0)
			g = clampf(g, 0.0, 1.0)
			b = clampf(b, 0.0, 1.0)
			if do_art:
				var pr: float = floorf(r * levels) / levels
				var pg: float = floorf(g * levels) / levels
				var pb: float = floorf(b * levels) / levels
				r = clampf(lerpf(r, pr, art_c), 0.0, 1.0)
				g = clampf(lerpf(g, pg, art_c), 0.0, 1.0)
				b = clampf(lerpf(b, pb, art_c), 0.0, 1.0)
			img.set_pixel(x, y, Color(r, g, b, c.a))

	var dir_abs: String = ProjectSettings.globalize_path("user://photos")
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var out_path: String = "user://photos/edit_%s.png" % photo_id
	var out_abs: String = ProjectSettings.globalize_path(out_path)
	var err: Error = img.save_png(out_abs)
	if err != OK:
		return ""
	return out_path


func _get_category_color(cat_id: String) -> Color:
	var def: Dictionary = GameState.get_photo_category_def(cat_id)
	if def.is_empty():
		return COL_MUTED
	return Color(String(def.get("color", "#a896cc")))


func _get_category_short(cat_id: String) -> String:
	var def: Dictionary = GameState.get_photo_category_def(cat_id)
	if def.is_empty():
		return cat_id.to_upper()
	return String(def.get("short", cat_id.to_upper()))


func _cycle_photo_tag(photo_id: String) -> void:
	var entry: Dictionary = GameState.get_photo_by_id(photo_id)
	if entry.is_empty():
		return
	var cur: String = String(entry.get("primary_tag", "cozy"))
	var cats: Array[Dictionary] = GameState.PHOTO_CATEGORIES
	var cur_idx: int = 0
	for i: int in range(cats.size()):
		if String(cats[i]["id"]) == cur:
			cur_idx = i
			break
	var next_cat: String = String(cats[(cur_idx + 1) % cats.size()]["id"])
	GameState.set_photo_primary_tag(photo_id, next_cat)


func _make_photo_thumb(entry: Dictionary, sz: Vector2, prefer_edited: bool = true) -> Control:
	var wrap := PanelContainer.new()
	wrap.custom_minimum_size = sz
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ptag: String = String(entry.get("primary_tag", "street"))
	var accent: Color = _get_category_color(ptag)
	wrap.add_theme_stylebox_override("panel", _box(Color("#0c091a"), accent.darkened(0.25), 1, 1, 1))

	var path: String = _get_photo_display_path(entry) if prefer_edited else String(entry.get("raw_path", entry.get("path", "")))
	var tex: Texture2D = _load_photo_texture(path)
	if tex != null:
		var inner_sz := Vector2(maxf(4.0, sz.x - 2.0), maxf(4.0, sz.y - 2.0))
		wrap.add_child(_icon_rect(tex, inner_sz))
	else:
		var sw := Control.new()
		sw.custom_minimum_size = Vector2(maxf(4.0, sz.x - 2.0), maxf(4.0, sz.y - 2.0))
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg := ColorRect.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.color = Color("#18102e").lerp(accent, 0.22)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.add_child(bg)
		var bar := ColorRect.new()
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = -3.0
		bar.color = accent
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.add_child(bar)
		var tag_l := _lbl(_get_category_short(ptag).substr(0, 4), 5, COL_TEXT)
		tag_l.set_anchors_preset(Control.PRESET_FULL_RECT)
		tag_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.add_child(tag_l)
		wrap.add_child(sw)
	return wrap


func _build_fallback_skyline(parent: Control) -> void:
	pv_sky = ColorRect.new()
	pv_sky.size = Vector2(178, 86)
	parent.add_child(pv_sky)

	pv_moon = Panel.new()
	pv_moon.position = Vector2(124, 12)
	pv_moon.size = Vector2(24, 24)
	pv_moon_style = StyleBoxFlat.new()
	pv_moon_style.set_corner_radius_all(12)
	pv_moon.add_theme_stylebox_override("panel", pv_moon_style)
	parent.add_child(pv_moon)

	for rect_def: Array in [
		[Rect2(8, 44, 24, 42), Color("#130d24")],
		[Rect2(40, 30, 22, 56), Color("#19102e")],
		[Rect2(76, 18, 22, 68), Color("#110b21")],
		[Rect2(110, 48, 28, 38), Color("#160f2b")],
		[Rect2(146, 38, 24, 48), Color("#130d24")],
	]:
		var r := ColorRect.new()
		r.position = (rect_def[0] as Rect2).position
		r.size = (rect_def[0] as Rect2).size
		r.color = rect_def[1] as Color
		parent.add_child(r)

	pv_neon_a = ColorRect.new()
	pv_neon_a.position = Vector2(80, 32)
	pv_neon_a.size = Vector2(14, 5)
	parent.add_child(pv_neon_a)

	pv_neon_b = ColorRect.new()
	pv_neon_b.position = Vector2(12, 56)
	pv_neon_b.size = Vector2(16, 4)
	parent.add_child(pv_neon_b)

	pv_water = ColorRect.new()
	pv_water.position = Vector2(0, 86)
	pv_water.size = Vector2(178, 28)
	parent.add_child(pv_water)


# ---------------------------------------------------------------------------
# APP 2: NEONLAB — Live Shader Photo Editing Studio
# ---------------------------------------------------------------------------

func _build_mood_hint(entry: Dictionary) -> String:
	var ideal: Dictionary = Dictionary(entry.get("ideal_grade", {"exp": 0.50, "con": 0.50, "sat": 0.50, "warm": 0.50}))
	var hints: PackedStringArray = PackedStringArray()
	var exp_i: float = float(ideal.get("exp", 0.50))
	var con_i: float = float(ideal.get("con", 0.50))
	var sat_i: float = float(ideal.get("sat", 0.50))
	var warm_i: float = float(ideal.get("warm", 0.50))
	if exp_i > 0.54:
		hints.append("Brighten")
	elif exp_i < 0.46:
		hints.append("Darken")
	if con_i > 0.54:
		hints.append("Add contrast")
	elif con_i < 0.46:
		hints.append("Soften contrast")
	if sat_i > 0.54:
		hints.append("Boost color")
	elif sat_i < 0.46:
		hints.append("Mute color")
	if warm_i > 0.54:
		hints.append("Warm up")
	elif warm_i < 0.46:
		hints.append("Cool down")
	if hints.is_empty():
		return "Neutral balance — gentle tweaks!"
	return "Hint: " + " • ".join(hints)


func _open_photo_editor() -> void:
	nl_preview_rect = null
	nl_preview_mat = null
	nl_telemetry_lbl = null
	nl_clip_lbl = null
	nl_is_over_edited = false
	pv_sky = null
	pv_moon = null
	pv_moon_style = null
	pv_neon_a = null
	pv_neon_b = null
	pv_water = null

	_open_app("NEONLAB // PHOTO EDITING STUDIO", "NEONLAB")
	app_body.add_theme_constant_override("separation", 4)

	if GameState.photo_album.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty_card.add_theme_stylebox_override("panel", _box(Color("#120b26"), COL_VIOLET, 1, 14, 18))
		var ev := VBoxContainer.new()
		ev.alignment = BoxContainer.ALIGNMENT_CENTER
		ev.add_theme_constant_override("separation", 10)
		var msg := _lbl("No photos yet!\nClose PC and press [C] to shoot Mochi, your room, or the skyline!", 9, COL_SAKURA)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ev.add_child(msg)
		var port_btn := Button.new()
		port_btn.text = "Open Portfolio & Gigs"
		port_btn.custom_minimum_size = Vector2(150, 24)
		port_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		port_btn.add_theme_font_size_override("font_size", 8)
		_style_btn(port_btn, COL_CARD, COL_CYAN, COL_CYAN, 1)
		port_btn.pressed.connect(func() -> void:
			gallery_tab = 2
			_open_gallery()
		)
		ev.add_child(port_btn)
		empty_card.add_child(ev)
		app_body.add_child(empty_card)
		return

	# Ensure valid selected_photo_id (default newest shot)
	var active_entry: Dictionary = GameState.get_photo_by_id(selected_photo_id)
	if active_entry.is_empty():
		active_entry = GameState.photo_album[GameState.photo_album.size() - 1]
		selected_photo_id = String(active_entry.get("id", ""))

	# Row 1: Compact horizontal scrollable Photo Selector Strip
	var strip_scroll := ScrollContainer.new()
	strip_scroll.custom_minimum_size = Vector2(0, 38)
	strip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app_body.add_child(strip_scroll)

	var strip_row := HBoxContainer.new()
	strip_row.add_theme_constant_override("separation", 4)
	strip_scroll.add_child(strip_row)

	for i: int in range(GameState.photo_album.size() - 1, -1, -1):
		var p: Dictionary = GameState.photo_album[i]
		var pid: String = String(p.get("id", ""))
		var is_sel: bool = (pid == selected_photo_id)
		var is_ed: bool = bool(p.get("is_edited", false))
		var eff_sc: int = GameState.get_photo_effective_score(p)
		var ptag: String = String(p.get("primary_tag", "street"))
		var pbtn := Button.new()
		pbtn.custom_minimum_size = Vector2(82, 30)
		pbtn.tooltip_text = "%s (%d)" % [String(p.get("subject_label", pid)), eff_sc]
		_style_btn(
			pbtn,
			Color("#3a225e") if is_sel else COL_CARD,
			COL_GOLD if is_sel else COL_VIOLET,
			COL_TEXT,
			2 if is_sel else 1
		)
		var ph := HBoxContainer.new()
		ph.position = Vector2(3, 3)
		ph.size = Vector2(76, 24)
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ph.add_theme_constant_override("separation", 3)
		ph.add_child(_make_photo_thumb(p, Vector2(26, 20), true))

		var pv_info := VBoxContainer.new()
		pv_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pv_info.add_theme_constant_override("separation", 0)
		pv_info.add_child(_lbl("%d %s" % [eff_sc, _get_category_short(ptag).substr(0, 4)], 6, COL_GOLD if is_sel else COL_TEXT))
		pv_info.add_child(_lbl("•ED" if is_ed else "RAW", 5, COL_MINT if is_ed else COL_MUTED))
		ph.add_child(pv_info)
		pbtn.add_child(ph)

		var target_id: String = pid
		pbtn.pressed.connect(func() -> void:
			selected_photo_id = target_id
			_open_photo_editor()
		)
		strip_row.add_child(pbtn)

	# Row 2: Main Split Row (Left: 178x114 Live Shader Preview, Right: Info + 4 Sliders)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	app_body.add_child(row)

	var pframe := PanelContainer.new()
	pframe.custom_minimum_size = Vector2(184, 120)
	pframe.add_theme_stylebox_override("panel", _box(Color("#0c091a"), COL_CYAN, 2, 1, 1))
	row.add_child(pframe)

	var raw_path: String = String(active_entry.get("raw_path", active_entry.get("path", "")))
	var raw_tex: Texture2D = _load_photo_texture(raw_path)
	if raw_tex != null:
		nl_preview_rect = TextureRect.new()
		nl_preview_rect.texture = raw_tex
		nl_preview_rect.custom_minimum_size = Vector2(178, 114)
		nl_preview_rect.size = Vector2(178, 114)
		nl_preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		nl_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		nl_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		nl_preview_mat = ShaderMaterial.new()
		nl_preview_mat.shader = PHOTO_GRADE_SHADER
		nl_preview_rect.material = nl_preview_mat
		pframe.add_child(nl_preview_rect)
	else:
		var pv := Control.new()
		pv.custom_minimum_size = Vector2(178, 114)
		pv.clip_contents = true
		pframe.add_child(pv)
		_build_fallback_skyline(pv)

	# Right Column: Subject + Tag + Editing Lv + 4 Sliders
	var sv := VBoxContainer.new()
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_theme_constant_override("separation", 3)
	row.add_child(sv)

	var active_tag: String = String(active_entry.get("primary_tag", "street"))
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 4)
	var subj_name: String = String(active_entry.get("subject_label", "Photo"))
	if subj_name.length() > 14:
		subj_name = subj_name.substr(0, 13) + "…"
	var subj_l := _lbl(subj_name, 8, COL_GOLD)
	subj_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subj_l.clip_text = true
	hdr.add_child(subj_l)

	var tag_pill := PanelContainer.new()
	tag_pill.add_theme_stylebox_override("panel", _box(Color("#19102e"), _get_category_color(active_tag), 1, 4, 1))
	tag_pill.add_child(_lbl(_get_category_short(active_tag), 6, _get_category_color(active_tag)))
	hdr.add_child(tag_pill)
	sv.add_child(hdr)

	sv.add_child(_lbl("Editing Lv.%d  •  Raw %d (%s)" % [
		GameState.get_editing_skill_level(),
		int(active_entry.get("raw_score", active_entry.get("score", 0))),
		GameState.get_photo_grade(int(active_entry.get("raw_score", active_entry.get("score", 0)))),
	], 6, COL_CYAN))

	var hint_lbl := _lbl(_build_mood_hint(active_entry), 6, COL_GOLD)
	hint_lbl.clip_text = true
	sv.add_child(hint_lbl)

	var saved_p: Dictionary = Dictionary(active_entry.get("edit_params", {"exp": 0.50, "con": 0.50, "sat": 0.50, "warm": 0.50}))
	var exp_pair: Array = _make_compact_slider(sv, "Exposure", float(saved_p.get("exp", 0.50)))
	sl_exp = exp_pair[0] as HSlider
	sl_exp_val = exp_pair[1] as Label
	var con_pair: Array = _make_compact_slider(sv, "Contrast", float(saved_p.get("con", 0.50)))
	sl_con = con_pair[0] as HSlider
	sl_con_val = con_pair[1] as Label
	var sat_pair: Array = _make_compact_slider(sv, "Saturation", float(saved_p.get("sat", 0.50)))
	sl_sat = sat_pair[0] as HSlider
	sl_sat_val = sat_pair[1] as Label
	var warm_pair: Array = _make_compact_slider(sv, "Warmth", float(saved_p.get("warm", 0.50)))
	sl_warm = warm_pair[0] as HSlider
	sl_warm_val = warm_pair[1] as Label

	# Row 3: Live Telemetry Strip + Clipping Risk Badge
	var tele_box := PanelContainer.new()
	tele_box.add_theme_stylebox_override("panel", _box(Color("#120b24"), COL_VIOLET, 1, 8, 3))
	var tele_row := HBoxContainer.new()
	tele_row.add_theme_constant_override("separation", 6)
	nl_telemetry_lbl = _lbl("Raw 0 (F) → Est. 0 (F)  [+0]", 8, COL_MINT)
	nl_telemetry_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl_telemetry_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tele_row.add_child(nl_telemetry_lbl)
	nl_clip_lbl = _lbl("⚠ High clipping risk", 6, COL_GOLD)
	nl_clip_lbl.visible = false
	tele_row.add_child(nl_clip_lbl)
	tele_box.add_child(tele_row)
	app_body.add_child(tele_box)

	# Row 4: Action Row
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	app_body.add_child(action_row)

	var rst := Button.new()
	rst.text = "RESET"
	rst.custom_minimum_size = Vector2(56, 23)
	rst.add_theme_font_size_override("font_size", 7)
	_style_btn(rst, COL_CARD, COL_VIOLET, COL_TEXT, 1)
	rst.pressed.connect(func() -> void:
		sl_exp.value = 0.50
		sl_con.value = 0.50
		sl_sat.value = 0.50
		sl_warm.value = 0.50
	)
	action_row.add_child(rst)

	var port_go := Button.new()
	port_go.text = "OPEN IN PORTFOLIO"
	port_go.custom_minimum_size = Vector2(118, 23)
	port_go.add_theme_font_size_override("font_size", 7)
	_style_btn(port_go, Color("#241c4a"), COL_CYAN, COL_CYAN, 1)
	port_go.pressed.connect(func() -> void:
		selected_portfolio_cat = active_tag
		portfolio_picker_open = false
		gallery_tab = 1
		_open_gallery()
	)
	action_row.add_child(port_go)

	var save_btn := Button.new()
	save_btn.text = "SAVE EDIT (-8 EN, 20m)"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.custom_minimum_size = Vector2(0, 23)
	save_btn.add_theme_font_size_override("font_size", 7)
	_style_btn(save_btn, COL_PINK, COL_CYAN, COL_DESK, 1)
	var save_pid: String = selected_photo_id
	var save_raw_path: String = raw_path
	save_btn.pressed.connect(func() -> void:
		var params: Dictionary = {
			"exp": sl_exp.value,
			"con": sl_con.value,
			"sat": sl_sat.value,
			"warm": sl_warm.value,
		}
		var eval_preview: Dictionary = GameState.evaluate_photo_edit(save_pid, params)
		var art: float = _compute_artifact_amt(params, bool(eval_preview.get("over_edited", false)))
		var edited_path: String = _save_graded_image_copy(save_raw_path, save_pid, params, art)
		_syncing_photo_edit = true
		var res: Dictionary = GameState.apply_photo_edit(save_pid, params, edited_path)
		_syncing_photo_edit = false
		if bool(res.get("ok", false)):
			if not edited_path.is_empty():
				_load_photo_texture(edited_path, true)
			_open_photo_editor()
			_refresh_widgets()
		else:
			EventBus.toast_requested.emit(String(res.get("reason", "Cannot save edit.")), COL_PINK)
	)
	action_row.add_child(save_btn)

	_update_photo_preview()


func _make_compact_slider(parent: VBoxContainer, txt: String, v: float) -> Array:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var name_l := _lbl(txt, 7, COL_SAKURA)
	name_l.custom_minimum_size = Vector2(54, 0)
	h.add_child(name_l)

	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.02
	sl.value = clampf(v, 0.0, 1.0)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(0, 16)
	sl.value_changed.connect(func(_nv: float) -> void: _update_photo_preview())
	h.add_child(sl)

	var val_l := _lbl("%d" % int(round(sl.value * 100.0)), 6, COL_MUTED)
	val_l.custom_minimum_size = Vector2(20, 0)
	val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(val_l)

	parent.add_child(h)
	return [sl, val_l]


func _update_photo_preview() -> void:
	if sl_exp == null or sl_con == null or sl_sat == null or sl_warm == null:
		return
	var e: float = sl_exp.value
	var c: float = sl_con.value
	var s: float = sl_sat.value
	var w: float = sl_warm.value
	if sl_exp_val != null:
		sl_exp_val.text = "%d" % int(round(e * 100.0))
	if sl_con_val != null:
		sl_con_val.text = "%d" % int(round(c * 100.0))
	if sl_sat_val != null:
		sl_sat_val.text = "%d" % int(round(s * 100.0))
	if sl_warm_val != null:
		sl_warm_val.text = "%d" % int(round(w * 100.0))

	var params: Dictionary = {"exp": e, "con": c, "sat": s, "warm": w}
	if nl_clip_lbl != null:
		var near_clip: bool = (e > 0.82 or e < 0.18 or c > 0.82 or c < 0.18 or s > 0.82 or s < 0.18 or w > 0.82 or w < 0.18)
		nl_clip_lbl.visible = near_clip
	var eval_res: Dictionary = GameState.evaluate_photo_edit(selected_photo_id, params)
	nl_is_over_edited = bool(eval_res.get("over_edited", false))
	var art: float = _compute_artifact_amt(params, nl_is_over_edited)

	if nl_preview_mat != null:
		nl_preview_mat.set_shader_parameter("exposure", e)
		nl_preview_mat.set_shader_parameter("contrast", c)
		nl_preview_mat.set_shader_parameter("saturation", s)
		nl_preview_mat.set_shader_parameter("warmth", w)
		nl_preview_mat.set_shader_parameter("artifact_amt", art)
	elif pv_sky != null:
		var hue: float = lerpf(0.72, 0.93, w)
		var sky_col: Color = Color.from_hsv(hue, s * 0.72, clampf(0.16 + e * 0.68, 0.1, 0.96))
		if art > 0.01:
			sky_col = Color(
				floorf(sky_col.r * 5.0) / 5.0,
				floorf(sky_col.g * 5.0) / 5.0,
				floorf(sky_col.b * 5.0) / 5.0
			)
		pv_sky.color = sky_col
		if pv_moon_style != null:
			pv_moon_style.bg_color = Color.from_hsv(lerpf(0.90, 0.11, w), s * 0.42, clampf(0.72 + e * 0.28, 0.5, 1.0))
		if pv_neon_a != null:
			pv_neon_a.color = Color.from_hsv(0.92, s, clampf(0.50 + c * 0.50, 0.25, 1.0))
		if pv_neon_b != null:
			pv_neon_b.color = Color.from_hsv(0.52, s, clampf(0.50 + c * 0.50, 0.25, 1.0))
		if pv_water != null:
			pv_water.color = pv_sky.color.darkened(0.45)

	if nl_telemetry_lbl != null:
		var entry: Dictionary = GameState.get_photo_by_id(selected_photo_id)
		var raw_sc: int = int(entry.get("raw_score", entry.get("score", 0)))
		var raw_g: String = GameState.get_photo_grade(raw_sc)
		var new_sc: int = int(eval_res.get("new_score", raw_sc))
		var new_g: String = String(eval_res.get("new_grade", raw_g))
		var delta_v: int = int(eval_res.get("delta", 0))
		if nl_is_over_edited:
			nl_telemetry_lbl.text = "OVER-EDITED! (%d)  •  Deep-fried!" % delta_v
			nl_telemetry_lbl.add_theme_color_override("font_color", Color("#ff2e63"))
		else:
			var sign_s: String = "+" if delta_v >= 0 else ""
			nl_telemetry_lbl.text = "Raw %d (%s) → Est. %d (%s)  [%s%d]" % [raw_sc, raw_g, new_sc, new_g, sign_s, delta_v]
			if delta_v > 0:
				nl_telemetry_lbl.add_theme_color_override("font_color", COL_MINT)
			elif delta_v == 0:
				nl_telemetry_lbl.add_theme_color_override("font_color", COL_GOLD)
			else:
				nl_telemetry_lbl.add_theme_color_override("font_color", COL_PINK)


# ---------------------------------------------------------------------------
# APP 3: BROWSER — https://neon-market.ist (Bags / Snacks / Cameras / Furniture / Homes!)
# ---------------------------------------------------------------------------

func _open_shop() -> void:
	_open_app("BROWSER // neon-market.ist", "BROWSER")
	# Fake URL bar
	var url_paths: Array[String] = ["shop/bags", "shop/snacks", "shop/cameras", "shop/furniture", "real-estate/homes"]
	var url_suffix: String = url_paths[clampi(shop_tab, 0, url_paths.size() - 1)]
	var url_bar := PanelContainer.new()
	url_bar.add_theme_stylebox_override("panel", _box(Color("#120d26"), COL_CYAN, 1, 6, 3))
	url_bar.add_child(_lbl("←  →  ↻    https://neon-market.ist/%s" % url_suffix, 7, COL_CYAN))
	app_body.add_child(url_bar)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	app_body.add_child(tabs)
	var tab_names: Array[String] = ["Bags", "Snacks", "Cameras", "Furniture", "Homes"]
	for i: int in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 7)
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
					GameState.add_money(-price)
					EventBus.toast_requested.emit("Delivered %s to Bag!" % String(def["name"]), COL_CYAN)
			)
			app_body.add_child(b)
	elif shop_tab == 2:
		for cid: String in GameState.CAMERA_CATALOG.keys():
			var cam := load(String(GameState.CAMERA_CATALOG[cid])) as CameraRes
			if cam == null:
				continue
			var owned: bool = GameState.owned_cameras.has(cid)
			var eq: bool = (GameState.equipped_camera_id == cid)
			var status_txt: String = "EQUIPPED" if eq else ("OWNED" if owned else "$%d" % cam.price)
			var cb := Button.new()
			cb.text = "%s — %s\nMaxRaw %d  •  Zoom %.1fx  •  Sway %.0f  •  Payout %.2fx" % [
				cam.display_name, status_txt, cam.max_raw_score, cam.max_zoom, cam.sway_amplitude, cam.payout_multiplier
			]
			cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			cb.custom_minimum_size = Vector2(0, 36)
			cb.add_theme_font_size_override("font_size", 7)
			_style_btn(cb, COL_CARD, COL_MINT if eq else COL_CYAN, COL_MINT if eq else COL_TEXT, 1)
			var tid: String = cid
			cb.pressed.connect(func() -> void:
				GameState.buy_or_equip_camera(tid)
				_open_shop()
			)
			app_body.add_child(cb)
	elif shop_tab == 3:
		var note := _lbl("Bought items go to Storage — press [B] then [T] in your room to place!", 6, COL_SAKURA)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		app_body.add_child(note)

		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.custom_minimum_size = Vector2(0, 152)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		app_body.add_child(scroll)

		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 4)
		scroll.add_child(list)

		for item: Dictionary in GameState.FURNITURE_SHOP_CATALOG:
			var fid: String = String(item.get("id", ""))
			var fname: String = String(item.get("name", fid))
			var price: int = int(item.get("price", 0))
			var fp: Array = item.get("fp", [1, 1]) as Array
			var fp_w: int = int(fp[0]) if fp.size() >= 1 else 1
			var fp_h: int = int(fp[1]) if fp.size() >= 2 else 1
			var desc: String = String(item.get("desc", ""))
			var owned: bool = GameState.owned_furniture_ids.has(fid)

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", _box(COL_CARD, COL_MINT if owned else COL_VIOLET, 1, 6, 4))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 1)
			info.add_child(_lbl("%s  (%dx%d)" % [fname, fp_w, fp_h], 7, COL_GOLD if not owned else COL_MINT))
			var dl := _lbl(desc, 6, COL_MUTED)
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(dl)
			row.add_child(info)

			var fb := Button.new()
			fb.custom_minimum_size = Vector2(74, 24)
			fb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			fb.add_theme_font_size_override("font_size", 7)
			if owned:
				fb.text = "OWNED ✓"
				fb.disabled = true
				_style_btn(fb, Color("#17332a"), COL_MINT, COL_MINT, 1)
			else:
				fb.text = "BUY ($%d)" % price
				_style_btn(fb, Color("#3a245e"), COL_GOLD, COL_GOLD, 1)
				var buy_fid: String = fid
				fb.pressed.connect(func() -> void:
					GameState.buy_furniture(buy_fid)
				)
			row.add_child(fb)
			card.add_child(row)
			list.add_child(card)
	else:
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.custom_minimum_size = Vector2(0, 168)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		app_body.add_child(scroll)

		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 5)
		scroll.add_child(list)

		for apt: Dictionary in GameState.APARTMENT_CATALOG:
			var aid: String = String(apt.get("id", ""))
			var aname: String = String(apt.get("name", aid))
			var price: int = int(apt.get("price", 0))
			var cols: int = int(apt.get("map_cols", 22))
			var rows: int = int(apt.get("map_rows", 12))
			var en_bonus: int = int(apt.get("max_energy_bonus", 0))
			var desc: String = String(apt.get("desc", ""))
			var is_active: bool = (GameState.current_apartment_id == aid)
			var is_owned: bool = GameState.owned_apartments.has(aid)

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", _box(COL_CARD, COL_MINT if is_active else (COL_CYAN if is_owned else COL_GOLD), 1, 6, 5))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 1)
			info.add_child(_lbl(aname, 8, COL_MINT if is_active else COL_GOLD))
			var perk_s: String = ("+%d Max EN" % en_bonus) if en_bonus > 0 else "Base Max EN"
			info.add_child(_lbl("%dx%d tiles  •  %s" % [cols, rows, perk_s], 6, COL_CYAN))
			var dl := _lbl(desc, 6, COL_TEXT)
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(dl)
			row.add_child(info)

			var ab := Button.new()
			ab.custom_minimum_size = Vector2(82, 26)
			ab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ab.add_theme_font_size_override("font_size", 7)
			if is_active:
				ab.text = "ACTIVE ✓"
				ab.disabled = true
				_style_btn(ab, Color("#17332a"), COL_MINT, COL_MINT, 1)
			elif is_owned:
				ab.text = "MOVE IN"
				_style_btn(ab, Color("#1d324d"), COL_CYAN, COL_CYAN, 1)
				var move_aid: String = aid
				ab.pressed.connect(func() -> void:
					GameState.buy_or_switch_apartment(move_aid)
				)
			else:
				ab.text = "BUY ($%d)" % price
				_style_btn(ab, Color("#3f2a66"), COL_GOLD, COL_GOLD, 1)
				var buy_aid: String = aid
				ab.pressed.connect(func() -> void:
					GameState.buy_or_switch_apartment(buy_aid)
				)
			row.add_child(ab)
			card.add_child(row)
			list.add_child(card)


# ---------------------------------------------------------------------------
# APPS 4-8: GALLERY, NOTES, CONTACTS, LO-FI, RECYCLE
# ---------------------------------------------------------------------------

func _open_gallery() -> void:
	_open_app("PORTFOLIO & GIGS STUDIO (%d)" % GameState.photo_album.size(), "PORTFOLIO")
	app_body.add_theme_constant_override("separation", 4)

	# Top 3-tab bar: [ALBUM] | [PORTFOLIO] | [PITCH & GIGS]
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	app_body.add_child(tabs)
	var tab_labels: Array[String] = ["ALBUM", "PORTFOLIO", "PITCH & GIGS (%d)" % GameState.active_photo_gigs.size()]
	for i: int in range(3):
		var tb := Button.new()
		tb.text = tab_labels[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 21)
		tb.add_theme_font_size_override("font_size", 7)
		var is_act: bool = (i == gallery_tab)
		_style_btn(tb, COL_PINK if is_act else COL_CARD, COL_GOLD if is_act else COL_VIOLET, COL_DESK if is_act else COL_TEXT, 1)
		var ti: int = i
		tb.pressed.connect(func() -> void:
			gallery_tab = ti
			portfolio_picker_open = false
			delivering_gig_id = ""
			pitching_gig_id = ""
			_open_gallery()
		)
		tabs.add_child(tb)

	if gallery_tab == 0:
		_build_gallery_album_tab()
	elif gallery_tab == 1:
		_build_gallery_portfolio_tab()
	else:
		_build_gallery_gigs_tab()


func _build_gallery_album_tab() -> void:
	if GameState.photo_album.is_empty():
		var empty_c := PanelContainer.new()
		empty_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty_c.custom_minimum_size = Vector2(0, 196)
		empty_c.add_theme_stylebox_override("panel", _box(Color("#120b26"), COL_VIOLET, 1, 12, 16))
		var msg := _lbl("No shots saved yet.\nClose PC and press [C] to shoot Mochi, your room, or the skyline!", 8, COL_MUTED)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_c.add_child(msg)
		app_body.add_child(empty_c)
		return

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 196)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app_body.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)

	for i: int in range(GameState.photo_album.size() - 1, -1, -1):
		var p: Dictionary = GameState.photo_album[i]
		var pid: String = String(p.get("id", ""))
		var ptag: String = String(p.get("primary_tag", "street"))
		var tag_col: Color = _get_category_color(ptag)
		var verified: bool = GameState.is_photo_tag_verified(p, ptag)
		var is_ed: bool = bool(p.get("is_edited", false))
		var raw_sc: int = int(p.get("raw_score", p.get("score", 0)))
		var eff_sc: int = GameState.get_photo_effective_score(p)
		var grade: String = GameState.get_photo_grade(eff_sc)
		var p_list: Array = GameState.portfolios.get(ptag, []) as Array
		var is_pinned: bool = p_list.has(pid)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _box(COL_CARD, COL_MINT if is_pinned else COL_VIOLET, 1, 5, 4))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)

		h.add_child(_make_photo_thumb(p, Vector2(46, 32), true))

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		var subj: String = String(p.get("subject_label", "Photo"))
		if subj.length() > 16:
			subj = subj.substr(0, 15) + "…"
		var ed_badge: String = "  •ED" if is_ed else ""
		info.add_child(_lbl("%s  (D%d)%s" % [subj, int(p.get("day", 1)), ed_badge], 7, COL_GOLD if is_ed else COL_TEXT))
		var score_txt: String = ("%d→%d (%s)" % [raw_sc, eff_sc, grade]) if is_ed else ("Raw %d (%s)" % [raw_sc, grade])
		var ver_txt: String = "✓" if verified else "⚠ Off-Genre"
		info.add_child(_lbl("%s  •  %s" % [score_txt, ver_txt], 6, COL_MINT if verified else COL_GOLD))
		h.add_child(info)

		var ctrls := HBoxContainer.new()
		ctrls.add_theme_constant_override("separation", 3)
		ctrls.size_flags_vertical = Control.SIZE_SHRINK_CENTER

		var tag_btn := Button.new()
		tag_btn.text = "%s %s" % [_get_category_short(ptag), "✓" if verified else "⚠"]
		tag_btn.tooltip_text = "Click to cycle category tag"
		tag_btn.custom_minimum_size = Vector2(56, 22)
		tag_btn.add_theme_font_size_override("font_size", 6)
		_style_btn(tag_btn, Color("#1a1030"), tag_col, tag_col, 1)
		var tid: String = pid
		tag_btn.pressed.connect(func() -> void:
			_cycle_photo_tag(tid)
		)
		ctrls.add_child(tag_btn)

		var edit_btn := Button.new()
		edit_btn.text = "Edit"
		edit_btn.custom_minimum_size = Vector2(34, 22)
		edit_btn.add_theme_font_size_override("font_size", 6)
		_style_btn(edit_btn, Color("#2a1c4f"), COL_CYAN, COL_CYAN, 1)
		edit_btn.pressed.connect(func() -> void:
			selected_photo_id = tid
			_open_photo_editor()
		)
		ctrls.add_child(edit_btn)

		var pin_btn := Button.new()
		pin_btn.text = "Pinned" if is_pinned else "Pin"
		pin_btn.custom_minimum_size = Vector2(40, 22)
		pin_btn.add_theme_font_size_override("font_size", 6)
		_style_btn(pin_btn, Color("#1d3b32") if is_pinned else COL_CARD, COL_MINT if is_pinned else COL_PINK, COL_MINT if is_pinned else COL_TEXT, 1)
		var pcat: String = ptag
		pin_btn.pressed.connect(func() -> void:
			var r: Dictionary = GameState.toggle_photo_in_portfolio(pcat, tid)
			if not bool(r.get("ok", false)):
				EventBus.toast_requested.emit(String(r.get("message", "Could not pin photo.")), COL_PINK)
			else:
				EventBus.toast_requested.emit(String(r.get("message", "Updated portfolio.")), COL_MINT if bool(r.get("added", false)) else COL_CYAN)
		)
		ctrls.add_child(pin_btn)

		h.add_child(ctrls)
		card.add_child(h)
		list.add_child(card)


func _build_gallery_portfolio_tab() -> void:
	# 6 Category Selector Buttons
	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 3)
	app_body.add_child(cat_row)

	for cat: Dictionary in GameState.PHOTO_CATEGORIES:
		var cid: String = String(cat["id"])
		var cshort: String = String(cat["short"])
		var ccol: Color = Color(String(cat["color"]))
		var sum: Dictionary = GameState.get_portfolio_summary(cid)
		var is_sel: bool = (cid == selected_portfolio_cat)
		var cb := Button.new()
		cb.text = "%s\n%d (%s)" % [cshort, int(sum["score"]), String(sum["rank"])]
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0, 28)
		cb.add_theme_font_size_override("font_size", 6)
		_style_btn(cb, Color("#352059") if is_sel else COL_CARD, ccol if is_sel else COL_VIOLET, ccol if is_sel else COL_TEXT, 2 if is_sel else 1)
		var target_c: String = cid
		cb.pressed.connect(func() -> void:
			selected_portfolio_cat = target_c
			portfolio_picker_open = false
			_open_gallery()
		)
		cat_row.add_child(cb)

	var active_sum: Dictionary = GameState.get_portfolio_summary(selected_portfolio_cat)
	var active_col: Color = _get_category_color(selected_portfolio_cat)
	var hdr_box := PanelContainer.new()
	hdr_box.add_theme_stylebox_override("panel", _box(Color("#120b24"), active_col, 1, 6, 3))
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 6)
	var hl := _lbl("%s:  Score %d/100  •  Rank %s  •  Verified %d/4  •  Unique %d" % [
		_get_category_short(selected_portfolio_cat),
		int(active_sum["score"]),
		String(active_sum["rank"]),
		int(active_sum["verified_count"]),
		int(active_sum["unique_subjects"]),
	], 7, active_col)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(hl)
	if portfolio_picker_open:
		var cancel_b := Button.new()
		cancel_b.text = "Cancel"
		cancel_b.custom_minimum_size = Vector2(46, 18)
		cancel_b.add_theme_font_size_override("font_size", 6)
		_style_btn(cancel_b, COL_CARD, COL_PINK, COL_PINK, 1)
		cancel_b.pressed.connect(func() -> void:
			portfolio_picker_open = false
			_open_gallery()
		)
		hh.add_child(cancel_b)
	hdr_box.add_child(hh)
	app_body.add_child(hdr_box)

	var legend_l := _lbl("Verified 100% • Off-genre 35% • Dup 0.85x • Div +5", 6, COL_MUTED)
	legend_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	app_body.add_child(legend_l)

	var photo_ids: Array = active_sum.get("photo_ids", []) as Array

	if portfolio_picker_open:
		var pscroll := ScrollContainer.new()
		pscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pscroll.custom_minimum_size = Vector2(0, 134)
		pscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		app_body.add_child(pscroll)

		var plist := VBoxContainer.new()
		plist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		plist.add_theme_constant_override("separation", 3)
		pscroll.add_child(plist)

		var any_avail: bool = false
		for i: int in range(GameState.photo_album.size() - 1, -1, -1):
			var p: Dictionary = GameState.photo_album[i]
			var pid: String = String(p.get("id", ""))
			if photo_ids.has(pid):
				continue
			any_avail = true
			var eff_sc: int = GameState.get_photo_effective_score(p)
			var ver: bool = GameState.is_photo_tag_verified(p, selected_portfolio_cat)
			var row_c := PanelContainer.new()
			row_c.add_theme_stylebox_override("panel", _box(COL_CARD, COL_MINT if ver else COL_VIOLET, 1, 5, 3))
			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 6)
			rh.add_child(_make_photo_thumb(p, Vector2(36, 24), true))
			var rl := _lbl("%s  •  %d (%s)  •  %s" % [
				String(p.get("subject_label", "Photo")),
				eff_sc,
				GameState.get_photo_grade(eff_sc),
				"✓ Verified" if ver else "⚠ Off-Genre (35% wt)",
			], 6, COL_MINT if ver else COL_GOLD)
			rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rh.add_child(rl)
			var add_b := Button.new()
			add_b.text = "+ Add"
			add_b.custom_minimum_size = Vector2(44, 20)
			add_b.add_theme_font_size_override("font_size", 6)
			_style_btn(add_b, Color("#1d3b32"), COL_MINT, COL_MINT, 1)
			var add_pid: String = pid
			var add_cat: String = selected_portfolio_cat
			add_b.pressed.connect(func() -> void:
				_syncing_photo_edit = true
				var r: Dictionary = GameState.toggle_photo_in_portfolio(add_cat, add_pid)
				_syncing_photo_edit = false
				if not bool(r.get("ok", false)):
					EventBus.toast_requested.emit(String(r.get("message", "Portfolio full.")), COL_PINK)
				else:
					portfolio_picker_open = false
					_open_gallery()
					_refresh_widgets()
			)
			rh.add_child(add_b)
			row_c.add_child(rh)
			plist.add_child(row_c)
		if not any_avail:
			plist.add_child(_lbl("No other photos in album! Shoot more with [C].", 7, COL_MUTED))
		return

	# 2x2 Grid of 4 Showcase Slots
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	app_body.add_child(grid)

	for slot_i: int in range(GameState.PORTFOLIO_MAX_SLOTS):
		var slot_card := PanelContainer.new()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot_card.custom_minimum_size = Vector2(198, 60)
		if slot_i < photo_ids.size():
			var pid: String = String(photo_ids[slot_i])
			var p: Dictionary = GameState.get_photo_by_id(pid)
			var eff_sc: int = GameState.get_photo_effective_score(p)
			var ver: bool = GameState.is_photo_tag_verified(p, selected_portfolio_cat)
			slot_card.add_theme_stylebox_override("panel", _box(COL_CARD, COL_MINT if ver else COL_GOLD, 1, 6, 5))
			var sh := HBoxContainer.new()
			sh.add_theme_constant_override("separation", 6)
			sh.add_child(_make_photo_thumb(p, Vector2(58, 42), true))
			var sv := VBoxContainer.new()
			sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sv.alignment = BoxContainer.ALIGNMENT_CENTER
			sv.add_theme_constant_override("separation", 1)
			var sname: String = String(p.get("subject_label", "Photo"))
			if sname.length() > 14:
				sname = sname.substr(0, 13) + "…"
			sv.add_child(_lbl(sname, 7, COL_TEXT))
			sv.add_child(_lbl("Score %d (%s)" % [eff_sc, GameState.get_photo_grade(eff_sc)], 7, COL_GOLD))
			sv.add_child(_lbl("✓ Verified" if ver else "⚠ Off-Genre", 6, COL_MINT if ver else COL_PINK))
			sh.add_child(sv)
			var rem_b := Button.new()
			rem_b.text = "×"
			rem_b.tooltip_text = "Remove from portfolio"
			rem_b.custom_minimum_size = Vector2(20, 20)
			rem_b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			rem_b.add_theme_font_size_override("font_size", 8)
			_style_btn(rem_b, Color("#3d1834"), COL_PINK, COL_TEXT, 1)
			var rem_pid: String = pid
			var rem_cat: String = selected_portfolio_cat
			rem_b.pressed.connect(func() -> void:
				GameState.toggle_photo_in_portfolio(rem_cat, rem_pid)
			)
			sh.add_child(rem_b)
			slot_card.add_child(sh)
		else:
			slot_card.add_theme_stylebox_override("panel", _box(Color("#150e2b"), Color("#4a3673"), 1, 6, 5))
			var add_slot := Button.new()
			add_slot.text = "+ Add Photo"
			add_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			add_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
			add_slot.add_theme_font_size_override("font_size", 8)
			_style_btn(add_slot, Color("#1f153d"), COL_VIOLET, COL_CYAN, 1)
			add_slot.pressed.connect(func() -> void:
				portfolio_picker_open = true
				_open_gallery()
			)
			slot_card.add_child(add_slot)
		grid.add_child(slot_card)


func _build_gallery_gigs_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 196)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	app_body.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)

	var net_mult: float = GameState.get_networking_payout_multiplier()
	var eq_cam: CameraRes = GameState.get_equipped_camera()
	var cam_mult: float = eq_cam.payout_multiplier if eq_cam != null else 1.0

	# ---- ACTIVE CONTRACTS ----
	list.add_child(_lbl("★ ACTIVE CONTRACTS (%d)" % GameState.active_photo_gigs.size(), 7, COL_GOLD))
	if GameState.active_photo_gigs.is_empty():
		list.add_child(_lbl("No active contracts — pitch a client gig below!", 7, COL_MUTED))
	else:
		for gig: Dictionary in GameState.active_photo_gigs:
			var gid: String = String(gig.get("id", ""))
			var req_tag: String = String(gig.get("required_tag", "street"))
			var tag_col: Color = _get_category_color(req_tag)
			var target_sc: int = int(gig.get("target_score", 50))
			var base_pay: int = int(gig.get("base_payout", 150))
			var raw_offered: int = int(gig.get("offered_payout", int(round(float(base_pay) * cam_mult))))
			var offered_pay: int = int(round(float(raw_offered) * net_mult))
			var due_d: int = int(gig.get("deadline_day", GameState.day))

			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _box(Color("#251a46"), COL_MINT, 1, 6, 4))
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 3)

			var top := HBoxContainer.new()
			top.add_theme_constant_override("separation", 4)
			var t_lbl := _lbl(String(gig.get("title", gid)), 8, COL_TEXT)
			t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(t_lbl)
			var pill := PanelContainer.new()
			pill.add_theme_stylebox_override("panel", _box(Color("#160e2b"), tag_col, 1, 4, 0))
			pill.add_child(_lbl(_get_category_short(req_tag), 6, tag_col))
			top.add_child(pill)
			cv.add_child(top)

			var meta_row := HBoxContainer.new()
			meta_row.add_theme_constant_override("separation", 5)
			var ml := _lbl("Target %d  •  Due Day %d  •  $%d" % [target_sc, due_d, offered_pay], 6, COL_SAKURA)
			ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meta_row.add_child(ml)

			var del_b := Button.new()
			del_b.text = "CLOSE" if delivering_gig_id == gid else "DELIVER"
			del_b.custom_minimum_size = Vector2(54, 19)
			del_b.add_theme_font_size_override("font_size", 6)
			_style_btn(del_b, Color("#1d3b32"), COL_MINT, COL_MINT, 1)
			var d_gid: String = gid
			del_b.pressed.connect(func() -> void:
				delivering_gig_id = "" if delivering_gig_id == d_gid else d_gid
				pitching_gig_id = ""
				_open_gallery()
			)
			meta_row.add_child(del_b)

			var can_b := Button.new()
			can_b.text = "CANCEL (-10 Rep)"
			can_b.custom_minimum_size = Vector2(82, 19)
			can_b.add_theme_font_size_override("font_size", 6)
			_style_btn(can_b, Color("#3a1632"), COL_PINK, COL_PINK, 1)
			can_b.pressed.connect(func() -> void:
				delivering_gig_id = ""
				GameState.abandon_photo_gig(d_gid)
			)
			meta_row.add_child(can_b)
			cv.add_child(meta_row)

			# Inline album delivery picker
			if delivering_gig_id == gid:
				var picker_p := PanelContainer.new()
				picker_p.add_theme_stylebox_override("panel", _box(Color("#120b24"), COL_CYAN, 1, 5, 4))
				var pv := VBoxContainer.new()
				pv.add_theme_constant_override("separation", 3)
				pv.add_child(_lbl("Select a verified %s photo (target %d):" % [_get_category_short(req_tag), target_sc], 6, COL_CYAN))
				if GameState.photo_album.is_empty():
					pv.add_child(_lbl("Album empty! Press [C] to shoot a photo.", 6, COL_MUTED))
				else:
					for i: int in range(GameState.photo_album.size() - 1, -1, -1):
						var ph_e: Dictionary = GameState.photo_album[i]
						var pid: String = String(ph_e.get("id", ""))
						var eff_sc: int = GameState.get_photo_effective_score(ph_e)
						var tag_ok: bool = GameState.is_photo_tag_verified(ph_e, req_tag)
						var rh := HBoxContainer.new()
						rh.add_theme_constant_override("separation", 5)
						rh.add_child(_make_photo_thumb(ph_e, Vector2(30, 20), true))
						var sc_col: Color = COL_MINT if (tag_ok and eff_sc >= target_sc) else (COL_GOLD if tag_ok else COL_PINK)
						var rl := _lbl("%s  •  %d/%d  %s" % [
							String(ph_e.get("subject_label", "Photo")),
							eff_sc,
							target_sc,
							"✓" if tag_ok else "⚠ Wrong Tag",
						], 6, sc_col)
						rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						rh.add_child(rl)
						var send_b := Button.new()
						send_b.text = "SEND"
						send_b.disabled = not tag_ok
						send_b.custom_minimum_size = Vector2(40, 18)
						send_b.add_theme_font_size_override("font_size", 6)
						_style_btn(send_b, Color("#1d3b32"), COL_MINT, COL_MINT, 1)
						var s_gid: String = gid
						var s_pid: String = pid
						send_b.pressed.connect(func() -> void:
							_syncing_photo_edit = true
							var res: Dictionary = GameState.deliver_photo_gig(s_gid, s_pid)
							_syncing_photo_edit = false
							if bool(res.get("ok", false)):
								var verdict: String = String(res.get("verdict", ""))
								var pay: int = int(res.get("payout", 0))
								var vcol: Color = COL_MINT if (verdict == "CRISP" or verdict == "PASS") else COL_PINK
								EventBus.toast_requested.emit("Delivered (%s)! +$%d" % [verdict, pay], vcol)
								delivering_gig_id = ""
								_open_gallery()
								_refresh_widgets()
							else:
								EventBus.toast_requested.emit(String(res.get("reason", "Delivery failed.")), COL_PINK)
						)
						rh.add_child(send_b)
						pv.add_child(rh)
				picker_p.add_child(pv)
				cv.add_child(picker_p)

			card.add_child(cv)
			list.add_child(card)

	# ---- AVAILABLE CLIENT GIGS (grouped by Tier) ----
	var avail: Array[Dictionary] = GameState.get_available_photo_gigs()
	list.add_child(_lbl("◆ AVAILABLE CLIENT GIGS (%d)" % avail.size(), 7, COL_CYAN))
	if avail.is_empty():
		list.add_child(_lbl("All gigs accepted or completed! Check back later.", 7, COL_MUTED))
		return

	var last_tier: int = -1
	for gig: Dictionary in avail:
		var tier: int = int(gig.get("tier", 0))
		if tier != last_tier:
			last_tier = tier
			list.add_child(_lbl("── TIER %d ──" % tier, 6, COL_MUTED))

		var gid: String = String(gig.get("id", ""))
		var req_tag: String = String(gig.get("required_tag", "street"))
		var tag_col: Color = _get_category_color(req_tag)
		var req_def: Dictionary = GameState.get_photo_category_def(req_tag)
		var req_short: String = String(req_def.get("short", req_tag.to_upper()))
		var min_p: int = int(gig.get("min_portfolio_score", 20))
		var base_pay: int = int(gig.get("base_payout", 150))
		var gig_offered: int = int(round(float(base_pay) * cam_mult))
		var rej_today: bool = bool(gig.get("rejected_today", false))
		var done_before: bool = bool(gig.get("completed_before", false))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(COL_CARD, COL_VIOLET if not rej_today else Color("#4a2942"), 1, 6, 4))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 3)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var title_l := _lbl("[T%d] %s" % [tier, String(gig.get("title", gid))], 7, COL_TEXT if not rej_today else COL_MUTED)
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title_l)

		if done_before:
			var done_pill := PanelContainer.new()
			done_pill.add_theme_stylebox_override("panel", _box(Color("#153028"), COL_MINT, 1, 3, 0))
			done_pill.add_child(_lbl("DONE ✓", 5, COL_MINT))
			row.add_child(done_pill)

		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", _box(Color("#160e2b"), tag_col, 1, 4, 0))
		pill.add_child(_lbl(req_short, 6, tag_col))
		row.add_child(pill)

		row.add_child(_lbl("Min %d • $%d" % [min_p, gig_offered], 6, COL_GOLD))

		var pbtn := Button.new()
		pbtn.text = "CLOSE" if pitching_gig_id == gid else ("RETRY TMRW" if rej_today else "PITCH")
		pbtn.disabled = rej_today
		pbtn.custom_minimum_size = Vector2(54, 19)
		pbtn.add_theme_font_size_override("font_size", 6)
		_style_btn(pbtn, COL_PINK if pitching_gig_id == gid else Color("#2f1f54"), COL_CYAN, COL_DESK if pitching_gig_id == gid else COL_CYAN, 1)
		var p_gid: String = gid
		var p_req_tag: String = req_tag
		pbtn.pressed.connect(func() -> void:
			if pitching_gig_id == p_gid:
				pitching_gig_id = ""
			else:
				pitching_gig_id = p_gid
				delivering_gig_id = ""
				pitch_selected_cat = p_req_tag
			_open_gallery()
		)
		row.add_child(pbtn)
		cv.add_child(row)

		# Inline 6-Portfolio Picker
		if pitching_gig_id == gid:
			var pick_box := PanelContainer.new()
			pick_box.add_theme_stylebox_override("panel", _box(Color("#120b24"), COL_PINK, 1, 5, 4))
			var pv := VBoxContainer.new()
			pv.add_theme_constant_override("separation", 3)

			var brief_l := _lbl(String(gig.get("brief", "")), 6, COL_SAKURA)
			brief_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pv.add_child(brief_l)

			var cat_strip := HBoxContainer.new()
			cat_strip.add_theme_constant_override("separation", 2)
			for cat: Dictionary in GameState.PHOTO_CATEGORIES:
				var cid: String = String(cat["id"])
				var ccol: Color = Color(String(cat["color"]))
				var is_sel: bool = (cid == pitch_selected_cat)
				var cb := Button.new()
				cb.text = String(cat["short"])
				cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				cb.custom_minimum_size = Vector2(0, 18)
				cb.add_theme_font_size_override("font_size", 5)
				_style_btn(cb, Color("#3a225e") if is_sel else COL_CARD, ccol if is_sel else COL_VIOLET, ccol if is_sel else COL_TEXT, 1)
				var pick_c: String = cid
				cb.pressed.connect(func() -> void:
					pitch_selected_cat = pick_c
					_open_gallery()
				)
				cat_strip.add_child(cb)
			pv.add_child(cat_strip)

			var ev: Dictionary = GameState.evaluate_gig_pitch(gid, pitch_selected_cat)
			var g_match: bool = bool(ev.get("genre_match", false))
			var p_score: int = int(ev.get("portfolio_score", 0))
			var accept_pct: int = int(round(float(ev.get("accept_chance", 0.0)) * 100.0))
			var ev_offered: int = int(ev.get("offered_payout", gig_offered))
			var base_offer: int = int(round(float(ev_offered) * net_mult))
			var max_offer: int = int(round(float(ev_offered) * 1.35 * net_mult))

			if g_match:
				pv.add_child(_lbl("Match: ✓ %s   •   Score: %d / %d   •   Accept: %d%%" % [req_short, p_score, min_p, accept_pct], 6, COL_MINT))
			else:
				pv.add_child(_lbl("Need %s portfolio   •   Accept: 0%%" % req_short, 6, COL_PINK))
			pv.add_child(_lbl("Offered Fee: $%d (up to $%d w/ Crisp bonus)" % [base_offer, max_offer], 6, COL_GOLD))

			var send_row := HBoxContainer.new()
			send_row.add_theme_constant_override("separation", 6)
			var reason_txt: String = ("Need %s portfolio" % req_short) if not g_match else String(ev.get("reason", ""))
			var reason_l := _lbl(reason_txt, 6, COL_MUTED)
			reason_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reason_l.clip_text = true
			send_row.add_child(reason_l)

			var sp_btn := Button.new()
			sp_btn.text = "SEND PITCH (-5 EN)"
			sp_btn.disabled = not bool(ev.get("ok", false))
			sp_btn.custom_minimum_size = Vector2(106, 20)
			sp_btn.add_theme_font_size_override("font_size", 6)
			_style_btn(sp_btn, COL_PINK, COL_GOLD, COL_DESK, 1)
			var sp_gid: String = gid
			var sp_cat: String = pitch_selected_cat
			sp_btn.pressed.connect(func() -> void:
				_syncing_photo_edit = true
				var res: Dictionary = GameState.pitch_photo_gig(sp_gid, sp_cat)
				_syncing_photo_edit = false
				if not bool(res.get("ok", false)):
					EventBus.toast_requested.emit(String(res.get("reason", "Pitch failed.")), COL_PINK)
				else:
					pitching_gig_id = ""
					_open_gallery()
					_refresh_widgets()
			)
			send_row.add_child(sp_btn)
			pv.add_child(send_row)

			pick_box.add_child(pv)
			cv.add_child(pick_box)

		card.add_child(cv)
		list.add_child(card)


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
