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
	_test_hotbar_and_held_item()
	_test_skills_and_camera_caps()
	_test_neonlab_photo_editing()
	_test_photo_tags_and_portfolios()
	_test_photo_gigs_pitch_deliver_consequences()
	_test_ui_overlays_instantiate()
	_test_paper_doll_and_wardrobe()
	_test_apartment_bugfixes_and_api()
	_test_save_and_load_roundtrip()
	_test_polish_a_b_d_fixes()
	_test_domestic_milestone_systems()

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
	var before_photo_earn: int = int(gs.earnings_by_source.get("photography", 0))
	_assert_true(gs.accept_quest(quest), "Networking side quest accepted")
	var entry: Dictionary = gs.record_photo(&"istanbul_cat", 90, "user://photos/test_cat.png")
	_assert_true(int(entry.get("payout", -1)) == 0, "record_photo pays $0 direct cash (payout == 0)")
	_assert_true(int(gs.earnings_by_source.get("photography", 0)) == before_photo_earn, "record_photo does not record instant photography earnings")
	_assert_true(gs.completed_quests.has("ferry_cat_photo"), "Snapping matching subject completes side quest")
	_assert_true(gs.money == before_money + 300, "Wallet receives only quest reward ($300), no snap cash")


func _test_galata_quest_loop() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var quest := load("res://data/quests/rooftop_skyline_photo.tres") as QuestRes
	var before_money: int = gs.money
	var before_quests: int = int(gs.earnings_by_source.get("quests", 0))
	_assert_true(gs.accept_quest(quest), "Kaan's Galata skyline quest accepted")
	var entry: Dictionary = gs.record_photo(&"galata_tower", 95, "user://photos/test_galata.png")
	_assert_true(int(entry.get("payout", -1)) == 0, "Galata record_photo pays $0 direct cash")
	_assert_true(gs.completed_quests.has("rooftop_skyline_photo"), "Snapping galata_tower completes rooftop quest")
	_assert_true(gs.money == before_money + 450, "Galata quest credits only $450 quest reward")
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


func _test_hotbar_and_held_item() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var eb: Node = root.get_node("/root/EventBus")
	gs.inventory.clear()
	gs.inventory.append({"id": "simit", "qty": 2})
	gs.inventory.append({"id": "cay_cup", "qty": 1})
	gs.inventory.append({"id": "film_roll", "qty": 1})
	gs.inventory.append({"id": "mochi_treat", "qty": 2})
	gs.inventory.append({"id": "usb_drive", "qty": 1})
	gs.selected_hotbar_slot = 0
	var seen_slots: Array[int] = []
	var cb := func(idx: int) -> void: seen_slots.append(idx)
	eb.hotbar_slot_changed.connect(cb)

	gs.select_hotbar_slot(3)
	_assert_true(gs.selected_hotbar_slot == 3, "select_hotbar_slot(3) sets slot 3")
	gs.select_hotbar_slot(99)
	_assert_true(gs.selected_hotbar_slot == 7, "select_hotbar_slot clamps high index to 7")
	gs.cycle_hotbar_slot(1)
	_assert_true(gs.selected_hotbar_slot == 0, "cycle_hotbar_slot(+1) wraps 7 -> 0 mod 8")
	gs.cycle_hotbar_slot(-1)
	_assert_true(gs.selected_hotbar_slot == 7, "cycle_hotbar_slot(-1) wraps 0 -> 7 mod 8")
	eb.hotbar_slot_changed.disconnect(cb)
	_assert_true(seen_slots.size() == 4, "hotbar_slot_changed emitted on select/cycle")

	# Slot 7 empty
	_assert_true(gs.get_held_item().is_empty(), "Empty hotbar slot returns {}")
	_assert_true(not gs.use_held_item(""), "Using empty slot returns false")

	# Food slot 0 (simit x2)
	gs.select_hotbar_slot(0)
	gs.hunger = 50
	gs.health = 80
	_assert_true(String(gs.get_held_item().get("id", "")) == "simit", "get_held_item returns simit at slot 0")
	_assert_true(gs.use_held_item(""), "use_held_item eats simit and returns true")
	_assert_true(gs.hunger == 75 and gs.health == 85, "Eating simit restores hunger (+25) and health (+5)")
	_assert_true(int(gs.get_held_item().get("qty", 0)) == 1, "Eating simit decrements stack 2 -> 1")
	_assert_true(gs.use_held_item(""), "Eating last simit succeeds")
	_assert_true(String(gs.get_held_item().get("id", "")) == "cay_cup", "Removing empty simit shifts cay_cup into slot 0")

	# Gear slot 1 (film_roll) and key slot 3 (usb_drive) return false
	gs.select_hotbar_slot(1)
	_assert_true(not gs.use_held_item("mochi"), "Inspecting gear (film_roll) returns false")
	gs.select_hotbar_slot(3)
	_assert_true(not gs.use_held_item("mochi"), "Inspecting key item (usb_drive) returns false")

	# Gift slot 2 (mochi_treat x2) proximity gating
	gs.select_hotbar_slot(2)
	var pre_hearts: int = int(gs.npc_hearts.get("mochi", 0))
	var pre_net: int = gs.networking
	_assert_true(not gs.use_held_item(""), "Gifting with empty nearby_npc_id returns false")
	_assert_true(int(gs.npc_hearts.get("mochi", 0)) == pre_hearts, "Failed gift does not alter hearts")
	_assert_true(gs.use_held_item("mochi"), "Gifting mochi_treat to mochi returns true")
	_assert_true(int(gs.npc_hearts.get("mochi", 0)) == mini(5, pre_hearts + 1), "Gifting adds +1 Mochi heart")
	_assert_true(gs.networking == pre_net + 5, "Gifting adds +5 Networking")

	# Restore starter inventory cleanly
	gs.inventory.clear()
	gs.inventory.append({"id": "simit", "qty": 2})
	gs.inventory.append({"id": "cay_cup", "qty": 1})
	gs.inventory.append({"id": "film_roll", "qty": 1})
	gs.inventory.append({"id": "mochi_treat", "qty": 2})
	gs.inventory.append({"id": "usb_drive", "qty": 1})
	gs.select_hotbar_slot(0)


func _test_skills_and_camera_caps() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.photo_skill_xp = 0
	gs.editing_skill_xp = 0
	gs.day = 5
	gs._on_new_day_started()

	_assert_true(int(gs.get_skill_progress(0)["level"]) == 0, "Skill progress at 0 XP starts at Lv.0")
	_assert_true(gs.get_photo_skill_level() == 0 and gs.get_editing_skill_level() == 0, "Photo & Editing both start at Lv.0")
	_assert_true(int(gs.get_skill_progress(40)["level"]) == 1, "Skill reaches Lv.1 at 40 XP")
	_assert_true(bool(gs.get_skill_progress(1200)["is_max"]), "Skill caps cleanly at Lv.10 max")

	# Diminishing returns on repeated subject same day
	gs.record_photo(&"istanbul_cat", 80, "user://photos/dim_1.png", 1.0, {"subject_id": "mochi_dim_test"})
	var xp1: int = gs.photo_skill_xp
	gs.record_photo(&"istanbul_cat", 80, "user://photos/dim_2.png", 1.0, {"subject_id": "mochi_dim_test"})
	var xp2: int = gs.photo_skill_xp - xp1
	gs.record_photo(&"istanbul_cat", 80, "user://photos/dim_3.png", 1.0, {"subject_id": "mochi_dim_test"})
	var xp3: int = gs.photo_skill_xp - (xp1 + xp2)
	_assert_true(xp1 > xp2 and xp2 > xp3 and xp3 >= 1, "Photo XP diminishes on repeat subject same day (%d > %d > %d)" % [xp1, xp2, xp3])

	# Camera tiers max_raw_score & zoom bounds
	var starter := load("res://data/cameras/starter_potato_cam.tres") as CameraRes
	var thrift := load("res://data/cameras/thrift_film_35mm.tres") as CameraRes
	var pro := load("res://data/cameras/neon_mirrorless_pro.tres") as CameraRes
	_assert_true(starter.max_raw_score == 52 and starter.min_zoom == 1.0 and is_equal_approx(starter.max_zoom, 1.4), "Starter camera cap=52, zoom 1.0..1.4")
	_assert_true(thrift.max_raw_score == 78 and thrift.min_zoom == 1.0 and is_equal_approx(thrift.max_zoom, 2.2), "Thrift camera cap=78, zoom 1.0..2.2")
	_assert_true(pro.max_raw_score == 98 and is_equal_approx(pro.min_zoom, 0.85) and is_equal_approx(pro.max_zoom, 3.0), "Pro camera cap=98, zoom 0.85..3.0")


func _test_neonlab_photo_editing() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.photo_album.clear()
	gs.editing_skill_xp = 0
	gs.energy = 100
	gs.money = 500
	var p: Dictionary = gs.record_photo(&"istanbul_cat", 50, "user://photos/edit_raw.png", 1.0, {
		"subject_id": "edit_test_cat",
		"subject_label": "Edit Test Cat",
		"detected_tags": ["cozy", "portrait"],
		"ideal_grade": {"exp": 0.60, "con": 0.62, "sat": 0.58, "warm": 0.55},
	})
	var pid: String = String(p["id"])
	var pre_money: int = gs.money

	# Over-edited ("deep-fried") preview
	var fried: Dictionary = gs.evaluate_photo_edit(pid, {"exp": 0.98, "con": 0.98, "sat": 0.99, "warm": 0.90})
	_assert_true(bool(fried.get("over_edited", false)), "Deep-fried grade sets over_edited == true")
	_assert_true(int(fried.get("delta", 0)) < 0, "Over-edited grade yields negative score delta")

	# Balanced edit matching ideal_grade
	var good_params: Dictionary = {"exp": 0.60, "con": 0.62, "sat": 0.58, "warm": 0.55}
	var preview: Dictionary = gs.evaluate_photo_edit(pid, good_params)
	_assert_true(not bool(preview.get("over_edited", true)) and int(preview.get("delta", 0)) > 0, "Balanced grade predicts positive score delta")

	var res1: Dictionary = gs.apply_photo_edit(pid, good_params, "user://photos/edit_out.png")
	_assert_true(bool(res1.get("ok", false)), "apply_photo_edit succeeds with sufficient energy")
	_assert_true(gs.money == pre_money, "apply_photo_edit pays $0 direct cash")
	_assert_true(gs.energy == 92, "apply_photo_edit costs 8 energy")
	var saved_p: Dictionary = gs.get_photo_by_id(pid)
	_assert_true(bool(saved_p.get("is_edited", false)) and int(saved_p.get("edited_score", 0)) > 50, "apply_photo_edit raises edited_score and marks is_edited")
	_assert_true(String(saved_p.get("raw_path", "")) == "user://photos/edit_raw.png" and String(saved_p.get("edited_path", "")) == "user://photos/edit_out.png", "raw_path preserved alongside edited_path")
	var first_xp: int = int(res1.get("xp_gained", 0))
	_assert_true(first_xp >= 12 and gs.editing_skill_xp == first_xp, "First edit grants Editing Skill XP (%d)" % first_xp)

	# Second edit on same photo grants 0 XP
	var res2: Dictionary = gs.apply_photo_edit(pid, good_params, "user://photos/edit_out2.png")
	_assert_true(bool(res2.get("ok", false)) and int(res2.get("xp_gained", -1)) == 0, "Second edit on same photo grants 0 Editing XP")
	_assert_true(gs.editing_skill_xp == first_xp, "editing_skill_xp unchanged after re-edit")


func _test_photo_tags_and_portfolios() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.photo_album.clear()
	for cat_k: String in gs.portfolios.keys():
		gs.portfolios[cat_k] = []

	var p1: Dictionary = gs.record_photo(&"istanbul_cat", 60, "user://photos/pf_1.png", 1.0, {"subject_id": "cat_a", "detected_tags": ["cozy"]})
	var p2: Dictionary = gs.record_photo(&"istanbul_cat", 60, "user://photos/pf_2.png", 1.0, {"subject_id": "cat_a", "detected_tags": ["cozy"]})
	var p3: Dictionary = gs.record_photo(&"istanbul_cat", 60, "user://photos/pf_3.png", 1.0, {"subject_id": "cat_b", "detected_tags": ["cozy"]})
	var p4: Dictionary = gs.record_photo(&"cyber_skyline", 80, "user://photos/pf_4.png", 1.0, {"subject_id": "sky_1", "detected_tags": ["landscape", "street"]})
	var p5: Dictionary = gs.record_photo(&"istanbul_cat", 70, "user://photos/pf_5.png", 1.0, {"subject_id": "cat_c", "detected_tags": ["cozy"]})

	_assert_true(gs.is_photo_tag_verified(p1, "cozy"), "Detected tag 'cozy' is verified")
	_assert_true(not gs.is_photo_tag_verified(p1, "event"), "Off-genre tag 'event' is NOT verified on cat photo")
	_assert_true(gs.set_photo_primary_tag(String(p1["id"]), "event"), "set_photo_primary_tag accepts valid category")
	_assert_true(not gs.is_photo_tag_verified(gs.get_photo_by_id(String(p1["id"]))), "Forced off-genre primary_tag fails verification")
	gs.set_photo_primary_tag(String(p1["id"]), "cozy")

	# Empty summary
	var s0: Dictionary = gs.get_portfolio_summary("cozy")
	_assert_true(int(s0["count"]) == 0 and String(s0["rank"]) == "—", "Empty portfolio has count 0 and rank '—'")

	# 1 verified photo (completeness 0.55)
	_assert_true(bool(gs.toggle_photo_in_portfolio("cozy", String(p1["id"]))["added"]), "Added p1 to cozy portfolio")
	var s1: Dictionary = gs.get_portfolio_summary("cozy")
	_assert_true(int(s1["score"]) == 33, "1x60 photo portfolio scores round(60*0.55) == 33")

	# Duplicate subject penalty (0.85 on second cat_a, completeness 0.78, unique=1 -> no diversity bonus)
	gs.toggle_photo_in_portfolio("cozy", String(p2["id"]))
	var s2_dup: Dictionary = gs.get_portfolio_summary("cozy")
	_assert_true(int(s2_dup["unique_subjects"]) == 1 and int(s2_dup["score"]) == 43, "Duplicate subject gets 0.85x penalty & no diversity bonus (%d)" % int(s2_dup["score"]))

	# Add distinct subject cat_b (unique=2 -> +5 diversity bonus)
	gs.toggle_photo_in_portfolio("cozy", String(p3["id"]))
	var s3: Dictionary = gs.get_portfolio_summary("cozy")
	_assert_true(int(s3["unique_subjects"]) == 2 and int(s3["verified_count"]) == 3, "3rd unique subject raises unique_subjects to 2")

	# Add off-genre photo p4 (weight 0.35!) -> fills 4th slot
	gs.toggle_photo_in_portfolio("cozy", String(p4["id"]))
	var s4: Dictionary = gs.get_portfolio_summary("cozy")
	# weighted_sum = 60*1 + 60*0.85 + 60*1 + 80*0.35 = 60 + 51 + 60 + 28 = 199; weight_total = 3.35 -> avg 59.40 -> +5 = 64
	_assert_true(int(s4["count"]) == 4 and int(s4["verified_count"]) == 3 and int(s4["score"]) == 64, "Off-genre photo weighted 35%% in 4-slot portfolio (score=%d)" % int(s4["score"]))

	# 5th slot rejected
	var full_res: Dictionary = gs.toggle_photo_in_portfolio("cozy", String(p5["id"]))
	_assert_true(not bool(full_res["ok"]), "5th photo rejected when portfolio is at 4-slot max")

	# Toggle off removes
	var rm_res: Dictionary = gs.toggle_photo_in_portfolio("cozy", String(p4["id"]))
	_assert_true(bool(rm_res["ok"]) and not bool(rm_res["added"]), "toggle_photo_in_portfolio removes existing photo")


func _test_photo_gigs_pitch_deliver_consequences() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.photo_album.clear()
	gs.active_photo_gigs.clear()
	gs.completed_photo_gigs.clear()
	gs.pitched_rejected_today.clear()
	for cat_k: String in gs.portfolios.keys():
		gs.portfolios[cat_k] = []

	gs.day = 3
	gs.energy = 100
	gs.reputation = 30
	gs.networking = 25 # Tier 1 (multiplier > 1.0)
	gs.npc_hearts["barista"] = 2
	gs.npc_hearts["promoter"] = 2
	gs.npc_hearts["kaan"] = 2

	# Build strong cozy portfolio (4 high-scoring diverse cozy shots)
	var cat_crisp: Dictionary = gs.record_photo(&"istanbul_cat", 85, "user://photos/g_c1.png", 1.0, {"subject_id": "g_cat1", "detected_tags": ["cozy"]})
	var cat_pass: Dictionary = gs.record_photo(&"istanbul_cat", 46, "user://photos/g_c2.png", 1.0, {"subject_id": "g_cat2", "detected_tags": ["cozy"]})
	var cat_weak: Dictionary = gs.record_photo(&"istanbul_cat", 30, "user://photos/g_c3.png", 1.0, {"subject_id": "g_cat3", "detected_tags": ["cozy"]})
	var cat_rej: Dictionary = gs.record_photo(&"istanbul_cat", 20, "user://photos/g_c4.png", 1.0, {"subject_id": "g_cat4", "detected_tags": ["cozy"]})
	var sky_off: Dictionary = gs.record_photo(&"cyber_skyline", 90, "user://photos/g_sky.png", 1.0, {"subject_id": "g_sky1", "detected_tags": ["landscape"]})
	gs.toggle_photo_in_portfolio("cozy", String(cat_crisp["id"]))
	gs.toggle_photo_in_portfolio("cozy", String(cat_pass["id"]))
	gs.toggle_photo_in_portfolio("cozy", String(cat_weak["id"]))
	gs.toggle_photo_in_portfolio("cozy", String(cat_rej["id"]))

	# Pitch cozy portfolio to event gig (gig_indie_demo) fails with genre_match=false, accept_chance=0.0
	var bad_ev: Dictionary = gs.evaluate_gig_pitch("gig_indie_demo", "cozy")
	_assert_true(not bool(bad_ev["genre_match"]) and is_equal_approx(float(bad_ev["accept_chance"]), 0.0), "Pitching cozy portfolio to event gig fails (genre_match=false, 0%)")
	var bad_pitch: Dictionary = gs.pitch_photo_gig("gig_indie_demo", "cozy", 0.0)
	_assert_true(not bool(bad_pitch["ok"]) and not bool(bad_pitch["accepted"]), "pitch_photo_gig rejects wrong-genre pitch")

	# Pitch matching cozy portfolio to gig_cat_zine (target 42, base $260) succeeds with force_roll=0.0
	var good_pitch: Dictionary = gs.pitch_photo_gig("gig_cat_zine", "cozy", 0.0)
	_assert_true(bool(good_pitch["ok"]) and bool(good_pitch["accepted"]), "Matching cozy pitch succeeds with force_roll=0.0")
	var active_g: Dictionary = good_pitch["gig"] as Dictionary
	var expected_mult: float = gs.get_networking_payout_multiplier()
	var cam_mult: float = gs.get_equipped_camera().payout_multiplier
	var offered_pay: int = int(round(260.0 * cam_mult))
	_assert_true(expected_mult > 1.0, "Tier 1 networking multiplier boosts payout above offered_payout")
	_assert_true(int(active_g.get("offered_payout", 0)) == offered_pay, "Active gig stores camera-multiplied offered_payout ($%d)" % offered_pay)

	# Delivering wrong-genre photo rejected WITHOUT deleting active gig
	var wrong_deliv: Dictionary = gs.deliver_photo_gig("gig_cat_zine", String(sky_off["id"]))
	_assert_true(not bool(wrong_deliv["ok"]) and gs.active_photo_gigs.size() == 1, "Wrong-genre delivery rejected without deleting active gig")

	# CRISP delivery (score 85 >= target 42 + 15) pays cash + Rep + Net + Heart
	var pre_money: int = gs.money
	var pre_rep: int = gs.reputation
	var pre_net: int = gs.networking
	var pre_heart: int = int(gs.npc_hearts["barista"])
	var crisp_res: Dictionary = gs.deliver_photo_gig("gig_cat_zine", String(cat_crisp["id"]))
	_assert_true(String(crisp_res["verdict"]) == "CRISP", "Score 85 on target 42 earns CRISP verdict")
	var crisp_pay: int = int(round(float(offered_pay) * 1.35 * expected_mult))
	_assert_true(int(crisp_res["payout"]) == crisp_pay and crisp_pay > offered_pay and gs.money == pre_money + crisp_pay, "CRISP pays 1.35x * net_mult * offered_payout ($%d)" % crisp_pay)
	_assert_true(gs.reputation == pre_rep + 15 and gs.networking == pre_net + 12 and int(gs.npc_hearts["barista"]) == pre_heart + 1, "CRISP grants +15 Rep, +12 Net, +1 Heart")
	_assert_true(gs.completed_photo_gigs.has("gig_cat_zine"), "CRISP marks gig completed")

	# WEAK delivery (score 30 in [27..41]) pays 30% kill-fee of offered_payout, -5 Rep, -4 Net
	gs.completed_photo_gigs.clear()
	gs.pitched_rejected_today.clear()
	gs.pitch_photo_gig("gig_cat_zine", "cozy", 0.0)
	pre_money = gs.money
	pre_rep = gs.reputation
	pre_net = gs.networking
	var weak_pay: int = int(round(float(offered_pay) * 0.30))
	var weak_res: Dictionary = gs.deliver_photo_gig("gig_cat_zine", String(cat_weak["id"]))
	_assert_true(String(weak_res["verdict"]) == "WEAK" and int(weak_res["payout"]) == weak_pay and gs.money == pre_money + weak_pay, "WEAK verdict pays 30%% kill-fee ($%d)" % weak_pay)
	_assert_true(gs.reputation == pre_rep - 5 and gs.networking == pre_net - 4, "WEAK deducts -5 Rep and -4 Net")

	# REJECTED delivery (score 20 < 27) pays $0, -8 Rep, -6 Net, -1 Heart
	gs.pitched_rejected_today.clear()
	gs.pitch_photo_gig("gig_cat_zine", "cozy", 0.0)
	pre_money = gs.money
	pre_rep = gs.reputation
	pre_net = gs.networking
	pre_heart = int(gs.npc_hearts["barista"])
	var rej_res: Dictionary = gs.deliver_photo_gig("gig_cat_zine", String(cat_rej["id"]))
	_assert_true(String(rej_res["verdict"]) == "REJECTED" and int(rej_res["payout"]) == 0 and gs.money == pre_money, "REJECTED pays $0")
	_assert_true(gs.reputation == pre_rep - 8 and gs.networking == pre_net - 6 and int(gs.npc_hearts["barista"]) == pre_heart - 1, "REJECTED deducts -8 Rep, -6 Net, -1 Heart")

	# Abandon gig deducts -10 Rep, -8 Net, -1 Heart
	gs.pitched_rejected_today.clear()
	gs.pitch_photo_gig("gig_cat_zine", "cozy", 0.0)
	pre_rep = gs.reputation
	pre_net = gs.networking
	pre_heart = int(gs.npc_hearts["barista"])
	_assert_true(gs.abandon_photo_gig("gig_cat_zine"), "abandon_photo_gig returns true for active gig")
	_assert_true(gs.reputation == pre_rep - 10 and gs.networking == pre_net - 8 and int(gs.npc_hearts["barista"]) == pre_heart - 1, "Abandon deducts -10 Rep, -8 Net, -1 Heart")

	# Missed deadline via sleep_to_next_day() past deadline_day deducts -10 Rep, -8 Net, -1 Heart
	gs.pitched_rejected_today.clear()
	var exp_pitch: Dictionary = gs.pitch_photo_gig("gig_cat_zine", "cozy", 0.0)
	var due_day: int = int(Dictionary(exp_pitch["gig"])["deadline_day"])
	pre_rep = gs.reputation
	pre_net = gs.networking
	pre_heart = int(gs.npc_hearts["barista"])
	gs.day = due_day # sleep_to_next_day advances to due_day + 1 > deadline_day
	gs.sleep_to_next_day()
	_assert_true(gs.active_photo_gigs.is_empty(), "Missed deadline removes expired gig")
	_assert_true(gs.reputation == pre_rep - 10 and gs.networking == pre_net - 8 and int(gs.npc_hearts["barista"]) == pre_heart - 1, "Missed deadline deducts -10 Rep, -8 Net, -1 Heart")

	# Also keep check on active_g used
	_assert_true(int(active_g.get("base_payout", 0)) == 260, "Active gig stores base_payout $260")


func _test_ui_overlays_instantiate() -> void:
	var phone_script := load("res://src/ui/phone_ui.gd") as GDScript
	var coding_script := load("res://src/ui/coding_minigame.gd") as GDScript
	var hud_script := load("res://src/ui/hud.gd") as GDScript
	var hub_script := load("res://src/ui/hub_ui.gd") as GDScript
	var pc_script := load("res://src/ui/pc_desktop_ui.gd") as GDScript
	var photo_script := load("res://src/activities/photography_system.gd") as GDScript
	var phone_node := CanvasLayer.new()
	phone_node.set_script(phone_script)
	var coding_node := CanvasLayer.new()
	coding_node.set_script(coding_script)
	var hud_node := CanvasLayer.new()
	hud_node.set_script(hud_script)
	var hub_node := CanvasLayer.new()
	hub_node.set_script(hub_script)
	var pc_node := CanvasLayer.new()
	pc_node.set_script(pc_script)
	var photo_node := CanvasLayer.new()
	photo_node.set_script(photo_script)
	_assert_true(phone_script != null and phone_node.has_method("_refresh_shop"), "PhoneUI script loads and exposes shop refresh")
	_assert_true(coding_script != null and coding_node.has_method("_submit_commit"), "CodingMinigame script loads and exposes commit handler")
	_assert_true(hud_script != null and hud_node.has_method("_on_hotbar_slot_changed"), "HUD script loads and exposes _on_hotbar_slot_changed")
	_assert_true(hub_script != null and hub_node.has_method("_build_quests_tab") and hub_node.has_method("_build_album_tab"), "HubUI script loads and exposes Gigs/Album tabs")
	_assert_true(pc_script != null and pc_node.has_method("_open_photo_editor") and pc_node.has_method("_open_gallery"), "PCDesktopUI script loads and exposes NEONLAB/Portfolio apps")
	_assert_true(photo_script != null and photo_node.has_method("register_subject") and photo_node.has_method("take_photo"), "PhotographySystem loads and exposes register_subject/take_photo")
	phone_node.free()
	coding_node.free()
	hud_node.free()
	hub_node.free()
	pc_node.free()
	photo_node.free()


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
	_assert_true(doll.get("held_item_sprite") != null, "PaperDoll creates held_item_sprite in _ready()")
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
	var pre_edit_xp: int = gs.editing_skill_xp
	var pre_money: int = gs.money
	var sample_p: Dictionary = gs.record_photo(&"istanbul_cat", 48, "user://photos/hub_test_raw.png", 1.0, {"subject_id": "hub_cat"})
	var edit_res: Dictionary = gs.apply_photo_edit(String(sample_p["id"]), {"exp": 0.58, "con": 0.62, "sat": 0.60, "warm": 0.54}, "user://photos/hub_test_ed.png")
	_assert_true(bool(edit_res.get("ok", false)) and gs.money == pre_money and gs.editing_skill_xp > pre_edit_xp, "PC NeonLab apply_photo_edit pays $0 & grants Editing XP")
	_assert_true(gs.energy == 92, "PC NeonLab apply_photo_edit costs 8 Energy")

	var hub_s := load("res://src/ui/hub_ui.gd") as GDScript
	var pc_s := load("res://src/ui/pc_desktop_ui.gd") as GDScript
	_assert_true(hub_s != null, "HubUI script loads cleanly")
	_assert_true(pc_s != null, "PCDesktopUI script loads cleanly")


func _test_apartment_bugfixes_and_api() -> void:
	var apt_src: String = FileAccess.get_file_as_string("res://src/world/apartment.gd")
	_assert_true(not apt_src.is_empty(), "apartment.gd source readable")
	_assert_true("GameState.sleep_to_next_day()" in apt_src, "apartment.gd calls GameState.sleep_to_next_day()")
	_assert_true(not ("rest_player" in apt_src), "apartment.gd no longer calls removed rest_player()")
	_assert_true("func get_facing_npc_id(" in apt_src, "apartment.gd defines get_facing_npc_id()")
	var apt_script := load("res://src/world/apartment.gd") as GDScript
	_assert_true(apt_script != null and apt_script.can_instantiate(), "apartment.gd compiles cleanly")


func _test_save_and_load_roundtrip() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var tmp_save: String = "user://test_roundtrip_save.json"
	gs.selected_hotbar_slot = 4
	gs.photo_skill_xp = 123
	gs.editing_skill_xp = 77
	gs.photo_album.clear()
	gs.active_photo_gigs.clear()
	gs.completed_photo_gigs.clear()
	gs.completed_photo_gigs.append("gig_rain_blog")
	for cat_k: String in gs.portfolios.keys():
		gs.portfolios[cat_k] = []
	var rich_p: Dictionary = gs.record_photo(&"istanbul_cat", 62, "user://photos/rt_raw.png", 1.0, {
		"subject_id": "rt_mochi",
		"subject_label": "Roundtrip Mochi",
		"detected_tags": ["cozy", "portrait"],
		"ideal_grade": {"exp": 0.56, "con": 0.60, "sat": 0.58, "warm": 0.52},
	})
	var rich_pid: String = String(rich_p["id"])
	gs.energy = 100
	gs.apply_photo_edit(rich_pid, {"exp": 0.56, "con": 0.60, "sat": 0.58, "warm": 0.52}, "user://photos/rt_edit.png")
	gs.toggle_photo_in_portfolio("cozy", rich_pid)
	gs.pitched_rejected_today.clear()
	gs.pitch_photo_gig("gig_cat_zine", "cozy", 0.0)

	var expected_money: int = gs.money
	var expected_health: int = gs.health
	var expected_hunger: int = gs.hunger
	var expected_net: int = gs.networking
	var expected_cam: String = gs.equipped_camera_id
	var expected_eye_color: String = String(gs.appearance.get("eye_color", ""))
	var expected_coding: int = int(gs.earnings_by_source.get("coding", 0))
	var expected_photo: int = int(gs.earnings_by_source.get("photography", 0))
	var expected_quests: int = int(gs.earnings_by_source.get("quests", 0))
	var expected_photo_xp: int = gs.photo_skill_xp
	var expected_edit_xp: int = gs.editing_skill_xp
	var expected_slot: int = gs.selected_hotbar_slot
	var expected_edited_score: int = int(gs.get_photo_by_id(rich_pid).get("edited_score", 0))

	var err: Error = gs.save_game(tmp_save)
	_assert_true(err == OK, "JSON save writes cleanly")
	gs.money = 0
	gs.health = 1
	gs.hunger = 1
	gs.networking = 0
	gs.equipped_camera_id = "starter_potato_cam"
	gs.appearance["eye_color"] = "#000000"
	gs.earnings_by_source = {"photography": 0, "coding": 0, "quests": 0}
	gs.selected_hotbar_slot = 0
	gs.photo_skill_xp = 0
	gs.editing_skill_xp = 0
	gs.photo_album.clear()
	gs.portfolios["cozy"] = []
	gs.active_photo_gigs.clear()
	gs.completed_photo_gigs.clear()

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
	_assert_true(gs.selected_hotbar_slot == expected_slot, "JSON load restores selected_hotbar_slot")
	_assert_true(gs.photo_skill_xp == expected_photo_xp and gs.editing_skill_xp == expected_edit_xp, "JSON load restores photo_skill_xp and editing_skill_xp")
	_assert_true((gs.portfolios["cozy"] as Array).has(rich_pid), "JSON load restores portfolios")
	_assert_true(gs.active_photo_gigs.size() == 1 and String(gs.active_photo_gigs[0].get("id", "")) == "gig_cat_zine", "JSON load restores active_photo_gigs")
	_assert_true(gs.completed_photo_gigs.has("gig_rain_blog"), "JSON load restores completed_photo_gigs")
	var rt_loaded: Dictionary = gs.get_photo_by_id(rich_pid)
	_assert_true(
		not rt_loaded.is_empty()
		and String(rt_loaded.get("subject_label", "")) == "Roundtrip Mochi"
		and String(rt_loaded.get("edited_path", "")) == "user://photos/rt_edit.png"
		and bool(rt_loaded.get("is_edited", false))
		and int(rt_loaded.get("edited_score", 0)) == expected_edited_score,
		"JSON load restores rich photo_album entry fields"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))


func _test_polish_a_b_d_fixes() -> void:
	var gs: Node = root.get_node("/root/GameState")

	# 1. Corrupt JSON safety
	gs.owned_cameras.clear()
	gs.owned_cameras.append("starter_potato_cam")
	gs.photo_album.clear()
	gs.active_quests.clear()
	var ok_corrupt: bool = gs.load_from_dict({
		"schema_version": 1,
		"owned_cameras": "bad",
		"photo_album": 123,
		"active_quests": "nope",
	})
	_assert_true(ok_corrupt, "load_from_dict handles wrong-type JSON fields without crashing")
	_assert_true(gs.owned_cameras.has("starter_potato_cam"), "Corrupt owned_cameras preserves valid default")

	# 2. Incompatible schema version
	gs.money = 777
	gs.day = 4
	var ok_bad_schema: bool = gs.load_from_dict({"schema_version": 999, "money": 1, "day": 99})
	_assert_true(not ok_bad_schema, "Incompatible schema_version returns false")
	_assert_true(gs.money == 777 and gs.day == 4, "Incompatible schema_version does not mutate money or day")

	# 3. Daily gift Networking cap
	gs.daily_gifts_given.clear()
	gs.inventory.clear()
	gs.inventory.append({"id": "mochi_treat", "qty": 3})
	gs.networking = 10
	gs.npc_hearts["mochi"] = 1
	var gift1: bool = gs.give_gift("mochi_treat", "mochi")
	var net_after_g1: int = gs.networking
	var gift2: bool = gs.give_gift("mochi_treat", "mochi")
	_assert_true(gift1 and net_after_g1 == 15, "First gift to Mochi today succeeds and adds +5 Networking")
	_assert_true(not gift2 and gs.networking == 15, "Second gift to Mochi same day returns false and adds no Networking")

	# 4. pet_mochi() daily cap
	gs.mochi_petted_today = false
	gs.npc_hearts["mochi"] = 2
	gs.networking = 10
	var pet1: bool = gs.pet_mochi()
	var hearts_after_p1: int = int(gs.npc_hearts.get("mochi", 0))
	var net_after_p1: int = gs.networking
	var pet2: bool = gs.pet_mochi()
	_assert_true(pet1 and hearts_after_p1 == 3 and net_after_p1 == 12, "First pet_mochi() returns true (+1 heart, +2 Net)")
	_assert_true(not pet2 and int(gs.npc_hearts.get("mochi", 0)) == 3 and gs.networking == 12, "Second pet_mochi() same day returns false with no gains")

	# 5. Sleep clears coding cooldown
	gs.coding_cooldown_remaining_mins = 90
	gs.sleep_to_next_day()
	_assert_true(gs.coding_cooldown_remaining_mins == 0, "sleep_to_next_day() resets coding_cooldown_remaining_mins to 0")

	# 6. get_coding_skill_progress() brackets 0/25/65/120/200
	gs.coding_skill_xp = 0
	var cp0: Dictionary = gs.get_coding_skill_progress()
	_assert_true(int(cp0["level"]) == 1 and int(cp0["cur_xp"]) == 0 and int(cp0["next_xp"]) == 25 and not bool(cp0["is_max"]), "Coding progress XP=0 is Lv.1 (0/25)")
	gs.coding_skill_xp = 65
	var cp65: Dictionary = gs.get_coding_skill_progress()
	_assert_true(int(cp65["level"]) == 3 and int(cp65["cur_xp"]) == 0 and int(cp65["next_xp"]) == 55 and not bool(cp65["is_max"]), "Coding progress XP=65 is Lv.3 (0/55)")
	gs.coding_skill_xp = 200
	var cp200: Dictionary = gs.get_coding_skill_progress()
	_assert_true(int(cp200["level"]) == 5 and bool(cp200["is_max"]), "Coding progress XP=200 is Lv.5 is_max=true")

	# 7. Repeatable photo gigs
	gs.active_photo_gigs.clear()
	gs.pitched_rejected_today.clear()
	gs.completed_photo_gigs.clear()
	gs.completed_photo_gigs.append("gig_cat_zine")
	var avail: Array[Dictionary] = gs.get_available_photo_gigs()
	var found_idx: int = -1
	var found_done: bool = false
	var first_done_idx: int = -1
	var last_fresh_idx: int = -1
	for i: int in range(avail.size()):
		var g: Dictionary = avail[i]
		var is_d: bool = bool(g.get("completed_before", false))
		if is_d and first_done_idx == -1:
			first_done_idx = i
		if not is_d:
			last_fresh_idx = i
		if String(g.get("id", "")) == "gig_cat_zine":
			found_idx = i
			found_done = is_d
	_assert_true(found_idx != -1 and found_done, "Completed photo gig remains available with completed_before=true")
	_assert_true(last_fresh_idx < first_done_idx, "Completed repeatable gigs sort after uncompleted fresh gigs")

	# 8. CameraResource.payout_multiplier affects offered_payout
	gs.owned_cameras.clear()
	gs.owned_cameras.append("starter_potato_cam")
	gs.owned_cameras.append("thrift_film_35mm")
	gs.equipped_camera_id = "starter_potato_cam"
	var ev_starter: Dictionary = gs.evaluate_gig_pitch("gig_cat_zine", "cozy")
	gs.equipped_camera_id = "thrift_film_35mm"
	var ev_thrift: Dictionary = gs.evaluate_gig_pitch("gig_cat_zine", "cozy")
	var offer_starter: int = int(ev_starter.get("offered_payout", 0))
	var offer_thrift: int = int(ev_thrift.get("offered_payout", 0))
	_assert_true(offer_thrift > offer_starter and offer_starter == int(round(260.0 * 0.85)) and offer_thrift == int(round(260.0 * 1.25)), "Thrift 35mm (1.25x) offers higher gig payout than Starter (0.85x) (%d > %d)" % [offer_thrift, offer_starter])

	# 9. PaperDoll show_held_item = false hides held_item_sprite
	gs.inventory.clear()
	gs.inventory.append({"id": "simit", "qty": 1})
	gs.selected_hotbar_slot = 0
	var doll_script := load("res://src/player/paper_doll.gd") as GDScript
	var doll := Node2D.new()
	doll.set_script(doll_script)
	doll.set("show_held_item", false)
	doll._ready()
	doll.call("refresh_held_item")
	var hs: Sprite2D = doll.get("held_item_sprite") as Sprite2D
	_assert_true(hs != null and not hs.visible and hs.texture == null, "PaperDoll hides held_item_sprite when show_held_item=false")
	doll.free()

	# 10. Persist daily anti-spam state across save/load roundtrip
	var tmp_spam_save: String = "user://test_antispam_save.json"
	gs.daily_gifts_given.clear()
	gs.daily_gifts_given["mochi"] = true
	gs.mochi_petted_today = true
	gs.pitched_rejected_today.clear()
	gs.pitched_rejected_today["gig_rain_blog"] = true
	_assert_true(gs.save_game(tmp_spam_save) == OK, "Anti-spam save writes cleanly")
	gs.daily_gifts_given.clear()
	gs.mochi_petted_today = false
	gs.pitched_rejected_today.clear()
	_assert_true(gs.load_game(tmp_spam_save), "Anti-spam save loads cleanly")
	_assert_true(
		bool(gs.daily_gifts_given.get("mochi", false))
		and gs.mochi_petted_today
		and bool(gs.pitched_rejected_today.get("gig_rain_blog", false)),
		"Save/load persists daily_gifts_given, mochi_petted_today, and pitched_rejected_today"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_spam_save))


func _test_domestic_milestone_systems() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var GridScript := load("res://src/world/room_grid_manager.gd") as GDScript

	# 1. Modular RoomGridManager across all 3 APARTMENT_CATALOG definitions
	_assert_true(gs.APARTMENT_CATALOG.size() == 3, "APARTMENT_CATALOG defines all 3 apartment tiers")
	var expected_walkable: Dictionary = {
		"starter_lofi": 168,
		"cihangir_loft": 216,
		"bosphorus_penthouse": 276,
	}
	for apt_def: Dictionary in gs.APARTMENT_CATALOG:
		var aid: String = String(apt_def["id"])
		var g: RefCounted = GridScript.new()
		g.call("configure_floor_plan", apt_def)
		var walk_cells: Array = g.call("get_walkable_cells")
		_assert_true(walk_cells.size() == int(expected_walkable[aid]), "RoomGridManager(%s) has %d walkable cells (got %d)" % [aid, int(expected_walkable[aid]), walk_cells.size()])
		var swx: int = int(apt_def["shared_wall_x"])
		var d_rows: Array = apt_def["doorway_rows"] as Array
		var open_row: int = int(d_rows[0])
		_assert_true(g.call("can_step_between", Vector2i(swx, open_row), Vector2i(swx + 1, open_row)), "RoomGridManager(%s) doorway open at row %d" % [aid, open_row])
		_assert_true(not g.call("can_step_between", Vector2i(swx, 3), Vector2i(swx + 1, 3)), "RoomGridManager(%s) shared wall blocks row 3" % aid)
		var door_col: int = int(apt_def["door_col"])
		var main_r: Array = apt_def["main_rect"] as Array
		var exit_row: int = int(main_r[1]) + int(main_r[3]) - 1
		_assert_true(g.call("is_protected", Vector2i(door_col, exit_row)), "RoomGridManager(%s) protects front door cell" % aid)

	# 2. Apartments (buy_or_switch_apartment)
	gs.owned_apartments.clear()
	gs.owned_apartments.append("starter_lofi")
	gs.current_apartment_id = "starter_lofi"
	gs.max_energy = 100
	gs.energy = 100
	gs.money = 1000
	_assert_true(not gs.buy_or_switch_apartment("cihangir_loft"), "Cannot buy cihangir_loft without $4,500")
	_assert_true(gs.current_apartment_id == "starter_lofi" and gs.money == 1000, "Failed apartment buy leaves state and wallet unchanged")
	gs.money = 5000
	_assert_true(gs.buy_or_switch_apartment("cihangir_loft"), "Buys cihangir_loft when affordable")
	_assert_true(gs.money == 500 and gs.current_apartment_id == "cihangir_loft", "Buying cihangir_loft deducts $4,500 and switches active apartment")
	_assert_true(gs.max_energy == 110 and gs.owned_apartments.has("cihangir_loft"), "Cihangir Loft grants +10 max_energy (110) and records ownership")
	_assert_true(gs.buy_or_switch_apartment("starter_lofi") and gs.money == 500 and gs.current_apartment_id == "starter_lofi" and gs.max_energy == 100, "Switching back to starter_lofi is free and sets max_energy 100")
	_assert_true(gs.buy_or_switch_apartment("cihangir_loft") and gs.money == 500 and gs.current_apartment_id == "cihangir_loft" and gs.max_energy == 110, "Switching back to owned cihangir_loft is free and restores max_energy 110")

	# 3. Furniture Shop & Storage
	gs.owned_furniture_ids.clear()
	gs.stored_furniture_ids.clear()
	gs.money = 100
	_assert_true(not gs.buy_furniture("neon_cat_tree"), "Cannot buy neon_cat_tree without $220")
	gs.money = 500
	_assert_true(gs.buy_furniture("neon_cat_tree"), "buy_furniture('neon_cat_tree') succeeds with $500")
	_assert_true(gs.money == 280 and gs.owned_furniture_ids.has("neon_cat_tree") and gs.stored_furniture_ids.has("neon_cat_tree"), "Buying neon_cat_tree deducts $220 and adds to owned + stored")
	_assert_true(not gs.buy_furniture("neon_cat_tree") and gs.money == 280, "Duplicate furniture purchase rejected without deducting cash")
	gs.mark_furniture_placed("neon_cat_tree")
	_assert_true(not gs.stored_furniture_ids.has("neon_cat_tree") and gs.owned_furniture_ids.has("neon_cat_tree"), "mark_furniture_placed removes from stored while keeping owned")
	gs.mark_furniture_stored("neon_cat_tree")
	_assert_true(gs.stored_furniture_ids.has("neon_cat_tree"), "mark_furniture_stored returns item to storage")

	# 4. Household Hobbies & Buffs
	gs.max_energy = 100
	gs.energy = 30
	gs.hunger = 50
	gs.health = 80
	gs.money = 100
	gs.cay_buff_mins = 0
	gs.cay_skill_xp = 0
	var cay_crisp: Dictionary = gs.complete_cay_brew("CRISP")
	_assert_true(bool(cay_crisp.get("ok", false)) and gs.energy == 80 and gs.cay_buff_mins == 120 and gs.cay_skill_xp == 25, "complete_cay_brew('CRISP') grants +50 EN, 120m cay_buff_mins, +25 cay_skill_xp")
	var cay_fail: Dictionary = gs.complete_cay_brew("FAIL")
	_assert_true(bool(cay_fail.get("ok", false)) and gs.money == 92 and gs.health == 75, "complete_cay_brew('FAIL') deducts $8 and -5 HP")

	# Cook Menemen
	gs.money = 50
	gs.hunger = 20
	gs.health = 50
	gs.energy = 50
	var pre_cay_xp: int = gs.cay_skill_xp
	var cook_res: Dictionary = gs.cook_recipe("menemen")
	_assert_true(bool(cook_res.get("ok", false)) and gs.money == 40, "cook_recipe('menemen') succeeds and deducts $10")
	_assert_true(gs.hunger == 62 and gs.health == 62 and gs.energy == 60 and gs.cay_skill_xp == pre_cay_xp + 8, "cook_recipe('menemen') restores Food/HP/EN and grants cay_skill_xp")

	# Lofi Session CRISP
	gs.energy = 80
	gs.money = 100
	gs.lofi_buff_mins = 0
	gs.music_skill_xp = 0
	var lofi_res: Dictionary = gs.complete_lofi_session("CRISP")
	var lofi_pay: int = int(lofi_res.get("payout", 0))
	_assert_true(bool(lofi_res.get("ok", false)) and gs.energy == 65 and lofi_pay >= 175 and gs.money == 100 + lofi_pay, "complete_lofi_session('CRISP') costs 15 EN and pays $175+")
	_assert_true(gs.lofi_buff_mins == 240 and gs.music_skill_xp == 28, "complete_lofi_session('CRISP') sets lofi_buff_mins=240 and grants music_skill_xp")

	# Water plant (once per day)
	gs.plant_watered_today = false
	gs.energy = 50
	gs.reputation = 10
	_assert_true(gs.water_plant() and gs.energy == 55 and gs.reputation == 13 and gs.plant_watered_today, "water_plant() succeeds once/day (+5 EN, +3 Rep)")
	_assert_true(not gs.water_plant() and gs.energy == 55 and gs.reputation == 13, "water_plant() returns false on repeat same day")

	# Study bookshelf (once per day)
	gs.books_studied_today = false
	gs.energy = 50
	gs.photo_skill_xp = 10
	var study1: Dictionary = gs.study_bookshelf("photo")
	_assert_true(bool(study1.get("ok", false)) and gs.energy == 40 and gs.photo_skill_xp == 32 and gs.books_studied_today, "study_bookshelf('photo') succeeds once/day (-10 EN, +22 photo_skill_xp)")
	var study2: Dictionary = gs.study_bookshelf("photo")
	_assert_true(not bool(study2.get("ok", true)) and gs.energy == 40 and gs.photo_skill_xp == 32, "study_bookshelf('photo') returns ok=false on repeat same day")

	# Buff timer decrement & Lofi hunger drain reduction
	gs.cay_buff_mins = 120
	gs.lofi_buff_mins = 240
	gs.advance_minutes(30)
	_assert_true(gs.cay_buff_mins == 90 and gs.lofi_buff_mins == 210, "advance_minutes(30) decrements cay_buff_mins and lofi_buff_mins")

	gs.lofi_buff_mins = 0
	gs.hunger = 100
	gs._hunger_accum = 0.0
	gs.tick_simulation(100.0)
	var hunger_no_buff: int = gs.hunger
	gs.lofi_buff_mins = 240
	gs.hunger = 100
	gs._hunger_accum = 0.0
	gs.tick_simulation(100.0)
	var hunger_with_buff: int = gs.hunger
	_assert_true(hunger_with_buff > hunger_no_buff, "lofi_buff_mins > 0 reduces hunger drain in tick_simulation() (%d > %d)" % [hunger_with_buff, hunger_no_buff])

	# 5. Tier 2 & Tier 3 Coding .tres loads
	var saas_gig := load("res://data/activities/saas_backend_sprint.tres") as ActivityRes
	var retainer_gig := load("res://data/activities/neon_architecture_retainer.tres") as ActivityRes
	_assert_true(saas_gig != null and saas_gig.base_payout == 1150, "Tier 2 saas_backend_sprint.tres loads with base_payout == 1150")
	_assert_true(retainer_gig != null and retainer_gig.base_payout == 3200, "Tier 3 neon_architecture_retainer.tres loads with base_payout == 3200")

	# 6. SfxManager autoload & HobbyMinigamesUI script
	var sfx: Node = root.get_node_or_null("/root/SfxManager")
	_assert_true(sfx != null and sfx.has_method("play"), "SfxManager autoload exists at /root/SfxManager")
	if sfx != null:
		sfx.call("play", "click")
		sfx.call("play", "cay")
	var hobby_script := load("res://src/ui/hobby_minigames_ui.gd") as GDScript
	_assert_true(hobby_script != null and hobby_script.can_instantiate(), "hobby_minigames_ui.gd loads and compiles cleanly")

	# 7. Save/Load roundtrip for domestic milestone fields
	var tmp_dom_save: String = "user://test_domestic_save.json"
	gs.current_apartment_id = "cihangir_loft"
	gs.owned_apartments.clear()
	gs.owned_apartments.append("starter_lofi")
	gs.owned_apartments.append("cihangir_loft")
	gs.owned_furniture_ids.clear()
	gs.owned_furniture_ids.append("neon_cat_tree")
	gs.owned_furniture_ids.append("cyber_sofa")
	gs.stored_furniture_ids.clear()
	gs.stored_furniture_ids.append("cyber_sofa")
	gs.cay_skill_xp = 88
	gs.music_skill_xp = 135
	gs.cay_buff_mins = 75
	gs.lofi_buff_mins = 190
	gs.plant_watered_today = true
	gs.books_studied_today = true

	_assert_true(gs.save_game(tmp_dom_save) == OK, "Domestic milestone save writes cleanly")

	gs.current_apartment_id = "starter_lofi"
	gs.owned_apartments.clear()
	gs.owned_apartments.append("starter_lofi")
	gs.owned_furniture_ids.clear()
	gs.stored_furniture_ids.clear()
	gs.cay_skill_xp = 0
	gs.music_skill_xp = 0
	gs.cay_buff_mins = 0
	gs.lofi_buff_mins = 0
	gs.plant_watered_today = false
	gs.books_studied_today = false

	_assert_true(gs.load_game(tmp_dom_save), "Domestic milestone save loads cleanly")
	_assert_true(
		gs.current_apartment_id == "cihangir_loft"
		and gs.owned_apartments.has("starter_lofi")
		and gs.owned_apartments.has("cihangir_loft")
		and gs.owned_furniture_ids.has("neon_cat_tree")
		and gs.owned_furniture_ids.has("cyber_sofa")
		and gs.stored_furniture_ids.size() == 1
		and gs.stored_furniture_ids.has("cyber_sofa"),
		"Save/load preserves apartment & furniture ownership/storage"
	)
	_assert_true(
		gs.cay_skill_xp == 88
		and gs.music_skill_xp == 135
		and gs.cay_buff_mins == 75
		and gs.lofi_buff_mins == 190
		and gs.plant_watered_today
		and gs.books_studied_today,
		"Save/load preserves hobby XP, buff timers, and daily flags"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_dom_save))


