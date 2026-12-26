extends CanvasLayer
## Unified General Hub UI (640x360) — Neon Bosphorus v2
## Faithfully styled after Dilay's refs:
##   - image.png   : midnight navy-indigo halftone RPG Bag, pixel items, 6 surrounding equip slots, staggered quick-slots
##   - image_2.png : sakura-pink crescent moon, cherry blossoms & hanging star charms
##   - image_5.png : Stardew scrapbook NPC spread (portrait + pixel hearts + Loved/Liked gifts matrix)
##
## Integrated Tabs (ZERO empty stubs!): Bag | Wardrobe | Skills | NPCs | Map | Phone
## Hotkeys: [H] Hub, [I] Bag, [O] Wardrobe, [N] NPCs, [M] Map, [TAB]/[P] Phone, [ESC] Close.

const PaperDollScript: Script = preload("res://src/player/paper_doll.gd")
const HUB_BG: Texture2D = preload("res://assets/ui/bg/hub_bg_sakura_moon.png")
const HERO_PORTRAIT: Texture2D = preload("res://assets/textures/portrait_hero.png")
const KAAN_PORTRAIT: Texture2D = preload("res://assets/textures/portrait_kaan.png")
const BARISTA_PORTRAIT: Texture2D = preload("res://assets/textures/portrait_barista.png")
const MOCHI_PORTRAIT: Texture2D = preload("res://assets/ui/icons/portrait_mochi.png")

const CameraRes = preload("res://src/resources/camera_resource.gd")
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
	"map": "res://assets/ui/icons/tab_map.png",
	"phone": "res://assets/ui/icons/tab_phone.png",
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

enum HubTab {
	BAG,
	WARDROBE,
	SKILLS,
	NPCS,
	MAP,
	PHONE,
}

const TAB_DEFS: Array[Dictionary] = [
	{"label": "Bag", "icon": "bag"},
	{"label": "Look", "icon": "wardrobe"},
	{"label": "Skills", "icon": "skills"},
	{"label": "NPCs", "icon": "npcs"},
	{"label": "Map", "icon": "map"},
	{"label": "Phone", "icon": "phone"},
]

const WARDROBE_CATS: Array[Dictionary] = [
	{"key": "body", "label": "Body"},
	{"key": "eyes", "label": "Eyes"},
	{"key": "mouth", "label": "Mouth"},
	{"key": "hair", "label": "Hair"},
	{"key": "top", "label": "Top"},
	{"key": "bottom", "label": "Bottom"},
	{"key": "footwear", "label": "Shoes"},
	{"key": "headwear", "label": "Hat"},
]
const OPTIONAL_SLOTS: Array[String] = ["hair", "top", "bottom", "footwear", "headwear"]

const COL_BG: Color = Color("#100d24")
const COL_PANEL: Color = Color("#1b1536")
const COL_CARD: Color = Color("#241b45")
const COL_VIOLET: Color = Color("#4a3370")
const COL_VIOLET_LT: Color = Color("#7e5bb5")
const COL_PINK: Color = Color("#ff529d")
const COL_SAKURA: Color = Color("#ffa6cf")
const COL_PEACH_TAB: Color = Color("#e8a87c")
const COL_CYAN: Color = Color("#45f0ff")
const COL_GOLD: Color = Color("#ffd166")
const COL_MINT: Color = Color("#5ef2b3")
const COL_TEXT: Color = Color("#fff4fc")
const COL_MUTED: Color = Color("#9b8dbf")

var root_ctrl: Control
var bg_rect: TextureRect
var shell_panel: PanelContainer
var content_host: Control
var wallet_lbl: Label
var tab_btns: Array[Button] = []

var active_tab: HubTab = HubTab.BAG
var selected_slot: int = 0
var mini_doll: Node2D
var preview_dir: int = 0
var preview_walking: bool = true
var wardrobe_cat: String = "hair"
var wardrobe_status: String = ""
var selected_npc_idx: int = 0
var selected_map_idx: int = 0
var phone_subtab: int = 0 # 0=Album, 1=Quests, 2=$1M, 3=Shop
var wardrobe_catalog: Dictionary = {}
var _tex_cache: Dictionary = {}


func _ready() -> void:
	layer = 20
	wardrobe_catalog = GameState.load_wardrobe_catalog()
	_preload_textures()
	_build_shell()
	root_ctrl.visible = false
	EventBus.hub_toggled.connect(_on_hub_toggled)
	EventBus.wardrobe_toggled.connect(_on_wardrobe_shortcut)
	EventBus.phone_toggled.connect(_on_phone_shortcut)
	EventBus.inventory_changed.connect(_refresh_if_open)
	EventBus.money_changed.connect(func(_t: int, _d: int) -> void: _refresh_if_open())
	EventBus.appearance_changed.connect(_on_appearance_changed)
	EventBus.photo_captured.connect(func(_e: Dictionary) -> void: _refresh_if_open())
	EventBus.quest_accepted.connect(func(_a: Variant, _b: Variant) -> void: _refresh_if_open())
	EventBus.quest_completed.connect(func(_a: Variant, _b: Variant) -> void: _refresh_if_open())
	EventBus.camera_equipped.connect(func(_a: Variant) -> void: _refresh_if_open())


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


func _process(delta: float) -> void:
	if root_ctrl != null and root_ctrl.visible and mini_doll != null:
		mini_doll.call("set_walking", preview_walking and active_tab == HubTab.WARDROBE, delta)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.input_mode == GameState.InputMode.CODING or GameState.input_mode == GameState.InputMode.DIALOGUE:
		return
	if event.is_action_pressed("hub_toggle"):
		_toggle_tab(active_tab)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("bag_toggle"):
		_toggle_tab(HubTab.BAG)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("npc_toggle"):
		_toggle_tab(HubTab.NPCS)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map_toggle"):
		_toggle_tab(HubTab.MAP)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("wardrobe_toggle"):
		_toggle_tab(HubTab.WARDROBE)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("phone_toggle"):
		_toggle_tab(HubTab.PHONE)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and root_ctrl.visible:
		_set_open(false)
		get_viewport().set_input_as_handled()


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


func _on_wardrobe_shortcut(open_req: bool) -> void:
	if open_req and not root_ctrl.visible and GameState.input_mode == GameState.InputMode.EXPLORE:
		# Keep WardrobeUI node intact for legacy tests, open integrated Hub Look tab via signal only if requested directly
		return


func _on_phone_shortcut(_open_req: bool) -> void:
	return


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


func _on_appearance_changed(new_app: Dictionary) -> void:
	if mini_doll != null:
		mini_doll.call("apply_appearance", new_app)
	_refresh_if_open()


# ---------------------------------------------------------------------------
# Styled Pixel Widget Helpers (no ugly default grey Godot buttons!)
# ---------------------------------------------------------------------------

func _box(bg: Color, border: Color, bw: int = 1, pad_h: int = 5, pad_v: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


func _style_btn(btn: Button, bg: Color, border: Color, text_col: Color = COL_TEXT, bw: int = 1, hover_bg: Color = Color(0, 0, 0, 0)) -> void:
	var hbg: Color = hover_bg if hover_bg.a > 0.0 else bg.lightened(0.18)
	btn.add_theme_stylebox_override("normal", _box(bg, border, bw, 5, 3))
	btn.add_theme_stylebox_override("hover", _box(hbg, COL_CYAN, bw, 5, 3))
	btn.add_theme_stylebox_override("pressed", _box(bg.darkened(0.2), COL_PINK, bw, 5, 3))
	btn.add_theme_stylebox_override("focus", _box(bg, COL_CYAN, bw, 5, 3))
	btn.add_theme_stylebox_override("disabled", _box(Color("#151126"), Color("#342852"), 1, 5, 3))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", COL_TEXT)
	btn.add_theme_color_override("font_pressed_color", COL_GOLD)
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
# Shell: Full-bleed Sakura Moon Halftone Background + Chunky Folder Tabs!
# ---------------------------------------------------------------------------

func _build_shell() -> void:
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_ctrl)

	bg_rect = TextureRect.new()
	bg_rect.texture = HUB_BG
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root_ctrl.add_child(bg_rect)

	# Dark translucent reading glass backing over the sakura moon
	var dim := ColorRect.new()
	dim.position = Vector2(18, 38)
	dim.size = Vector2(604, 304)
	dim.color = Color(0.06, 0.05, 0.14, 0.80)
	root_ctrl.add_child(dim)

	# Top folder tab strip sitting directly on the gold/pink rule (image.png!)
	tab_btns.clear()
	var tx: float = 28.0
	for i: int in range(TAB_DEFS.size()):
		var def: Dictionary = TAB_DEFS[i]
		var btn := Button.new()
		btn.text = " " + String(def["label"])
		btn.icon = _icon(String(def["icon"]))
		btn.expand_icon = false
		btn.position = Vector2(tx, 10)
		btn.size = Vector2(76, 28)
		btn.add_theme_font_size_override("font_size", 9)
		var idx: int = i
		btn.pressed.connect(func() -> void:
			active_tab = idx as HubTab
			_render_tab()
		)
		root_ctrl.add_child(btn)
		tab_btns.append(btn)
		tx += 79.0

	# Wallet coin readout + Close X button
	var coin_ic := _make_icon_rect(_icon("coin"), Vector2(14, 14))
	coin_ic.position = Vector2(512, 17)
	root_ctrl.add_child(coin_ic)

	wallet_lbl = _lbl("$250", 10, COL_GOLD)
	wallet_lbl.position = Vector2(529, 16)
	wallet_lbl.size = Vector2(64, 16)
	root_ctrl.add_child(wallet_lbl)

	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.position = Vector2(594, 13)
	close_btn.custom_minimum_size = Vector2(24, 22)
	close_btn.size = Vector2(24, 22)
	close_btn.add_theme_font_size_override("font_size", 10)
	_style_btn(close_btn, Color("#3a1b4a"), COL_PINK, COL_TEXT, 1)
	close_btn.add_theme_stylebox_override("normal", _box(Color("#3a1b4a"), COL_PINK, 1, 2, 0))
	close_btn.add_theme_stylebox_override("hover", _box(Color("#5c2463"), COL_CYAN, 1, 2, 0))
	close_btn.pressed.connect(func() -> void: _set_open(false))
	root_ctrl.add_child(close_btn)

	# Warm gold/sakura folder divider bar with pixel end-caps (image.png!)
	var rule := ColorRect.new()
	rule.position = Vector2(18, 38)
	rule.size = Vector2(604, 3)
	rule.color = COL_PEACH_TAB
	root_ctrl.add_child(rule)
	var cap_l := ColorRect.new()
	cap_l.position = Vector2(18, 38)
	cap_l.size = Vector2(10, 3)
	cap_l.color = COL_PINK
	root_ctrl.add_child(cap_l)
	var cap_r := ColorRect.new()
	cap_r.position = Vector2(612, 38)
	cap_r.size = Vector2(10, 3)
	cap_r.color = COL_PINK
	root_ctrl.add_child(cap_r)

	# Bottom border frame matching sakura-gold aesthetic
	shell_panel = PanelContainer.new()
	shell_panel.position = Vector2(18, 41)
	shell_panel.custom_minimum_size = Vector2(604, 302)
	shell_panel.size = Vector2(604, 302)
	shell_panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.06, 0.19, 0.86), Color("#6d4b96"), 2, 10, 8))
	root_ctrl.add_child(shell_panel)

	content_host = Control.new()
	content_host.custom_minimum_size = Vector2(580, 282)
	content_host.size = Vector2(580, 282)
	shell_panel.add_child(content_host)

	# Tiny bottom key hint strip
	var kh := _lbl("[H] Hub  [I] Bag  [O] Look  [N] NPCs  [M] Map  [TAB] Phone  [ESC] Close", 7, COL_MUTED)
	kh.position = Vector2(18, 346)
	kh.size = Vector2(604, 12)
	kh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_ctrl.add_child(kh)


func _render_tab() -> void:
	for c: Node in content_host.get_children():
		c.queue_free()
	mini_doll = null
	wallet_lbl.text = "%d" % GameState.money

	for i: int in range(tab_btns.size()):
		var sel: bool = (i == int(active_tab))
		var b: Button = tab_btns[i]
		b.position.y = 8.0 if sel else 12.0
		b.size.y = 30.0 if sel else 26.0
		if sel:
			_style_btn(b, COL_PEACH_TAB, COL_GOLD, COL_BG, 2, Color("#f2bd94"))
		else:
			_style_btn(b, Color("#2b1e4a"), Color("#6d4b96"), COL_TEXT, 1, Color("#3e2c69"))

	match active_tab:
		HubTab.BAG: _build_bag_tab()
		HubTab.WARDROBE: _build_wardrobe_tab()
		HubTab.SKILLS: _build_skills_tab()
		HubTab.NPCS: _build_npcs_tab()
		HubTab.MAP: _build_map_tab()
		HubTab.PHONE: _build_phone_tab()


func _add_doll_stage(parent: Control, pos: Vector2, sz: Vector2, scale_v: float = 1.0) -> void:
	var stage := Control.new()
	stage.position = pos
	stage.size = sz
	stage.clip_contents = true
	parent.add_child(stage)

	# Dark oval ground shadow (image.png!)
	var shadow := Panel.new()
	shadow.position = Vector2(sz.x * 0.5 - 26, sz.y - 20)
	shadow.size = Vector2(52, 12)
	var sh_s := StyleBoxFlat.new()
	sh_s.bg_color = Color(0.03, 0.02, 0.09, 0.72)
	sh_s.set_corner_radius_all(8)
	shadow.add_theme_stylebox_override("panel", sh_s)
	stage.add_child(shadow)

	mini_doll = Node2D.new()
	mini_doll.set_script(PaperDollScript)
	mini_doll.position = Vector2(sz.x * 0.5, sz.y - 14.0)
	mini_doll.scale = Vector2(scale_v, scale_v)
	stage.add_child(mini_doll)
	mini_doll.call("apply_appearance", GameState.appearance)
	mini_doll.call("set_facing_direction", preview_dir)


# ---------------------------------------------------------------------------
# TAB 1: BAG — RPG Inventory inspired directly by image.png!
# ---------------------------------------------------------------------------

func _build_bag_tab() -> void:
	# Left Column: Decorated Heroine Name Banner + 6 Equip Silhouette Slots + Doll + Bars
	var name_bar := _lbl("─ ✦  Dilay  ✦ ─", 10, COL_PEACH_TAB)
	name_bar.position = Vector2(0, 0)
	name_bar.size = Vector2(182, 16)
	name_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content_host.add_child(name_bar)

	# 3 equip slots on LEFT, Doll center, 3 equip slots on RIGHT (image.png exact layout!)
	var left_slots: Array[Array] = [
		["headwear", "slot_hat", "Hat"],
		["hair", "slot_hair", "Hair"],
		["top", "slot_top", "Top"],
	]
	var right_slots: Array[Array] = [
		["bottom", "slot_bottom", "Bottom"],
		["footwear", "slot_shoes", "Shoes"],
		["accessory_body", "slot_acc", "Acc"],
	]
	for idx: int in range(3):
		_add_equip_slot_btn(content_host, Vector2(4, 24 + idx * 42), left_slots[idx])
		_add_equip_slot_btn(content_host, Vector2(142, 24 + idx * 42), right_slots[idx])

	_add_doll_stage(content_host, Vector2(42, 20), Vector2(96, 132), 0.96)

	# HP / FOOD / ENERGY chunky RPG meter strip
	var bars_box := PanelContainer.new()
	bars_box.position = Vector2(2, 158)
	bars_box.size = Vector2(176, 56)
	bars_box.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_VIOLET_LT, 1, 6, 4))
	content_host.add_child(bars_box)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	bars_box.add_child(bv)
	_pixel_meter(bv, "HP", GameState.health, GameState.max_health, COL_PINK)
	_pixel_meter(bv, "FD", GameState.hunger, GameState.max_hunger, COL_GOLD)
	_pixel_meter(bv, "EN", GameState.energy, GameState.max_energy, COL_CYAN)

	# 2x2 RPG Icon Stat Grid (image.png bottom-left!)
	var stats_box := PanelContainer.new()
	stats_box.position = Vector2(2, 220)
	stats_box.size = Vector2(176, 56)
	stats_box.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_VIOLET, 1, 6, 5))
	content_host.add_child(stats_box)

	var sg := GridContainer.new()
	sg.columns = 2
	sg.add_theme_constant_override("h_separation", 8)
	sg.add_theme_constant_override("v_separation", 4)
	stats_box.add_child(sg)
	_mini_stat(sg, "stat_code", "LV %d" % GameState.get_coding_skill_level(), COL_CYAN)
	_mini_stat(sg, "stat_photo", "LV %d" % (1 + int(GameState.photo_skill_xp / 50)), COL_PINK)
	_mini_stat(sg, "stat_net", "NET T%d" % GameState.get_networking_tier(), COL_GOLD)
	_mini_stat(sg, "coin", "REP %d" % GameState.reputation, COL_MINT)

	# Center: Warm Gold-Beveled 6x4 Inventory Grid (actual pixel-art item icons!)
	var grid_frame := PanelContainer.new()
	grid_frame.position = Vector2(190, 4)
	grid_frame.size = Vector2(262, 182)
	grid_frame.add_theme_stylebox_override("panel", _box(Color("#1e1639"), COL_PEACH_TAB, 2, 6, 6))
	content_host.add_child(grid_frame)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid_frame.add_child(grid)

	for i: int in range(24):
		var locked: bool = (i >= GameState.bag_slots)
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(39, 39)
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
				ir.position = Vector2(6, 5)
				slot_btn.add_child(ir)
			if qty > 1:
				var ql := _lbl("%d" % qty, 8, COL_GOLD)
				ql.position = Vector2(24, 24)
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

	# Bottom Center: Selected Item Inspection Box (image.png framed icon + [Name] + Use!)
	var detail := PanelContainer.new()
	detail.position = Vector2(190, 194)
	detail.size = Vector2(262, 82)
	detail.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PEACH_TAB, 2, 8, 6))
	content_host.add_child(detail)

	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	detail.add_child(dh)

	if selected_slot >= 0 and selected_slot < GameState.inventory.size():
		var e: Dictionary = GameState.inventory[selected_slot]
		var iid: String = String(e.get("id", ""))
		var d: Dictionary = Dictionary(GameState.ITEM_CATALOG.get(iid, {}))
		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(46, 46)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_box.add_theme_stylebox_override("panel", _box(Color("#322359"), Color(String(d.get("color", "#45f0ff"))), 1, 5, 5))
		var big_ic := _make_icon_rect(_item_icon(iid), Vector2(32, 32))
		ic_box.add_child(big_ic)
		dh.add_child(ic_box)

		var dv := VBoxContainer.new()
		dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dv.add_theme_constant_override("separation", 2)
		dh.add_child(dv)

		var nm := _lbl("[%s]  x%d" % [String(d.get("name", iid)), int(e.get("qty", 1))], 9, COL_GOLD)
		dv.add_child(nm)

		var desc := _lbl(String(d.get("desc", "")), 8, COL_TEXT)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dv.add_child(desc)

		var kind_lbl := _lbl("Type: %s" % String(d.get("kind", "item")).to_upper(), 7, COL_SAKURA)
		dv.add_child(kind_lbl)

		var use_btn := Button.new()
		use_btn.text = "USE" if String(d.get("kind", "")) == "food" else ("GIFT" if String(d.get("kind", "")) == "gift" else "INFO")
		use_btn.custom_minimum_size = Vector2(44, 30)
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
		var empty_l := _lbl("Empty slot — buy snacks or earn gear!", 8, COL_MUTED)
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dh.add_child(empty_l)

	# Right Column: Staggered Quick-Slots (image.png red/purple/grey!) + Bag Upgrade + Quick Order
	var qs_lbl := _lbl("QUICK USE", 8, COL_SAKURA)
	qs_lbl.position = Vector2(464, 4)
	content_host.add_child(qs_lbl)

	var quick_defs: Array[Dictionary] = [
		{"id": "simit", "pos": Vector2(462, 20), "bg": Color("#6b1f3b"), "bd": COL_PINK},
		{"id": "cay_cup", "pos": Vector2(500, 32), "bg": Color("#442466"), "bd": Color("#b478ff")},
		{"id": "mochi_treat", "pos": Vector2(538, 44), "bg": Color("#21384f"), "bd": COL_CYAN},
	]
	for qd: Dictionary in quick_defs:
		var qid: String = String(qd["id"])
		var has_it: bool = _count_item(qid) > 0
		var qb := Button.new()
		qb.position = qd["pos"]
		qb.size = Vector2(36, 36)
		qb.disabled = not has_it
		_style_btn(qb, qd["bg"], qd["bd"] if has_it else Color("#3c305c"), COL_TEXT, 2)
		var qir := _make_icon_rect(_item_icon(qid), Vector2(24, 24))
		qir.position = Vector2(6, 5)
		qir.modulate.a = 1.0 if has_it else 0.35
		qb.add_child(qir)
		qb.pressed.connect(func() -> void:
			var fi: int = _find_item_slot(qid)
			if fi >= 0:
				GameState.use_item(fi)
				_render_tab()
		)
		content_host.add_child(qb)

	# Bag Expansion Card
	var bag_card := PanelContainer.new()
	bag_card.position = Vector2(462, 92)
	bag_card.size = Vector2(114, 78)
	bag_card.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_GOLD, 1, 6, 5))
	content_host.add_child(bag_card)

	var bcv := VBoxContainer.new()
	bcv.add_theme_constant_override("separation", 3)
	bag_card.add_child(bcv)
	bcv.add_child(_lbl("BAG %d / %d" % [GameState.inventory.size(), GameState.bag_slots], 8, COL_GOLD))

	var bbar := ProgressBar.new()
	bbar.max_value = 24.0
	bbar.value = float(GameState.bag_slots)
	bbar.show_percentage = false
	bbar.custom_minimum_size = Vector2(0, 6)
	bbar.add_theme_stylebox_override("background", _box(Color("#120d21"), Color("#3e2e66"), 0, 0, 0))
	bbar.add_theme_stylebox_override("fill", _box(COL_GOLD, COL_GOLD, 0, 0, 0))
	bcv.add_child(bbar)

	var next_cost: int = GameState.get_bag_next_cost()
	var up_btn := Button.new()
	if next_cost > 0:
		up_btn.text = "+8 Slots ($%d)" % next_cost
		up_btn.pressed.connect(func() -> void:
			if not GameState.upgrade_bag():
				EventBus.toast_requested.emit("Need $%d to expand bag!" % next_cost, COL_PINK)
		)
	else:
		up_btn.text = "MAXED 24/24"
		up_btn.disabled = true
	up_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(up_btn, Color("#3e2861"), COL_GOLD, COL_GOLD, 1)
	bcv.add_child(up_btn)

	# Quick Order card
	var buy_card := PanelContainer.new()
	buy_card.position = Vector2(462, 178)
	buy_card.size = Vector2(114, 98)
	buy_card.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PINK, 1, 6, 5))
	content_host.add_child(buy_card)

	var qbv := VBoxContainer.new()
	qbv.add_theme_constant_override("separation", 3)
	buy_card.add_child(qbv)
	qbv.add_child(_lbl("QUICK BUY", 8, COL_CYAN))
	for item_id: String in ["simit", "cay_cup", "mochi_treat"]:
		var def: Dictionary = GameState.ITEM_CATALOG[item_id] as Dictionary
		var price: int = int(def["price"])
		var bb := Button.new()
		bb.text = " %s $%d" % [String(def["name"]), price]
		bb.icon = _item_icon(item_id)
		bb.expand_icon = true
		bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bb.custom_minimum_size = Vector2(0, 22)
		bb.add_theme_font_size_override("font_size", 7)
		_style_btn(bb, COL_CARD, COL_VIOLET_LT, COL_TEXT, 1)
		bb.pressed.connect(func() -> void:
			if GameState.money < price:
				EventBus.toast_requested.emit("Need $%d!" % price, COL_PINK)
				return
			if GameState.add_item(item_id, 1):
				GameState.money -= price
				EventBus.money_changed.emit(GameState.money, -price)
				EventBus.toast_requested.emit("Bought %s!" % String(def["name"]), COL_CYAN)
		)
		qbv.add_child(bb)


func _add_equip_slot_btn(parent: Control, pos: Vector2, info: Array) -> void:
	var slot_key: String = String(info[0])
	var icon_key: String = String(info[1])
	var equipped_val: String = String(GameState.appearance.get(slot_key, ""))
	var is_on: bool = not equipped_val.is_empty()
	var b := Button.new()
	b.position = pos
	b.size = Vector2(36, 36)
	b.tooltip_text = "%s: %s" % [String(info[2]), equipped_val if is_on else "Empty"]
	_style_btn(b, Color("#2f2152") if is_on else Color("#18122b"), COL_PEACH_TAB if is_on else Color("#4a3873"), COL_TEXT, 1)
	var ir := _make_icon_rect(_icon(icon_key), Vector2(22, 22))
	ir.position = Vector2(7, 7)
	ir.modulate = COL_SAKURA if is_on else Color(0.65, 0.56, 0.85, 0.65)
	b.add_child(ir)
	b.pressed.connect(func() -> void:
		if slot_key != "accessory_body":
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


func _find_item_slot(iid: String) -> int:
	for i: int in range(GameState.inventory.size()):
		if String(GameState.inventory[i].get("id", "")) == iid:
			return i
	return -1


# ---------------------------------------------------------------------------
# TAB 2: WARDROBE — Real Integrated 4-Dir Fitting Mirror (no stub!)
# ---------------------------------------------------------------------------

func _build_wardrobe_tab() -> void:
	var left_card := PanelContainer.new()
	left_card.position = Vector2(0, 2)
	left_card.size = Vector2(176, 274)
	left_card.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PINK, 1, 6, 6))
	content_host.add_child(left_card)

	_add_doll_stage(content_host, Vector2(12, 22), Vector2(152, 184), 1.48)

	var dir_names: Array[String] = ["FRONT", "LEFT", "BACK", "RIGHT"]
	var rot_l := Button.new()
	rot_l.text = "◀"
	rot_l.position = Vector2(14, 214)
	rot_l.size = Vector2(36, 22)
	_style_btn(rot_l, COL_CARD, COL_CYAN, COL_CYAN, 1)
	rot_l.pressed.connect(func() -> void:
		preview_dir = (preview_dir + 3) % 4
		_render_tab()
	)
	content_host.add_child(rot_l)

	var d_lbl := _lbl(dir_names[preview_dir], 8, COL_GOLD)
	d_lbl.position = Vector2(54, 218)
	d_lbl.size = Vector2(68, 16)
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content_host.add_child(d_lbl)

	var rot_r := Button.new()
	rot_r.text = "▶"
	rot_r.position = Vector2(126, 214)
	rot_r.size = Vector2(36, 22)
	_style_btn(rot_r, COL_CARD, COL_CYAN, COL_CYAN, 1)
	rot_r.pressed.connect(func() -> void:
		preview_dir = (preview_dir + 1) % 4
		_render_tab()
	)
	content_host.add_child(rot_r)

	var walk_btn := Button.new()
	walk_btn.text = "Anim: %s" % ("WALK" if preview_walking else "IDLE")
	walk_btn.position = Vector2(14, 244)
	walk_btn.size = Vector2(148, 22)
	walk_btn.add_theme_font_size_override("font_size", 8)
	_style_btn(walk_btn, COL_VIOLET if preview_walking else COL_CARD, COL_SAKURA, COL_TEXT, 1)
	walk_btn.pressed.connect(func() -> void:
		preview_walking = not preview_walking
		_render_tab()
	)
	content_host.add_child(walk_btn)

	# Right: Category grid + eye swatches + v4 active items list!
	var right_card := PanelContainer.new()
	right_card.position = Vector2(188, 2)
	right_card.size = Vector2(388, 274)
	right_card.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PEACH_TAB, 1, 8, 8))
	content_host.add_child(right_card)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 5)
	right_card.add_child(rv)

	var cats := GridContainer.new()
	cats.columns = 4
	cats.add_theme_constant_override("h_separation", 4)
	cats.add_theme_constant_override("v_separation", 4)
	rv.add_child(cats)
	for c: Dictionary in WARDROBE_CATS:
		var ck: String = String(c["key"])
		var cb := Button.new()
		cb.text = String(c["label"])
		cb.custom_minimum_size = Vector2(88, 22)
		cb.add_theme_font_size_override("font_size", 8)
		_style_btn(cb, COL_PINK if ck == wardrobe_cat else COL_CARD, COL_GOLD if ck == wardrobe_cat else COL_VIOLET_LT, COL_BG if ck == wardrobe_cat else COL_TEXT, 1)
		cb.pressed.connect(func() -> void:
			wardrobe_cat = ck
			_render_tab()
		)
		cats.add_child(cb)

	# Eye color swatches when Eyes tab active
	if wardrobe_cat == "eyes":
		var er := HBoxContainer.new()
		er.add_theme_constant_override("separation", 4)
		er.add_child(_lbl("Iris:", 8, COL_SAKURA))
		for ec_v: Variant in Array(wardrobe_catalog.get("eye_colors", [])):
			if ec_v is Dictionary:
				var ec := ec_v as Dictionary
				var hx: String = String(ec.get("hex", "#FF1E8E"))
				var sw := Button.new()
				sw.custom_minimum_size = Vector2(22, 18)
				_style_btn(sw, Color(hx), Color.WHITE, Color.WHITE, 1)
				sw.pressed.connect(func() -> void:
					GameState.set_eye_color(hx)
					wardrobe_status = "Iris: %s" % String(ec.get("name", hx))
				)
				er.add_child(sw)
		rv.add_child(er)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(scroll)

	var items_v := VBoxContainer.new()
	items_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_v.add_theme_constant_override("separation", 3)
	scroll.add_child(items_v)

	var eq_id: String = String(GameState.appearance.get(wardrobe_cat, ""))
	if wardrobe_cat == "body":
		for bv_v: Variant in Array(wardrobe_catalog.get("bodies", [])):
			if bv_v is Dictionary:
				var bd := bv_v as Dictionary
				var bid: String = String(bd.get("id", ""))
				items_v.add_child(_wardrobe_row(String(bd.get("name", bid)), bid == eq_id, true, 0, bid, wardrobe_cat))
	else:
		if OPTIONAL_SLOTS.has(wardrobe_cat):
			var none_b := Button.new()
			none_b.text = ("✓ None / Unequip" if eq_id.is_empty() else "  None / Unequip")
			none_b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			none_b.add_theme_font_size_override("font_size", 8)
			_style_btn(none_b, Color("#241b40"), COL_VIOLET, COL_MUTED, 1)
			none_b.pressed.connect(func() -> void:
				GameState.set_appearance_slot(wardrobe_cat, "")
				wardrobe_status = "Unequipped %s" % wardrobe_cat
			)
			items_v.add_child(none_b)
		var shown: int = 0
		for it_v: Variant in Array(wardrobe_catalog.get("items", [])):
			if not (it_v is Dictionary):
				continue
			var it := it_v as Dictionary
			if String(it.get("slot", "")) != wardrobe_cat:
				continue
			if String(it.get("status", "legacy_pending_v4")) != "new_v4":
				continue
			var iid: String = String(it.get("id", ""))
			var price: int = int(it.get("price_usd", 0))
			var owned: bool = (price <= 0) or GameState.owned_wardrobe_ids.has(iid)
			items_v.add_child(_wardrobe_row(String(it.get("name", iid)), iid == eq_id, owned, price, iid, wardrobe_cat))
			shown += 1
		if shown == 0:
			items_v.add_child(_lbl("Pending v4 AI art batch (refs parked safely in legacy_ref/).", 8, COL_MUTED))

	var st := _lbl(wardrobe_status if not wardrobe_status.is_empty() else "Showing active v4 4-dir assets only (25/36 complete).", 7, COL_CYAN)
	rv.add_child(st)


func _wardrobe_row(nm: String, is_eq: bool, owned: bool, price: int, iid: String, slot: String) -> Button:
	var b := Button.new()
	b.text = "%s   %s" % [nm, "[ON]" if is_eq else ("[OWNED]" if owned else "[$%d]" % price)]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 22)
	b.add_theme_font_size_override("font_size", 8)
	_style_btn(
		b,
		Color("#342a63") if is_eq else COL_CARD,
		COL_MINT if is_eq else (COL_VIOLET_LT if owned else COL_GOLD),
		COL_MINT if is_eq else (COL_TEXT if owned else COL_GOLD),
		1
	)
	b.pressed.connect(func() -> void:
		if is_eq and OPTIONAL_SLOTS.has(slot):
			GameState.set_appearance_slot(slot, "")
			wardrobe_status = "Removed: %s" % nm
		elif owned:
			GameState.set_appearance_slot(slot, iid)
			wardrobe_status = "Equipped: %s" % nm
		elif GameState.buy_or_equip_wardrobe_item(iid, slot, price):
			wardrobe_status = "Bought: %s" % nm
		else:
			wardrobe_status = "Need $%d!" % price
	)
	return b


# ---------------------------------------------------------------------------
# TAB 3: SKILLS — Live XP Bars with Icons + WIP Placeholders
# ---------------------------------------------------------------------------

func _build_skills_tab() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(4, 4)
	grid.size = Vector2(572, 268)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	content_host.add_child(grid)

	var entries: Array[Dictionary] = [
		{"name": "Coding", "icon": "stat_code", "lvl": GameState.get_coding_skill_level(), "xp": GameState.coding_skill_xp % 50, "max": 50, "col": COL_CYAN, "perk": "+8% Terminal payout / lv • Sprint v2"},
		{"name": "Photography", "icon": "stat_photo", "lvl": 1 + int(GameState.photo_skill_xp / 50), "xp": GameState.photo_skill_xp % 50, "max": 50, "col": COL_PINK, "perk": "+$12 NeonLab edit bonus / lv"},
		{"name": "Networking", "icon": "stat_net", "lvl": GameState.get_networking_tier(), "xp": mini(GameState.networking, 100), "max": 100, "col": COL_GOLD, "perk": "x%.2f quest & gig payout mult" % GameState.get_networking_payout_multiplier()},
		{"name": "Drums / Rhythm", "icon": "skills", "lvl": 0, "xp": 0, "max": 100, "col": Color("#6d5b8c"), "perk": "WIP — bedroom drum kit minigame"},
		{"name": "Çay & Cooking", "icon": "skills", "lvl": 0, "xp": 0, "max": 100, "col": Color("#6d5b8c"), "perk": "WIP — Tavşan Kanı brewing minigame"},
		{"name": "Street Smarts", "icon": "map", "lvl": 0, "xp": 0, "max": 100, "col": Color("#6d5b8c"), "perk": "WIP — Beşiktaş & concert sneak-in"},
	]
	for e: Dictionary in entries:
		var is_wip: bool = String(e["perk"]).begins_with("WIP")
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(278, 82)
		card.add_theme_stylebox_override("panel", _box(COL_PANEL, Color("#403161") if is_wip else e["col"], 2 if not is_wip else 1, 10, 8))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(40, 40)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_box.add_theme_stylebox_override("panel", _box(Color("#150f29"), Color("#3e305f") if is_wip else e["col"], 1, 6, 6))
		var ir := _make_icon_rect(_icon(String(e["icon"])), Vector2(24, 24))
		ir.modulate.a = 0.45 if is_wip else 1.0
		ic_box.add_child(ir)
		row.add_child(ic_box)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 4)
		row.add_child(v)

		var hdr := HBoxContainer.new()
		hdr.add_child(_lbl(String(e["name"]), 10, COL_MUTED if is_wip else COL_TEXT))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.add_child(sp)
		hdr.add_child(_lbl("WIP" if is_wip else "Lv.%d" % int(e["lvl"]), 9, COL_MUTED if is_wip else e["col"]))
		v.add_child(hdr)

		var bar := ProgressBar.new()
		bar.max_value = float(e["max"])
		bar.value = float(e["xp"])
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 9)
		bar.add_theme_stylebox_override("background", _box(Color("#100c20"), Color("#3b2d5c"), 1, 0, 0))
		bar.add_theme_stylebox_override("fill", _box(e["col"], e["col"], 0, 0, 0))
		v.add_child(bar)

		var meta := _lbl(String(e["perk"]) if is_wip else "%d/%d XP  •  %s" % [int(e["xp"]), int(e["max"]), String(e["perk"])], 7, COL_MUTED)
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(meta)
		grid.add_child(card)


# ---------------------------------------------------------------------------
# TAB 4: NPCs — Stardew Scrapbook Contacts Spread (image_5.png!)
# ---------------------------------------------------------------------------

func _build_npcs_tab() -> void:
	var npcs: Array[Dictionary] = [
		{"id": "mochi", "name": "Mochi", "role": "Apartment Cat", "loc": "Lofi Apt", "portrait": MOCHI_PORTRAIT, "bio": "Chaotic midnight tuxedo cat. Loves naps near the warm lamp & salmon snacks!", "loved": ["mochi_treat"], "gift_id": "mochi_treat", "wip": false},
		{"id": "kaan", "name": "Kaan", "role": "Indie Photographer", "loc": "Galata Rooftop", "portrait": KAAN_PORTRAIT, "bio": "Shoots analog film across Beyoğlu. Gives rooftop quests & networking XP.", "loved": ["film_roll"], "gift_id": "", "wip": false},
		{"id": "barista", "name": "Barista", "role": "Karaköy Café", "loc": "Karaköy Pier", "portrait": BARISTA_PORTRAIT, "bio": "Brews hot tavşan kanı çay & whispers about late-night freelance gigs.", "loved": ["cay_cup"], "gift_id": "", "wip": false},
		{"id": "simitci", "name": "Simitçi Dayı", "role": "Beşiktaş Street", "loc": "Beşiktaş (WIP)", "portrait": null, "bio": "WIP — Morning side-quests for pocket money.", "loved": [], "gift_id": "", "wip": true},
		{"id": "promoter", "name": "Concert Promoter", "loc": "Venue (WIP)", "role": "Nightlife Scene", "portrait": null, "bio": "WIP — Sneak your camera into live shows!", "loved": [], "gift_id": "", "wip": true},
		{"id": "intl", "name": "Paris / Tokyo", "loc": "Airport (WIP)", "role": "Travel Contacts", "portrait": null, "bio": "WIP — International editorial shoots.", "loved": [], "gift_id": "", "wip": true},
	]
	selected_npc_idx = clampi(selected_npc_idx, 0, npcs.size() - 1)

	# Left Page: Scrollable Contact Roster
	var left_p := PanelContainer.new()
	left_p.position = Vector2(0, 2)
	left_p.size = Vector2(236, 274)
	left_p.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PEACH_TAB, 2, 6, 6))
	content_host.add_child(left_p)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	left_p.add_child(lv)
	lv.add_child(_lbl("CONTACTS", 8, COL_PEACH_TAB))

	for idx: int in range(npcs.size()):
		var n: Dictionary = npcs[idx]
		var is_sel: bool = (idx == selected_npc_idx)
		var wip: bool = bool(n["wip"])
		var hearts: int = 0 if wip else int(GameState.npc_hearts.get(String(n["id"]), 0))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 38)
		_style_btn(btn, Color("#3a2863") if is_sel else COL_CARD, COL_PINK if is_sel else (Color("#3b2d5c") if wip else COL_VIOLET_LT), COL_TEXT, 2 if is_sel else 1)

		var row := HBoxContainer.new()
		row.position = Vector2(6, 4)
		row.size = Vector2(210, 30)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		var av_tex: Texture2D = n["portrait"] as Texture2D
		row.add_child(_make_icon_rect(av_tex if av_tex != null else _icon("lock"), Vector2(26, 26)))
		var nv := VBoxContainer.new()
		nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nv.add_theme_constant_override("separation", 1)
		nv.add_child(_lbl(String(n["name"]), 9, COL_MUTED if wip else COL_TEXT))
		var hr := HBoxContainer.new()
		hr.add_theme_constant_override("separation", 2)
		if wip:
			hr.add_child(_lbl("WIP Contact", 7, COL_MUTED))
		else:
			for h_i: int in range(5):
				hr.add_child(_make_icon_rect(_icon("heart" if h_i < hearts else "heart_empty"), Vector2(10, 10)))
		nv.add_child(hr)
		row.add_child(nv)
		btn.add_child(row)
		var pick: int = idx
		btn.pressed.connect(func() -> void:
			selected_npc_idx = pick
			_render_tab()
		)
		lv.add_child(btn)

	# Right Page: Selected NPC Portrait + Bio + Loved/Liked Gifts Matrix (image_5.png!)
	var sel: Dictionary = npcs[selected_npc_idx]
	var right_p := PanelContainer.new()
	right_p.position = Vector2(248, 2)
	right_p.size = Vector2(328, 274)
	right_p.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_PINK if not bool(sel["wip"]) else COL_VIOLET, 2, 10, 10))
	content_host.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_p.add_child(rv)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	rv.add_child(top)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(78, 78)
	p_frame.add_theme_stylebox_override("panel", _box(Color("#120d26"), COL_CYAN, 2, 4, 4))
	var pt: Texture2D = sel["portrait"] as Texture2D
	p_frame.add_child(_make_icon_rect(pt if pt != null else _icon("lock"), Vector2(66, 66)))
	top.add_child(p_frame)

	var meta := VBoxContainer.new()
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_theme_constant_override("separation", 3)
	top.add_child(meta)
	meta.add_child(_lbl(String(sel["name"]), 13, COL_GOLD))
	meta.add_child(_lbl(String(sel["role"]), 9, COL_SAKURA))
	meta.add_child(_lbl("Zone: %s" % String(sel["loc"]), 8, COL_CYAN))
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 3)
	var hcnt: int = 0 if bool(sel["wip"]) else int(GameState.npc_hearts.get(String(sel["id"]), 0))
	for hi: int in range(5):
		hrow.add_child(_make_icon_rect(_icon("heart" if hi < hcnt else "heart_empty"), Vector2(13, 13)))
	meta.add_child(hrow)

	var bio := _lbl(String(sel["bio"]), 8, COL_TEXT)
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(bio)

	# Loved & Liked Gifts matrix (image_5.png!)
	rv.add_child(_lbl("LOVED GIFTS", 8, COL_PEACH_TAB))
	var gift_grid := GridContainer.new()
	gift_grid.columns = 4
	gift_grid.add_theme_constant_override("h_separation", 6)
	gift_grid.add_theme_constant_override("v_separation", 6)
	rv.add_child(gift_grid)
	var loved: Array = Array(sel["loved"])
	for gi: int in range(4):
		var gbox := PanelContainer.new()
		gbox.custom_minimum_size = Vector2(36, 36)
		if gi < loved.size():
			gbox.add_theme_stylebox_override("panel", _box(Color("#392661"), COL_PINK, 1, 4, 4))
			gbox.add_child(_make_icon_rect(_item_icon(String(loved[gi])), Vector2(24, 24)))
		else:
			gbox.add_theme_stylebox_override("panel", _box(Color("#151026"), Color("#362857"), 1, 4, 4))
			var lk := _make_icon_rect(_icon("lock"), Vector2(16, 16))
			lk.modulate.a = 0.55
			gbox.add_child(lk)
		gift_grid.add_child(gbox)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sp)

	var gid: String = String(sel["gift_id"])
	if not gid.is_empty():
		var have: int = _count_item(gid)
		var gbtn := Button.new()
		gbtn.text = "Give %s (%d left)" % [String(GameState.ITEM_CATALOG[gid]["name"]), have]
		gbtn.icon = _item_icon(gid)
		gbtn.disabled = (have <= 0)
		gbtn.custom_minimum_size = Vector2(0, 28)
		gbtn.add_theme_font_size_override("font_size", 9)
		_style_btn(gbtn, COL_PINK, COL_GOLD, COL_BG, 2)
		gbtn.pressed.connect(func() -> void:
			GameState.give_gift(gid, String(sel["id"]))
			_render_tab()
		)
		rv.add_child(gbtn)


# ---------------------------------------------------------------------------
# TAB 5: MAP — Illustrated Neo-Istanbul x Tokyo Metro District Map
# ---------------------------------------------------------------------------

class MetroMapCanvas extends Control:
	func _draw() -> void:
		# Bosphorus strait stylized water band
		draw_rect(Rect2(Vector2.ZERO, size), Color("#100d24"))
		draw_rect(Rect2(0, 96, size.x, 42), Color("#16284c"))
		for x: int in range(0, int(size.x), 24):
			draw_line(Vector2(x, 108), Vector2(x + 12, 108), Color("#265d85"), 1.0)
			draw_line(Vector2(x + 8, 124), Vector2(x + 20, 124), Color("#ff5fa2", 0.35), 1.0)
		# Neon metro lines connecting districts
		draw_line(Vector2(70, 56), Vector2(195, 68), Color("#45f0ff", 0.8), 2.0)
		draw_line(Vector2(195, 68), Vector2(310, 56), Color("#ff5fa2", 0.8), 2.0)
		draw_line(Vector2(195, 68), Vector2(96, 178), Color("#6d5b8c", 0.55), 2.0)
		draw_line(Vector2(195, 68), Vector2(212, 178), Color("#6d5b8c", 0.55), 2.0)
		draw_line(Vector2(310, 56), Vector2(328, 178), Color("#6d5b8c", 0.55), 2.0)
		draw_line(Vector2(212, 178), Vector2(212, 236), Color("#ffd166", 0.45), 2.0)

func _build_map_tab() -> void:
	var locs: Array[Dictionary] = [
		{"pos": Vector2(24, 38), "name": "Lofi Apt", "tag": "YOU ARE HERE", "col": COL_CYAN, "desc": "Your Neo-Istanbul starter apartment. PC desk, wardrobe, bed & Mochi.", "wip": false},
		{"pos": Vector2(148, 50), "name": "Galata", "tag": "ROOFTOP", "col": COL_PINK, "desc": "Kaan's sunset rooftop shoot spot. Great cyan/pink skyline views.", "wip": false},
		{"pos": Vector2(266, 38), "name": "Karaköy", "tag": "PIER", "col": COL_VIOLET_LT, "desc": "Waterfront cafés, Barista NPC & street photography gigs.", "wip": false},
		{"pos": Vector2(46, 162), "name": "Beşiktaş", "tag": "WIP", "col": Color("#554678"), "desc": "WIP — Simitçi Dayı & street side-quests.", "wip": true},
		{"pos": Vector2(166, 162), "name": "Café Hub", "tag": "WIP", "col": Color("#554678"), "desc": "WIP — Work remotely on your laptop for bonus Networking.", "wip": true},
		{"pos": Vector2(282, 162), "name": "Venue", "tag": "WIP", "col": Color("#554678"), "desc": "WIP — Sneak your camera into concerts!", "wip": true},
		{"pos": Vector2(138, 222), "name": "Airport → Paris / Tokyo", "tag": "WIP", "col": Color("#554678"), "desc": "WIP — Buy plane tickets when you save enough!", "wip": true},
	]
	selected_map_idx = clampi(selected_map_idx, 0, locs.size() - 1)

	var map_frame := PanelContainer.new()
	map_frame.position = Vector2(0, 4)
	map_frame.size = Vector2(400, 270)
	map_frame.add_theme_stylebox_override("panel", _box(Color("#100d24"), COL_CYAN, 2, 2, 2))
	content_host.add_child(map_frame)

	var cv := MetroMapCanvas.new()
	cv.custom_minimum_size = Vector2(396, 266)
	map_frame.add_child(cv)

	for i: int in range(locs.size()):
		var nd: Dictionary = locs[i]
		var sel: bool = (i == selected_map_idx)
		var b := Button.new()
		b.text = String(nd["name"])
		b.position = nd["pos"]
		b.size = Vector2(150 if i == 6 else 92, 28)
		b.add_theme_font_size_override("font_size", 8)
		_style_btn(b, Color("#3a2863") if sel else COL_PANEL, COL_GOLD if sel else nd["col"], COL_MUTED if bool(nd["wip"]) else COL_TEXT, 2 if sel else 1)
		var pick: int = i
		b.pressed.connect(func() -> void:
			selected_map_idx = pick
			_render_tab()
		)
		cv.add_child(b)

	# Side detail panel
	var sel_loc: Dictionary = locs[selected_map_idx]
	var info := PanelContainer.new()
	info.position = Vector2(412, 4)
	info.size = Vector2(164, 270)
	info.add_theme_stylebox_override("panel", _box(COL_PANEL, sel_loc["col"], 2, 10, 10))
	content_host.add_child(info)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	info.add_child(iv)
	iv.add_child(_lbl(String(sel_loc["tag"]), 7, sel_loc["col"]))
	iv.add_child(_lbl(String(sel_loc["name"]), 11, COL_GOLD))
	var d := _lbl(String(sel_loc["desc"]), 8, COL_TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(d)


# ---------------------------------------------------------------------------
# TAB 6: PHONE — Real Integrated Smartphone (Album / Quests / $1M / Cameras)
# ---------------------------------------------------------------------------

func _build_phone_tab() -> void:
	# Centered sleek sakura-cyan phone frame + quick summary!
	var sub_row := HBoxContainer.new()
	sub_row.position = Vector2(0, 2)
	sub_row.size = Vector2(576, 26)
	sub_row.add_theme_constant_override("separation", 6)
	content_host.add_child(sub_row)
	var sub_names: Array[String] = ["Album", "Quests", "$1M Goal", "Cameras & Shop"]
	for i: int in range(sub_names.size()):
		var sb := Button.new()
		sb.text = sub_names[i]
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.add_theme_font_size_override("font_size", 8)
		_style_btn(sb, COL_PINK if i == phone_subtab else COL_CARD, COL_CYAN if i == phone_subtab else COL_VIOLET_LT, COL_BG if i == phone_subtab else COL_TEXT, 1)
		var si: int = i
		sb.pressed.connect(func() -> void:
			phone_subtab = si
			_render_tab()
		)
		sub_row.add_child(sb)

	var body := PanelContainer.new()
	body.position = Vector2(0, 34)
	body.size = Vector2(576, 240)
	body.add_theme_stylebox_override("panel", _box(COL_PANEL, COL_CYAN, 2, 10, 10))
	content_host.add_child(body)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	body.add_child(bv)

	if phone_subtab == 0:
		bv.add_child(_lbl("PHOTO ALBUM  (%d shots)" % GameState.photo_album.size(), 9, COL_PINK))
		if GameState.photo_album.is_empty():
			bv.add_child(_lbl("No shots yet! Press [C] in your apartment to snap the skyline.", 8, COL_MUTED))
		else:
			for p: Dictionary in GameState.photo_album:
				bv.add_child(_lbl("Day %d • %s  |  Score %d  |  +$%d" % [int(p.get("day", 1)), String(p.get("subject_tag", "photo")), int(p.get("score", 0)), int(p.get("payout", 0))], 8, COL_TEXT))
	elif phone_subtab == 1:
		bv.add_child(_lbl("ACTIVE QUESTS (%d)" % GameState.active_quests.size(), 9, COL_GOLD))
		if GameState.active_quests.is_empty():
			bv.add_child(_lbl("Tap below to grab a networking photo gig!", 8, COL_MUTED))
		else:
			for k: Variant in GameState.active_quests.keys():
				var q: Dictionary = GameState.active_quests[k] as Dictionary
				bv.add_child(_lbl("• %s  (+$%d)" % [String(q.get("title", k)), int(q.get("reward_money", 0))], 8, COL_TEXT))
		var ref_btn := Button.new()
		ref_btn.text = "Refresh Networking Feed (Get Quest)"
		ref_btn.custom_minimum_size = Vector2(0, 26)
		ref_btn.add_theme_font_size_override("font_size", 8)
		_style_btn(ref_btn, COL_VIOLET, COL_CYAN, COL_TEXT, 1)
		ref_btn.pressed.connect(func() -> void:
			for qp: String in QUEST_POOL:
				var qr := load(qp) as QuestRes
				if qr != null and GameState.accept_quest(qr):
					break
			_render_tab()
		)
		bv.add_child(ref_btn)
	elif phone_subtab == 2:
		var prow := HBoxContainer.new()
		prow.add_theme_constant_override("separation", 12)
		bv.add_child(prow)
		var pf := PanelContainer.new()
		pf.add_theme_stylebox_override("panel", _box(Color("#120d26"), COL_PINK, 2, 4, 4))
		pf.add_child(_make_icon_rect(HERO_PORTRAIT, Vector2(64, 64)))
		prow.add_child(pf)
		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 4)
		pv.add_child(_lbl("ROAD TO $1,000,000", 11, COL_GOLD))
		pv.add_child(_lbl("$%d / $1,000,000  (%.3f%%)" % [GameState.money, GameState.get_goal_progress() * 100.0], 9, COL_MINT))
		pv.add_child(_lbl("Coding: $%d   •   Photo: $%d   •   Quests: $%d" % [
			int(GameState.earnings_by_source.get("coding", 0)),
			int(GameState.earnings_by_source.get("photography", 0)),
			int(GameState.earnings_by_source.get("quests", 0)),
		], 8, COL_TEXT))
		prow.add_child(pv)

		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.value = maxf(1.5 if GameState.money > 0 else 0.0, GameState.get_goal_progress() * 100.0)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10)
		bar.add_theme_stylebox_override("background", _box(Color("#100c20"), Color("#3e2e66"), 1, 0, 0))
		bar.add_theme_stylebox_override("fill", _box(COL_PINK, COL_PINK, 0, 0, 0))
		bv.add_child(bar)

		var save_btn := Button.new()
		save_btn.text = "Save Game (JSON)"
		save_btn.custom_minimum_size = Vector2(180, 28)
		save_btn.add_theme_font_size_override("font_size", 9)
		_style_btn(save_btn, COL_VIOLET, COL_MINT, COL_MINT, 1)
		save_btn.pressed.connect(func() -> void: GameState.save_game())
		bv.add_child(save_btn)
	else:
		bv.add_child(_lbl("CAMERA GEAR UPGRADES", 9, COL_CYAN))
		for cid: String in GameState.CAMERA_CATALOG.keys():
			var cam := load(String(GameState.CAMERA_CATALOG[cid])) as CameraRes
			if cam == null:
				continue
			var owned: bool = GameState.owned_cameras.has(cid)
			var eq: bool = (GameState.equipped_camera_id == cid)
			var cb := Button.new()
			cb.text = "%s — %s" % [cam.display_name, "EQUIPPED" if eq else ("OWNED (Equip)" if owned else "$%d" % cam.price)]
			cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			cb.custom_minimum_size = Vector2(0, 26)
			cb.add_theme_font_size_override("font_size", 8)
			_style_btn(cb, Color("#35285c") if eq else COL_CARD, COL_MINT if eq else (COL_CYAN if owned else COL_GOLD), COL_MINT if eq else COL_TEXT, 1)
			var target_id: String = cid
			cb.pressed.connect(func() -> void:
				GameState.buy_or_equip_camera(target_id)
				_render_tab()
			)
			bv.add_child(cb)
