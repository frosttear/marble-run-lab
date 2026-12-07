extends SceneTree

var game


func _initialize() -> void:
	call_deferred("check_controls")


func check_controls() -> void:
	root.size = Vector2i(390, 844)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.resume_adventure()
	tap(0, Vector2(12, 12), true)
	tap(0, Vector2(12, 12), false)
	await wait_steps(2)
	if game.footer.visible or game.choices.get_child(2).text != "出发":
		fail("detected touch device still displays keyboard shortcut hints")
		return
	if Engine.max_fps != 15 or game.course.sun.shadow_enabled or not is_equal_approx(root.scaling_3d_scale, 0.70):
		fail("mobile economy defaults or menu frame limit")
		return
	game.begin_adventure_stage()
	await wait_steps(2)
	if not game.ball.freeze or game.start_number.text != "3" or game.start_hint.text != "向前拖动摇杆加速":
		fail("missing mobile countdown or movement hint")
		return
	while game.grid_time > 0.0:
		await physics_frame
	await wait_steps(2)
	if game.ball.freeze or game.stage_time != 0.0 or game.start_number.text != "开始！":
		fail("start did not release the player or started the solo clock too early")
		return
	if Engine.max_fps != 30 or Engine.physics_ticks_per_second != 120:
		fail("economy should cap rendering without changing physics")
		return
	game.select_graphics_quality(game.GraphicsQuality.SMOOTH)
	if Engine.max_fps != 60 or not game.course.sun.shadow_enabled or not is_equal_approx(root.scaling_3d_scale, 1.0):
		fail("switching to smooth mode did not restore rendering quality")
		return
	game.select_graphics_quality(game.GraphicsQuality.BALANCED)
	if Engine.max_fps != 45 or not is_equal_approx(root.scaling_3d_scale, 0.85):
		fail("balanced mode should use its own frame cap and render scale")
		return
	game.select_graphics_quality(game.GraphicsQuality.ECONOMY)
	await wait_steps(20)
	var touch = game.touch
	var stick: Vector2 = touch.stick_center()
	tap(0, stick, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = root.get_stretch_transform() * (stick - Vector2(0, 60) * touch.control_scale())
	Input.parse_input_event(drag)
	await wait_steps(70)
	var moving_speed: float = -game.ball.linear_velocity.z
	if moving_speed < 3.0 or game.ball.position.z > -0.8:
		fail("dragging the joystick did not move the player forward")
		return

	tap(1, touch.brake_center(), true)
	await wait_steps(15)
	if not touch.braking or touch.stick_finger != 0 or -game.ball.linear_velocity.z >= moving_speed:
		fail("holding a second finger on the brake did not slow the player")
		return
	tap(2, touch.hop_center(), true)
	await wait_steps(2)
	if game.ball.linear_velocity.y < 3.0 or not touch.braking or touch.movement.y >= 0.0:
		fail("the third finger did not launch the ball while braking and steering")
		return

	tap(2, touch.hop_center(), false)
	tap(1, touch.brake_center(), false)
	await wait_steps(1)
	if touch.braking or touch.stick_finger != 0:
		fail("releasing brake or jump also released steering")
		return
	tap(0, stick, false)
	await wait_steps(1)
	if touch.movement != Vector2.ZERO:
		fail("releasing the stick did not clear movement")
		return
	print("MULTITOUCH PASS: joystick displacement, braking, jump, and independent finger releases")
	quit()


func wait_steps(count: int) -> void:
	for i in count:
		await physics_frame


func tap(index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_stretch_transform() * position
	event.pressed = pressed
	Input.parse_input_event(event)


func fail(message: String) -> void:
	printerr("MULTITOUCH FAIL: ", message)
	quit(1)
