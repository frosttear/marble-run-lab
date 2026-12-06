extends SceneTree

var game
var frames := 0
var map_index := 0
var difficulty := 0
var saw_change := false


func _initialize() -> void:
	call_deferred("setup")


func setup() -> void:
	var args := OS.get_cmdline_user_args()
	map_index = 1 if "--workshop" in args else 0
	for arg in args:
		if arg.begins_with("--map="):
			map_index = int(arg.trim_prefix("--map="))
	difficulty = 1 if "--challenge" in args else 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start_race(map_index, difficulty)
	var names: Array[String] = []
	var colors: Array[Color] = []
	for opponent in game.opponents:
		if opponent.racer_name in names:
			fail("duplicate racer name")
			return
		names.append(opponent.racer_name)
		if opponent.marker_color in colors or opponent.introduction.is_empty():
			fail("every opponent needs a distinct color and an introduction")
			return
		colors.append(opponent.marker_color)
	if not "枫叶" in names or not "仔仔" in names:
		fail("fixed racers missing")
		return
	if game.active or not game.race_lineup_open or not game.overlay.visible or game.grid_time != 0.0:
		fail("the lineup must be visible before the countdown starts")
		return
	var portraits: Array = game.choices.find_children("*", "Button", true, false).filter(func(button: Button): return button.icon is AtlasTexture)
	if portraits.size() != 8:
		fail("the lineup must show all eight racer portraits")
		return
	var selected := names.find("枫叶") if "--maple" in args else -1
	var original_visual: Node3D = game.cat_visual
	if selected >= 0:
		for button: Button in game.choices.find_children("*", "Button", true, false):
			if button.text == "枫叶":
				button.button_pressed = true
				button.pressed.emit()
				break
	game.begin_lineup_race()
	if selected >= 0:
		var replacement: RigidBody3D = game.opponents[selected]
		if game.player_racer_name != "枫叶" or game.cat_visual == original_visual or game.cat_visual.get_parent() != game.ball or replacement.visual != original_visual or replacement.racer_name != "羊羊":
			fail("character selection must swap the model and name while keeping all eight racers")
			return
	physics_frame.connect(step)


func step() -> void:
	frames += 1
	if frames == 120 and (game.stage_time != 0.0 or not game.ball.freeze):
		fail("countdown started the clock or released the grid early")
		return
	if frames == 370:
		if game.ball.freeze or game.grid_time != 0.0 or game.opponents.size() != 7:
			fail("expected all competitors released after countdown")
			return
		# Leave the course clear for the opponent.
		game.ball.freeze = true
		game.ball.collision_layer = 0
		game.ball.collision_mask = 0
	if game.race_place() > 1:
		saw_change = true
	if game.race_finishers == game.opponents.size():
		if not saw_change or game.race_place() != game.race_racers.size():
			fail("live position should change as opponents pass")
			return
		for opponent in game.opponents:
			if opponent.finish_time <= 0.0 or opponent.finish_order <= 0 or opponent.number.text != opponent.racer_name:
				fail("missing opponent finish result")
				return
		if game.stage_time > 120:
			fail("opponents should complete the course within two minutes")
			return
		if map_index == 0:
			game.sector_times.assign([21.0, 44.0, 71.0])
		game.on_finish(game.ball)
		check_result.call_deferred()
		physics_frame.disconnect(step)
	elif frames > 14820:
		for opponent in game.opponents:
			print("Opponent position=", opponent.position, " finish=", opponent.finish_time)
		fail("the opponent did not finish")


func check_result() -> void:
	if game.active or game.player_place != game.race_racers.size() or not game.overlay.visible:
		fail("finish position or result panel did not lock")
		return
	if not game.race_result_backdrop.is_visible_in_tree() or not game.race_result_art.texture:
		fail("the finish board must display the course illustration")
		return
	if not game.choices.find_children("*", "Label", true, false).any(func(item: Label): return game.player_racer_name in item.text):
		fail("the result must show the player's selected character")
		return
	print("RACE PASS: the opponent finished on map ", map_index + 1, " at ", game.stage_time, "s")
	quit()


func fail(message: String) -> void:
	printerr("RACE FAIL: ", message)
	quit(1)
