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
	print("PICKUP PASS: course coverage and racing line on all courses, snack cap, and ten-percent bonus")
	quit()


func valid_coverage(course: Course, racing: bool) -> bool:
	var previous := 0.0
	var at_least_one_aligned := false
	for pickup in course.collectibles:
		var distance := -pickup.position.z
		if distance < previous or distance - previous > (40.0 if racing else 50.0):
			return false
		if absf(pickup.position.x - course.center_at(distance)) > course.width_at(distance) - 0.75:
			return false
		var aligned := is_equal_approx(pickup.position.x, course.snack_line_at(distance))
		if distance > previous:
			if previous > 0.0 and not at_least_one_aligned:
				return false
			at_least_one_aligned = false
		at_least_one_aligned = at_least_one_aligned or aligned
		previous = distance
	if not at_least_one_aligned or course.goal_distance - previous > 21.0:
		return false
	for gate in course.rainbow_gates:
		for lead: float in [0.0, 5.0, 10.0]:
			var target_z := gate.position.z + lead
			if not course.collectibles.any(func(pickup: Area3D): return is_equal_approx(pickup.position.z, target_z) and is_equal_approx(pickup.position.x, gate.position.x)):
				return false
	return true


func fail(message: String) -> void:
	printerr("PICKUP FAIL: ", message)
	quit(1)
