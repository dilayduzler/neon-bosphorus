extends CanvasLayer
## Cyberpunk Smartphone Hub UI (640x360) — Neon Bosphorus v3
## Everything is built right into your cyber-phone with RIGHT-EDGE bookmark tabs!
##   - Tabs on RIGHT edge: Bag | Look | Skills | NPCs | Quests | Album | Map
##   - NO separate Phone tab, NO Camera Shop, NO $1M Goal tab
##   - Bag: NO Quick Buy & NO Quick Use — clean 6x4 grid + item detail + Bag Upgrade
##   - Look: ALL FREE clothes, IDLE-only preview (no walk toggle), clickable PICTURE BOXES (no text names!)
## Hotkeys: [I] Bag, [O] Look, [H] Skills/Hub, [N] NPCs, [Q] Quests, [M] Map, [TAB]/[P] Phone, [ESC] Close.

const PaperDollScript: Script = preload("res://src/player/paper_doll.gd")
const HUB_BG: Texture2D = preload("res://assets/ui/bg/hub_bg_sakura_moon.png")
const CRT_SHADER: Shader = preload("res://assets/ui/crt_scanlines.gdshader")
const KAAN_PORTRAIT: Texture2D = preload("res://assets/textures/portrait_kaan.png")
const BARISTA_PORTRAIT: Texture2D = preload("res://assets/textures/portrait_barista.png")
const MOCHI_PORTRAIT: Texture2D = preload("res://assets/ui/icons/portrait_mochi.png")

const QuestRes = preload("res://src/resources/quest_resource.gd")
const QUEST_POOL: Array[String] = [
	"res://data/quests/apartment_skyline_photo.tres",
	"res://data/quests/ferry_cat_photo.tres",
	"res://data/quests/rooftop_skyline_photo.tres",
]

const ICON_PATHS: Dictionary = {
	"bag": "res://assets/ui/icons/tab_bag.png",
	"wardrobe": "res://assets/ui/icons/tab_wardrobe.png",
	"skills": "res://assets/ui/icons/tab_skills.png",
	"npcs": "res://assets/ui/icons/tab_npcs.png",
	"quests": "res://assets/ui/icons/tab_quests.png",
	"album": "res://assets/ui/icons/stat_photo.png",
	"map": "res://assets/ui/icons/tab_map.png",
	"coin": "res://assets/ui/icons/tab_coin.png",
	"heart": "res://assets/ui/icons/tab_heart.png",
	"heart_empty": "res://assets/ui/icons/tab_heart_empty.png",
	"lock": "res://assets/ui/icons/tab_lock.png",
	"stat_code": "res://assets/ui/icons/stat_code.png",
	"stat_photo": "res://assets/ui/icons/stat_photo.png",
	"stat_net": "res://assets/ui/icons/stat_net.png",
	"slot_hat": "res://assets/ui/icons/slot_hat.png",
	"slot_hair": "res://assets/ui/icons/slot_hair.png",
	"slot_top": "res://assets/ui/icons/slot_top.png",
	"slot_bottom": "res://assets/ui/icons/slot_bottom.png",
	"slot_shoes": "res://assets/ui/icons/slot_shoes.png",
	"slot_acc": "res://assets/ui/icons/slot_acc.png",
}

const ITEM_ICON_PATHS: Dictionary = {
	"simit": "res://assets/ui/items/item_simit.png",
	"cay_cup": "res://assets/ui/items/item_cay_cup.png",
	"midnight_ramen": "res://assets/ui/items/item_midnight_ramen.png",
	"film_roll": "res://assets/ui/items/item_film_roll.png",
	"mochi_treat": "res://assets/ui/items/item_mochi_treat.png",
	"usb_drive": "res://assets/ui/items/item_usb_drive.png",
}

const THUMB_DIR: String = "res://assets/ui/wardrobe_thumbs/"

enum HubTab {
	BAG,
	WARDROBE,
	SKILLS,
	NPCS,
	QUESTS,
	ALBUM,
	MAP,
}

const TAB_DEFS: Array[Dictionary] = [
	{"label": "Bag", "icon": "bag", "accent": "#e8a87c"},
	{"label": "Look", "icon": "wardrobe", "accent": "#ff529d"},
	{"label": "Skills", "icon": "skills", "accent": "#45f0ff"},
	{"label": "NPCs", "icon": "npcs", "accent": "#ff7ab8"},
	{"label": "Gigs", "icon": "quests", "accent": "#ffd166"},
	{"label": "Album", "icon": "album", "accent": "#b896ff"},
	{"label": "Map", "icon": "map", "accent": "#5ef2b3"},
]

const WARDROBE_CATS: Array[Dictionary] = [
	{"key": "body", "label": "Body"},
	{"key": "eyes", "label": "Eyes"},
	{"key": "mouth", "label": "Mouth"},
	{"key": "hair", "label": "Hair"},
	{"key": "top", "label": "Top"},
	{"key": "bottom", "label": "Bottom"},
	{"key": "footwear", "label": "Shoes"},
	{"key": "gloves", "label": "Gloves"},
	{"key": "headwear", "label": "Hat"},
	{"key": "accessory_body", "label": "Acc"},
]
const OPTIONAL_SLOTS: Array[String] = ["hair", "top", "bottom", "footwear", "gloves", "headwear", "accessory_body"]

const COL_BG: Color = Color("#0f0b22")
const COL_PANEL: Color = Color("#1a1333")
const COL_CARD: Color = Color("#251b45")
const COL_VIOLET: Color = Color("#4a3370")
const COL_VIOLET_LT: Color = Color("#7e5bb5")
const COL_PINK: Color = Color("#ff4796")
const COL_SAKURA: Color = Color("#ffa6cf")
const COL_PEACH: Color = Color("#e8a87c")
const COL_CYAN: Color = Color("#45f0ff")
const COL_GOLD: Color = Color("#ffd166")
const COL_MINT: Color = Color("#5ef2b3")
const COL_TEXT: Color = Color("#fff4fc")
const COL_MUTED: Color = Color("#9b8dbf")

var root_ctrl: Control
var content_host: Control
var status_clock_lbl: Label
var wallet_lbl: Label
var tab_btns: Array[Button] = []

var active_tab: HubTab = HubTab.BAG
var selected_slot: int = 0
var mini_doll: Node2D
var preview_dir: int = 0
var wardrobe_cat: String = "hair"
var selected_npc_idx: int = 0
var selected_map_idx: int = 0
var quests_subtab: int = 0
var album_subtab: int = 0
var pitch_picker_gig_id: String = ""
var pitch_selected_cat: String = "cozy"
var deliver_picker_gig_id: String = ""
var selected_portfolio_cat: String = "cozy"
var portfolio_picker_open: bool = false
var wardrobe_catalog: Dictionary = {}
var _tex_cache: Dictionary = {}
var _photo_tex_cache: Dictionary = {}


func _ready() -> void:
	layer = 20
	wardrobe_catalog = GameState.load_wardrobe_catalog()
	_preload_textures()
	_build_shell()
	root_ctrl.visible = false
	EventBus.hub_toggled.connect(_on_hub_toggled)
	EventBus.inventory_changed.connect(_refresh_if_open)
	EventBus.money_changed.connect(func(_t: int, _d: int) -> void: _refresh_if_open())
	EventBus.day_time_changed.connect(func(_d: int, _h: int, _m: int) -> void: _refresh_status_bar())
	EventBus.appearance_changed.connect(_on_appearance_changed)
	EventBus.photo_captured.connect(func(_e: Dictionary) -> void: _refresh_if_open())
	EventBus.photo_updated.connect(_on_photo_updated)
	EventBus.portfolio_changed.connect(func(_cat: String) -> void: _refresh_if_open())
	EventBus.photo_gigs_changed.connect(_refresh_if_open)
	EventBus.skills_changed.connect(_refresh_if_open)
	EventBus.apartment_changed.connect(func(_apt_id: String) -> void: _refresh_if_open())
	EventBus.buffs_changed.connect(_refresh_if_open)
	EventBus.quest_accepted.connect(func(_a: Variant, _b: Variant) -> void: _refresh_if_open())
	EventBus.quest_completed.connect(func(_a: Variant, _b: Variant) -> void: _refresh_if_open())
	EventBus.player_fainted.connect(func(_fee: int) -> void: _set_open(false))
	EventBus.input_mode_changed.connect(_on_input_mode_changed)


func _on_input_mode_changed(new_mode: int) -> void:
	if root_ctrl != null and root_ctrl.visible and new_mode != int(GameState.InputMode.HUB):
		root_ctrl.visible = false


func _on_photo_updated(_photo_id: String) -> void:
	_photo_tex_cache.clear()
	_refresh_if_open()


func _load_photo_tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	var global_p: String = ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global_p):
		return null
	var mtime: int = int(FileAccess.get_modified_time(global_p))
	var cache_key: String = "%s::%d" % [global_p, mtime]
	if _photo_tex_cache.has(cache_key):
		return _photo_tex_cache[cache_key] as Texture2D
	var img: Image = Image.load_from_file(global_p)
	if img == null or img.is_empty():
		return null
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_photo_tex_cache[cache_key] = tex
	return tex


func _preload_textures() -> void:
	for k: String in ICON_PATHS.keys():
		var p: String = String(ICON_PATHS[k])
		if ResourceLoader.exists(p):
			_tex_cache["icon_" + k] = load(p) as Texture2D
	for k: String in ITEM_ICON_PATHS.keys():
		var p: String = String(ITEM_ICON_PATHS[k])
		if ResourceLoader.exists(p):
			_tex_cache["item_" + k] = load(p) as Texture2D


func _icon(key: String) -> Texture2D:
	return _tex_cache.get("icon_" + key, null) as Texture2D


func _item_icon(item_id: String) -> Texture2D:
	return _tex_cache.get("item_" + item_id, null) as Texture2D


func _thumb(item_id: String) -> Texture2D:
	var cache_key: String = "thumb_" + item_id
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D
	var p: String = THUMB_DIR + item_id + ".png"
	if ResourceLoader.exists(p):
		var t := load(p) as Texture2D
		_tex_cache[cache_key] = t
		return t
	return null


func _unhandled_input(event: InputEvent) -> void:
	if GameState.input_mode != GameState.InputMode.EXPLORE and GameState.input_mode != GameState.InputMode.HUB:
		return
	if event.is_action_pressed("hub_toggle"):
		_toggle_tab(HubTab.SKILLS if not root_ctrl.visible else active_tab)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("bag_toggle"):
		_toggle_tab(HubTab.BAG)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("wardrobe_toggle"):
		_toggle_tab(HubTab.WARDROBE)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("npc_toggle"):
		_toggle_tab(HubTab.NPCS)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quest_toggle"):
		_toggle_tab(HubTab.QUESTS)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map_toggle"):
		_toggle_tab(HubTab.MAP)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("phone_toggle"):
		_toggle_tab(active_tab)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and root_ctrl.visible:
		_set_open(false)
		get_viewport().set_input_as_handled()
	elif root_ctrl.visible and GameState.input_mode == GameState.InputMode.HUB:
		if event.is_action_pressed("move_left"):
			_move_hub_focus(Vector2.LEFT)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("move_right"):
			_move_hub_focus(Vector2.RIGHT)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("move_up"):
			_move_hub_focus(Vector2.UP)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("move_down"):
			_move_hub_focus(Vector2.DOWN)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact") or event.is_action_pressed("camera_shutter"):
			var focused: Control = get_viewport().gui_get_focus_owner()
			if focused is Button and content_host != null and content_host.is_ancestor_of(focused):
				var fbtn := focused as Button
				if not fbtn.disabled and fbtn.is_visible_in_tree():
					fbtn.pressed.emit()
					get_viewport().set_input_as_handled()


func _collect_focusable_buttons(node: Node, out: Array[Button]) -> void:
	for child: Node in node.get_children():
		if child is Button:
			var b := child as Button
			if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
				out.append(b)
		if child.get_child_count() > 0:
			_collect_focusable_buttons(child, out)


func _move_hub_focus(dir: Vector2) -> void:
	if content_host == null:
		return
	var buttons: Array[Button] = []
	_collect_focusable_buttons(content_host, buttons)
	if buttons.is_empty():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if not (focused is Button) or not content_host.is_ancestor_of(focused):
		buttons[0].grab_focus()
		return
	var cur_btn := focused as Button
	var cur_center: Vector2 = cur_btn.get_global_rect().get_center()
	var best_btn: Button = null
	var best_score: float = INF
	for b: Button in buttons:
		if b == cur_btn:
			continue
		var delta: Vector2 = b.get_global_rect().get_center() - cur_center
		var along: float = delta.dot(dir)
		if along <= 1.0:
			continue
		var perp: float = absf(delta.dot(Vector2(-dir.y, dir.x)))
		var score: float = along + perp * 2.5
		if score < best_score:
			best_score = score
			best_btn = b
	if best_btn != null:
		best_btn.grab_focus()
		return
	# Wrap cleanly to the farthest button in the opposite direction
	var wrap_btn: Button = null
	var worst_along: float = INF
	for b: Button in buttons:
		if b == cur_btn:
			continue
		var delta: Vector2 = b.get_global_rect().get_center() - cur_center
		var along: float = delta.dot(dir)
		if along < worst_along:
			worst_along = along
			wrap_btn = b
	if wrap_btn != null:
		wrap_btn.grab_focus()


func _can_open_from_current_mode() -> bool:
	return (
		GameState.input_mode == GameState.InputMode.EXPLORE
		or GameState.input_mode == GameState.InputMode.HUB
		or GameState.input_mode == GameState.InputMode.WARDROBE
		or GameState.input_mode == GameState.InputMode.PHONE
	)


func _toggle_tab(tab: HubTab) -> void:
	if root_ctrl.visible and active_tab == tab:
		_set_open(false)
	elif root_ctrl.visible:
		active_tab = tab
		_render_tab()
	elif _can_open_from_current_mode():
		active_tab = tab
		_set_open(true)


func _on_hub_toggled(tab_index: int) -> void:
	if tab_index < 0:
		_set_open(false)
		return
	active_tab = clampi(tab_index, 0, TAB_DEFS.size() - 1) as HubTab
	_set_open(true)


func _set_open(open: bool) -> void:
	root_ctrl.visible = open
	if open:
		preview_dir = 0
		GameState.set_input_mode(GameState.InputMode.HUB)
		_render_tab()
	elif GameState.input_mode == GameState.InputMode.HUB:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _refresh_if_open() -> void:
	if root_ctrl != null and root_ctrl.visible:
		_render_tab()


func _refresh_status_bar() -> void:
	if status_clock_lbl != null:
		status_clock_lbl.text = "BOSPHERE • DAY %d  %02d:%02d  •  5G ▮▮▮" % [GameState.day, GameState.hour, GameState.minute]


func _on_appearance_changed(new_app: Dictionary) -> void:
	if mini_doll != null:
		mini_doll.call("apply_appearance", new_app)
	_refresh_if_open()


# ---------------------------------------------------------------------------
# Styled Pixel Helpers
# ---------------------------------------------------------------------------

func _box(bg: Color, border: Color, bw: int = 1, ph: int = 5, pv: int = 3, rad: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.content_margin_left = ph
	s.content_margin_right = ph
	s.content_margin_top = pv
	s.content_margin_bottom = pv
	return s


func _style_btn(btn: Button, bg: Color, border: Color, text_col: Color = COL_TEXT, bw: int = 1) -> void:
	btn.add_theme_stylebox_override("normal", _box(bg, border, bw, 5, 2))
	btn.add_theme_stylebox_override("hover", _box(bg.lightened(0.18), COL_CYAN, bw, 5, 2))
	btn.add_theme_stylebox_override("pressed", _box(bg.darkened(0.18), COL_PINK, bw, 5, 2))
	btn.add_theme_stylebox_override("focus", _box(bg, COL_CYAN, 2, 5, 2))
	btn.add_theme_stylebox_override("disabled", _box(Color("#151126"), Color("#342852"), 1, 5, 2))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", COL_TEXT)
	btn.add_theme_color_override("font_disabled_color", Color("#605282"))


func _make_icon_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = sz
	r.size = sz
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _lbl(txt: String, fs: int = 9, col: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	return l


# ---------------------------------------------------------------------------
# Shell: Cyberpunk Smartphone Slate with RIGHT-EDGE Bookmark Tabs!
# ---------------------------------------------------------------------------

func _build_shell() -> void:
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_ctrl)

	var bg_rect := TextureRect.new()
	bg_rect.texture = HUB_BG
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.modulate = Color(0.85, 0.80, 0.95, 1.0)
	root_ctrl.add_child(bg_rect)

	# Sleek outer cyberpunk phone chassis (left/center, room on right for vertical bookmark tabs!)
	var phone_bezel := PanelContainer.new()
	phone_bezel.position = Vector2(22, 12)
	phone_bezel.size = Vector2(514, 336)
	phone_bezel.add_theme_stylebox_override("panel", _box(Color(0.06, 0.04, 0.14, 0.96), COL_PINK, 2, 6, 6, 6))
	root_ctrl.add_child(phone_bezel)

	var phone_inner := VBoxContainer.new()
	phone_inner.add_theme_constant_override("separation", 5)
	phone_bezel.add_child(phone_inner)

	# Cyberpunk Phone Top Status Bar (signal, clock, coin, Save, Close)
	var status_bg := PanelContainer.new()
	status_bg.add_theme_stylebox_override("panel", _box(Color("#1f143c"), COL_CYAN, 1, 8, 3))
	phone_inner.add_child(status_bg)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	status_bg.add_child(srow)

	status_clock_lbl = _lbl("BOSPHERE • DAY 1  20:30  •  5G ▮▮▮", 8, COL_CYAN)
	status_clock_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(status_clock_lbl)

	srow.add_child(_make_icon_rect(_icon("coin"), Vector2(12, 12)))
	wallet_lbl = _lbl("250", 9, COL_GOLD)
	srow.add_child(wallet_lbl)

	var save_btn := Button.new()
	save_btn.text = "SAVE"
	save_btn.custom_minimum_size = Vector2(36, 16)
	save_btn.add_theme_font_size_override("font_size", 7)
	_style_btn(save_btn, Color("#24334a"), COL_MINT, COL_MINT, 1)
	save_btn.pressed.connect(func() -> void: GameState.save_game())
	srow.add_child(save_btn)

	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.custom_minimum_size = Vector2(20, 16)
	close_btn.add_theme_font_size_override("font_size", 9)
	close_btn.add_theme_stylebox_override("normal", _box(Color("#401a4a"), COL_PINK, 1, 2, 0))
	close_btn.add_theme_stylebox_override("hover", _box(Color("#692669"), COL_CYAN, 1, 2, 0))
	close_btn.pressed.connect(func() -> void: _set_open(false))
	srow.add_child(close_btn)

	# Screen Viewport inside Phone
	var screen_wrap := PanelContainer.new()
	screen_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen_wrap.add_theme_stylebox_override("panel", _box(Color(0.08, 0.06, 0.19, 0.94), Color("#583c8a"), 1, 8, 6))
	phone_inner.add_child(screen_wrap)

	content_host = Control.new()
	content_host.custom_minimum_size = Vector2(482, 282)
	content_host.size = Vector2(482, 282)
	screen_wrap.add_child(content_host)

	# Subtle CRT scanline sheen across phone screen (mouse_filter IGNORE!)
	var scan := ColorRect.new()
	scan.position = Vector2(28, 18)
	scan.size = Vector2(502, 324)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = CRT_SHADER
	mat.set_shader_parameter("scanline_alpha", 0.06)
	mat.set_shader_parameter("vignette_strength", 0.16)
	scan.material = mat
	root_ctrl.add_child(scan)

	# RIGHT-EDGE Vertical Bookmark Tabs (HBox guarantees crisp uniform 16x16 alignment!)
	tab_btns.clear()
	for i: int in range(TAB_DEFS.size()):
		var def: Dictionary = TAB_DEFS[i]
		var btn := Button.new()
		btn.text = ""
		btn.position = Vector2(534, 34 + i * 40)
		btn.size = Vector2(82, 34)
		var row := HBoxContainer.new()
		row.position = Vector2(8, 0)
		row.size = Vector2(68, 34)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		var ic := _make_icon_rect(_icon(String(def["icon"])), Vector2(16, 16))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var tl := _lbl(String(def["label"]), 8, COL_TEXT)
		tl.name = "TabLbl"
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tl)
		btn.add_child(row)
		var idx: int = i
		btn.pressed.connect(func() -> void:
			active_tab = idx as HubTab
			_render_tab()
		)
		root_ctrl.add_child(btn)
		tab_btns.append(btn)

	# Phone bottom chin indicator pill
	var chin := ColorRect.new()
	chin.position = Vector2(238, 350)
	chin.size = Vector2(82, 3)
	chin.color = Color("#ff529d")
	root_ctrl.add_child(chin)


func _render_tab() -> void:
	for c: Node in content_host.get_children():
		c.queue_free()
	mini_doll = null
	wallet_lbl.text = "%d" % GameState.money
	_refresh_status_bar()

	for i: int in range(tab_btns.size()):
		var sel: bool = (i == int(active_tab))
		var accent := Color(String(TAB_DEFS[i]["accent"]))
		var b: Button = tab_btns[i]
		b.position.x = 532.0 if sel else 538.0
		b.size.x = 88.0 if sel else 78.0
		var tl := b.find_child("TabLbl", true, false) as Label
		if sel:
			b.add_theme_stylebox_override("normal", _box(accent, COL_TEXT, 2, 6, 3))
			b.add_theme_stylebox_override("hover", _box(accent, COL_TEXT, 2, 6, 3))
			if tl != null:
				tl.add_theme_color_override("font_color", COL_BG)
		else:
			b.add_theme_stylebox_override("normal", _box(Color("#251a44"), accent.darkened(0.25), 1, 5, 3))
			b.add_theme_stylebox_override("hover", _box(Color("#382661"), accent, 1, 5, 3))
			if tl != null:
				tl.add_theme_color_override("font_color", COL_TEXT)

	match active_tab:
		HubTab.BAG: _build_bag_tab()
		HubTab.WARDROBE: _build_wardrobe_tab()
		HubTab.SKILLS: _build_skills_tab()
		HubTab.NPCS: _build_npcs_tab()
		HubTab.QUESTS: _build_quests_tab()
		HubTab.ALBUM: _build_album_tab()
		HubTab.MAP: _build_map_tab()


func _add_doll_stage(parent: Control, pos: Vector2, sz: Vector2, scale_v: float = 1.0) -> void:
	var stage := Control.new()
	stage.position = pos
	stage.size = sz
	stage.clip_contents = true
	parent.add_child(stage)

	var shadow := Panel.new()
	shadow.position = Vector2(sz.x * 0.5 - 24, sz.y - 18)
	shadow.size = Vector2(48, 10)
	var sh_s := StyleBoxFlat.new()
	sh_s.bg_color = Color(0.03, 0.02, 0.09, 0.72)
	sh_s.set_corner_radius_all(8)
	shadow.add_theme_stylebox_override("panel", sh_s)
	stage.add_child(shadow)

	mini_doll = Node2D.new()
	mini_doll.set_script(PaperDollScript)
	mini_doll.position = Vector2(sz.x * 0.5, sz.y - 12.0)
	mini_doll.scale = Vector2(scale_v, scale_v)
	stage.add_child(mini_doll)
	mini_doll.set("show_held_item", false)
	mini_doll.call("apply_appearance", GameState.appearance)
	if mini_doll.has_method("refresh_held_item"):
		mini_doll.call("refresh_held_item")
	mini_doll.call("set_facing_direction", preview_dir)
	mini_doll.call("set_walking", false, 0.0) # Always IDLE!


# ---------------------------------------------------------------------------
# TAB 1: BAG — Clean! NO Quick Buy & NO Quick Use!
# ---------------------------------------------------------------------------

func _build_bag_tab() -> void:
	# Left: Character Name + 6 Equip Silhouettes + IDLE Doll + HP/FD/EN + 2x2 Stats
	var name_bar := _lbl("─ ✦ Dilay ✦ ─", 9, COL_PEACH)
	name_bar.position = Vector2(0, 0)
	name_bar.size = Vector2(180, 14)
	name_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content_host.add_child(name_bar)

	var left_slots: Array[Array] = [["headwear", "slot_hat", "Hat"], ["hair", "slot_hair", "Hair"], ["top", "slot_top", "Top"]]
	var right_slots: Array[Array] = [["bottom", "slot_bottom", "Bottom"], ["footwear", "slot_shoes", "Shoes"], ["accessory_body", "slot_acc", "Acc"]]
	for idx: int in range(3):
		_add_equip_slot_btn(content_host, Vector2(2, 22 + idx * 42), left_slots[idx])
		_add_equip_slot_btn(content_host, Vector2(140, 22 + idx * 42), right_slots[idx])

	_add_doll_stage(content_host, Vector2(40, 18), Vector2(96, 130), 0.94)

	var bars_box := PanelContainer.new()
	bars_box.position = Vector2(2, 156)
	bars_box.size = Vector2(174, 54)
	bars_box.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_VIOLET_LT, 1, 6, 4))
	content_host.add_child(bars_box)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	bars_box.add_child(bv)
	_pixel_meter(bv, "HP", GameState.health, GameState.max_health, COL_PINK)
	_pixel_meter(bv, "FD", GameState.hunger, GameState.max_hunger, COL_GOLD)
	_pixel_meter(bv, "EN", GameState.energy, GameState.max_energy, COL_CYAN)

	var stats_box := PanelContainer.new()
	stats_box.position = Vector2(2, 218)
	stats_box.size = Vector2(174, 58)
	stats_box.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_VIOLET, 1, 6, 5))
	content_host.add_child(stats_box)
	var sg := GridContainer.new()
	sg.columns = 2
	sg.add_theme_constant_override("h_separation", 6)
	sg.add_theme_constant_override("v_separation", 5)
	stats_box.add_child(sg)
	_mini_stat(sg, "stat_code", "LV %d" % GameState.get_coding_skill_level(), COL_CYAN)
	_mini_stat(sg, "stat_photo", "LV %d" % GameState.get_photo_skill_level(), COL_PINK)
	_mini_stat(sg, "stat_net", "NET T%d" % GameState.get_networking_tier(), COL_GOLD)
	_mini_stat(sg, "coin", "REP %d" % GameState.reputation, COL_MINT)

	# Center-Right: Clean 6x4 Inventory Grid (zero Quick Buy / Quick Use clutter!)
	var grid_frame := PanelContainer.new()
	grid_frame.position = Vector2(188, 4)
	grid_frame.size = Vector2(292, 184)
	grid_frame.add_theme_stylebox_override("panel", _box(Color("#1d1538"), COL_PEACH, 2, 7, 7))
	content_host.add_child(grid_frame)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid_frame.add_child(grid)

	for i: int in range(24):
		var locked: bool = (i >= GameState.bag_slots)
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(42, 39)
		if locked:
			slot_btn.disabled = true
			slot_btn.icon = _icon("lock")
			slot_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot_btn.add_theme_stylebox_override("disabled", _box(Color("#130f22"), Color("#322650"), 1, 2, 2))
		elif i < GameState.inventory.size():
			var entry: Dictionary = GameState.inventory[i]
			var iid: String = String(entry.get("id", ""))
			var qty: int = int(entry.get("qty", 1))
			var def: Dictionary = Dictionary(GameState.ITEM_CATALOG.get(iid, {}))
			var is_sel: bool = (i == selected_slot)
			var accent := Color(String(def.get("color", "#45f0ff")))
			_style_btn(slot_btn, Color("#3e2b6b") if is_sel else Color("#2f2252"), COL_PINK if is_sel else accent.darkened(0.15), COL_TEXT, 2 if is_sel else 1)
			var ic_tex: Texture2D = _item_icon(iid)
			if ic_tex != null:
				var ir := _make_icon_rect(ic_tex, Vector2(26, 26))
				ir.position = Vector2(8, 6)
				slot_btn.add_child(ir)
			if qty > 1:
				var ql := _lbl("%d" % qty, 8, COL_GOLD)
				ql.position = Vector2(26, 24)
				ql.size = Vector2(14, 12)
				ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				ql.add_theme_color_override("font_shadow_color", Color.BLACK)
				ql.add_theme_constant_override("shadow_offset_x", 1)
				ql.add_theme_constant_override("shadow_offset_y", 1)
				slot_btn.add_child(ql)
			var idx: int = i
			slot_btn.pressed.connect(func() -> void:
				selected_slot = idx
				_render_tab()
			)
		else:
			_style_btn(slot_btn, Color("#261d42"), Color("#4b3975"), COL_MUTED, 1)
			var idx2: int = i
			slot_btn.pressed.connect(func() -> void:
				selected_slot = idx2
				_render_tab()
			)
		grid.add_child(slot_btn)

	# Bottom-Right: Selected Item Inspection Box
	var detail := PanelContainer.new()
	detail.position = Vector2(188, 194)
	detail.size = Vector2(292, 54)
	detail.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PEACH, 1, 7, 5))
	content_host.add_child(detail)

	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	detail.add_child(dh)

	if selected_slot >= 0 and selected_slot < GameState.inventory.size():
		var e: Dictionary = GameState.inventory[selected_slot]
		var iid: String = String(e.get("id", ""))
		var d: Dictionary = Dictionary(GameState.ITEM_CATALOG.get(iid, {}))
		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(36, 36)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_box.add_theme_stylebox_override("panel", _box(Color("#322359"), Color(String(d.get("color", "#45f0ff"))), 1, 4, 4))
		ic_box.add_child(_make_icon_rect(_item_icon(iid), Vector2(26, 26)))
		dh.add_child(ic_box)

		var dv := VBoxContainer.new()
		dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dv.add_theme_constant_override("separation", 1)
		dh.add_child(dv)
		dv.add_child(_lbl("[%s] x%d" % [String(d.get("name", iid)), int(e.get("qty", 1))], 8, COL_GOLD))
		var desc := _lbl(String(d.get("desc", "")), 7, COL_TEXT)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dv.add_child(desc)

		var use_btn := Button.new()
		use_btn.text = "USE" if String(d.get("kind", "")) == "food" else ("GIFT" if String(d.get("kind", "")) == "gift" else "INFO")
		use_btn.custom_minimum_size = Vector2(44, 28)
		use_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		use_btn.add_theme_font_size_override("font_size", 8)
		_style_btn(use_btn, COL_VIOLET, COL_CYAN, COL_TEXT, 1)
		use_btn.pressed.connect(func() -> void:
			GameState.use_item(selected_slot)
			if selected_slot >= GameState.inventory.size():
				selected_slot = maxi(0, GameState.inventory.size() - 1)
			_render_tab()
		)
		dh.add_child(use_btn)
	else:
		dh.add_child(_lbl("Select an item to inspect or use.", 8, COL_MUTED))

	# Slim Bag Capacity / Upgrade strip along bottom-right
	var up_bar := PanelContainer.new()
	up_bar.position = Vector2(188, 253)
	up_bar.size = Vector2(292, 24)
	up_bar.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_GOLD, 1, 6, 2))
	content_host.add_child(up_bar)
	var uh := HBoxContainer.new()
	uh.add_theme_constant_override("separation", 8)
	up_bar.add_child(uh)
	uh.add_child(_lbl("BAG %d/%d" % [GameState.inventory.size(), GameState.bag_slots], 7, COL_GOLD))
	var bbar := ProgressBar.new()
	bbar.max_value = 24.0
	bbar.value = float(GameState.bag_slots)
	bbar.show_percentage = false
	bbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bbar.custom_minimum_size = Vector2(0, 6)
	bbar.add_theme_stylebox_override("background", _box(Color("#100c20"), Color("#3e2e66"), 0, 0, 0))
	bbar.add_theme_stylebox_override("fill", _box(COL_GOLD, COL_GOLD, 0, 0, 0))
	uh.add_child(bbar)
	var next_cost: int = GameState.get_bag_next_cost()
	var up_btn := Button.new()
	if next_cost > 0:
		up_btn.text = "+8 Slots ($%d)" % next_cost
		up_btn.pressed.connect(func() -> void:
			if not GameState.upgrade_bag():
				EventBus.toast_requested.emit("Need $%d to expand bag!" % next_cost, COL_PINK)
		)
	else:
		up_btn.text = "MAX 24/24"
		up_btn.disabled = true
	up_btn.add_theme_font_size_override("font_size", 7)
	_style_btn(up_btn, Color("#3e2861"), COL_GOLD, COL_GOLD, 1)
	uh.add_child(up_btn)


func _add_equip_slot_btn(parent: Control, pos: Vector2, info: Array) -> void:
	var slot_key: String = String(info[0])
	var icon_key: String = String(info[1])
	var equipped_val: String = String(GameState.appearance.get(slot_key, ""))
	var is_on: bool = not equipped_val.is_empty()
	var b := Button.new()
	b.position = pos
	b.size = Vector2(36, 36)
	b.tooltip_text = String(info[2])
	_style_btn(b, Color("#2f2152") if is_on else Color("#18122b"), COL_PEACH if is_on else Color("#4a3873"), COL_TEXT, 1)
	var ir := _make_icon_rect(_icon(icon_key), Vector2(22, 22))
	ir.position = Vector2(7, 7)
	ir.modulate = COL_SAKURA if is_on else Color(0.65, 0.56, 0.85, 0.65)
	b.add_child(ir)
	b.pressed.connect(func() -> void:
		wardrobe_cat = slot_key
		active_tab = HubTab.WARDROBE
		_render_tab()
	)
	parent.add_child(b)


func _pixel_meter(parent: VBoxContainer, code: String, cur: int, mx: int, col: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var k := _lbl(code, 7, col)
	k.custom_minimum_size = Vector2(18, 0)
	row.add_child(k)
	var bar := ProgressBar.new()
	bar.max_value = float(maxi(1, mx))
	bar.value = float(cur)
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 7)
	bar.add_theme_stylebox_override("background", _box(Color("#100c20"), Color("#3e2e66"), 0, 0, 0))
	bar.add_theme_stylebox_override("fill", _box(col, col, 0, 0, 0))
	row.add_child(bar)
	var v := _lbl("%d" % cur, 7, COL_TEXT)
	v.custom_minimum_size = Vector2(22, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	parent.add_child(row)


func _mini_stat(parent: GridContainer, icon_key: String, text_v: String, col: Color) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(76, 18)
	h.add_theme_constant_override("separation", 4)
	h.add_child(_make_icon_rect(_icon(icon_key), Vector2(14, 14)))
	h.add_child(_lbl(text_v, 8, col))
	parent.add_child(h)


func _count_item(iid: String) -> int:
	var total: int = 0
	for s: Dictionary in GameState.inventory:
		if String(s.get("id", "")) == iid:
			total += int(s.get("qty", 0))
	return total


# ---------------------------------------------------------------------------
# TAB 2: LOOK — FREE Picture-Box Grid (NO names, NO prices, IDLE ONLY!)
# ---------------------------------------------------------------------------

func _build_wardrobe_tab() -> void:
	var left_card := PanelContainer.new()
	left_card.position = Vector2(0, 2)
	left_card.size = Vector2(166, 274)
	left_card.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PINK, 1, 6, 6))
	content_host.add_child(left_card)

	_add_doll_stage(content_host, Vector2(10, 24), Vector2(146, 198), 1.48)

	var dir_names: Array[String] = ["FRONT", "LEFT", "BACK", "RIGHT"]
	var rot_l := Button.new()
	rot_l.text = "◀"
	rot_l.position = Vector2(12, 238)
	rot_l.size = Vector2(36, 24)
	_style_btn(rot_l, COL_CARD, COL_CYAN, COL_CYAN, 1)
	rot_l.pressed.connect(func() -> void:
		preview_dir = (preview_dir + 3) % 4
		_render_tab()
	)
	content_host.add_child(rot_l)

	var d_lbl := _lbl(dir_names[preview_dir], 8, COL_GOLD)
	d_lbl.position = Vector2(52, 242)
	d_lbl.size = Vector2(62, 16)
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content_host.add_child(d_lbl)

	var rot_r := Button.new()
	rot_r.text = "▶"
	rot_r.position = Vector2(118, 238)
	rot_r.size = Vector2(36, 24)
	_style_btn(rot_r, COL_CARD, COL_CYAN, COL_CYAN, 1)
	rot_r.pressed.connect(func() -> void:
		preview_dir = (preview_dir + 1) % 4
		_render_tab()
	)
	content_host.add_child(rot_r)

	# Right: Category buttons + iris swatches + clickable PICTURE-BOX GRID!
	var right_card := PanelContainer.new()
	right_card.position = Vector2(176, 2)
	right_card.size = Vector2(304, 274)
	right_card.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PEACH, 1, 8, 8))
	content_host.add_child(right_card)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right_card.add_child(rv)

	var cats := GridContainer.new()
	cats.columns = 5
	cats.add_theme_constant_override("h_separation", 4)
	cats.add_theme_constant_override("v_separation", 4)
	rv.add_child(cats)
	for c: Dictionary in WARDROBE_CATS:
		var ck: String = String(c["key"])
		var cb := Button.new()
		cb.text = String(c["label"])
		cb.custom_minimum_size = Vector2(54, 20)
		cb.add_theme_font_size_override("font_size", 8)
		_style_btn(cb, COL_PINK if ck == wardrobe_cat else COL_CARD, COL_GOLD if ck == wardrobe_cat else COL_VIOLET_LT, COL_BG if ck == wardrobe_cat else COL_TEXT, 1)
		cb.pressed.connect(func() -> void:
			wardrobe_cat = ck
			_render_tab()
		)
		cats.add_child(cb)

	# Iris swatches for Eyes
	if wardrobe_cat == "eyes":
		var er := HBoxContainer.new()
		er.add_theme_constant_override("separation", 4)
		er.add_child(_lbl("Iris:", 8, COL_SAKURA))
		for ec_v: Variant in Array(wardrobe_catalog.get("eye_colors", [])):
			if ec_v is Dictionary:
				var ec := ec_v as Dictionary
				var hx: String = String(ec.get("hex", "#FF1E8E"))
				var sw := Button.new()
				sw.custom_minimum_size = Vector2(24, 18)
				_style_btn(sw, Color(hx), Color.WHITE, Color.WHITE, 1)
				sw.pressed.connect(func() -> void: GameState.set_eye_color(hx))
				er.add_child(sw)
		rv.add_child(er)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(scroll)

	var pic_grid := GridContainer.new()
	pic_grid.columns = 4
	pic_grid.add_theme_constant_override("h_separation", 6)
	pic_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(pic_grid)

	var eq_id: String = String(GameState.appearance.get(wardrobe_cat, ""))
	if wardrobe_cat == "body":
		for bv_v: Variant in Array(wardrobe_catalog.get("bodies", [])):
			if bv_v is Dictionary:
				var bd := bv_v as Dictionary
				var bid: String = String(bd.get("id", ""))
				pic_grid.add_child(_pic_tile(bid, bid == eq_id, wardrobe_cat, false))
	else:
		if OPTIONAL_SLOTS.has(wardrobe_cat):
			pic_grid.add_child(_pic_tile("", eq_id.is_empty(), wardrobe_cat, true))
		for it_v: Variant in Array(wardrobe_catalog.get("items", [])):
			if not (it_v is Dictionary):
				continue
			var it := it_v as Dictionary
			if String(it.get("slot", "")) != wardrobe_cat:
				continue
			if String(it.get("status", "legacy_pending_v4")) != "new_v4":
				continue
			var iid: String = String(it.get("id", ""))
			pic_grid.add_child(_pic_tile(iid, iid == eq_id, wardrobe_cat, false))


func _pic_tile(item_id: String, is_eq: bool, slot: String, is_none: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(64, 64)
	# Slightly brighter lilac backdrop so dark goth/vkei clothes pop crisply!
	var bg_col: Color = Color("#4d3975") if is_eq else Color("#352757")
	var bd_col: Color = COL_MINT if is_eq else Color("#6e54a3")
	_style_btn(btn, bg_col, bd_col, COL_TEXT, 2 if is_eq else 1)

	if is_none:
		btn.text = "∅"
		btn.add_theme_font_size_override("font_size", 18)
		btn.add_theme_color_override("font_color", COL_SAKURA if is_eq else COL_MUTED)
		btn.pressed.connect(func() -> void: GameState.set_appearance_slot(slot, ""))
	else:
		var th: Texture2D = _thumb(item_id)
		if th != null:
			var ir := _make_icon_rect(th, Vector2(52, 52))
			ir.position = Vector2(6, 6)
			btn.add_child(ir)
		btn.pressed.connect(func() -> void:
			# ALL clothes are FREE — click toggles equip/unequip immediately!
			if is_eq and OPTIONAL_SLOTS.has(slot):
				GameState.set_appearance_slot(slot, "")
			else:
				GameState.set_appearance_slot(slot, item_id)
		)
	return btn


# ---------------------------------------------------------------------------
# TAB 3: SKILLS
# ---------------------------------------------------------------------------

func _build_skills_tab() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(2, 4)
	grid.size = Vector2(476, 268)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	content_host.add_child(grid)

	var coding_prog: Dictionary = GameState.get_coding_skill_progress()
	var photo_prog: Dictionary = GameState.get_skill_progress(GameState.photo_skill_xp)
	var edit_prog: Dictionary = GameState.get_skill_progress(GameState.editing_skill_xp)
	var music_prog: Dictionary = GameState.get_skill_progress(GameState.music_skill_xp)
	var cay_prog: Dictionary = GameState.get_skill_progress(GameState.cay_skill_xp)
	var entries: Array[Dictionary] = [
		{"name": "Coding", "icon": "stat_code", "lvl": int(coding_prog["level"]), "xp": int(coding_prog["cur_xp"]), "max": maxi(1, int(coding_prog["next_xp"])), "is_max": bool(coding_prog["is_max"]), "col": COL_CYAN, "perk": "+8% pay/lv"},
		{"name": "Photo", "icon": "stat_photo", "lvl": int(photo_prog["level"]), "xp": int(photo_prog["cur_xp"]), "max": maxi(1, int(photo_prog["next_xp"])), "is_max": bool(photo_prog["is_max"]), "col": COL_PINK, "perk": "-6% sway/lv"},
		{"name": "Editing", "icon": "album", "lvl": int(edit_prog["level"]), "xp": int(edit_prog["cur_xp"]), "max": maxi(1, int(edit_prog["next_xp"])), "is_max": bool(edit_prog["is_max"]), "col": Color("#b896ff"), "perk": "+edit boost/lv"},
		{"name": "Network", "icon": "stat_net", "lvl": GameState.get_networking_tier(), "xp": mini(GameState.networking, 100), "max": 100, "is_max": false, "col": COL_GOLD, "perk": "x%.2f mult" % GameState.get_networking_payout_multiplier()},
		{"name": "Music", "icon": "skills", "lvl": int(music_prog["level"]), "xp": int(music_prog["cur_xp"]), "max": maxi(1, int(music_prog["next_xp"])), "is_max": bool(music_prog["is_max"]), "col": COL_MINT, "perk": "+$15/lv • Lofi"},
		{"name": "Çay", "icon": "skills", "lvl": int(cay_prog["level"]), "xp": int(cay_prog["cur_xp"]), "max": maxi(1, int(cay_prog["next_xp"])), "is_max": bool(cay_prog["is_max"]), "col": Color("#ff7b6b"), "perk": "Hot Çay buff"},
	]
	for e: Dictionary in entries:
		var is_wip: bool = String(e["perk"]) == "WIP"
		var is_max: bool = bool(e.get("is_max", false))
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(232, 82)
		card.add_theme_stylebox_override("panel", _box(COL_PANEL, Color("#403161") if is_wip else e["col"], 2 if not is_wip else 1, 8, 8))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(36, 36)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_box.add_theme_stylebox_override("panel", _box(Color("#150f29"), Color("#3e305f") if is_wip else e["col"], 1, 5, 5))
		var ir := _make_icon_rect(_icon(String(e["icon"])), Vector2(22, 22))
		ir.modulate.a = 0.45 if is_wip else 1.0
		ic_box.add_child(ir)
		row.add_child(ic_box)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 4)
		row.add_child(v)
		var hdr := HBoxContainer.new()
		hdr.add_child(_lbl(String(e["name"]), 9, COL_MUTED if is_wip else COL_TEXT))
		var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hdr.add_child(sp)
		hdr.add_child(_lbl("WIP" if is_wip else "Lv.%d" % int(e["lvl"]), 8, COL_MUTED if is_wip else e["col"]))
		v.add_child(hdr)
		var bar := ProgressBar.new()
		bar.max_value = float(e["max"]); bar.value = float(e["max"]) if is_max else float(e["xp"]); bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		bar.add_theme_stylebox_override("background", _box(Color("#100c20"), Color("#3b2d5c"), 1, 0, 0))
		bar.add_theme_stylebox_override("fill", _box(e["col"], e["col"], 0, 0, 0))
		v.add_child(bar)
		var xp_txt: String = "WIP"
		if not is_wip:
			if is_max:
				xp_txt = "MAX LV • %s" % String(e["perk"])
			else:
				xp_txt = "%d/%d XP • %s" % [int(e["xp"]), int(e["max"]), String(e["perk"])]
		v.add_child(_lbl(xp_txt, 7, COL_MUTED))
		grid.add_child(card)


# ---------------------------------------------------------------------------
# TAB 4: NPCs — Stardew Scrapbook Contacts Spread
# ---------------------------------------------------------------------------

func _build_npcs_tab() -> void:
	var npcs: Array[Dictionary] = [
		{"id": "mochi", "name": "Mochi", "role": "Apartment Cat", "loc": "Lofi Apt", "portrait": MOCHI_PORTRAIT, "bio": "Chaotic tuxedo cat. Loves naps & salmon snacks!", "loved": ["mochi_treat"], "gift_id": "mochi_treat", "wip": false},
		{"id": "kaan", "name": "Kaan", "role": "Photographer", "loc": "Galata Rooftop", "portrait": KAAN_PORTRAIT, "bio": "Analog film shooter. Rooftop quests & networking.", "loved": ["film_roll"], "gift_id": "", "wip": false},
		{"id": "barista", "name": "Barista", "role": "Karaköy Café", "loc": "Karaköy Pier", "portrait": BARISTA_PORTRAIT, "bio": "Brews hot tavşan kanı çay & whispers gig tips.", "loved": ["cay_cup"], "gift_id": "", "wip": false},
		{"id": "simitci", "name": "Simitçi Dayı", "role": "Beşiktaş", "loc": "WIP", "portrait": null, "bio": "WIP — Morning side-quests.", "loved": [], "gift_id": "", "wip": true},
		{"id": "promoter", "name": "Promoter", "loc": "WIP", "role": "Nightlife", "portrait": null, "bio": "WIP — Concert sneak-ins!", "loved": [], "gift_id": "", "wip": true},
		{"id": "intl", "name": "Paris/Tokyo", "loc": "WIP", "role": "Travel", "portrait": null, "bio": "WIP — Overseas shoots.", "loved": [], "gift_id": "", "wip": true},
	]
	selected_npc_idx = clampi(selected_npc_idx, 0, npcs.size() - 1)

	var left_p := PanelContainer.new()
	left_p.position = Vector2(0, 2); left_p.size = Vector2(194, 274)
	left_p.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PEACH, 1, 5, 5))
	content_host.add_child(left_p)
	var lv := VBoxContainer.new(); lv.add_theme_constant_override("separation", 3); left_p.add_child(lv)
	lv.add_child(_lbl("CONTACTS", 8, COL_PEACH))
	for idx: int in range(npcs.size()):
		var n: Dictionary = npcs[idx]
		var is_sel: bool = (idx == selected_npc_idx)
		var wip: bool = bool(n["wip"])
		var hearts: int = 0 if wip else int(GameState.npc_hearts.get(String(n["id"]), 0))
		var btn := Button.new(); btn.custom_minimum_size = Vector2(0, 38)
		_style_btn(btn, Color("#3a2863") if is_sel else COL_CARD, COL_PINK if is_sel else (Color("#3b2d5c") if wip else COL_VIOLET_LT), COL_TEXT, 2 if is_sel else 1)
		var row := HBoxContainer.new(); row.position = Vector2(5, 4); row.size = Vector2(174, 30); row.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_theme_constant_override("separation", 5)
		var av: Texture2D = n["portrait"] as Texture2D
		row.add_child(_make_icon_rect(av if av != null else _icon("lock"), Vector2(24, 24)))
		var nv := VBoxContainer.new(); nv.add_theme_constant_override("separation", 1)
		nv.add_child(_lbl(String(n["name"]), 8, COL_MUTED if wip else COL_TEXT))
		var hr := HBoxContainer.new(); hr.add_theme_constant_override("separation", 1)
		if wip: hr.add_child(_lbl("WIP", 7, COL_MUTED))
		else:
			for h_i: int in range(5): hr.add_child(_make_icon_rect(_icon("heart" if h_i < hearts else "heart_empty"), Vector2(9, 9)))
		nv.add_child(hr); row.add_child(nv); btn.add_child(row)
		var pick: int = idx
		btn.pressed.connect(func() -> void: selected_npc_idx = pick; _render_tab())
		lv.add_child(btn)

	var sel: Dictionary = npcs[selected_npc_idx]
	var right_p := PanelContainer.new()
	right_p.position = Vector2(204, 2); right_p.size = Vector2(276, 274)
	right_p.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PINK if not bool(sel["wip"]) else COL_VIOLET, 2, 10, 10))
	content_host.add_child(right_p)
	var rv := VBoxContainer.new(); rv.add_theme_constant_override("separation", 7); right_p.add_child(rv)
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 8); rv.add_child(top)
	var pf := PanelContainer.new(); pf.custom_minimum_size = Vector2(68, 68); pf.add_theme_stylebox_override("panel", _box(Color("#120d26"), COL_CYAN, 2, 3, 3))
	var pt: Texture2D = sel["portrait"] as Texture2D
	pf.add_child(_make_icon_rect(pt if pt != null else _icon("lock"), Vector2(58, 58)))
	top.add_child(pf)
	var meta := VBoxContainer.new(); meta.add_theme_constant_override("separation", 2); top.add_child(meta)
	meta.add_child(_lbl(String(sel["name"]), 12, COL_GOLD))
	meta.add_child(_lbl(String(sel["role"]), 8, COL_SAKURA))
	meta.add_child(_lbl("Zone: %s" % String(sel["loc"]), 7, COL_CYAN))
	var hrow := HBoxContainer.new(); hrow.add_theme_constant_override("separation", 2)
	var hcnt: int = 0 if bool(sel["wip"]) else int(GameState.npc_hearts.get(String(sel["id"]), 0))
	for hi: int in range(5): hrow.add_child(_make_icon_rect(_icon("heart" if hi < hcnt else "heart_empty"), Vector2(12, 12)))
	meta.add_child(hrow)
	var bio := _lbl(String(sel["bio"]), 8, COL_TEXT); bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; rv.add_child(bio)
	rv.add_child(_lbl("LOVED GIFTS", 8, COL_PEACH))
	var gg := GridContainer.new(); gg.columns = 4; gg.add_theme_constant_override("h_separation", 6); rv.add_child(gg)
	var loved: Array = Array(sel["loved"])
	for gi: int in range(4):
		var gb := PanelContainer.new(); gb.custom_minimum_size = Vector2(36, 36)
		if gi < loved.size():
			gb.add_theme_stylebox_override("panel", _box(Color("#392661"), COL_PINK, 1, 4, 4))
			gb.add_child(_make_icon_rect(_item_icon(String(loved[gi])), Vector2(24, 24)))
		else:
			gb.add_theme_stylebox_override("panel", _box(Color("#151026"), Color("#362857"), 1, 4, 4))
			var lk := _make_icon_rect(_icon("lock"), Vector2(16, 16)); lk.modulate.a = 0.55; gb.add_child(lk)
		gg.add_child(gb)
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; rv.add_child(sp)
	var gid: String = String(sel["gift_id"])
	if not gid.is_empty():
		var npc_id: String = String(sel["id"])
		var gifted_today: bool = bool(GameState.daily_gifts_given.get(npc_id, false))
		var have: int = _count_item(gid)
		var gbtn := Button.new()
		if gifted_today:
			gbtn.text = "Gifted today ✓"
			gbtn.tooltip_text = "Already gifted today — come back tomorrow!"
			gbtn.disabled = true
		else:
			gbtn.text = "Give %s (%d left)" % [String(GameState.ITEM_CATALOG[gid]["name"]), have]
			gbtn.tooltip_text = "1 gift per NPC per day (+1 heart if <5, +5 Networking)"
			gbtn.disabled = (have <= 0)
		gbtn.icon = _item_icon(gid)
		gbtn.custom_minimum_size = Vector2(0, 28)
		gbtn.add_theme_font_size_override("font_size", 8)
		_style_btn(gbtn, COL_PINK, COL_GOLD, COL_BG, 2)
		gbtn.pressed.connect(func() -> void: GameState.give_gift(gid, npc_id); _render_tab())
		rv.add_child(gbtn)


# ---------------------------------------------------------------------------
# Shared Photo / Tag / Portfolio UI Helpers
# ---------------------------------------------------------------------------

func _make_tag_pill(tag_id: String, suffix: String = "") -> PanelContainer:
	var cdef: Dictionary = GameState.get_photo_category_def(tag_id)
	var col_str: String = String(cdef.get("color", "#45f0ff"))
	var short_txt: String = String(cdef.get("short", tag_id.to_upper()))
	var col := Color(col_str)
	var pill := PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", _box(Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 0.95), col, 1, 4, 1))
	var lbl := _lbl(short_txt + suffix, 6, col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	return pill


func _get_photo_display_path(entry: Dictionary) -> String:
	var edited_p: String = String(entry.get("edited_path", ""))
	if not edited_p.is_empty():
		return edited_p
	var raw_p: String = String(entry.get("raw_path", ""))
	if not raw_p.is_empty():
		return raw_p
	return String(entry.get("path", ""))


func _make_photo_thumb(entry: Dictionary, sz: Vector2) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = sz
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var border_col: Color = COL_MINT if bool(entry.get("is_edited", false)) else COL_VIOLET_LT
	frame.add_theme_stylebox_override("panel", _box(Color("#120d26"), border_col, 1, 1, 1))
	var tex: Texture2D = _load_photo_tex(_get_photo_display_path(entry))
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = sz - Vector2(2, 2)
		tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(tr)
	else:
		var ph := _lbl("NO\nIMG", 6, COL_MUTED)
		ph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ph.custom_minimum_size = sz - Vector2(2, 2)
		frame.add_child(ph)
	return frame


func _is_photo_in_portfolio(category: String, photo_id: String) -> bool:
	var raw_arr: Variant = GameState.portfolios.get(category, [])
	if raw_arr is Array:
		return (raw_arr as Array).has(photo_id)
	return false


func _cycle_primary_tag(photo_id: String, current_tag: String) -> void:
	var cats: Array[Dictionary] = GameState.PHOTO_CATEGORIES
	if cats.is_empty():
		return
	var cur_idx: int = 0
	for i: int in range(cats.size()):
		if String(cats[i]["id"]) == current_tag:
			cur_idx = i
			break
	var next_tag: String = String(cats[(cur_idx + 1) % cats.size()]["id"])
	GameState.set_photo_primary_tag(photo_id, next_tag)


# ---------------------------------------------------------------------------
# TAB 5: GIGS & QUESTS — Photo Gigs + Side Quests
# ---------------------------------------------------------------------------

func _build_quests_tab() -> void:
	var card := PanelContainer.new()
	card.position = Vector2(0, 2)
	card.size = Vector2(480, 274)
	card.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_GOLD, 1, 8, 6))
	content_host.add_child(card)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	# Sub-toggle bar: [Photo Gigs] | [Side Quests]
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 6)
	v.add_child(sub_row)

	var gigs_btn := Button.new()
	gigs_btn.text = "Photo Gigs (%d active)" % GameState.active_photo_gigs.size()
	gigs_btn.custom_minimum_size = Vector2(140, 22)
	gigs_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(gigs_btn, COL_GOLD if quests_subtab == 0 else COL_CARD, COL_TEXT if quests_subtab == 0 else COL_VIOLET_LT, COL_BG if quests_subtab == 0 else COL_TEXT, 1)
	gigs_btn.pressed.connect(func() -> void:
		quests_subtab = 0
		_render_tab()
	)
	sub_row.add_child(gigs_btn)

	var sq_btn := Button.new()
	sq_btn.text = "Side Quests (%d)" % GameState.active_quests.size()
	sq_btn.custom_minimum_size = Vector2(118, 22)
	sq_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(sq_btn, COL_CYAN if quests_subtab == 1 else COL_CARD, COL_TEXT if quests_subtab == 1 else COL_VIOLET_LT, COL_BG if quests_subtab == 1 else COL_TEXT, 1)
	sq_btn.pressed.connect(func() -> void:
		quests_subtab = 1
		_render_tab()
	)
	sub_row.add_child(sq_btn)

	var sp_hdr := Control.new()
	sp_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_child(sp_hdr)
	sub_row.add_child(_lbl("REP %d" % GameState.reputation, 7, COL_MINT))

	if quests_subtab == 0:
		_build_photo_gigs_view(v)
	else:
		_build_side_quests_view(v)


func _build_photo_gigs_view(parent_v: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent_v.add_child(scroll)

	var list_v := VBoxContainer.new()
	list_v.custom_minimum_size = Vector2(448, 0)
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 5)
	scroll.add_child(list_v)

	# --- Active Contracts ---
	list_v.add_child(_lbl("ACTIVE CONTRACTS (%d)" % GameState.active_photo_gigs.size(), 8, COL_GOLD))
	if GameState.active_photo_gigs.is_empty():
		list_v.add_child(_lbl("No active photo gigs. Pitch a client below!", 7, COL_MUTED))
	else:
		for gig: Dictionary in GameState.active_photo_gigs:
			var gid: String = String(gig.get("id", ""))
			var req_tag: String = String(gig.get("required_tag", "street"))
			var target_score: int = int(gig.get("target_score", 50))
			var due_day: int = int(gig.get("deadline_day", GameState.day))
			var offered: int = int(round(float(gig.get("base_payout", 0)) * GameState.get_networking_payout_multiplier()))

			var gc := PanelContainer.new()
			gc.add_theme_stylebox_override("panel", _box(COL_CARD, COL_GOLD, 1, 6, 5))
			list_v.add_child(gc)
			var gv := VBoxContainer.new()
			gv.add_theme_constant_override("separation", 3)
			gc.add_child(gv)

			var top_r := HBoxContainer.new()
			top_r.add_theme_constant_override("separation", 5)
			gv.add_child(top_r)
			top_r.add_child(_lbl(String(gig.get("title", gid)), 8, COL_GOLD))
			top_r.add_child(_make_tag_pill(req_tag))
			var tsp := Control.new()
			tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_r.add_child(tsp)
			top_r.add_child(_lbl("$%d" % offered, 8, COL_MINT))

			var meta_r := HBoxContainer.new()
			meta_r.add_theme_constant_override("separation", 6)
			gv.add_child(meta_r)
			meta_r.add_child(_lbl("Target %d  •  Due Day %d  •  %s" % [target_score, due_day, String(gig.get("client_name", "Client"))], 7, COL_TEXT))
			var msp := Control.new()
			msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meta_r.add_child(msp)

			var del_btn := Button.new()
			del_btn.text = "CLOSE PICKER" if deliver_picker_gig_id == gid else "DELIVER"
			del_btn.add_theme_font_size_override("font_size", 7)
			_style_btn(del_btn, COL_VIOLET, COL_MINT, COL_MINT, 1)
			var cap_gid: String = gid
			del_btn.pressed.connect(func() -> void:
				deliver_picker_gig_id = "" if deliver_picker_gig_id == cap_gid else cap_gid
				_render_tab()
			)
			meta_r.add_child(del_btn)

			var can_btn := Button.new()
			can_btn.text = "CANCEL (-10 Rep)"
			can_btn.add_theme_font_size_override("font_size", 7)
			_style_btn(can_btn, Color("#3b1a36"), COL_PINK, COL_PINK, 1)
			can_btn.pressed.connect(func() -> void:
				GameState.abandon_photo_gig(cap_gid)
				if deliver_picker_gig_id == cap_gid:
					deliver_picker_gig_id = ""
				_render_tab()
			)
			meta_r.add_child(can_btn)

			if deliver_picker_gig_id == gid:
				_build_deliver_picker(gv, gid, req_tag, target_score)

	# --- Available Gigs ---
	var avail: Array[Dictionary] = GameState.get_available_photo_gigs()
	list_v.add_child(_lbl("AVAILABLE GIGS (%d)" % avail.size(), 8, COL_CYAN))
	if avail.is_empty():
		list_v.add_child(_lbl("All gigs booked or completed!", 7, COL_MUTED))
	else:
		for g: Dictionary in avail:
			var gid: String = String(g.get("id", ""))
			var req_tag: String = String(g.get("required_tag", "street"))
			var tier: int = int(g.get("tier", 0))
			var min_port: int = int(g.get("min_portfolio_score", 0))
			var base_pay: int = int(g.get("base_payout", 0))
			var rej_today: bool = bool(g.get("rejected_today", false))
			var done_before: bool = bool(g.get("completed_before", false))

			var gc := PanelContainer.new()
			gc.add_theme_stylebox_override("panel", _box(COL_CARD, COL_VIOLET_LT if not rej_today else Color("#3c2e54"), 1, 6, 5))
			list_v.add_child(gc)
			var gv := VBoxContainer.new()
			gv.add_theme_constant_override("separation", 3)
			gc.add_child(gv)

			var top_r := HBoxContainer.new()
			top_r.add_theme_constant_override("separation", 5)
			gv.add_child(top_r)
			top_r.add_child(_lbl("T%d • %s" % [tier, String(g.get("title", gid))], 8, COL_MUTED if rej_today else COL_TEXT))
			top_r.add_child(_make_tag_pill(req_tag))
			if done_before:
				var done_pill := PanelContainer.new()
				done_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				done_pill.add_theme_stylebox_override("panel", _box(Color(0.10, 0.25, 0.22, 0.95), COL_MINT, 1, 4, 1))
				var done_lbl := _lbl("DONE ✓", 6, COL_MINT)
				done_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				done_pill.add_child(done_lbl)
				top_r.add_child(done_pill)
			var tsp := Control.new()
			tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_r.add_child(tsp)
			top_r.add_child(_lbl("Base $%d" % base_pay, 7, COL_GOLD if not rej_today else COL_MUTED))

			var meta_r := HBoxContainer.new()
			meta_r.add_theme_constant_override("separation", 6)
			gv.add_child(meta_r)
			meta_r.add_child(_lbl("Min Port %d  •  Target %d  •  %dd" % [min_port, int(g.get("target_score", 50)), int(g.get("duration_days", 2))], 7, COL_MUTED))
			var msp := Control.new()
			msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meta_r.add_child(msp)

			var pbtn := Button.new()
			pbtn.text = "RETRY TMRW" if rej_today else ("CLOSE" if pitch_picker_gig_id == gid else "PITCH")
			pbtn.disabled = rej_today
			pbtn.add_theme_font_size_override("font_size", 7)
			_style_btn(pbtn, COL_VIOLET, COL_CYAN, COL_CYAN, 1)
			var cap_gid: String = gid
			var cap_req: String = req_tag
			pbtn.pressed.connect(func() -> void:
				if pitch_picker_gig_id == cap_gid:
					pitch_picker_gig_id = ""
				else:
					pitch_picker_gig_id = cap_gid
					pitch_selected_cat = cap_req
				_render_tab()
			)
			meta_r.add_child(pbtn)

			if pitch_picker_gig_id == gid and not rej_today:
				_build_pitch_picker(gv, g)


func _build_deliver_picker(parent_v: VBoxContainer, gig_id: String, req_tag: String, target_score: int) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box(Color("#120d26"), COL_MINT, 1, 5, 4))
	parent_v.add_child(box)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 3)
	box.add_child(bv)
	var req_def: Dictionary = GameState.get_photo_category_def(req_tag)
	var req_label: String = "%s (%s)" % [String(req_def.get("short", req_tag.to_upper())), String(req_def.get("name", req_tag.capitalize()))]
	bv.add_child(_lbl("SELECT PHOTO TO DELIVER (needs %s, target %d):" % [req_label, target_score], 6, COL_MINT))
	if GameState.photo_album.is_empty():
		bv.add_child(_lbl("Album empty! Press [C] in the world to shoot a photo.", 7, COL_MUTED))
		return

	var sorted_photos: Array[Dictionary] = []
	for p: Dictionary in GameState.photo_album:
		sorted_photos.append(p)
	sorted_photos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_ok: bool = GameState.is_photo_tag_verified(a, req_tag)
		var b_ok: bool = GameState.is_photo_tag_verified(b, req_tag)
		if a_ok != b_ok:
			return a_ok
		return GameState.get_photo_effective_score(a) > GameState.get_photo_effective_score(b)
	)

	for p: Dictionary in sorted_photos:
		var pid: String = String(p.get("id", ""))
		var verified: bool = GameState.is_photo_tag_verified(p, req_tag)
		var eff: int = GameState.get_photo_effective_score(p)
		var grade: String = GameState.get_photo_grade(eff)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		bv.add_child(row)
		row.add_child(_make_photo_thumb(p, Vector2(36, 24)))
		var info_txt: String = "%s  •  %d (%s) vs %d" % [String(p.get("subject_label", pid)), eff, grade, target_score]
		if not verified:
			info_txt += "  ⚠ Off-Genre"
		var ilbl := _lbl(info_txt, 7, COL_TEXT if verified else COL_MUTED)
		ilbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(ilbl)

		var send_btn := Button.new()
		send_btn.text = "SEND" if verified else "MISMATCH"
		send_btn.disabled = not verified
		send_btn.add_theme_font_size_override("font_size", 6)
		_style_btn(send_btn, Color("#1c3d3b"), COL_MINT, COL_MINT, 1)
		var cap_pid: String = pid
		send_btn.pressed.connect(func() -> void:
			var res: Dictionary = GameState.deliver_photo_gig(gig_id, cap_pid)
			if bool(res.get("ok", false)):
				var verdict: String = String(res.get("verdict", ""))
				var pay: int = int(res.get("payout", 0))
				var rdelta: int = int(res.get("rep_delta", 0))
				var rcol: Color = COL_MINT if (verdict == "CRISP" or verdict == "PASS") else COL_PINK
				var rstr: String = ("+%d" % rdelta) if rdelta >= 0 else ("%d" % rdelta)
				EventBus.toast_requested.emit("%s! Score %d/%d • $%d • Rep %s" % [verdict, int(res.get("score", 0)), int(res.get("target_score", 0)), pay, rstr], rcol)
				deliver_picker_gig_id = ""
			else:
				EventBus.toast_requested.emit(String(res.get("reason", "Delivery failed.")), COL_PINK)
			_render_tab()
		)
		row.add_child(send_btn)


func _build_pitch_picker(parent_v: VBoxContainer, gig: Dictionary) -> void:
	var gid: String = String(gig.get("id", ""))
	var offered: int = int(round(float(gig.get("base_payout", 0)) * GameState.get_networking_payout_multiplier()))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box(Color("#120d26"), COL_CYAN, 1, 5, 4))
	parent_v.add_child(box)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	box.add_child(bv)
	bv.add_child(_lbl("PICK PORTFOLIO TO PITCH:", 6, COL_CYAN))

	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 3)
	bv.add_child(cat_row)
	for cat: Dictionary in GameState.PHOTO_CATEGORIES:
		var cid: String = String(cat["id"])
		var is_sel: bool = (cid == pitch_selected_cat)
		var ccol := Color(String(cat["color"]))
		var cbtn := Button.new()
		cbtn.text = String(cat["short"])
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.add_theme_font_size_override("font_size", 6)
		_style_btn(cbtn, ccol if is_sel else COL_PANEL, COL_TEXT if is_sel else ccol, COL_BG if is_sel else ccol, 1)
		var cap_cid: String = cid
		cbtn.pressed.connect(func() -> void:
			pitch_selected_cat = cap_cid
			_render_tab()
		)
		cat_row.add_child(cbtn)

	var ev: Dictionary = GameState.evaluate_gig_pitch(gid, pitch_selected_cat)
	var genre_match: bool = bool(ev.get("genre_match", false))
	var p_score: int = int(ev.get("portfolio_score", 0))
	var min_score: int = int(ev.get("min_score", 0))
	var chance_pct: int = int(round(float(ev.get("accept_chance", 0.0)) * 100.0))
	var can_pitch: bool = bool(ev.get("ok", false))
	var req_tag: String = String(gig.get("required_tag", "street"))
	var req_def: Dictionary = GameState.get_photo_category_def(req_tag)
	var req_short: String = String(req_def.get("short", req_tag.to_upper()))
	var ev_offered: int = int(ev.get("offered_payout", offered))

	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 8)
	bv.add_child(stat_row)
	stat_row.add_child(_lbl("✓ Genre Match" if genre_match else "✗ Off-Genre", 7, COL_MINT if genre_match else COL_PINK))
	if genre_match:
		stat_row.add_child(_lbl("Port %d/%d" % [p_score, min_score], 7, COL_CYAN if p_score >= min_score else COL_GOLD))
		stat_row.add_child(_lbl("Accept %d%%" % chance_pct, 7, COL_GOLD))
	else:
		stat_row.add_child(_lbl("Need %s portfolio" % req_short, 7, COL_MUTED))
	var ssp := Control.new()
	ssp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_child(ssp)
	stat_row.add_child(_lbl("Offered $%d" % ev_offered, 7, COL_MINT))

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	bv.add_child(act_row)
	var reason_lbl := _lbl(String(ev.get("reason", "")), 6, COL_MUTED if can_pitch else COL_PINK)
	reason_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.add_child(reason_lbl)

	var send_p := Button.new()
	send_p.text = "SEND PITCH (-5 EN)"
	send_p.disabled = not can_pitch
	send_p.add_theme_font_size_override("font_size", 7)
	_style_btn(send_p, Color("#1c3d42"), COL_CYAN, COL_CYAN, 1)
	send_p.pressed.connect(func() -> void:
		var res: Dictionary = GameState.pitch_photo_gig(gid, pitch_selected_cat)
		if not bool(res.get("ok", false)):
			EventBus.toast_requested.emit(String(res.get("reason", "Pitch failed.")), COL_PINK)
		else:
			pitch_picker_gig_id = ""
		_render_tab()
	)
	act_row.add_child(send_p)


func _build_side_quests_view(parent_v: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent_v.add_child(scroll)

	var qlist := VBoxContainer.new()
	qlist.custom_minimum_size = Vector2(448, 0)
	qlist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qlist.add_theme_constant_override("separation", 5)
	scroll.add_child(qlist)

	if GameState.active_quests.is_empty():
		qlist.add_child(_lbl("No active side quests yet.\nTap below to pull a fresh quest from your network!", 8, COL_MUTED))
	else:
		for k: Variant in GameState.active_quests.keys():
			var q: Dictionary = GameState.active_quests[k] as Dictionary
			var qc := PanelContainer.new()
			qc.add_theme_stylebox_override("panel", _box(COL_CARD, COL_CYAN, 1, 8, 6))
			var qv := VBoxContainer.new()
			qv.add_theme_constant_override("separation", 2)
			qc.add_child(qv)
			qv.add_child(_lbl("★ %s   (+$%d)" % [String(q.get("title", k)), int(q.get("reward_money", 0))], 9, COL_GOLD))
			var qd := _lbl(String(q.get("description", "")), 7, COL_TEXT)
			qd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			qv.add_child(qd)
			qlist.add_child(qc)

	var ref_btn := Button.new()
	ref_btn.text = "↻ Refresh Networking Feed (Grab Quest)"
	ref_btn.custom_minimum_size = Vector2(0, 28)
	ref_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(ref_btn, COL_VIOLET, COL_CYAN, COL_TEXT, 1)
	ref_btn.pressed.connect(func() -> void:
		var accepted_any: bool = false
		for qp: String in QUEST_POOL:
			var qr := load(qp) as QuestRes
			if qr != null and GameState.accept_quest(qr):
				accepted_any = true
				break
		if not accepted_any:
			EventBus.toast_requested.emit("All current leads accepted!", COL_CYAN)
		_render_tab()
	)
	parent_v.add_child(ref_btn)


# ---------------------------------------------------------------------------
# TAB 6: ALBUM & PORTFOLIO — Real Thumbnails + Tagging + 6 Portfolios
# ---------------------------------------------------------------------------

func _build_album_tab() -> void:
	var card := PanelContainer.new()
	card.position = Vector2(0, 2)
	card.size = Vector2(480, 274)
	card.add_theme_stylebox_override("panel", _box(COL_PANEL, Color("#b896ff"), 1, 8, 6))
	content_host.add_child(card)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	# Sub-toggle bar: [Photos] | [Portfolio]
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 6)
	v.add_child(sub_row)

	var photos_btn := Button.new()
	photos_btn.text = "Photos (%d)" % GameState.photo_album.size()
	photos_btn.custom_minimum_size = Vector2(104, 22)
	photos_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(photos_btn, Color("#b896ff") if album_subtab == 0 else COL_CARD, COL_TEXT if album_subtab == 0 else COL_VIOLET_LT, COL_BG if album_subtab == 0 else COL_TEXT, 1)
	photos_btn.pressed.connect(func() -> void:
		album_subtab = 0
		_render_tab()
	)
	sub_row.add_child(photos_btn)

	var port_btn := Button.new()
	port_btn.text = "Portfolio"
	port_btn.custom_minimum_size = Vector2(88, 22)
	port_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(port_btn, COL_PINK if album_subtab == 1 else COL_CARD, COL_TEXT if album_subtab == 1 else COL_VIOLET_LT, COL_BG if album_subtab == 1 else COL_TEXT, 1)
	port_btn.pressed.connect(func() -> void:
		album_subtab = 1
		portfolio_picker_open = false
		_render_tab()
	)
	sub_row.add_child(port_btn)

	var sp_hdr := Control.new()
	sp_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_child(sp_hdr)
	sub_row.add_child(_lbl("PHOTO LV.%d • EDIT LV.%d" % [GameState.get_photo_skill_level(), GameState.get_editing_skill_level()], 6, COL_MUTED))

	if album_subtab == 0:
		_build_album_photos_view(v)
	else:
		_build_portfolio_view(v)


func _build_album_photos_view(parent_v: VBoxContainer) -> void:
	if GameState.photo_album.is_empty():
		parent_v.add_child(_lbl("No photos captured yet!\nPress [C] in your apartment to snap Mochi or the skyline.", 8, COL_MUTED))
		return

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent_v.add_child(scroll)

	var list_v := VBoxContainer.new()
	list_v.custom_minimum_size = Vector2(448, 0)
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 4)
	scroll.add_child(list_v)

	for i: int in range(GameState.photo_album.size() - 1, -1, -1):
		var p: Dictionary = GameState.photo_album[i]
		var pid: String = String(p.get("id", ""))
		var p_tag: String = String(p.get("primary_tag", "street"))
		var cdef: Dictionary = GameState.get_photo_category_def(p_tag)
		var tag_col := Color(String(cdef.get("color", "#45f0ff")))
		var tag_short: String = String(cdef.get("short", p_tag.to_upper()))
		var verified: bool = GameState.is_photo_tag_verified(p, p_tag)
		var is_edited: bool = bool(p.get("is_edited", false))
		var eff: int = GameState.get_photo_effective_score(p)
		var raw_s: int = int(p.get("raw_score", eff))
		var grade: String = GameState.get_photo_grade(eff)
		var pinned: bool = _is_photo_in_portfolio(p_tag, pid)

		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _box(COL_CARD, COL_MINT if is_edited else COL_PINK, 1, 5, 4))
		list_v.add_child(pc)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		pc.add_child(row)
		row.add_child(_make_photo_thumb(p, Vector2(56, 36)))

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info_v.add_theme_constant_override("separation", 2)
		row.add_child(info_v)
		info_v.add_child(_lbl("%s  •  D%d" % [String(p.get("subject_label", p.get("subject_tag", "photo"))), int(p.get("day", 1))], 8, COL_TEXT))
		var score_txt: String = "%d %s [EDITED] (Raw %d)" % [eff, grade, raw_s] if is_edited else "%d %s  (Raw)" % [eff, grade]
		info_v.add_child(_lbl(score_txt, 7, COL_MINT if is_edited else COL_GOLD))

		var act_v := VBoxContainer.new()
		act_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_v.add_theme_constant_override("separation", 2)
		row.add_child(act_v)

		var tag_btn := Button.new()
		tag_btn.text = "%s %s" % [tag_short, "✓" if verified else "⚠ Off-Genre"]
		tag_btn.custom_minimum_size = Vector2(92, 16)
		tag_btn.add_theme_font_size_override("font_size", 6)
		_style_btn(tag_btn, Color("#18132e"), tag_col if verified else COL_PINK, tag_col if verified else COL_PINK, 1)
		var cap_pid: String = pid
		var cap_tag: String = p_tag
		tag_btn.pressed.connect(func() -> void:
			_cycle_primary_tag(cap_pid, cap_tag)
			_render_tab()
		)
		act_v.add_child(tag_btn)

		var pin_btn := Button.new()
		pin_btn.text = "Pinned ✓" if pinned else "+ Pin"
		pin_btn.custom_minimum_size = Vector2(92, 16)
		pin_btn.add_theme_font_size_override("font_size", 6)
		_style_btn(pin_btn, Color("#1f3b3a") if pinned else COL_VIOLET, COL_MINT if pinned else COL_CYAN, COL_MINT if pinned else COL_TEXT, 1)
		pin_btn.pressed.connect(func() -> void:
			var res: Dictionary = GameState.toggle_photo_in_portfolio(cap_tag, cap_pid)
			if not bool(res.get("ok", false)):
				EventBus.toast_requested.emit(String(res.get("message", "Could not pin photo.")), COL_PINK)
			_render_tab()
		)
		act_v.add_child(pin_btn)


func _build_portfolio_view(parent_v: VBoxContainer) -> void:
	# 6 Category Selector Buttons
	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 3)
	parent_v.add_child(cat_row)
	for cat: Dictionary in GameState.PHOTO_CATEGORIES:
		var cid: String = String(cat["id"])
		var ccol := Color(String(cat["color"]))
		var csum: Dictionary = GameState.get_portfolio_summary(cid)
		var is_sel: bool = (cid == selected_portfolio_cat)
		var cb := Button.new()
		cb.text = "%s\n%d (%s)" % [String(cat["short"]), int(csum["score"]), String(csum["rank"])]
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0, 26)
		cb.add_theme_font_size_override("font_size", 6)
		_style_btn(cb, ccol if is_sel else COL_CARD, COL_TEXT if is_sel else ccol, COL_BG if is_sel else ccol, 1)
		var cap_cid: String = cid
		cb.pressed.connect(func() -> void:
			selected_portfolio_cat = cap_cid
			portfolio_picker_open = false
			_render_tab()
		)
		cat_row.add_child(cb)

	var summary: Dictionary = GameState.get_portfolio_summary(selected_portfolio_cat)
	var cat_def: Dictionary = GameState.get_photo_category_def(selected_portfolio_cat)
	var cat_col := Color(String(cat_def.get("color", "#45f0ff")))
	var cat_name: String = String(cat_def.get("name", selected_portfolio_cat.capitalize()))

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _box(COL_CARD, cat_col, 1, 7, 4))
	parent_v.add_child(hdr)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 8)
	hdr.add_child(hr)
	hr.add_child(_lbl(cat_name, 8, cat_col))
	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(hsp)
	hr.add_child(_lbl("Score %d/100 (%s)  •  Verified %d/4  •  Unique %d" % [
		int(summary["score"]),
		String(summary["rank"]),
		int(summary["verified_count"]),
		int(summary["unique_subjects"]),
	], 7, COL_TEXT))

	var legend := _lbl("Verified 100% • Off-genre 35% • Dup 0.85x • Div +5", 6, COL_MUTED)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent_v.add_child(legend)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent_v.add_child(scroll)

	var body_v := VBoxContainer.new()
	body_v.custom_minimum_size = Vector2(448, 0)
	body_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_v.add_theme_constant_override("separation", 5)
	scroll.add_child(body_v)

	# 2x2 Showcase Grid (4 slots)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	body_v.add_child(grid)

	var photo_ids: Array = summary.get("photo_ids", []) as Array
	for slot_i: int in range(GameState.PORTFOLIO_MAX_SLOTS):
		if slot_i < photo_ids.size():
			var pid: String = String(photo_ids[slot_i])
			var p: Dictionary = GameState.get_photo_by_id(pid)
			var verified: bool = GameState.is_photo_tag_verified(p, selected_portfolio_cat)
			var eff: int = GameState.get_photo_effective_score(p)
			var grade: String = GameState.get_photo_grade(eff)

			var sc := PanelContainer.new()
			sc.custom_minimum_size = Vector2(220, 62)
			sc.add_theme_stylebox_override("panel", _box(COL_CARD, cat_col if verified else COL_PINK, 1, 5, 4))
			var srow := HBoxContainer.new()
			srow.add_theme_constant_override("separation", 6)
			sc.add_child(srow)
			srow.add_child(_make_photo_thumb(p, Vector2(60, 40)))

			var sv := VBoxContainer.new()
			sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sv.add_theme_constant_override("separation", 1)
			srow.add_child(sv)
			sv.add_child(_lbl(String(p.get("subject_label", pid)), 7, COL_TEXT))
			sv.add_child(_lbl("%d %s%s" % [eff, grade, " [ED]" if bool(p.get("is_edited", false)) else ""], 7, COL_MINT if verified else COL_GOLD))
			sv.add_child(_lbl("✓ Verified" if verified else "⚠ Off-Genre (x0.35)", 6, COL_MINT if verified else COL_PINK))

			var rem_btn := Button.new()
			rem_btn.text = "×"
			rem_btn.custom_minimum_size = Vector2(18, 18)
			rem_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			rem_btn.add_theme_font_size_override("font_size", 8)
			_style_btn(rem_btn, Color("#3b1a36"), COL_PINK, COL_PINK, 1)
			var cap_pid: String = pid
			rem_btn.pressed.connect(func() -> void:
				GameState.toggle_photo_in_portfolio(selected_portfolio_cat, cap_pid)
				_render_tab()
			)
			srow.add_child(rem_btn)
			grid.add_child(sc)
		else:
			var empty_btn := Button.new()
			empty_btn.text = "+ Add Photo"
			empty_btn.custom_minimum_size = Vector2(220, 62)
			empty_btn.add_theme_font_size_override("font_size", 8)
			_style_btn(empty_btn, Color("#161029"), Color("#564380"), COL_MUTED, 1)
			empty_btn.pressed.connect(func() -> void:
				portfolio_picker_open = not portfolio_picker_open
				_render_tab()
			)
			grid.add_child(empty_btn)

	# Inline Album Picker sorted by score descending
	if portfolio_picker_open:
		var pk_box := PanelContainer.new()
		pk_box.add_theme_stylebox_override("panel", _box(Color("#120d26"), COL_CYAN, 1, 6, 5))
		body_v.add_child(pk_box)
		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 3)
		pk_box.add_child(pv)

		var pk_hdr := HBoxContainer.new()
		pv.add_child(pk_hdr)
		pk_hdr.add_child(_lbl("ADD TO %s PORTFOLIO (sorted by score)" % cat_name.to_upper(), 6, COL_CYAN))
		var psp := Control.new()
		psp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pk_hdr.add_child(psp)
		var close_pk := Button.new()
		close_pk.text = "Done"
		close_pk.add_theme_font_size_override("font_size", 6)
		_style_btn(close_pk, COL_CARD, COL_VIOLET_LT, COL_TEXT, 1)
		close_pk.pressed.connect(func() -> void:
			portfolio_picker_open = false
			_render_tab()
		)
		pk_hdr.add_child(close_pk)

		var candidates: Array[Dictionary] = []
		for p: Dictionary in GameState.photo_album:
			var cid: String = String(p.get("id", ""))
			if not photo_ids.has(cid):
				candidates.append(p)
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return GameState.get_photo_effective_score(a) > GameState.get_photo_effective_score(b)
		)

		if candidates.is_empty():
			pv.add_child(_lbl("No other photos available. Shoot more with [C]!", 7, COL_MUTED))
		else:
			for p: Dictionary in candidates:
				var cid: String = String(p.get("id", ""))
				var eff: int = GameState.get_photo_effective_score(p)
				var grade: String = GameState.get_photo_grade(eff)
				var verified: bool = GameState.is_photo_tag_verified(p, selected_portfolio_cat)
				var prow := HBoxContainer.new()
				prow.add_theme_constant_override("separation", 6)
				pv.add_child(prow)
				prow.add_child(_make_photo_thumb(p, Vector2(36, 24)))
				var txt: String = "%s  •  %d (%s)  %s" % [String(p.get("subject_label", cid)), eff, grade, "✓" if verified else "⚠ Off-Genre"]
				var lbl := _lbl(txt, 7, COL_TEXT if verified else COL_MUTED)
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				prow.add_child(lbl)
				var add_b := Button.new()
				add_b.text = "ADD"
				add_b.add_theme_font_size_override("font_size", 6)
				_style_btn(add_b, COL_VIOLET, cat_col if verified else COL_GOLD, COL_TEXT, 1)
				var cap_cid: String = cid
				add_b.pressed.connect(func() -> void:
					var res: Dictionary = GameState.toggle_photo_in_portfolio(selected_portfolio_cat, cap_cid)
					if not bool(res.get("ok", false)):
						EventBus.toast_requested.emit(String(res.get("message", "Portfolio full.")), COL_PINK)
						portfolio_picker_open = false
					elif int(GameState.get_portfolio_summary(selected_portfolio_cat)["count"]) >= GameState.PORTFOLIO_MAX_SLOTS:
						portfolio_picker_open = false
					_render_tab()
				)
				prow.add_child(add_b)


# ---------------------------------------------------------------------------
# TAB 7: MAP
# ---------------------------------------------------------------------------

class MetroMapCanvas extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#100d24"))
		draw_rect(Rect2(0, 96, size.x, 40), Color("#16284c"))
		for x: int in range(0, int(size.x), 24):
			draw_line(Vector2(x, 108), Vector2(x + 12, 108), Color("#265d85"), 1.0)
			draw_line(Vector2(x + 8, 122), Vector2(x + 20, 122), Color("#ff5fa2", 0.35), 1.0)
		draw_line(Vector2(56, 54), Vector2(162, 66), Color("#45f0ff", 0.8), 2.0)
		draw_line(Vector2(162, 66), Vector2(262, 54), Color("#ff5fa2", 0.8), 2.0)
		draw_line(Vector2(162, 66), Vector2(68, 174), Color("#6d5b8c", 0.55), 2.0)
		draw_line(Vector2(162, 66), Vector2(168, 174), Color("#6d5b8c", 0.55), 2.0)
		draw_line(Vector2(262, 54), Vector2(268, 174), Color("#6d5b8c", 0.55), 2.0)
		draw_line(Vector2(168, 174), Vector2(168, 228), Color("#ffd166", 0.45), 2.0)

func _build_map_tab() -> void:
	var active_apt: Dictionary = GameState.get_active_apartment_def()
	var apt_name: String = String(active_apt.get("name", "Kadıköy Starter Loft"))
	var owned_cnt: int = GameState.owned_apartments.size()
	var total_apts: int = GameState.APARTMENT_CATALOG.size()
	var apt_desc: String = "Active: %s (%d/%d owned)" % [apt_name, owned_cnt, total_apts]
	var locs: Array[Dictionary] = [
		{"pos": Vector2(14, 38), "name": "Lofi Apt", "tag": "HERE", "col": COL_CYAN, "desc": apt_desc, "wip": false},
		{"pos": Vector2(118, 50), "name": "Galata", "tag": "ROOFTOP", "col": COL_PINK, "desc": "Kaan's sunset spot.", "wip": false},
		{"pos": Vector2(220, 38), "name": "Karaköy", "tag": "PIER", "col": COL_VIOLET_LT, "desc": "Cafés & Barista.", "wip": false},
		{"pos": Vector2(24, 160), "name": "Beşiktaş", "tag": "WIP", "col": Color("#554678"), "desc": "WIP street quests.", "wip": true},
		{"pos": Vector2(122, 160), "name": "Café Hub", "tag": "WIP", "col": Color("#554678"), "desc": "WIP remote work.", "wip": true},
		{"pos": Vector2(220, 160), "name": "Venue", "tag": "WIP", "col": Color("#554678"), "desc": "WIP concerts.", "wip": true},
		{"pos": Vector2(92, 218), "name": "Airport → Paris/Tokyo", "tag": "WIP", "col": Color("#554678"), "desc": "WIP plane travel!", "wip": true},
	]
	selected_map_idx = clampi(selected_map_idx, 0, locs.size() - 1)
	var mf := PanelContainer.new()
	mf.position = Vector2(0, 4); mf.size = Vector2(330, 270)
	mf.add_theme_stylebox_override("panel", _box(Color("#100d24"), COL_CYAN, 2, 2, 2))
	content_host.add_child(mf)
	var cv := MetroMapCanvas.new(); cv.custom_minimum_size = Vector2(326, 266); mf.add_child(cv)
	for i: int in range(locs.size()):
		var nd: Dictionary = locs[i]; var sel: bool = (i == selected_map_idx)
		var b := Button.new(); b.text = String(nd["name"]); b.position = nd["pos"]
		b.size = Vector2(150 if i == 6 else 82, 26); b.add_theme_font_size_override("font_size", 7)
		_style_btn(b, Color("#3a2863") if sel else COL_PANEL, COL_GOLD if sel else nd["col"], COL_MUTED if bool(nd["wip"]) else COL_TEXT, 2 if sel else 1)
		var pick: int = i
		b.pressed.connect(func() -> void: selected_map_idx = pick; _render_tab())
		cv.add_child(b)
	var sl: Dictionary = locs[selected_map_idx]
	var info := PanelContainer.new(); info.position = Vector2(340, 4); info.size = Vector2(140, 270)
	info.add_theme_stylebox_override("panel", _box(COL_PANEL, sl["col"], 2, 8, 8))
	content_host.add_child(info)
	var iv := VBoxContainer.new(); iv.add_theme_constant_override("separation", 5); info.add_child(iv)
	iv.add_child(_lbl(String(sl["tag"]), 7, sl["col"]))
	iv.add_child(_lbl(String(sl["name"]), 10, COL_GOLD))
	var d := _lbl(String(sl["desc"]), 8, COL_TEXT); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; iv.add_child(d)
