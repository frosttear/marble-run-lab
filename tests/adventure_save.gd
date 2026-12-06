extends SceneTree

var game


func _initialize() -> void:
	call_deferred("check_adventure")


func check_adventure() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	if not game.adventure_intro or game.active:
		fail("missing the introductory story card")
		return
	game.begin_adventure_stage()
	game.active = false
	game.stage_time = 116
	game.finish_stage()
	if not game.adventure_failed or not game.splits.is_empty():
		fail("missed time target should allow retry without adding a split")
		return
	game.snack_count = 3
	game.retry_adventure_stage()
	if game.snack_count != 0:
		fail("a failed attempt should not bank snacks")
		return
	game.begin_adventure_stage()
	game.active = false
	game.stage_time = 90
	game.stage_actions = Vector3i(5, 8, 3)
	game.finish_stage()
	game.resume_adventure()
	if not game.upgrade_pending or game.stage != 0 or game.splits.size() != 1:
		fail("the pending upgrade did not survive loading")
		return
	for i in 4:
		var times := [80.0, 90.0, 105.0, 114.0]
		if game.adventure_grade_index(0, times[i]) != i:
			fail("cleared-stage times should cover all four grade bands")
			return
	if game.adventure_grade_index(0, 83.6, 15) != 1 or game.adventure_grade_index(0, 80.0, 6) != 1:
		fail("S requires both a faster time and a clean run")
		return
	var summary: HBoxContainer = game.choices.get_child(2)
	if summary.get_child_count() != 2:
		fail("the restored victory summary should show its grade after the statistics")
		return
	var rating: VBoxContainer = summary.get_child(1).get_child(0)
	if rating.get_child(0).text != "过关评价" or rating.get_child(1).text != "A":
		fail("the restored victory summary should show its grade after the statistics")
		return
	if game.choices.get_child(3).text != "还可强化 1 次" or not game.choices.get_child(4) is HBoxContainer:
		fail("remaining upgrades should appear just before the upgrade buttons")
		return
	game.pick_upgrade(1)
	game.start_trial()
	game.resume_adventure()
	if game.stage != 0 or game.reward_remaining != 0 or game.last_upgrade != 1 or game.stage_actions != Vector3i(5, 8, 3):
		fail("the finished summary and upgrade should survive until continuing")
		return
	game.advance_adventure()
	if game.stage != 1 or game.upgrades[1] != 1 or not game.adventure_intro or game.opponents.size() != 1:
		fail("the next stage did not preserve the selected perk or rival")
		return
	game.begin_adventure_stage()
	game.active = false
	game.stage_time = 10
	game.player_place = 2
	game.finish_stage()
	if not game.adventure_failed or game.splits.size() != 1:
		fail("placing second should require a rematch without losing progress")
		return
	print("ADVENTURE PASS: story, time gate, ranking gate, retry, and saved upgrade")
	quit()


func fail(message: String) -> void:
	printerr("ADVENTURE FAIL: ", message)
	quit(1)
