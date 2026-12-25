extends SceneTree
## Headless automated test suite for Neon Bosphorus.
## Run with: godot --headless --path game --script res://tests/run_tests.gd

const ActivityRes = preload("res://src/resources/activity_resource.gd")
const QuestRes = preload("res://src/resources/quest_resource.gd")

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
	_test_ui_overlays_instantiate()
	_test_save_and_load_roundtrip()

	print("=== Summary: %d passed, %d failed ===" % [_passed, _failures])
	quit(1 if _failures > 0 else 0)


func _test_resources_load() -> void:
	var coding := load("res://data/activities/freelance_sprint.tres") as ActivityRes
	var mvp_gig := load("res://data/activities/ai_prototype_gig.tres") as ActivityRes
	var quest := load("res://data/quests/ferry_cat_photo.tres") as QuestRes
	var skyline_quest := load("res://data/quests/rooftop_skyline_photo.tres") as QuestRes
	var apt_quest := load("res://data/quests/apartment_skyline_photo.tres") as QuestRes
	var apt_scene := load("res://scenes/apartment.tscn") as PackedScene
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var galata_scene := load("res://scenes/galata_rooftop.tscn") as PackedScene
	_assert_true(coding != null and coding.base_payout == 180, "Freelance coding ActivityResource loads")
	_assert_true(mvp_gig != null and mvp_gig.base_payout == 320, "Startup MVP ActivityResource loads")
	_assert_true(quest != null and quest.required_subject_tag == &"istanbul_cat", "Ferry cat QuestResource loads")
	_assert_true(skyline_quest != null and skyline_quest.required_subject_tag == &"galata_tower", "Galata skyline QuestResource loads")
	_assert_true(apt_quest != null and apt_quest.required_subject_tag == &"cyber_skyline", "Apartment skyline QuestResource loads")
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


func _test_ui_overlays_instantiate() -> void:
	var phone_script := load("res://src/ui/phone_ui.gd") as GDScript
	var coding_script := load("res://src/ui/coding_minigame.gd") as GDScript
	var phone_node := CanvasLayer.new()
	phone_node.set_script(phone_script)
	var coding_node := CanvasLayer.new()
	coding_node.set_script(coding_script)
	_assert_true(phone_script != null and phone_node.has_method("_on_refresh_networking_feed"), "PhoneUI script loads and exposes feed refresh")
	_assert_true(coding_script != null and coding_node.has_method("_submit_commit"), "CodingMinigame script loads and exposes commit handler")
	phone_node.free()
	coding_node.free()


func _test_save_and_load_roundtrip() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var tmp_save: String = "user://test_roundtrip_save.json"
	var expected_money: int = gs.money
	var expected_coding: int = int(gs.earnings_by_source.get("coding", 0))
	var expected_photo: int = int(gs.earnings_by_source.get("photography", 0))
	var expected_quests: int = int(gs.earnings_by_source.get("quests", 0))
	var err: Error = gs.save_game(tmp_save)
	_assert_true(err == OK, "JSON save writes cleanly")
	gs.money = 0
	gs.earnings_by_source = {"photography": 0, "coding": 0, "quests": 0}
	var loaded: bool = gs.load_game(tmp_save)
	_assert_true(loaded and gs.money == expected_money, "JSON load restores wallet and state")
	_assert_true(
		int(gs.earnings_by_source.get("coding", -1)) == expected_coding
		and int(gs.earnings_by_source.get("photography", -1)) == expected_photo
		and int(gs.earnings_by_source.get("quests", -1)) == expected_quests,
		"JSON load restores earnings_by_source breakdown"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
