extends SceneTree

const Course := preload("res://course.gd")

var game


func _initialize() -> void:
	call_deferred("check_pickups")


func check_pickups() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var garden_snacks := count_kind(game.course.collectibles, "snack")
	if garden_snacks != 20 or game.course.collectibles.size() != 20 or game.course.boosts.size() != 5:
		fail("garden pickup or boost count")
		return
	game.active = true
	for pickup in game.course.collectibles:
		if pickup.get_meta("pickup_kind") == "snack":
			game.on_pickup(game.ball, pickup)
	if game.snack_count != 10 or not is_equal_approx(game.snack_acceleration(), 1.1):
		fail("ten snacks should grant exactly ten percent acceleration")
		return
	var extra_snack := Area3D.new()
	extra_snack.set_meta("pickup_kind", "snack")
	extra_snack.position = Vector3(0, 30, 0)
	game.course.add_child(extra_snack)
	game.on_pickup(game.ball, extra_snack)
	if game.snack_count != 10:
		fail("snack bonus should cap at ten")
		return
	for stage in range(1, Course.TITLES.size()):
		var course := Course.new()
		root.add_child(course)
		course.build(stage, 2718)
		if count_kind(course.collectibles, "snack") != 20 or course.collectibles.size() != 20 or (not course.snowy and course.boosts.is_empty()):
			fail("pickup or boost count in stage " + str(stage + 1))
			return
		course.queue_free()
	print("PICKUP PASS: all courses, snack cap, and ten-percent bonus")
	quit()


func count_kind(areas: Array[Area3D], kind: String) -> int:
	var total := 0
	for pickup in areas:
		if pickup.get_meta("pickup_kind", "") == kind:
			total += 1
	return total


func fail(message: String) -> void:
	printerr("PICKUP FAIL: ", message)
	quit(1)
