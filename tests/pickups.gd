extends SceneTree

const Course := preload("res://course.gd")

var game


func _initialize() -> void:
	call_deferred("check_pickups")


func check_pickups() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var garden_snacks := count_kind(game.course.collectibles, "snack")
	var garden_coins := count_kind(game.course.collectibles, "coin")
	if garden_snacks != 10 or garden_coins < 20 or game.course.boosts.size() != 5:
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
	for pickup in game.course.collectibles:
		if pickup.get_meta("pickup_kind") == "coin":
			game.on_pickup(game.ball, pickup)
			break
	if game.coin_count != 1:
		fail("coin pickup counter")
		return
	for stage in [1, 2]:
		var course := Course.new()
		root.add_child(course)
		course.build(stage, 2718)
		if count_kind(course.collectibles, "snack") != 10 or count_kind(course.collectibles, "coin") < 9 or course.boosts.is_empty():
			fail("pickup or boost count in stage " + str(stage + 1))
			return
		course.queue_free()
	print("PICKUP PASS: three courses, coin counting, snack cap, and ten-percent bonus")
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
