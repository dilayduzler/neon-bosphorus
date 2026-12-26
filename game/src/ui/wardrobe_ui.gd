extends CanvasLayer
## Wardrobe & Mirror UI (v3 Modular Paper-Doll — toggled with [O] or Bedroom Closet).
## Features a live 4-direction rotating & walk-animated PaperDoll preview,
## category tabs, 8 runtime eye-color swatches, and buy/equip persistence via GameState.

const PaperDollScript: Script = preload("res://src/player/paper_doll.gd")

const TABS: Array[Dictionary] = [
	{"key": "body", "label": "Body"},
	{"key": "eyes", "label": "Eyes"},
	{"key": "mouth", "label": "Mouth"},
	{"key": "hair", "label": "Hair"},
	{"key": "top", "label": "Top"},
	{"key": "bottom", "label": "Bottom"},
	{"key": "footwear", "label": "Shoes"},
	{"key": "headwear", "label": "Hat"},
	{"key": "gloves", "label": "Gloves"},
	{"key": "accessory_body", "label": "Acc"},
]

const OPTIONAL_SLOTS: Array[String] = [
	"hair",
	"top",
	"bottom",
	"footwear",
	"headwear",
	"gloves",
	"accessory_body",
]

var panel: PanelContainer
var preview_doll: Node2D
var tab_bar: GridContainer
var items_list: VBoxContainer
var eye_color_row: HBoxContainer
var wallet_label: Label
var status_label: Label
var active_tab: String = "hair"
var preview_dir: int = 0
var preview_walking: bool = true
var catalog: Dictionary = {}


func _ready() -> void:
	layer = 19
	catalog = GameState.load_wardrobe_catalog()
	_build_ui()
	panel.visible = false
	EventBus.wardrobe_toggled.connect(_set_open)
	EventBus.appearance_changed.connect(_on_appearance_changed)
	EventBus.money_changed.connect(_on_money_changed)


func _process(delta: float) -> void:
	if panel != null and panel.visible and preview_doll != null:
		preview_doll.call("set_walking", preview_walking, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("wardrobe_toggle"):
		if panel.visible:
			_set_open(false)
			get_viewport().set_input_as_handled()
		elif GameState.input_mode == GameState.InputMode.EXPLORE:
			_set_open(true)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and panel.visible:
		_set_open(false)
		get_viewport().set_input_as_handled()


func _set_open(open: bool) -> void:
	panel.visible = open
	if open:
		GameState.set_input_mode(GameState.InputMode.WARDROBE)
		if preview_doll != null:
			preview_doll.call("apply_appearance", GameState.appearance)
			preview_doll.call("set_facing_direction", preview_dir)
		_refresh_wallet()
		_rebuild_items()
	elif GameState.input_mode == GameState.InputMode.WARDROBE:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)


func _on_appearance_changed(new_app: Dictionary) -> void:
	if preview_doll != null:
		preview_doll.call("apply_appearance", new_app)
	if panel != null and panel.visible:
		_rebuild_items()


func _on_money_changed(_total: int, _delta: int) -> void:
	if panel != null and panel.visible:
		_refresh_wallet()


func _refresh_wallet() -> void:
	if wallet_label != null:
		wallet_label.text = "$%d" % GameState.money


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	panel = PanelContainer.new()
	panel.position = Vector2(40, 28)
	panel.custom_minimum_size = Vector2(560, 304)
	panel.size = Vector2(560, 304)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.14, 0.96)
	style.border_color = Color(1.0, 0.30, 0.70, 0.95)
	style.set_border_width_all(2)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	panel.add_child(outer)

	# Header
	var header := HBoxContainer.new()
	outer.add_child(header)
	var title := Label.new()
	title.text = "WARDROBE & MIRROR [O / ESC]"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	header.add_child(title)

	wallet_label = Label.new()
	wallet_label.add_theme_font_size_override("font_size", 10)
	wallet_label.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	header.add_child(wallet_label)

	var close_btn := Button.new()
	close_btn.text = " X "
	close_btn.add_theme_font_size_override("font_size", 9)
	close_btn.pressed.connect(func() -> void: _set_open(false))
	header.add_child(close_btn)

	# Main split: Left live preview | Right tabs & items
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	outer.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(148, 224)
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)

	var stage := PanelContainer.new()
	stage.custom_minimum_size = Vector2(144, 162)
	var sstyle := StyleBoxFlat.new()
	sstyle.bg_color = Color(0.09, 0.10, 0.21, 1.0)
	sstyle.border_color = Color(0.28, 0.96, 1.0, 0.55)
	sstyle.set_border_width_all(1)
	stage.add_theme_stylebox_override("panel", sstyle)
	left.add_child(stage)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(144, 162)
	stage.add_child(holder)

	preview_doll = Node2D.new()
	preview_doll.set_script(PaperDollScript)
	preview_doll.position = Vector2(72, 150)
	preview_doll.scale = Vector2(1.12, 1.12)
	holder.add_child(preview_doll)

	var dir_row := HBoxContainer.new()
	dir_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dir_row.add_theme_constant_override("separation", 4)
	left.add_child(dir_row)
	var dir_labels: Array[String] = ["Dn", "Lt", "Rt", "Up"]
	for i: int in range(4):
		var btn := Button.new()
		btn.text = dir_labels[i]
		btn.add_theme_font_size_override("font_size", 8)
		var d_idx: int = i
		btn.pressed.connect(func() -> void:
			preview_dir = d_idx
			if preview_doll != null:
				preview_doll.call("set_facing_direction", preview_dir)
		)
		dir_row.add_child(btn)

	var walk_btn := Button.new()
	walk_btn.text = "Toggle Walk Preview"
	walk_btn.add_theme_font_size_override("font_size", 8)
	walk_btn.pressed.connect(func() -> void:
		preview_walking = not preview_walking
	)
	left.add_child(walk_btn)

	status_label = Label.new()
	status_label.text = "Mix & match hair, eyes & outfits!"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 8)
	status_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.96))
	left.add_child(status_label)

	# Right pane
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 5)
	body.add_child(right)

	tab_bar = GridContainer.new()
	tab_bar.columns = 5
	tab_bar.add_theme_constant_override("h_separation", 4)
	tab_bar.add_theme_constant_override("v_separation", 3)
	right.add_child(tab_bar)

	for tab: Dictionary in TABS:
		var tkey: String = String(tab["key"])
		var tbtn := Button.new()
		tbtn.text = String(tab["label"])
		tbtn.add_theme_font_size_override("font_size", 8)
		tbtn.custom_minimum_size = Vector2(62, 18)
		tbtn.pressed.connect(func() -> void:
			active_tab = tkey
			_rebuild_items()
		)
		tab_bar.add_child(tbtn)

	eye_color_row = HBoxContainer.new()
	eye_color_row.add_theme_constant_override("separation", 4)
	right.add_child(eye_color_row)
	var ec_label := Label.new()
	ec_label.text = "Iris:"
	ec_label.add_theme_font_size_override("font_size", 8)
	ec_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.98))
	eye_color_row.add_child(ec_label)
	for ec_var: Variant in Array(catalog.get("eye_colors", [])):
		if not (ec_var is Dictionary):
			continue
		var ec: Dictionary = ec_var as Dictionary
		var hex: String = String(ec.get("hex", "#FF1E8E"))
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(20, 16)
		sw.tooltip_text = String(ec.get("name", hex))
		var sw_style := StyleBoxFlat.new()
		sw_style.bg_color = Color(hex)
		sw_style.border_color = Color.WHITE
		sw_style.set_border_width_all(1)
		sw.add_theme_stylebox_override("normal", sw_style)
		sw.add_theme_stylebox_override("hover", sw_style)
		sw.pressed.connect(func() -> void:
			GameState.set_eye_color(hex)
			status_label.text = "Iris: %s" % String(ec.get("name", hex))
		)
		eye_color_row.add_child(sw)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(336, 156)
	right.add_child(scroll)

	items_list = VBoxContainer.new()
	items_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_list.add_theme_constant_override("separation", 3)
	scroll.add_child(items_list)


func _rebuild_items() -> void:
	for child: Node in items_list.get_children():
		child.queue_free()
	eye_color_row.visible = (active_tab == "eyes")

	var equipped_id: String = String(GameState.appearance.get(active_tab, ""))

	if active_tab == "body":
		for body_var: Variant in Array(catalog.get("bodies", [])):
			if not (body_var is Dictionary):
				continue
			var b: Dictionary = body_var as Dictionary
			var bid: String = String(b.get("id", ""))
			var btn := _make_item_row(String(b.get("name", bid)), bid == equipped_id, true, 0, bid, active_tab)
			items_list.add_child(btn)
		return

	if OPTIONAL_SLOTS.has(active_tab):
		var none_btn := Button.new()
		none_btn.text = ("[x] None / Unequip" if equipped_id.is_empty() else "[ ] None / Unequip")
		none_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		none_btn.add_theme_font_size_override("font_size", 8)
		none_btn.pressed.connect(func() -> void:
			GameState.set_appearance_slot(active_tab, "")
			status_label.text = "Removed %s" % active_tab
		)
		items_list.add_child(none_btn)

	# Only expose items marked status="new_v4" (active sprites in sprites/new/).
	# Older un-regenerated items stay hidden as "legacy_pending_v4" in legacy_ref/.
	var shown_count: int = 0
	for item_var: Variant in Array(catalog.get("items", [])):
		if not (item_var is Dictionary):
			continue
		var item: Dictionary = item_var as Dictionary
		if String(item.get("slot", "")) != active_tab:
			continue
		if String(item.get("status", "legacy_pending_v4")) != "new_v4":
			continue
		var iid: String = String(item.get("id", ""))
		var price: int = int(item.get("price_usd", 0))
		var owned: bool = (price <= 0) or GameState.owned_wardrobe_ids.has(iid)
		var is_eq: bool = (iid == equipped_id)
		items_list.add_child(_make_item_row(String(item.get("name", iid)), is_eq, owned, price, iid, active_tab))
		shown_count += 1
	if shown_count == 0:
		var placeholder := Label.new()
		placeholder.text = "(Pending v4 AI art — old refs kept in legacy_ref/)"
		placeholder.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		placeholder.add_theme_font_size_override("font_size", 8)
		placeholder.add_theme_color_override("font_color", Color(0.65, 0.62, 0.78))
		items_list.add_child(placeholder)


func _make_item_row(item_name: String, is_eq: bool, owned: bool, price: int, item_id: String, slot: String) -> Button:
	var btn := Button.new()
	var suffix: String = "  [EQUIPPED]" if is_eq else ("  [OWNED]" if owned else "  [$%d]" % price)
	btn.text = item_name + suffix
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_size_override("font_size", 8)
	if is_eq:
		btn.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	elif owned:
		btn.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	else:
		btn.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	btn.pressed.connect(func() -> void:
		if is_eq and OPTIONAL_SLOTS.has(slot):
			GameState.set_appearance_slot(slot, "")
			status_label.text = "Removed: %s" % item_name
		elif owned:
			GameState.set_appearance_slot(slot, item_id)
			status_label.text = "Equipped: %s" % item_name
		elif GameState.buy_or_equip_wardrobe_item(item_id, slot, price):
			status_label.text = "Bought & equipped: %s" % item_name
		else:
			status_label.text = "Need $%d for %s" % [price, item_name]
	)
	return btn
