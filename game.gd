extends Node3D

const Course := preload("res://course.gd")
const TouchControls := preload("res://touch_controls.gd")
const CAT := preload("res://art/tabby-ball.png")
const RADIUS := 0.42
const UPGRADES = ["Power steering", "Strong brakes", "Higher hop"]
const PERKS = ["More drive force", "Shorter stopping distance", "Higher jump impulse"]

var stage := 0
var run_seed := 2718
var attempts := 0
var upgrades: Array[int] = [0, 0, 0]
var course: Course
var ball: RigidBody3D
var cat: Sprite3D
var cat_roll := 0.0
var touch: TouchControls
var footer: Label
var quick_actions: HBoxContainer
var hud_top: VBoxContainer
var wordmark: Label
var result_panel: PanelContainer
var camera: Camera3D
var world: WorldEnvironment
var active := false
var stage_time := 0.0
var peak_speed := 0.0
var previous_velocity := Vector3.ZERO
var acceleration := 0.0
var lab_visible := false
var lab: Label
var title: Label
var subtitle: Label
var stats: Label
var progress: ProgressBar
var overlay: CenterContainer
var choices: VBoxContainer


func _ready() -> void:
	bind("forward", [KEY_W, KEY_UP])
	bind("back", [KEY_S, KEY_DOWN])
	bind("left", [KEY_A, KEY_LEFT])
	bind("right", [KEY_D, KEY_RIGHT])
	bind("brake", [KEY_SHIFT])
	bind("hop", [KEY_SPACE])
	world = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_SKY
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#bdd3eb")
	world.environment.ambient_light_energy = 0.54
	add_child(world)
	camera = Camera3D.new()
	camera.fov = 60
	camera.current = true
	add_child(camera)
	create_hud()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed=") and arg.trim_prefix("--seed=").is_valid_int():
			run_seed = arg.trim_prefix("--seed=").to_int()
	load_stage()


func bind(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for code: Key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = code
		InputMap.action_add_event(action, event)


func load_stage() -> void:
	if is_instance_valid(course):
		remove_child(course)
		course.queue_free()
	if is_instance_valid(ball):
		remove_child(ball)
		ball.queue_free()
	course = Course.new()
	add_child(course)
	course.build(stage, run_seed)
	world.environment.sky = course.make_sky(stage)
	ball = make_ball()
	cat_roll = 0.0
	touch.prepare(true)
	course.finish.body_entered.connect(on_finish)
	if course.boost:
		course.boost.body_entered.connect(on_boost)
	active = true
	stage_time = 0.0
	peak_speed = 0.0
	acceleration = 0.0
	previous_velocity = Vector3.ZERO
	update_camera(1.0)
	overlay.hide()
	title.text = "%02d / 03    %s" % [stage + 1, Course.TITLES[stage]]
	title.add_theme_color_override("font_color", course.accent)
	subtitle.text = Course.HINTS[stage]
	print("GLASSLINE start stage=%d seed=%d retries=%d" % [stage + 1, run_seed, attempts])


func make_ball() -> RigidBody3D:
	var body := RigidBody3D.new()
	body.position = Vector3(0, RADIUS + 0.04, 0)
	body.collision_layer = 2
	body.collision_mask = 1
	body.mass = 1.0
	body.continuous_cd = true
	body.can_sleep = false
	body.linear_damp = 0.14
	body.angular_damp = 0.12
	var contact := PhysicsMaterial.new()
	contact.friction = 0.76
	contact.bounce = 0.12
	body.physics_material_override = contact
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = sphere
	body.add_child(collision)
	if is_instance_valid(cat):
		cat.queue_free()
	cat = Sprite3D.new()
	cat.texture = CAT
	cat.pixel_size = 1.30 / float(CAT.get_width())
	cat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cat)
	add_child(body)
	return body

func _physics_process(delta: float) -> void:
	if not active:
		return
	if ball.position.y < -9:
		retry.call_deferred()
		active = false
		return
	stage_time += delta
	course.advance(delta)
	var velocity := ball.linear_velocity
	acceleration = (velocity - previous_velocity).length() / delta
	peak_speed = maxf(peak_speed, velocity.length())
	previous_velocity = velocity
	var direction := Input.get_vector("left", "right", "forward", "back")
	direction = (direction + touch.movement).limit_length()
	var drive := Vector3(direction.x, 0, direction.y)
	var planar := Vector3(velocity.x, 0, velocity.z)
	var grounded := on_ground()
	if Input.is_action_pressed("brake") or touch.braking:
		var brake_strength := 4.0 + upgrades[1] * 1.7
		ball.apply_central_force((-planar * brake_strength).limit_length(44.0))
	elif drive.length_squared() > 0 and planar.dot(drive.normalized()) < 11.0:
		var power := 19.0 + upgrades[0] * 3.0
		ball.apply_central_force(drive * power * (1.0 if grounded else 0.38))
	var touch_hop := touch.take_hop()
	if grounded and (touch_hop or Input.is_action_just_pressed("hop")):
		ball.apply_central_impulse(Vector3.UP * (4.15 + upgrades[2] * 0.7))


func on_ground() -> bool:
	var origin := ball.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * (RADIUS + 0.13), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.normal.y > 0.55


func _process(delta: float) -> void:
	if not is_instance_valid(ball):
		return
	update_camera(1.0 - exp(-8.0 * delta))
	footer.visible = not touch.touch_device
	quick_actions.visible = touch.touch_device and active
	cat_roll += ball.angular_velocity.length() * delta
	var sway := 0.22 * sin(cat_roll) * clampf(ball.linear_velocity.length() / 4.0, 0, 1)
	cat.global_transform = Transform3D(camera.global_basis.rotated(camera.global_basis.z, sway), ball.position + Vector3.UP * 0.08)
	var speed := ball.linear_velocity.length()
	stats.text = "%05.1f m/s     %05.1f s     Seed %d     Retries %d" % [speed, stage_time, run_seed, attempts]
	progress.value = clampf(-ball.position.z / course.goal_distance, 0.0, 1.0)
	if lab_visible:
		var backend := str(ProjectSettings.get_setting("physics/3d/physics_engine"))
		lab.text = "%s  |  %d Hz  |  CCD on\nPeak %05.1f m/s  |  Accel. %05.1f m/s²\nPosition %s" % [
			backend, Engine.physics_ticks_per_second, peak_speed, acceleration, str(ball.position.snapped(Vector3.ONE * 0.01)),
		]


func update_camera(weight: float) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	camera.keep_aspect = Camera3D.KEEP_WIDTH if viewport_size.y > viewport_size.x else Camera3D.KEEP_HEIGHT
	var target := ball.position
	camera.position = camera.position.lerp(target + Vector3(0, 5.4, 8.0), weight)
	camera.look_at(target + Vector3(0, -0.9, -5.0))


func on_boost(body: Node3D) -> void:
	if active and body == ball:
		apply_boost.call_deferred()


func apply_boost() -> void:
	if active:
		var needed := maxf(0, 16.5 + ball.linear_velocity.z)
		ball.apply_central_impulse(Vector3.FORWARD * needed)


func on_finish(body: Node3D) -> void:
	if active and body == ball:
		active = false
		finish_stage.call_deferred()


func finish_stage() -> void:
	touch.prepare(false)
	ball.freeze = true
	print("GLASSLINE clear stage=%d seed=%d time=%.2f peak=%.2f retries=%d" % [
		stage + 1, run_seed, stage_time, peak_speed, attempts,
	])
	if stage == 2:
		show_panel("RUN COMPLETE", "All three courses cleared · Seed %d · %d retries" % [run_seed, attempts])
		add_choice("New run  ·  N", new_run.bind(true))
		add_choice("Replay this seed  ·  R", new_run.bind(false))
	else:
		show_panel("COURSE CLEAR", "Choose a perk for the rest of this run.")
		for index in UPGRADES.size():
			add_choice("%d   %s  /  %s" % [index + 1, UPGRADES[index], PERKS[index]], pick_upgrade.bind(index))


func pick_upgrade(index: int) -> void:
	if active or stage >= 2:
		return
	upgrades[index] += 1
	stage += 1
	load_stage()


func retry() -> void:
	attempts += 1
	load_stage()


func new_run(new_seed: bool) -> void:
	if new_seed:
		run_seed = int(randi_range(1000, 999999))
	stage = 0
	attempts = 0
	upgrades = [0, 0, 0]
	load_stage()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_F1:
			lab_visible = not lab_visible
			lab.visible = lab_visible
		KEY_R:
			if active:
				retry()
			elif stage == 2 and overlay.visible:
				new_run(false)
		KEY_N:
			new_run(true)
		KEY_1, KEY_2, KEY_3:
			if overlay.visible and stage < 2:
				pick_upgrade(event.physical_keycode - KEY_1)


func create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud_top = VBoxContainer.new()
	var top := hud_top
	top.position = Vector2(34, 28)
	top.add_theme_constant_override("separation", 7)
	hud.add_child(top)
	wordmark = label(top, "T A B B Y   T R A I L", 16, Color("#f3e6db"))
	title = label(top, "", 35)
	subtitle = label(top, "", 17, Color("#e2ebfa"))
	stats = label(top, "", 16, Color("#f3e6db"))
	progress = ProgressBar.new()
	progress.custom_minimum_size = Vector2(0, 5)
	progress.max_value = 1.0
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background", panel_style(Color("#34445c"), 2, 0))
	progress.add_theme_stylebox_override("fill", panel_style(Color("#83e7d8"), 2, 0))
	top.add_child(progress)
	lab = label(top, "", 15, Color("#a9edff"))
	lab.hide()
	footer = label(hud, "WASD / ARROWS  Drive     SHIFT  Brake     SPACE  Hop     R  Retry     N  New seed     F1  Telemetry", 17)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	footer.position += Vector2(34, -31)
	touch = TouchControls.new()
	hud.add_child(touch)
	quick_actions = HBoxContainer.new()
	quick_actions.add_theme_constant_override("separation", 14)
	hud.add_child(quick_actions)
	for label_text in ["Retry", "New run"]:
		var quick := Button.new()
		quick.text = label_text
		quick.custom_minimum_size = Vector2(132, 85)
		quick.add_theme_font_size_override("font_size", 26)
		quick.add_theme_stylebox_override("normal", panel_style(Color("#172733cf"), 14, 10))
		quick_actions.add_child(quick)
	quick_actions.get_child(0).pressed.connect(retry)
	quick_actions.get_child(1).pressed.connect(new_run.bind(true))
	quick_actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quick_actions.offset_top = 26
	quick_actions.hide()
	overlay = CenterContainer.new()
	hud.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_panel = PanelContainer.new()
	var panel := result_panel
	panel.custom_minimum_size.x = 470
	panel.add_theme_stylebox_override("panel", panel_style(Color("#16243a"), 14, 27))
	overlay.add_child(panel)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 11)
	panel.add_child(choices)
	get_viewport().size_changed.connect(resize_hud)
	resize_hud()


func resize_hud() -> void:
	var dimensions := get_viewport().get_visible_rect().size
	var portrait := dimensions.y > dimensions.x
	wordmark.add_theme_font_size_override("font_size", 30 if portrait else 16)
	title.add_theme_font_size_override("font_size", 51 if portrait else 35)
	subtitle.add_theme_font_size_override("font_size", 36 if portrait else 17)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	hud_top.size.x = 760 if portrait else 0
	stats.add_theme_font_size_override("font_size", 31 if portrait else 16)
	result_panel.custom_minimum_size.x = 880 if portrait else 470
	quick_actions.offset_left = -346 if portrait else -304
	quick_actions.offset_right = -26
	for child in quick_actions.get_children():
		child.custom_minimum_size = Vector2(153, 146) if portrait else Vector2(132, 85)
		child.add_theme_font_size_override("font_size", 35 if portrait else 26)


func label(parent: Control, value: String, size: int, color := Color("#f2f6ff")) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_outline_color", Color("#172733"))
	item.add_theme_constant_override("outline_size", 5)
	parent.add_child(item)
	return item


func panel_style(color: Color, radius: int, padding: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style


func show_panel(heading: String, detail: String) -> void:
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	var portrait := get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
	label(choices, heading, 52 if portrait else 31, course.accent)
	label(choices, detail, 34 if portrait else 22)
	overlay.show()


func add_choice(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	var dimensions := get_viewport().get_visible_rect().size
	var portrait := dimensions.y > dimensions.x
	button.custom_minimum_size.y = 144 if portrait else 76
	button.add_theme_font_size_override("font_size", 35 if portrait else 23)
	button.add_theme_stylebox_override("normal", panel_style(Color("#263d56"), 7, 6))
	button.add_theme_stylebox_override("hover", panel_style(Color("#39536d"), 7, 6))
	button.add_theme_stylebox_override("pressed", panel_style(Color("#477089"), 7, 6))
	button.pressed.connect(callback)
	choices.add_child(button)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(touch):
		touch.reset_input()
		touch.queue_redraw()
