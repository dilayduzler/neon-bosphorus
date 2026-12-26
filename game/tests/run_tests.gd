extends SceneTree
## Headless automated test suite for Neon Bosphorus.
## Run with: godot --headless --path game --script res://tests/run_tests.gd

const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")
const CameraRes = preload("res://src/resources/camera_resource.gd")

var _failures: int = 0
var _passed: int = 0


func _init() -> void:
	print("=== Neon Bosphorus Headless Test Suite ===")
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", msg)
	else:
		_failures += 1
		push_error("[FAIL] " + msg)
		print("[FAIL] ", msg)


func _run_all() -> void:
	_test_resources_load()
	_test_input_mode_state_machine()
	_test_economy_and_activities()
	_test_coding_sprint_bonus()
	_test_photo_quest_loop()
	_test_galata_quest_loop()
	_test_survival_and_day_cycle()
	_test_camera_progression_and_physics()
	_test_networking_tiers()
	_test_ui_overlays_instantiate()
	_test_paper_doll_and_wardrobe()
	_test_save_and_load_roundtrip()

	print("=== Summary: %d passed, %d failed ===" % [_passed, _failures])
	quit(1 if _failures > 0 else 0)


func _test_resources_load() -> void:
	var coding := load("res://data/activities/freelance_sprint.tres") as ActivityRes
	var mvp_gig := load("res://data/activities/ai_prototype_gig.tres") as ActivityRes
	var quest := load("res://data/quests/ferry_cat_photo.tres") as QuestRes
	var skyline_quest := load("res://data/quests/rooftop_skyline_photo.tres") as QuestRes
	var apt_quest := load("res://data/quests/apartment_skyline_photo.tres") as QuestRes
	var starter_cam := load("res://data/cameras/starter_potato_cam.tres") as CameraRes
	var thrift_cam := load("res://data/cameras/thrift_film_35mm.tres") as CameraRes
	var pro_cam := load("res://data/cameras/neon_mirrorless_pro.tres") as CameraRes
	var apt_scene := load("res://scenes/apartment.tscn") as PackedScene
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var galata_scene := load("res://scenes/galata_rooftop.tscn") as PackedScene
	_assert_true(coding != null and coding.base_payout == 180, "Freelance coding ActivityResource loads")
	_assert_true(mvp_gig != null and mvp_gig.base_payout == 320, "Startup MVP ActivityResource loads")
	_assert_true(quest != null and quest.required_subject_tag == &"istanbul_cat", "Ferry cat QuestResource loads")
	_assert_true(skyline_quest != null and skyline_quest.required_subject_tag == &"galata_tower", "Galata skyline QuestResource loads")
	_assert_true(apt_quest != null and apt_quest.required_subject_tag == &"cyber_skyline", "Apartment skyline QuestResource loads")
	_assert_true(starter_cam != null and starter_cam.price == 0, "Starter beat-up CameraResource loads")
	_assert_true(thrift_cam != null and thrift_cam.price == 1200, "Thrift 35mm CameraResource loads")
	_assert_true(pro_cam != null and pro_cam.price == 6500, "Pro mirrorless CameraResource loads")
	_assert_true(apt_scene != null, "Lofi Apartment scene PackedScene loads cleanly")
	_assert_true(main_scene != null, "Main scene PackedScene loads cleanly")
	_assert_true(galata_scene != null, "Galata Rooftop PackedScene loads cleanly")


func _test_input_mode_state_machine() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var eb: Node = root.get_node("/root/EventBus")
	var seen: Array[int] = []
	var cb := func(new_mode: int) -> void: seen.append(new_mode)
	eb.input_mode_changed.connect(cb)
	gs.set_input_mode(gs.InputMode.PHONE)
	gs.set_input_mode(gs.InputMode.EXPLORE)
	eb.input_mode_changed.disconnect(cb)
	_assert_true(gs.input_mode == gs.InputMode.EXPLORE, "InputMode resets cleanly to EXPLORE")
	_assert_true(seen.size() == 2 and seen[0] == int(gs.InputMode.PHONE), "EventBus.input_mode_changed emits on mode transitions")


func _test_economy_and_activities() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.money = 250
	gs.energy = 100
	gs.earnings_by_source = {"photography": 0, "coding": 0, "quests": 0}
	var coding := load("res://data/activities/freelance_sprint.tres") as ActivityRes
	var ok: bool = gs.complete_activity(coding)
	_assert_true(ok, "complete_activity succeeds with sufficient energy")
	_assert_true(gs.money == 430, "Wallet updates from $250 to $430 after coding sprint")
	_assert_true(gs.energy == 85, "Energy deducts 15 points")
	_assert_true(int(gs.earnings_by_source.get("coding", 0)) == 180, "Coding earnings breakdown updated")
	_assert_true(gs.get_goal_progress() > 0.0 and gs.get_goal_progress() < 1.0, "Road to $1M goal progress computes cleanly")


func _test_coding_sprint_bonus() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.energy = 100
	var before_money: int = gs.money
	var before_coding: int = int(gs.earnings_by_source.get("coding", 0))
	var mvp_gig := load("res://data/activities/ai_prototype_gig.tres") as ActivityRes
	var ok: bool = gs.complete_coding_sprint(mvp_gig, 70)
	_assert_true(ok, "complete_coding_sprint succeeds with bonus payout")
	_assert_true(gs.money == before_money + 390, "Wallet credits base ($320) + clean commit bonus ($70)")
	_assert_true(int(gs.earnings_by_source.get("coding", 0)) == before_coding + 390, "Coding earnings breakdown includes bonus")


func _test_photo_quest_loop() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var quest := load("res://data/quests/ferry_cat_photo.tres") as QuestRes
	var before_money: int = gs.money
	_assert_true(gs.accept_quest(quest), "Networking side quest accepted")
	gs.record_photo(&"istanbul_cat", 90, "user://photos/test_cat.png")
	_assert_true(gs.completed_quests.has("ferry_cat_photo"), "Snapping matching subject completes side quest")
	_assert_true(gs.money == before_money + (35 + 90 * 2) + 300, "Photo payout + quest reward deposited")


func _test_galata_quest_loop() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var quest := load("res://data/quests/rooftop_skyline_photo.tres") as QuestRes
	var before_quests: int = int(gs.earnings_by_source.get("quests", 0))
	_assert_true(gs.accept_quest(quest), "Kaan's Galata skyline quest accepted")
	gs.record_photo(&"galata_tower", 95, "user://photos/test_galata.png")
	_assert_true(gs.completed_quests.has("rooftop_skyline_photo"), "Snapping galata_tower completes rooftop quest")
	_assert_true(int(gs.earnings_by_source.get("quests", 0)) == before_quests + 450, "Quest earnings breakdown includes $450 reward")


func _test_survival_and_day_cycle() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.day = 1
	gs.hour = 20
	gs.minute = 0
	gs.health = 100
	gs.hunger = 50
	gs.money = 200
	# 10 real seconds = 16 game minutes (15 min = 900s = 1440 min)
	gs.tick_simulation(10.0)
	_assert_true(gs.minute == 16, "15-min real-time day clock advances 16 game mins in 10s")
	# Eating restores hunger & health and deducts cost
	_assert_true(gs.eat_food(25, 10, 12, "Simit"), "eat_food succeeds with enough cash")
	_assert_true(gs.hunger == 75 and gs.money == 188, "eat_food restores hunger and deducts $12")
	# Fainting on 0 HP triggers recovery + clinic fee + next morning
	gs.apply_health_damage(120, "Test danger")
	_assert_true(gs.day == 2 and gs.hour == 9 and gs.health == 60, "Fainting advances to Day 2 09:00 and recovers HP to 60")
	_assert_true(gs.money == 188 - gs.FAINT_FEE, "Fainting applies clinic fee")


func _test_camera_progression_and_physics() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.owned_cameras.clear()
	gs.owned_cameras.append("starter_potato_cam")
	gs.equipped_camera_id = "starter_potato_cam"
	gs.money = 100
	_assert_true(not gs.buy_or_equip_camera("thrift_film_35mm"), "Cannot buy Thrift 35mm without $1200")
	gs.money = 1500
	_assert_true(gs.buy_or_equip_camera("thrift_film_35mm"), "Buys and equips Thrift 35mm when affordable")
	_assert_true(gs.equipped_camera_id == "thrift_film_35mm" and gs.money == 300, "Camera purchase deducts $1200 and equips")

	var photo_script := load("res://src/activities/photography_system.gd") as GDScript
	var photo_node := CanvasLayer.new()
	photo_node.set_script(photo_script)
	photo_node.set("target_focus", 0.6)
	photo_node.set("focus_value", 0.6)
	var cam: CameraRes = gs.get_equipped_camera()
	var focus_s: float = photo_node.compute_focus_score(cam)
	_assert_true(focus_s >= 0.99, "Manual focus lock scores 100% when dialed onto target distance")
	photo_node.free()


func _test_networking_tiers() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.networking = 0
	_assert_true(gs.get_networking_tier() == 0, "Networking starts at Tier 0")
	gs.add_networking(25)
	_assert_true(gs.get_networking_tier() == 1 and gs.get_networking_payout_multiplier() > 1.0, "Networking >=20 reaches Tier 1 with payout boost")
	gs.add_networking(80)
	_assert_true(gs.get_networking_tier() == 3, "Networking >=100 reaches Tier 3")


func _test_ui_overlays_instantiate() -> void:
	var phone_script := load("res://src/ui/phone_ui.gd") as GDScript
	var coding_script := load("res://src/ui/coding_minigame.gd") as GDScript
	var phone_node := CanvasLayer.new()
	phone_node.set_script(phone_script)
	var coding_node := CanvasLayer.new()
	coding_node.set_script(coding_script)
	_assert_true(phone_script != null and phone_node.has_method("_refresh_shop"), "PhoneUI script loads and exposes shop refresh")
	_assert_true(coding_script != null and coding_node.has_method("_submit_commit"), "CodingMinigame script loads and exposes commit handler")
	phone_node.free()
	coding_node.free()


func _test_paper_doll_and_wardrobe() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var cat: Dictionary = gs.load_wardrobe_catalog()
	_assert_true(Array(cat.get("bodies", [])).size() == 2, "Wardrobe catalog loads 2 body bases")
	_assert_true(Array(cat.get("eye_colors", [])).size() >= 6, "Wardrobe catalog loads eye color presets")
	_assert_true(Array(cat.get("items", [])).size() >= 40, "Wardrobe catalog loads 40+ items")

	gs.set_eye_color("#38F2E6")
	_assert_true(String(gs.appearance.get("eye_color", "")) == "#38F2E6", "Eye color updates on GameState")

	var doll_script := load("res://src/player/paper_doll.gd") as GDScript
	var doll := Node2D.new()
	doll.set_script(doll_script)
	_assert_true(String(doll.get("BASE_SPRITE_DIR")).ends_with("sprites/new/"), "PaperDoll loads strictly from sprites/new/")
	_assert_true(String(gs.appearance.get("accessory_body", "")) == "", "Default accessory_body empty until v4 AI regeneration")
	doll._ready()
	doll.call("set_facing_direction", 3) # UP / back view
	var hair_back_sp: Sprite2D = doll.layers.get("hair_back", null) as Sprite2D
	var eyes_sp: Sprite2D = doll.layers.get("eyes_base", null) as Sprite2D
	_assert_true(hair_back_sp != null and hair_back_sp.z_index == 65, "UP view flips hair_back z_index to 65")
	_assert_true(eyes_sp != null and not eyes_sp.visible, "UP view hides eyes_base layer")
	doll.call("set_walking", true, 0.2)
	_assert_true(int(doll.get("current_row")) > 0, "Walking cycles past idle row 0")
	doll.free()

	var w_script := load("res://src/ui/wardrobe_ui.gd") as GDScript
	var w_node := CanvasLayer.new()
	w_node.set_script(w_script)
	_assert_true(w_script != null and w_node.has_method("_rebuild_items"), "WardrobeUI script loads and exposes _rebuild_items")
	_assert_true(w_node.OPTIONAL_SLOTS.has("bottom") and w_node.OPTIONAL_SLOTS.has("top"), "WardrobeUI allows unequipping bottom/skirt and top")
	w_node.free()
	gs.set_appearance_slot("bottom", "")
	_assert_true(String(gs.appearance.get("bottom", "X")) == "", "Bottom/skirt unequips cleanly to empty string")

	# Coding Sprint v2: Option B 35% kill-fee, cooldown & skill XP
	var coding_act: ActivityRes = load("res://data/activities/freelance_sprint.tres") as ActivityRes
	gs.energy = 100
	gs.coding_skill_xp = 0
	gs.coding_cooldown_remaining_mins = 0
	var paid_fail: int = gs.complete_coding_sprint_v2(coding_act, 0, true)
	_assert_true(paid_fail == int(round(float(coding_act.base_payout) * 0.35)), "Coding Sprint v2 fail pays 35% kill-fee")
	_assert_true(gs.coding_cooldown_remaining_mins == 90, "Coding Sprint v2 fail applies 90-min anti-spam cooldown")
	_assert_true(gs.coding_skill_xp == 5, "Coding Sprint v2 fail grants small skill XP")
	gs.advance_minutes(90)
	_assert_true(gs.coding_cooldown_remaining_mins == 0, "Cooldown decrements cleanly as game time advances")
	_test_room_grid_physics_and_mochi()


func _test_room_grid_physics_and_mochi() -> void:
	var FurnitureRes := load("res://src/resources/furniture_resource.gd") as GDScript
	var GridScript := load("res://src/world/room_grid_manager.gd") as GDScript
	var g: RefCounted = GridScript.new()

	var table: Resource = FurnitureRes.new()
	table.id = "test_table"
	table.footprint = Vector2i(2, 1)
	table.placement_layer = FurnitureRes.PlacementLayer.FLOOR_SOLID
	table.blocks_walk = true
	table.can_rotate = true

	var desk: Resource = FurnitureRes.new()
	desk.id = "test_desk"
	desk.footprint = Vector2i(3, 1)
	desk.placement_layer = FurnitureRes.PlacementLayer.FLOOR_SOLID
	desk.blocks_walk = true

	var rug: Resource = FurnitureRes.new()
	rug.id = "test_rug"
	rug.footprint = Vector2i(4, 3)
	rug.placement_layer = FurnitureRes.PlacementLayer.RUG
	rug.blocks_walk = false

	_assert_true(g.call("can_place", table, Vector2i(5, 6), 0), "2x1 table fits on 2 free floor tiles")
	_assert_true(not g.call("can_place", table, Vector2i(15, 6), 0), "2x1 table cannot straddle shared wall")
	_assert_true(not g.call("can_place", desk, Vector2i(14, 3), 0), "3x1 desk cannot clip past main room wall")
	_assert_true(not g.call("can_place", table, Vector2i(7, 11), 0), "Solid table cannot block front door")
	_assert_true(not g.call("can_place", table, Vector2i(5, 6), 0, "", Vector2i(5, 6)), "Solid table cannot drop on player feet")
	_assert_true(not g.call("can_place", table, Vector2i(5, 6), 0, "", Vector2i(-9, -9), Vector2i(6, 6)), "Solid table cannot drop on Mochi")
	_assert_true(table.call("get_rotated_footprint", 1) == Vector2i(1, 2), "Rotating 2x1 table yields 1x2 footprint")

	g.call("place_item", rug, Vector2i(4, 5), 0)
	_assert_true(g.call("can_place", table, Vector2i(5, 6), 0), "2x1 solid table can sit on top of RUG layer")
	g.call("place_item", table, Vector2i(5, 6), 0)
	_assert_true(not g.call("can_place", desk, Vector2i(4, 6), 0), "3x1 desk blocked by overlapping 2x1 table")
	_assert_true(not g.call("is_cell_walkable", Vector2i(5, 6)) and not g.call("is_cell_walkable", Vector2i(6, 6)), "2x1 table marks both tiles non-walkable")

	# Mochi BFS pathfinding through open doorway (rows 4..5) into kitchen
	_assert_true(not g.call("can_step_between", Vector2i(15, 3), Vector2i(16, 3)), "Shared wall blocks row 3")
	_assert_true(g.call("can_step_between", Vector2i(15, 4), Vector2i(16, 4)), "Doorway opens row 4 to kitchen")
	var k_path: Array = g.call("find_path", Vector2i(8, 7), Vector2i(18, 5))
	_assert_true(k_path.size() > 0, "Mochi BFS finds valid path from main room to kitchen through doorway")

	# Player scene collision & MOTION_MODE_FLOATING check
	var p_scene := load("res://scenes/player.tscn") as PackedScene
	var p_inst: CharacterBody2D = p_scene.instantiate() as CharacterBody2D
	p_inst._ready()
	_assert_true(p_inst.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING, "Player uses MOTION_MODE_FLOATING")
	_assert_true(p_inst.collision_layer == 4 and p_inst.collision_mask == 11, "Player collides with walls, furniture & Mochi")
	p_inst.free()

	# Save/load room_layouts roundtrip check
	var gs: Node = root.get_node("/root/GameState")
	gs.room_layouts["apartment"] = g.call("serialize_layout")
	_test_inventory_hub_and_pc()


func _test_inventory_hub_and_pc() -> void:
	var gs: Node = root.get_node("/root/GameState")
	_assert_true(gs.bag_slots == 8, "Starter bag starts with 8 unlocked slots")
	_assert_true(gs.add_item("simit", 2), "Stacking existing simit succeeds")
	var simit_qty: int = 0
	for s: Dictionary in gs.inventory:
		if String(s.get("id", "")) == "simit":
			simit_qty = int(s.get("qty", 0))
	_assert_true(simit_qty == 4, "Simit stack increments cleanly to 4")

	gs.money = 100
	_assert_true(not gs.upgrade_bag(), "Cannot upgrade bag without $350")
	gs.money = 500
	_assert_true(gs.upgrade_bag() and gs.bag_slots == 16, "Upgrades bag from 8 to 16 slots for $350")
	_assert_true(gs.money == 150, "Bag upgrade deducts $350")

	gs.hunger = 50
	gs.energy = 100
	var pre_xp: int = gs.photo_skill_xp
	var paid: int = gs.complete_photo_edit(0.95)
	_assert_true(paid > 100 and gs.photo_skill_xp == pre_xp + 20, "PC NeonLab photo edit pays out & grants +20 Photo XP")
	_assert_true(gs.energy == 90, "PC NeonLab photo edit costs 10 Energy")

	var hub_s := load("res://src/ui/hub_ui.gd") as GDScript
	var pc_s := load("res://src/ui/pc_desktop_ui.gd") as GDScript
	_assert_true(hub_s != null, "HubUI script loads cleanly")
	_assert_true(pc_s != null, "PCDesktopUI script loads cleanly")


func _test_save_and_load_roundtrip() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var tmp_save: String = "user://test_roundtrip_save.json"
	var expected_money: int = gs.money
	var expected_health: int = gs.health
	var expected_hunger: int = gs.hunger
	var expected_net: int = gs.networking
	var expected_cam: String = gs.equipped_camera_id
	var expected_eye_color: String = String(gs.appearance.get("eye_color", ""))
	var expected_coding: int = int(gs.earnings_by_source.get("coding", 0))
	var expected_photo: int = int(gs.earnings_by_source.get("photography", 0))
	var expected_quests: int = int(gs.earnings_by_source.get("quests", 0))
	var err: Error = gs.save_game(tmp_save)
	_assert_true(err == OK, "JSON save writes cleanly")
	gs.money = 0
	gs.health = 1
	gs.hunger = 1
	gs.networking = 0
	gs.equipped_camera_id = "starter_potato_cam"
	gs.appearance["eye_color"] = "#000000"
	gs.earnings_by_source = {"photography": 0, "coding": 0, "quests": 0}
	var loaded: bool = gs.load_game(tmp_save)
	_assert_true(loaded and gs.money == expected_money, "JSON load restores wallet and state")
	_assert_true(
		gs.health == expected_health and gs.hunger == expected_hunger and gs.networking == expected_net and gs.equipped_camera_id == expected_cam,
		"JSON load restores health, hunger, networking, and equipped camera"
	)
	_assert_true(
		String(gs.appearance.get("eye_color", "")) == expected_eye_color,
		"JSON load restores paper-doll appearance and eye color"
	)
	_assert_true(
		int(gs.earnings_by_source.get("coding", -1)) == expected_coding
		and int(gs.earnings_by_source.get("photography", -1)) == expected_photo
		and int(gs.earnings_by_source.get("quests", -1)) == expected_quests,
		"JSON load restores earnings_by_source breakdown"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
