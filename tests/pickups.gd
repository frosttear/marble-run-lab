extends SceneTree

const Course := preload("res://course.gd")

var game


func _initialize() -> void:
	call_deferred("check_pickups")


func check_pickups() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	if not valid_coverage(game.course, false) or game.course.boosts.size() != 5:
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
	for stage in Course.TITLES.size():
		for racing in [false, true]:
			var course := Course.new()
			root.add_child(course)
			course.build(stage, 2718, racing)
			if not valid_coverage(course, racing) or (not course.snowy and course.boosts.is_empty()):
				fail("pickup coverage or boost count in stage " + str(stage + 1))
				return
			course.queue_free()
	print("PICKUP PASS: longitudinal coverage and race lanes on all courses, snack cap, and ten-percent bonus")
	quit()


func valid_coverage(course: Course, racing: bool) -> bool:
	var previous := 0.0
	var lanes := 3 if racing else 1
	for i in range(0, course.collectibles.size(), lanes):
		var distance := -course.collectibles[i].position.z
		if distance - previous > (32.1 if racing else 42.1) or distance - previous < 15.0:
			return false
		for lane in lanes:
			var pickup := course.collectibles[i + lane]
			if not is_equal_approx(-pickup.position.z, distance) or pickup.get_meta("pickup_kind", "") != "snack":
				return false
			if racing:
				var expected := course.center_at(distance) + (lane - 1) * 0.54 * course.width_at(distance)
				if not is_equal_approx(pickup.position.x, expected):
					return false
		previous = distance
	return course.goal_distance - previous <= 20.1


func fail(message: String) -> void:
	printerr("PICKUP FAIL: ", message)
	quit(1)
