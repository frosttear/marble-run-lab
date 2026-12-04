extends Node3D

const Course := preload("res://course.gd")
const TouchControls := preload("res://touch_controls.gd")
const CatModel := preload("res://cat_model.gd")
const UI_FONT := preload("res://art/PlaygroundSansSC.otf")
const RADIUS := 0.42
const UPGRADES = ["灵活转向", "强力刹车", "轻盈起跳"]
const PERKS = ["提高推力", "缩短制动距离", "跳得更高"]

var stage := 0
var run_seed := 2718
var recoveries := 0
var upgrades: Array[int] = [0, 0, 0]
var course: Course
var ball: RigidBody3D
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
var clock_running := false
var splits: Array[float] = []
var safe_position := Vector3(0, RADIUS + 0.08, 0)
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
	world.environment.ambient_light_energy = 0.27
	world.environment.ambient_light_sky_contribution = 0.0
	world.environment.fog_enabled = true
	world.environment.fog_density = 0.010
	world.environment.fog_sky_affect = 0.0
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
	world.environment.fog_light_color = Course.HORIZON[stage]
	ball = make_ball()
	touch.prepare(true)
	course.finish.body_entered.connect(on_finish)
	if course.boost:
		course.boost.body_entered.connect(on_boost)
	active = true
	stage_time = 0.0
	clock_running = false
	safe_position = Vector3(0, RADIUS + 0.08, 0)
	peak_speed = 0.0
	acceleration = 0.0
	previous_velocity = Vector3.ZERO
	update_camera(1.0)
	overlay.hide()
	title.text = "第 %d 关 / 共 3 关    %s" % [stage + 1, Course.TITLES[stage]]
	title.add_theme_color_override("font_color", course.accent.darkened(0.48))
	subtitle.text = Course.HINTS[stage]
	print("GLASSLINE start stage=%d seed=%d" % [stage + 1, run_seed])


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
	var cat := CatModel.new()
	cat.name = "Tabby"
	cat.rotation = Vector3(-0.38, -0.22, 0)
	cat.build(RADIUS * 1.05)
	body.add_child(cat)
	add_child(body)
	return body

func _physics_process(delta: float) -> void:
	if not active:
		return
	course.advance(delta)
	var velocity := ball.linear_velocity
	acceleration = (velocity - previous_velocity).length() / delta
	peak_speed = maxf(peak_speed, velocity.length())
	previous_velocity = velocity
	var direction := Input.get_vector("left", "right", "forward", "back")
	direction = (direction + touch.movement).limit_length()
	var drive := Vector3(direction.x, 0, direction.y)
	var wants_hop := touch.take_hop() or Input.is_action_just_pressed("hop")
	clock_running = clock_running or not direction.is_zero_approx() or wants_hop
	if clock_running:
		stage_time += delta
	if ball.position.y < -7.0 or absf(ball.position.x) > Course.WIDTH / 2.0 + 1.0:
		recoveries += 1
		ball.linear_velocity = Vector3.ZERO
		ball.angular_velocity = Vector3.ZERO
		ball.position = safe_position
		return
	var planar := Vector3(velocity.x, 0, velocity.z)
	var grounded := on_ground()
	if grounded and absf(ball.position.x) < Course.WIDTH / 2.0 - RADIUS:
		safe_position = ball.position + Vector3.UP * 0.065
	if Input.is_action_pressed("brake") or touch.braking:
		var brake_strength := 4.0 + upgrades[1] * 1.7
		ball.apply_central_force((-planar * brake_strength).limit_length(44.0))
	elif drive.length_squared() > 0 and planar.dot(drive.normalized()) < 11.0:
		var power := 19.0 + upgrades[0] * 3.0
		ball.apply_central_force(drive * power * (1.0 if grounded else 0.38))
	if grounded and wants_hop:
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

	var elapsed := completed_time() if not active else completed_time() + stage_time
	stats.text = "本关 %s     总计 %s" % [time_text(stage_time), time_text(elapsed)]
	progress.value = clampf(-ball.position.z / course.goal_distance, 0.0, 1.0)
	if lab_visible:
		var backend := str(ProjectSettings.get_setting("physics/3d/physics_engine"))
		lab.text = "物理引擎 %s  |  %d 赫兹  |  连续碰撞检测开启\n最高速度 %05.1f 米/秒  |  加速度 %05.1f 米/秒²\n位置 %s" % [
			backend, Engine.physics_ticks_per_second, peak_speed, acceleration, str(ball.position.snapped(Vector3.ONE * 0.01)),
		]


func update_camera(weight: float) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	camera.keep_aspect = Camera3D.KEEP_WIDTH if viewport_size.y > viewport_size.x else Camera3D.KEEP_HEIGHT
	var target := ball.position
	camera.position = camera.position.lerp(target + Vector3(0, 4.3, 6.6), weight)
	camera.look_at(target + Vector3(0, -0.65, -4.8))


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
	splits.append(stage_time)
	touch.prepare(false)
	ball.freeze = true
	print("GLASSLINE clear stage=%d seed=%d time=%.2f total=%.2f" % [stage + 1, run_seed, stage_time, completed_time()])
	if stage == 2:
		show_panel("总用时  " + time_text(completed_time()), "分段用时    %s   /   %s   /   %s" % [time_text(splits[0]), time_text(splits[1]), time_text(splits[2])])
		add_choice("新开一局  ·  N", new_run.bind(true))
		add_choice("再跑一次  ·  R", new_run.bind(false))
	else:
		show_panel("本关用时  " + time_text(stage_time), "选一个强化，继续下一关。")
		for index in UPGRADES.size():
			add_choice("%d   %s  /  %s" % [index + 1, UPGRADES[index], PERKS[index]], pick_upgrade.bind(index))


func pick_upgrade(index: int) -> void:
	if active or stage >= 2:
		return
	upgrades[index] += 1
	stage += 1
	load_stage()


func completed_time() -> float:
	var total := 0.0
	for split in splits:
		total += split
	return total


func time_text(seconds: float) -> String:
	var tenths := floori(seconds * 10)
	return "%d:%02d.%d" % [tenths / 600, (tenths / 10) % 60, tenths % 10]


func new_run(new_seed: bool) -> void:
	if new_seed:
		run_seed = int(randi_range(1000, 999999))
	stage = 0
	recoveries = 0
	splits.clear()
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
			if stage == 2 and overlay.visible:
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
	var ui_theme := Theme.new()
	ui_theme.default_font = UI_FONT
	hud.theme = ui_theme
	layer.add_child(hud)
	hud_top = VBoxContainer.new()
	var top := hud_top
	top.position = Vector2(34, 28)
	top.add_theme_constant_override("separation", 7)
	hud.add_child(top)
	wordmark = label(top, "羊羊大闯关", 16, Color("#49384f"))
	title = label(top, "", 35)
	subtitle = label(top, "", 17, Color("#4a3e50"))
	stats = label(top, "", 16, Color("#49384f"))
	progress = ProgressBar.new()
	progress.custom_minimum_size = Vector2(0, 5)
	progress.max_value = 1.0
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background", panel_style(Color("#34445c"), 2, 0))
	progress.add_theme_stylebox_override("fill", panel_style(Color("#83e7d8"), 2, 0))
	top.add_child(progress)
	lab = label(top, "", 15, Color("#a9edff"))
	lab.hide()
	footer = label(hud, "方向键 / WASD 移动    Shift 刹车    空格 跳跃    N 新开一局", 17)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	footer.position += Vector2(34, -31)
	touch = TouchControls.new()
	hud.add_child(touch)
	quick_actions = HBoxContainer.new()
	quick_actions.add_theme_constant_override("separation", 14)
	hud.add_child(quick_actions)
	for label_text in ["新开一局"]:
		var quick := Button.new()
		quick.text = label_text
		quick.custom_minimum_size = Vector2(132, 85)
		quick.add_theme_font_size_override("font_size", 26)
		quick.add_theme_stylebox_override("normal", panel_style(Color("#172733cf"), 14, 10))
		quick_actions.add_child(quick)
	quick_actions.get_child(0).pressed.connect(new_run.bind(true))
	quick_actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quick_actions.offset_top = 26
	quick_actions.hide()
	overlay = CenterContainer.new()
	hud.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_panel = PanelContainer.new()
	var panel := result_panel
	panel.custom_minimum_size.x = 470
	panel.add_theme_stylebox_override("panel", panel_style(Color("#f6eee5"), 16, 27))
	overlay.add_child(panel)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 11)
	panel.add_child(choices)
	get_viewport().size_changed.connect(resize_hud)
	resize_hud()


func resize_hud() -> void:
	var dimensions := get_viewport().get_visible_rect().size
	var portrait := dimensions.y > dimensions.x
	wordmark.add_theme_font_size_override("font_size", 47 if portrait else 29)
	title.add_theme_font_size_override("font_size", 51 if portrait else 35)
	subtitle.add_theme_font_size_override("font_size", 36 if portrait else 17)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	hud_top.size.x = 760 if portrait else 0
	stats.add_theme_font_size_override("font_size", 35 if portrait else 22)
	result_panel.custom_minimum_size.x = 880 if portrait else 470
	quick_actions.offset_left = -209 if portrait else -166
	quick_actions.offset_right = -26
	for child in quick_actions.get_children():
		child.custom_minimum_size = Vector2(183, 146) if portrait else Vector2(132, 85)
		child.add_theme_font_size_override("font_size", 35 if portrait else 26)


func label(parent: Control, value: String, size: int, color := Color("#41364a")) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_outline_color", Color("#fff7ed"))
	item.add_theme_constant_override("outline_size", 3)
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
	label(choices, heading, 52 if portrait else 31, course.accent.darkened(0.51))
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
