extends SceneTree

var game


func _initialize() -> void:
	call_deferred("check_features")


func check_features() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	if not game.main_menu_open or not game.menu_art.visible or not game.menu_art.texture or not game.menu_title.visible:
		fail("the main menu needs its illustrated backdrop")
		return
	if not game.menu_version.visible or game.menu_version.text != "v" + str(ProjectSettings.get_setting("application/config/version")):
		fail("the main menu should show the configured version")
		return
	game.show_audio_settings(false)
	if game.menu_version.visible:
		fail("the version label should stay on the main menu")
		return
	game.toggle_audio(true, false)
	game.toggle_audio(false, false)
	var settings := ConfigFile.new()
	if settings.load(game.DISPLAY_SETTINGS) != OK or settings.get_value("audio", "music") or settings.get_value("audio", "effects"):
		fail("music and effects switches must persist independently")
		return
	game.toggle_audio(false, false)
	if game.music_enabled or not game.effects_enabled:
		fail("turning effects on should leave music disabled")
		return
	game.show_main_menu()
	game.resume_adventure()
	game.begin_adventure_stage()
	while game.grid_time > 0.0:
		await physics_frame
	Input.action_press("forward")
	for i in 24:
		await physics_frame
	Input.action_release("forward")
	var before_pause: Vector3 = game.ball.position
	var race_clock: float = game.stage_time
	var mechanism_clock: float = game.course.elapsed
	game.toggle_pause()
	for i in 24:
		await physics_frame
	if not game.game_paused or game.ball.position.distance_to(before_pause) > 0.01 or game.stage_time != race_clock or game.course.elapsed != mechanism_clock:
		fail("pause must hold the player, clock and mechanisms")
		return
	game.toggle_pause()
	if game.game_paused or game.ball.freeze or game.ball.linear_velocity.length() < 0.5:
		fail("resume did not restore the player velocity")
		return

	var route: Vector3 = game.course.bonus_route
	game.update_branch_banner(route.x - 58.0)
	if not game.branch_banner.visible or not game.branch_banner.text.contains("左侧"):
		fail("the route banner should announce the entrance side before the fork")
		return
	game.update_branch_banner(route.x - 70.0)
	if game.branch_banner.visible:
		fail("the route banner should stay hidden away from the fork")
		return
	var end := route.y
	game.ball.position.x = game.course.center_at(end) + route.z * 3.0
	game.update_branch(end)
	if game.branch_cleared or game.branch_banner.visible:
		fail("the exit and its banner require entering the branch")
		return
	for z in range(int(route.x), int(route.y) + 1):
		var jumping: bool = z > route.x + 6 and z < route.y - 5
		game.ball.position.x = game.course.center_at(z) + route.z * (1.3 if jumping else 3.0)
		game.ball.position.y = 3.0 if jumping else 0.42
		game.update_branch(z, jumping)
	if not game.branch_cleared or not game.branch_banner.visible:
		fail("completing the branch should qualify for a reward and show its banner")
		return
	game.active = false
	game.stage_time = 96.0
	game.finish_stage()
	game.pick_upgrade(0)
	if game.stage != 0 or game.reward_remaining != 1 or game.upgrades[0] != 1:
		fail("the first reward must apply one level and leave another pick")
		return
	game.resume_adventure()
	if game.reward_remaining != 1 or game.reward_strength != 1 or game.upgrades[0] != 1:
		fail("unfinished reward must survive saving and returning")
		return
	game.pick_upgrade(2)
	game.advance_adventure()
	game.update_bonus_label()
	if game.stage != 1 or game.upgrades != [1, 0, 1] or not game.bonus_label.text.contains("轻盈起跳 1 级") or game.branch_banner.visible:
		fail("chosen ranks must carry into the next stage and appear in the HUD")
		return
	game.start_trial(1)
	var racer: RigidBody3D = game.ball
	racer.position = Vector3(2.98, game.RADIUS + 0.01, -5.0)
	while game.grid_time > 0.0:
		await physics_frame
	racer.linear_velocity = Vector3(9.0, 0.0, -12.0)
	for i in 36:
		await physics_frame
		if game.wall_hit_cooldown > 0.0:
			await process_frame
			break
	if game.wall_hit_cooldown <= 0.0 or -racer.linear_velocity.z > 7.5:
		fail("hitting an air wall should substantially cut forward velocity")
		return
	game.apply_boost()
	await physics_frame
	if -racer.linear_velocity.z < 19.8:
		fail("boost pad should launch the ball at about 21 m/s")
		return
	game.start_trial(6)
	var airborne: RigidBody3D = game.ball
	airborne.position = Vector3(0, 7.0, -253.0)
	while game.grid_time > 0.0:
		await physics_frame
	airborne.linear_velocity = Vector3.UP * 2.0
	for i in 28:
		await physics_frame
	if airborne.position.y <= 5.0 or airborne.linear_velocity.x < 0.8:
		fail("lighthouse crosswind must affect the ball in the air")
		return
	print("PHYSICS PASS: air-wall slowdown, stronger boost and airborne crosswind")
	print("MENU PASS: illustrated entry, pause/resume, route award, partial reward save, and HUD")
	quit()


func fail(message: String) -> void:
	printerr("MENU FAIL: ", message)
	quit(1)
