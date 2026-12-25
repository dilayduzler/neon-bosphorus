extends CanvasLayer
## In-game Neo-Istanbul cyberpunk smartphone UI (640x360).
## Toggle with [TAB] or [P]. Strictly isolated via GameState.InputMode.

enum Tab {
	ALBUM,
	QUESTS,
	GOAL,
	SHOP,
}

const QuestRes = preload("res://src/resources/quest_resource.gd")
const CameraRes = preload("res://src/resources/camera_resource.gd")
const HERO_PORTRAIT: Texture2D = preload("res://assets/textures/portrait_hero.png")

const QUEST_POOL: Array[String] = [
	"res://data/quests/apartment_skyline_photo.tres",
	"res://data/quests/ferry_cat_photo.tres",
	"res://data/quests/rooftop_skyline_photo.tres",
]

const FOOD_ITEMS: Array[Dictionary] = [
	{"label": "Street Simit", "cost": 12, "hunger": 22, "health": 4},
	{"label": "Midnight Ramen", "cost": 18, "hunger": 40, "health": 10},
	{"label": "Warm Meal Box", "cost": 35, "hunger": 65, "health": 25},
]

var is_open: bool = false
var active_tab: Tab = Tab.ALBUM

var overlay: PanelContainer
var album_view: Control
var album_list: VBoxContainer
var quests_view: Control
var quests_list: VBoxContainer
var goal_view: Control
var goal_summary: Label
var goal_progress_bar: ProgressBar
var goal_breakdown: Label
var shop_view: Control
var shop_list: VBoxContainer
var tab_buttons: Array[Button] = []


func _ready() -> void:
	layer = 15
	_build_ui()
	_set_open(false)
	EventBus.money_changed.connect(_on_state_changed)
	EventBus.photo_captured.connect(_on_state_changed)
	EventBus.quest_accepted.connect(_on_state_changed)
	EventBus.quest_completed.connect(_on_state_changed)
	EventBus.camera_equipped.connect(_on_state_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("phone_toggle"):
		if not is_open and GameState.input_mode == GameState.InputMode.EXPLORE:
			_set_open(true)
			get_viewport().set_input_as_handled()
		elif is_open and GameState.input_mode == GameState.InputMode.PHONE:
			_set_open(false)
			get_viewport().set_input_as_handled()
		return
	if not is_open or GameState.input_mode != GameState.InputMode.PHONE:
		return
	if event.is_action_pressed("ui_cancel"):
		_set_open(false)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		var key_ev := event as InputEventKey
		if key_ev.physical_keycode == KEY_1:
			_switch_tab(Tab.ALBUM)
			get_viewport().set_input_as_handled()
		elif key_ev.physical_keycode == KEY_2:
			_switch_tab(Tab.QUESTS)
			get_viewport().set_input_as_handled()
		elif key_ev.physical_keycode == KEY_3:
			_switch_tab(Tab.GOAL)
			get_viewport().set_input_as_handled()
		elif key_ev.physical_keycode == KEY_4:
			_switch_tab(Tab.SHOP)
			get_viewport().set_input_as_handled()


func _set_open(open_state: bool) -> void:
	is_open = open_state
	overlay.visible = is_open
	if is_open:
		GameState.set_input_mode(GameState.InputMode.PHONE)
		_refresh_all()
	elif GameState.input_mode == GameState.InputMode.PHONE:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)
	EventBus.phone_toggled.emit(is_open)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	overlay = PanelContainer.new()
	overlay.position = Vector2(140, 48)
	overlay.custom_minimum_size = Vector2(360, 264)
	overlay.size = Vector2(360, 264)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.13, 0.96)
	style.border_color = Color(0.28, 0.96, 1.0, 0.95)
	style.set_border_width_all(2)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	overlay.add_theme_stylebox_override("panel", style)
	root.add_child(overlay)

	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 6)
	overlay.add_child(main_col)

	# Header bar
	var header := HBoxContainer.new()
	main_col.add_child(header)

	var title := Label.new()
	title.text = "BOSPHERE OS  //  PHONE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.add_theme_font_size_override("font_size", 9)
	close_btn.pressed.connect(func() -> void: _set_open(false))
	header.add_child(close_btn)

	# Tabs
	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 6)
	main_col.add_child(tabs_row)

	var tab_titles: Array[String] = ["[1] Album", "[2] Quests", "[3] $1M", "[4] Shop"]
	for i: int in range(tab_titles.size()):
		var btn := Button.new()
		btn.text = tab_titles[i]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 9)
		var target_tab: Tab = i as Tab
		btn.pressed.connect(func() -> void: _switch_tab(target_tab))
		tabs_row.add_child(btn)
		tab_buttons.append(btn)

	# Tab 1: Album
	var album_scroll := ScrollContainer.new()
	album_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	album_scroll.custom_minimum_size = Vector2(336, 180)
	main_col.add_child(album_scroll)
	album_view = album_scroll

	album_list = VBoxContainer.new()
	album_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	album_list.add_theme_constant_override("separation", 5)
	album_scroll.add_child(album_list)

	# Tab 2: Quests
	var quests_col := VBoxContainer.new()
	quests_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	quests_col.add_theme_constant_override("separation", 6)
	main_col.add_child(quests_col)
	quests_view = quests_col

	var quests_scroll := ScrollContainer.new()
	quests_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	quests_scroll.custom_minimum_size = Vector2(336, 148)
	quests_col.add_child(quests_scroll)

	quests_list = VBoxContainer.new()
	quests_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quests_list.add_theme_constant_override("separation", 4)
	quests_scroll.add_child(quests_list)

	var refresh_btn := Button.new()
	refresh_btn.text = "Refresh Networking Feed"
	refresh_btn.add_theme_font_size_override("font_size", 9)
	refresh_btn.pressed.connect(_on_refresh_networking_feed)
	quests_col.add_child(refresh_btn)

	# Tab 3: $1M Goal (with heroine 48x48 profile thumbnail)
	var goal_col := VBoxContainer.new()
	goal_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	goal_col.add_theme_constant_override("separation", 8)
	main_col.add_child(goal_col)
	goal_view = goal_col

	var profile_row := HBoxContainer.new()
	profile_row.add_theme_constant_override("separation", 10)
	goal_col.add_child(profile_row)

	var avatar := TextureRect.new()
	avatar.texture = HERO_PORTRAIT
	avatar.custom_minimum_size = Vector2(48, 48)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	profile_row.add_child(avatar)

	goal_summary = Label.new()
	goal_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_summary.add_theme_font_size_override("font_size", 10)
	goal_summary.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	profile_row.add_child(goal_summary)

	goal_progress_bar = ProgressBar.new()
	goal_progress_bar.max_value = 100.0
	goal_progress_bar.show_percentage = false
	goal_progress_bar.custom_minimum_size = Vector2(336, 10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.15, 0.26, 1.0)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.30, 0.70, 1.0)
	goal_progress_bar.add_theme_stylebox_override("background", bg)
	goal_progress_bar.add_theme_stylebox_override("fill", fill)
	goal_col.add_child(goal_progress_bar)

	goal_breakdown = Label.new()
	goal_breakdown.add_theme_font_size_override("font_size", 9)
	goal_breakdown.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	goal_col.add_child(goal_breakdown)

	var save_btn := Button.new()
	save_btn.text = "Save Game (JSON)"
	save_btn.add_theme_font_size_override("font_size", 9)
	save_btn.pressed.connect(func() -> void: GameState.save_game())
	goal_col.add_child(save_btn)

	# Tab 4: Shop (Food Delivery & Camera Upgrades)
	var shop_scroll := ScrollContainer.new()
	shop_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_scroll.custom_minimum_size = Vector2(336, 180)
	main_col.add_child(shop_scroll)
	shop_view = shop_scroll

	shop_list = VBoxContainer.new()
	shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_list.add_theme_constant_override("separation", 4)
	shop_scroll.add_child(shop_list)

	_switch_tab(Tab.ALBUM)


func _switch_tab(tab: Tab) -> void:
	active_tab = tab
	album_view.visible = tab == Tab.ALBUM
	quests_view.visible = tab == Tab.QUESTS
	goal_view.visible = tab == Tab.GOAL
	shop_view.visible = tab == Tab.SHOP
	for i: int in range(tab_buttons.size()):
		tab_buttons[i].disabled = (i == int(tab))
	if is_open:
		_refresh_all()


func _on_state_changed(_a: Variant = null, _b: Variant = null) -> void:
	if is_open:
		_refresh_all()


func _refresh_all() -> void:
	_refresh_album()
	_refresh_quests()
	_refresh_goal()
	_refresh_shop()


func _refresh_album() -> void:
	for child: Node in album_list.get_children():
		child.queue_free()

	if GameState.photo_album.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No snapshots yet.\nPress [C] to aim and [SPACE] to snap the city skyline or cat!"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 9)
		empty_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.94))
		album_list.add_child(empty_lbl)
		return

	for i: int in range(GameState.photo_album.size() - 1, -1, -1):
		var entry: Dictionary = GameState.photo_album[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(64, 42)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var img_path: String = String(entry.get("path", ""))
		if not img_path.is_empty() and FileAccess.file_exists(img_path):
			var abs_path: String = ProjectSettings.globalize_path(img_path)
			var img: Image = Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				thumb.texture = ImageTexture.create_from_image(img)
		row.add_child(thumb)

		var info := Label.new()
		info.text = "%s\nScore %d  •  +$%d  •  Day %d" % [
			String(entry.get("subject_tag", "photo")),
			int(entry.get("score", 0)),
			int(entry.get("payout", 0)),
			int(entry.get("day", 1)),
		]
		info.add_theme_font_size_override("font_size", 9)
		info.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
		row.add_child(info)
		album_list.add_child(row)


func _refresh_quests() -> void:
	for child: Node in quests_list.get_children():
		child.queue_free()

	var header_active := Label.new()
	header_active.text = "ACTIVE (%d)" % GameState.active_quests.size()
	header_active.add_theme_font_size_override("font_size", 9)
	header_active.add_theme_color_override("font_color", Color(1.0, 0.77, 0.36))
	quests_list.add_child(header_active)

	if GameState.active_quests.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "No active quests. Tap Refresh below or check the window!"
		none_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_lbl.add_theme_font_size_override("font_size", 9)
		quests_list.add_child(none_lbl)
	else:
		for qid: String in GameState.active_quests.keys():
			var q: Dictionary = GameState.active_quests[qid]
			var qlbl := Label.new()
			qlbl.text = "• %s ($%d) — Tag: %s" % [
				String(q.get("title", qid)),
				int(q.get("reward_money", 0)),
				String(q.get("required_tag", "")),
			]
			qlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			qlbl.add_theme_font_size_override("font_size", 9)
			qlbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
			quests_list.add_child(qlbl)

	var header_done := Label.new()
	header_done.text = "COMPLETED (%d)" % GameState.completed_quests.size()
	header_done.add_theme_font_size_override("font_size", 9)
	header_done.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	quests_list.add_child(header_done)

	for qid: String in GameState.completed_quests:
		var dlbl := Label.new()
		dlbl.text = "✓ %s" % qid
		dlbl.add_theme_font_size_override("font_size", 9)
		dlbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.90))
		quests_list.add_child(dlbl)


func _refresh_goal() -> void:
	var pct: float = GameState.get_goal_progress() * 100.0
	goal_summary.text = "ROAD TO $1,000,000\n$%d  (%.3f%%)" % [GameState.money, pct]
	goal_progress_bar.value = maxf(pct, 1.5 if GameState.money > 0 else 0.0)
	var photo_earn: int = int(GameState.earnings_by_source.get("photography", 0))
	var code_earn: int = int(GameState.earnings_by_source.get("coding", 0))
	var quest_earn: int = int(GameState.earnings_by_source.get("quests", 0))
	goal_breakdown.text = (
		"Earnings Breakdown:\n"
		+ "• Photography:  $%d\n" % photo_earn
		+ "• Coding Gigs:  $%d\n" % code_earn
		+ "• Side Quests:  $%d\n\n" % quest_earn
		+ "Net: %d (T%d, %.2fx)  •  Rep: %d  •  Day %d"
		% [
			GameState.networking,
			GameState.get_networking_tier(),
			GameState.get_networking_payout_multiplier(),
			GameState.reputation,
			GameState.day,
		]
	)


func _refresh_shop() -> void:
	for child: Node in shop_list.get_children():
		child.queue_free()

	var food_hdr := Label.new()
	food_hdr.text = "LATE-NIGHT FOOD DELIVERY"
	food_hdr.add_theme_font_size_override("font_size", 8)
	food_hdr.add_theme_color_override("font_color", Color(1.0, 0.77, 0.36))
	shop_list.add_child(food_hdr)

	for item: Dictionary in FOOD_ITEMS:
		var btn := Button.new()
		btn.text = "%s ($%d)  +%d Food / +%d HP" % [
			String(item["label"]),
			int(item["cost"]),
			int(item["hunger"]),
			int(item["health"]),
		]
		btn.add_theme_font_size_override("font_size", 8)
		btn.pressed.connect(func() -> void:
			GameState.eat_food(int(item["hunger"]), int(item["health"]), int(item["cost"]), String(item["label"]))
		)
		shop_list.add_child(btn)

	var cam_hdr := Label.new()
	cam_hdr.text = "CAMERA GEAR & SECOND-HAND FINDS"
	cam_hdr.add_theme_font_size_override("font_size", 8)
	cam_hdr.add_theme_color_override("font_color", Color(0.28, 0.96, 1.0))
	shop_list.add_child(cam_hdr)

	for cam_id: String in GameState.CAMERA_CATALOG.keys():
		var path: String = String(GameState.CAMERA_CATALOG[cam_id])
		if not ResourceLoader.exists(path):
			continue
		var cam := load(path) as CameraRes
		if cam == null:
			continue
		var owned: bool = GameState.owned_cameras.has(cam_id)
		var equipped: bool = GameState.equipped_camera_id == cam_id
		var btn := Button.new()
		if equipped:
			btn.text = "★ %s (Equipped • %.2fx)" % [cam.display_name, cam.payout_multiplier]
			btn.disabled = true
		elif owned:
			btn.text = "Equip: %s (%.2fx)" % [cam.display_name, cam.payout_multiplier]
		else:
			btn.text = "Buy: %s ($%d • %.2fx)" % [cam.display_name, cam.price, cam.payout_multiplier]
		btn.add_theme_font_size_override("font_size", 8)
		btn.pressed.connect(func() -> void:
			GameState.buy_or_equip_camera(cam_id)
			_refresh_shop()
		)
		shop_list.add_child(btn)


func _on_refresh_networking_feed() -> void:
	for quest_path: String in QUEST_POOL:
		if not ResourceLoader.exists(quest_path):
			continue
		var q := load(quest_path) as QuestRes
		if q != null and GameState.accept_quest(q):
			_refresh_quests()
			return
	EventBus.toast_requested.emit("All current leads claimed!", Color(1.0, 0.77, 0.36))
