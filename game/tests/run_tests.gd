extends SceneTree
## Headless automated test suite for Neon Bosphorus.
## Run with: godot --headless --path game --script res://tests/run_tests.gd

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
	_test_economy_and_activities()
	_test_photo_quest_loop()
	_test_save_and_load_roundtrip()

	print("=== Summary: %d passed, %d failed ===" % [_passed, _failures])
	quit(1 if _failures > 0 else 0)


func _test_resources_load() -> void:
	var coding := load("res://data/activities/freelance_sprint.tres") as ActivityResource
	var quest := load("res://data/quests/ferry_cat_photo.tres") as QuestResource
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	_assert_true(coding != null and coding.base_payout == 180, "Freelance coding ActivityResource loads")
	_assert_true(quest != null and quest.required_subject_tag == &"istanbul_cat", "Ferry cat QuestResource loads")
	_assert_true(main_scene != null, "Main scene PackedScene loads cleanly")


func _test_economy_and_activities() -> void:
	var gs: Node = root.get_node("/root/GameState")
	gs.money = 250
	gs.energy = 100
	var coding := load("res://data/activities/freelance_sprint.tres") as ActivityResource
	var ok: bool = gs.complete_activity(coding)
	_assert_true(ok, "complete_activity succeeds with sufficient energy")
	_assert_true(gs.money == 430, "Wallet updates from $250 to $430 after coding sprint")
	_assert_true(gs.energy == 85, "Energy deducts 15 points")
	_assert_true(gs.get_goal_progress() > 0.0 and gs.get_goal_progress() < 1.0, "Road to $1M goal progress computes cleanly")


func _test_photo_quest_loop() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var quest := load("res://data/quests/ferry_cat_photo.tres") as QuestResource
	var before_money: int = gs.money
	_assert_true(gs.accept_quest(quest), "Networking side quest accepted")
	gs.record_photo(&"istanbul_cat", 90, "user://photos/test_cat.png")
	_assert_true(gs.completed_quests.has("ferry_cat_photo"), "Snapping matching subject completes side quest")
	_assert_true(gs.money == before_money + (35 + 90 * 2) + 300, "Photo payout + quest reward deposited")


func _test_save_and_load_roundtrip() -> void:
	var gs: Node = root.get_node("/root/GameState")
	var tmp_save: String = "user://test_roundtrip_save.json"
	var expected_money: int = gs.money
	var err: Error = gs.save_game(tmp_save)
	_assert_true(err == OK, "JSON save writes cleanly")
	gs.money = 0
	var loaded: bool = gs.load_game(tmp_save)
	_assert_true(loaded and gs.money == expected_money, "JSON load restores wallet and state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
