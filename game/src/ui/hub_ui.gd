extends CanvasLayer
## Unified General Hub UI (640x360) — Neon Bosphorus
## Aesthetic inspired by Dilay's refs: midnight indigo-plum, sakura pink frames,
## lavender-violet tabs, and icy cyan highlights.
## Tabs: Bag | Wardrobe | Skills | NPCs | Map | Phone
## Hotkeys: [H] Hub, [I] Bag, [N] NPCs, [ESC] Close.

const PaperDollScript: Script = preload("res://src/player/paper_doll.gd")

enum HubTab {
	BAG,
	WARDROBE,
	SKILLS,
	NPCS,
	MAP,
	PHONE,
}

const TAB_LABELS: Array[String] = ["Bag", "Wardrobe", "Skills", "NPCs", "Map", "Phone"]

const COL_BG: Color = Color("#161229")
const COL_PANEL: Color = Color("#211a3b")
const COL_VIOLET: Color = Color("#4a346b")
const COL_VIOLET_DIM: Color = Color("#2b2147")
const COL_PINK: Color = Color("#ff5fa2")
const COL_CYAN: Color = Color("#45f0ff")
const COL_GOLD: Color = Color("#ffd166")
const COL_TEXT: Color = Color("#f6f2ff")
const COL_MUTED: Color = Color("#9f95bd")

var panel: PanelContainer
var content_host: Control
var wallet_lbl: Label
var tab_btns: Array[Button] = []
var active_tab: HubTab = HubTab.BAG
var selected_slot: int = 0
var mini_doll: Node2D


func _ready() -> void:
	layer = 16
	_build_shell()
	panel.visible = false
	EventBus.hub_toggled.connect(_on_hub_toggled)
	EventBus.inventory_changed.connect(_refresh_if_open)
	EventBus.money_changed.connect(func(_t: int, _d: int) -> void: _refresh_if_open())
	EventBus.appearance_changed.connect(func(_a: Dictionary) -> void: _refresh_if_open())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hub_toggle"):
		_toggle_tab(active_tab)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("bag_toggle"):
		_toggle_tab(HubTab.BAG)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("npc_toggle"):
		_toggle_tab(HubTab.NPCS)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and panel.visible:
		_set_open(false)
		get_viewport().set_input_as_handled()


func _toggle_tab(tab: HubTab) -> void:
	if panel.visible and active_tab == tab:
		_set_open(false)
	elif panel.visible:
		active_tab = tab
		_render_tab()
	elif GameState.input_mode == GameState.InputMode.EXPLORE:
		active_tab = tab
		_set_open(true)


func _on_hub_toggled(tab_index: int) -> void:
	var clamped: int = clampi(tab_index, 0, TAB_LABELS.size() - 1)
	active_tab = clamped as HubTab
	_set_open(true)


func _set_open(open: bool) -> void:
	panel.visible = open
	if open:
		GameState.set_input_mode(GameState.InputMode.HUB)
		_render_tab()
	elif GameState.input_mode == GameState.InputMode.HUB:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _refresh_if_open() -> void:
	if panel != null and panel.visible:
		_render_tab()


func _make_box(bg: Color, border: Color, border_w: int = 2, pad: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_content_margin_all(pad)
	return s


func _build_shell() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	panel = PanelContainer.new()
	panel.position = Vector2(28, 22)
	panel.custom_minimum_size = Vector2(584, 310)
	panel.size = Vector2(584, 310)
	panel.add_theme_stylebox_override("panel", _make_box(COL_BG, COL_PINK, 2, 8))
	root.add_child(panel)

	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 6)
	panel.add_child(main_col)

	# Top tab bar + wallet + close button
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	main_col.add_child(header)

	tab_btns.clear()
	for i: int in range(TAB_LABELS.size()):
		var btn := Button.new()
		btn.text = TAB_LABELS[i]
		btn.custom_minimum_size = Vector2(68, 24)
		btn.add_theme_font_size_override("font_size", 9)
		var idx: int = i
		btn.pressed.connect(func() -> void:
			active_tab = idx as HubTab
			_render_tab()
		)
		header.add_child(btn)
		tab_btns.append(btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	wallet_lbl = Label.new()
	wallet_lbl.add_theme_font_size_override("font_size", 10)
	wallet_lbl.add_theme_color_override("font_color", COL_GOLD)
	header.add_child(wallet_lbl)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(24, 24)
	close_btn.add_theme_font_size_override("font_size", 9)
	close_btn.add_theme_stylebox_override("normal", _make_box(COL_VIOLET_DIM, COL_PINK, 1, 2))
	close_btn.pressed.connect(func() -> void: _set_open(false))
	header.add_child(close_btn)

	content_host = Control.new()
	content_host.custom_minimum_size = Vector2(564, 260)
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_col.add_child(content_host)


func _render_tab() -> void:
	for c: Node in content_host.get_children():
		c.queue_free()
	mini_doll = null
	wallet_lbl.text = "$%d  " % GameState.money

	for i: int in range(tab_btns.size()):
		var is_sel: bool = (i == int(active_tab))
		var b: Button = tab_btns[i]
		b.add_theme_stylebox_override("normal", _make_box(COL_PINK if is_sel else COL_VIOLET, COL_CYAN if is_sel else COL_PINK, 1, 4))
		b.add_theme_color_override("font_color", COL_BG if is_sel else COL_TEXT)

	match active_tab:
		HubTab.BAG:
			_build_bag_tab()
		HubTab.WARDROBE:
			_build_wardrobe_tab()
		HubTab.SKILLS:
			_build_skills_tab()
		HubTab.NPCS:
			_build_npcs_tab()
		HubTab.MAP:
			_build_map_tab()
		HubTab.PHONE:
			_build_phone_tab()


func _add_doll_preview(parent: Control, pos: Vector2, sz: Vector2, doll_scale: float = 1.15) -> void:
	var frame := PanelContainer.new()
	frame.position = pos
	frame.size = sz
	frame.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_CYAN, 1, 4))
	parent.add_child(frame)

	var holder := Control.new()
	holder.custom_minimum_size = sz - Vector2(8, 8)
	frame.add_child(holder)

	mini_doll = Node2D.new()
	mini_doll.set_script(PaperDollScript)
	mini_doll.position = Vector2((sz.x - 8.0) * 0.5, sz.y - 22.0)
	mini_doll.scale = Vector2(doll_scale, doll_scale)
	holder.add_child(mini_doll)
	mini_doll.call("apply_appearance", GameState.appearance)


# ---------------------------------------------------------------------------
# Tab 1: BAG (Expandable 8 -> 16 -> 24 slot grid!)
# ---------------------------------------------------------------------------

func _build_bag_tab() -> void:
	# Left column: character preview + core survival stats
	_add_doll_preview(content_host, Vector2(0, 4), Vector2(148, 166), 1.12)

	var stat_card := PanelContainer.new()
	stat_card.position = Vector2(0, 176)
	stat_card.size = Vector2(148, 82)
	stat_card.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_VIOLET, 1, 6))
	content_host.add_child(stat_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	stat_card.add_child(sv)
	_stat_line(sv, "HP", "%d / %d" % [GameState.health, GameState.max_health], Color("#ff5fa2"))
	_stat_line(sv, "FOOD", "%d / %d" % [GameState.hunger, GameState.max_hunger], Color("#ffd166"))
	_stat_line(sv, "ENERGY", "%d / %d" % [GameState.energy, GameState.max_energy], Color("#45f0ff"))
	_stat_line(sv, "BAG", "%d / %d" % [GameState.inventory.size(), GameState.bag_slots], Color("#a970ff"))

	# Center: 6x4 = 24-slot grid (unlocked vs dimmed LOCKED!)
	var grid_panel := PanelContainer.new()
	grid_panel.position = Vector2(158, 4)
	grid_panel.size = Vector2(266, 178)
	grid_panel.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_VIOLET, 1, 8))
	content_host.add_child(grid_panel)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid_panel.add_child(grid)

	for i: int in range(24):
		var locked: bool = (i >= GameState.bag_slots)
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(38, 37)
		slot_btn.add_theme_font_size_override("font_size", 8)
		if locked:
			slot_btn.text = "LOCK"
			slot_btn.disabled = true
			slot_btn.add_theme_stylebox_override("disabled", _make_box(Color("#141023"), Color("#30264c"), 1, 2))
			slot_btn.add_theme_color_override("font_disabled_color", Color("#564a78"))
		elif i < GameState.inventory.size():
			var entry: Dictionary = GameState.inventory[i]
			var iid: String = String(entry.get("id", ""))
			var qty: int = int(entry.get("qty", 1))
			var def: Dictionary = Dictionary(GameState.ITEM_CATALOG.get(iid, {}))
			slot_btn.text = "%s\nx%d" % [String(def.get("short", "??")), qty]
			var col_b: Color = Color(String(def.get("color", "#45f0ff")))
			var is_sel: bool = (i == selected_slot)
			slot_btn.add_theme_stylebox_override("normal", _make_box(COL_VIOLET if is_sel else Color("#2d2248"), COL_CYAN if is_sel else col_b, 2 if is_sel else 1, 2))
			slot_btn.add_theme_color_override("font_color", COL_TEXT)
			var idx: int = i
			slot_btn.pressed.connect(func() -> void:
				selected_slot = idx
				_render_tab()
			)
		else:
			slot_btn.text = ""
			slot_btn.add_theme_stylebox_override("normal", _make_box(Color("#251c3f"), Color("#4b3970"), 1, 2))
			var idx2: int = i
			slot_btn.pressed.connect(func() -> void:
				selected_slot = idx2
				_render_tab()
			)
		grid.add_child(slot_btn)

	# Bottom center: selected item detail card
	var detail := PanelContainer.new()
	detail.position = Vector2(158, 188)
	detail.size = Vector2(266, 70)
	detail.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_CYAN, 1, 8))
	content_host.add_child(detail)

	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	detail.add_child(dh)

	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_theme_constant_override("separation", 2)
	dh.add_child(dv)

	if selected_slot >= 0 and selected_slot < GameState.inventory.size():
		var e: Dictionary = GameState.inventory[selected_slot]
		var iid: String = String(e.get("id", ""))
		var d: Dictionary = Dictionary(GameState.ITEM_CATALOG.get(iid, {}))
		var nm := Label.new()
		nm.text = "%s (x%d)" % [String(d.get("name", iid)), int(e.get("qty", 1))]
		nm.add_theme_font_size_override("font_size", 10)
		nm.add_theme_color_override("font_color", COL_GOLD)
		dv.add_child(nm)

		var desc := Label.new()
		desc.text = String(d.get("desc", ""))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 8)
		desc.add_theme_color_override("font_color", COL_TEXT)
		dv.add_child(desc)

		var use_btn := Button.new()
		use_btn.text = "Use"
		use_btn.custom_minimum_size = Vector2(54, 28)
		use_btn.add_theme_font_size_override("font_size", 9)
		use_btn.add_theme_stylebox_override("normal", _make_box(COL_VIOLET, COL_CYAN, 1, 4))
		use_btn.pressed.connect(func() -> void:
			GameState.use_item(selected_slot)
			if selected_slot >= GameState.inventory.size():
				selected_slot = maxi(0, GameState.inventory.size() - 1)
			_render_tab()
		)
		dh.add_child(use_btn)
	else:
		var empty_l := Label.new()
		empty_l.text = "Select an item to inspect or use."
		empty_l.add_theme_font_size_override("font_size", 9)
		empty_l.add_theme_color_override("font_color", COL_MUTED)
		dv.add_child(empty_l)

	# Right column: Bag upgrade card + quick snack shop
	var side := PanelContainer.new()
	side.position = Vector2(434, 4)
	side.size = Vector2(130, 254)
	side.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_PINK, 1, 8))
	content_host.add_child(side)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	side.add_child(rv)

	var up_title := Label.new()
	up_title.text = "BAG UPGRADE"
	up_title.add_theme_font_size_override("font_size", 9)
	up_title.add_theme_color_override("font_color", COL_PINK)
	rv.add_child(up_title)

	var next_cost: int = GameState.get_bag_next_cost()
	var up_btn := Button.new()
	if next_cost > 0:
		up_btn.text = "+8 Slots\n$%d" % next_cost
		up_btn.pressed.connect(func() -> void:
			if not GameState.upgrade_bag():
				EventBus.toast_requested.emit("Need $%d to expand bag!" % next_cost, COL_PINK)
		)
	else:
		up_btn.text = "MAX (24/24)"
		up_btn.disabled = true
	up_btn.add_theme_font_size_override("font_size", 9)
	up_btn.add_theme_stylebox_override("normal", _make_box(COL_VIOLET, COL_GOLD, 1, 6))
	rv.add_child(up_btn)

	var quick_t := Label.new()
	quick_t.text = "\nQUICK BUY"
	quick_t.add_theme_font_size_override("font_size", 9)
	quick_t.add_theme_color_override("font_color", COL_CYAN)
	rv.add_child(quick_t)

	for item_id: String in ["simit", "cay_cup", "mochi_treat"]:
		var def: Dictionary = GameState.ITEM_CATALOG[item_id] as Dictionary
		var price: int = int(def["price"])
		var bb := Button.new()
		bb.text = "%s ($%d)" % [String(def["name"]), price]
		bb.add_theme_font_size_override("font_size", 8)
		bb.add_theme_stylebox_override("normal", _make_box(COL_VIOLET_DIM, COL_VIOLET, 1, 4))
		bb.pressed.connect(func() -> void:
			if GameState.money < price:
				EventBus.toast_requested.emit("Need $%d!" % price, COL_PINK)
				return
			if GameState.add_item(item_id, 1):
				GameState.money -= price
				EventBus.money_changed.emit(GameState.money, -price)
				EventBus.toast_requested.emit("Bought %s!" % String(def["name"]), COL_CYAN)
		)
		rv.add_child(bb)


# ---------------------------------------------------------------------------
# Tab 2: WARDROBE (Quick preview + jump straight into full 4-dir Mirror!)
# ---------------------------------------------------------------------------

func _build_wardrobe_tab() -> void:
	_add_doll_preview(content_host, Vector2(0, 4), Vector2(180, 248), 1.55)

	var info := PanelContainer.new()
	info.position = Vector2(194, 4)
	info.size = Vector2(370, 248)
	info.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_PINK, 1, 10))
	content_host.add_child(info)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	info.add_child(v)

	var h := Label.new()
	h.text = "EQUIPPED LOOK (v4 New Assets)"
	h.add_theme_font_size_override("font_size", 10)
	h.add_theme_color_override("font_color", COL_CYAN)
	v.add_child(h)

	for pair: Array in [
		["Hair", String(GameState.appearance.get("hair", ""))],
		["Top", String(GameState.appearance.get("top", ""))],
		["Bottom", String(GameState.appearance.get("bottom", ""))],
		["Shoes", String(GameState.appearance.get("footwear", ""))],
		["Hat", String(GameState.appearance.get("headwear", ""))],
		["Gloves", "WIP (pending AI art)"],
		["Accessory", "WIP (pending AI art)"],
	]:
		var l := Label.new()
		l.text = "%-10s  %s" % [String(pair[0]), String(pair[1]) if not String(pair[1]).is_empty() else "(none)"]
		l.add_theme_font_size_override("font_size", 9)
		l.add_theme_color_override("font_color", COL_MUTED if "WIP" in String(pair[1]) else COL_TEXT)
		v.add_child(l)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)

	var open_mirror := Button.new()
	open_mirror.text = "Open Full 4-Dir Wardrobe & Mirror [O]"
	open_mirror.custom_minimum_size = Vector2(0, 34)
	open_mirror.add_theme_font_size_override("font_size", 10)
	open_mirror.add_theme_stylebox_override("normal", _make_box(COL_PINK, COL_CYAN, 2, 6))
	open_mirror.add_theme_color_override("font_color", COL_BG)
	open_mirror.pressed.connect(func() -> void:
		_set_open(false)
		EventBus.wardrobe_toggled.emit(true)
	)
	v.add_child(open_mirror)


# ---------------------------------------------------------------------------
# Tab 3: SKILLS (Live XP bars + WIP placeholders)
# ---------------------------------------------------------------------------

func _build_skills_tab() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(0, 6)
	grid.size = Vector2(564, 248)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	content_host.add_child(grid)

	var entries: Array[Dictionary] = [
		{"name": "Coding", "lvl": 1 + int(GameState.coding_skill_xp / 50), "xp": GameState.coding_skill_xp % 50, "max": 50, "col": Color("#45f0ff"), "note": "Freelance Terminal gigs"},
		{"name": "Photography", "lvl": 1 + int(GameState.photo_skill_xp / 50), "xp": GameState.photo_skill_xp % 50, "max": 50, "col": Color("#ff5fa2"), "note": "Camera + PC NeonLab edits"},
		{"name": "Networking", "lvl": GameState.get_networking_tier(), "xp": mini(GameState.networking, 100), "max": 100, "col": Color("#ffd166"), "note": "Higher gig payouts & gigs"},
		{"name": "Drums / Rhythm", "lvl": 0, "xp": 0, "max": 100, "col": Color("#7c689e"), "note": "WIP — bedroom drum kit"},
		{"name": "Çay & Cooking", "lvl": 0, "xp": 0, "max": 100, "col": Color("#7c689e"), "note": "WIP — Tavşan Kanı minigame"},
		{"name": "Street Smarts", "lvl": 0, "xp": 0, "max": 100, "col": Color("#7c689e"), "note": "WIP — Beşiktaş & concerts"},
	]

	for e: Dictionary in entries:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(276, 72)
		var is_wip: bool = String(e["note"]).begins_with("WIP")
		card.add_theme_stylebox_override("panel", _make_box(COL_PANEL, Color("#49386b") if is_wip else e["col"], 1, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		card.add_child(v)

		var t := Label.new()
		t.text = "%s   %s" % [String(e["name"]), "WIP" if is_wip else ("Lv.%d" % int(e["lvl"]))]
		t.add_theme_font_size_override("font_size", 10)
		t.add_theme_color_override("font_color", COL_MUTED if is_wip else e["col"])
		v.add_child(t)

		var bar := ProgressBar.new()
		bar.max_value = float(e["max"])
		bar.value = float(e["xp"])
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		var f := StyleBoxFlat.new()
		f.bg_color = e["col"]
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("#120e21")
		bar.add_theme_stylebox_override("fill", f)
		bar.add_theme_stylebox_override("background", bg)
		v.add_child(bar)

		var n := Label.new()
		n.text = String(e["note"])
		n.add_theme_font_size_override("font_size", 8)
		n.add_theme_color_override("font_color", COL_MUTED)
		v.add_child(n)
		grid.add_child(card)


# ---------------------------------------------------------------------------
# Tab 4: NPCs & RELATIONSHIPS (Contact cards + WIP placeholders)
# ---------------------------------------------------------------------------

func _build_npcs_tab() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(0, 6)
	grid.size = Vector2(564, 248)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	content_host.add_child(grid)

	var npcs: Array[Dictionary] = [
		{"name": "Mochi", "role": "Apartment Cat", "hearts": "♥ ♥ ♥ ♡ ♡", "gift": "Cat Treat", "wip": false},
		{"name": "Kaan", "role": "Indie Photographer", "hearts": "♥ ♡ ♡ ♡ ♡", "gift": "WIP", "wip": false},
		{"name": "Barista", "role": "Karaköy Café", "hearts": "♥ ♡ ♡ ♡ ♡", "gift": "WIP", "wip": false},
		{"name": "Simitçi Dayı", "role": "Beşiktaş Street", "hearts": "WIP", "gift": "WIP", "wip": true},
		{"name": "Concert Promoter", "role": "Nightlife Scene", "hearts": "WIP", "gift": "WIP", "wip": true},
		{"name": "Paris / Tokyo", "role": "Travel Contacts", "hearts": "WIP", "gift": "WIP", "wip": true},
	]
	for n: Dictionary in npcs:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(276, 74)
		var wip: bool = bool(n["wip"])
		card.add_theme_stylebox_override("panel", _make_box(COL_PANEL, Color("#49386b") if wip else COL_PINK, 1, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		card.add_child(v)

		var nm := Label.new()
		nm.text = "%s — %s" % [String(n["name"]), String(n["role"])]
		nm.add_theme_font_size_override("font_size", 9)
		nm.add_theme_color_override("font_color", COL_MUTED if wip else COL_TEXT)
		v.add_child(nm)

		var hr := Label.new()
		hr.text = String(n["hearts"])
		hr.add_theme_font_size_override("font_size", 10)
		hr.add_theme_color_override("font_color", COL_MUTED if wip else COL_PINK)
		v.add_child(hr)

		var gf := Label.new()
		gf.text = "Fav Gift: %s" % String(n["gift"])
		gf.add_theme_font_size_override("font_size", 8)
		gf.add_theme_color_override("font_color", COL_CYAN if not wip else COL_MUTED)
		v.add_child(gf)
		grid.add_child(card)


# ---------------------------------------------------------------------------
# Tab 5: MAP (Neo-Istanbul x Tokyo districts)
# ---------------------------------------------------------------------------

func _build_map_tab() -> void:
	var frame := PanelContainer.new()
	frame.position = Vector2(0, 6)
	frame.size = Vector2(564, 248)
	frame.add_theme_stylebox_override("panel", _make_box(Color("#120f24"), COL_CYAN, 1, 10))
	content_host.add_child(frame)

	var canvas := Control.new()
	canvas.custom_minimum_size = Vector2(544, 228)
	frame.add_child(canvas)

	var nodes: Array[Dictionary] = [
		{"pos": Vector2(40, 32), "name": "Lofi Apt (HERE)", "col": COL_CYAN, "wip": false},
		{"pos": Vector2(210, 42), "name": "Galata Rooftop", "col": COL_PINK, "wip": false},
		{"pos": Vector2(380, 32), "name": "Karaköy Pier", "col": COL_VIOLET, "wip": false},
		{"pos": Vector2(60, 128), "name": "Beşiktaş (WIP)", "col": Color("#534873"), "wip": true},
		{"pos": Vector2(225, 138), "name": "Coffee Shop (WIP)", "col": Color("#534873"), "wip": true},
		{"pos": Vector2(390, 128), "name": "Concert Hall (WIP)", "col": Color("#534873"), "wip": true},
		{"pos": Vector2(180, 190), "name": "✈ Airport → Paris / Tokyo (WIP)", "col": Color("#534873"), "wip": true},
	]
	for nd: Dictionary in nodes:
		var p := PanelContainer.new()
		p.position = nd["pos"]
		p.add_theme_stylebox_override("panel", _make_box(COL_PANEL, nd["col"], 2 if not bool(nd["wip"]) else 1, 6))
		var l := Label.new()
		l.text = String(nd["name"])
		l.add_theme_font_size_override("font_size", 9)
		l.add_theme_color_override("font_color", COL_MUTED if bool(nd["wip"]) else COL_TEXT)
		p.add_child(l)
		canvas.add_child(p)


# ---------------------------------------------------------------------------
# Tab 6: PHONE (Summary + quick launch into full PhoneUI)
# ---------------------------------------------------------------------------

func _build_phone_tab() -> void:
	var card := PanelContainer.new()
	card.position = Vector2(0, 6)
	card.size = Vector2(564, 248)
	card.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_PINK, 1, 14))
	content_host.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var t := Label.new()
	t.text = "NEON PHONE — Day %d  %02d:%02d" % [GameState.day, GameState.hour, GameState.minute]
	t.add_theme_font_size_override("font_size", 11)
	t.add_theme_color_override("font_color", COL_CYAN)
	v.add_child(t)

	var pct: float = GameState.get_goal_progress() * 100.0
	var s1 := Label.new()
	s1.text = "Road to $1,000,000:  $%d  (%.2f%%)" % [GameState.money, pct]
	s1.add_theme_font_size_override("font_size", 10)
	s1.add_theme_color_override("font_color", COL_GOLD)
	v.add_child(s1)

	var s2 := Label.new()
	s2.text = "Photos in Album: %d    |    Active Quests: %d    |    Networking Tier: T%d" % [
		GameState.photo_album.size(),
		GameState.active_quests.size(),
		GameState.get_networking_tier(),
	]
	s2.add_theme_font_size_override("font_size", 9)
	s2.add_theme_color_override("font_color", COL_TEXT)
	v.add_child(s2)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)

	var open_phone := Button.new()
	open_phone.text = "Open Full Phone (Album / Quests / Camera Shop) [TAB]"
	open_phone.custom_minimum_size = Vector2(0, 34)
	open_phone.add_theme_font_size_override("font_size", 10)
	open_phone.add_theme_stylebox_override("normal", _make_box(COL_PINK, COL_CYAN, 2, 6))
	open_phone.add_theme_color_override("font_color", COL_BG)
	open_phone.pressed.connect(func() -> void:
		_set_open(false)
		EventBus.phone_toggled.emit(true)
	)
	v.add_child(open_phone)


func _stat_line(parent: VBoxContainer, k: String, v_str: String, col: Color) -> void:
	var h := HBoxContainer.new()
	var lk := Label.new()
	lk.text = k
	lk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lk.add_theme_font_size_override("font_size", 8)
	lk.add_theme_color_override("font_color", COL_MUTED)
	var lv := Label.new()
	lv.text = v_str
	lv.add_theme_font_size_override("font_size", 8)
	lv.add_theme_color_override("font_color", col)
	h.add_child(lk)
	h.add_child(lv)
	parent.add_child(h)
