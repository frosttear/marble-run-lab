extends Node3D

const Course := preload("res://course.gd")
const CollectionScroll := preload("res://collection_scroll.gd")
const Achievements := preload("res://achievements.gd")
const TouchControls := preload("res://touch_controls.gd")
const RaceOpponent := preload("res://race_opponent.gd")
const RaceMinimap := preload("res://race_minimap.gd")
const CatModel := preload("res://cat_model.gd")
const UI_FONT := preload("res://art/PlaygroundSansSC.otf")
const INTERFACE_FONT := preload("res://art/PlaygroundSansSC-Regular.otf")
const MENU_FONT := preload("res://art/menu_font.tres")
const MenuLogo := preload("res://menu_logo.gd")
const MENU_LANDSCAPE := preload("res://art/menu-cover.webp")
const MENU_PORTRAIT := preload("res://art/menu-cover-portrait.webp")
const ADVENTURE_SAVE := "user://yangyang_adventure.cfg"
const ADVENTURE_RESULT_ART := [
	"01-story.webp", "02-story.webp", "03-story.webp", "04-story.webp",
	"05.webp", "06.webp", "",
]
const ADVENTURE_STORIES := [
	"羊羊午睡醒来，发现铃铛被风吹出了院子。\n花盆边有一串脚印，通向积木花园。",
	"仔仔在工坊门口等着羊羊。\n它看见铃铛滚上了坡，邀羊羊一起追过去。",
	"彩虹坡道的尽头传来一声叮当。\n羊羊循着声音，来到溪谷边。",
	"风吹过木桥，铃铛的声音从对岸传来。\n仔仔在桥头等羊羊，指了指前方的屋顶。",
	"集市快收摊了，仔仔和枫叶在屋顶等着羊羊。\n三只小动物一起出发，向雪坡入口全速前进。",
	"羊羊、仔仔和枫叶在雪坡驿站歇脚。\n枫叶在门边等雪停，看见一串小脚印通向海边。",
	"仔仔和枫叶在灯塔下等羊羊。\n铃铛就在海边的石阶上。",
]
const ADVENTURE_TRANSITIONS := [
	"积木拱门后响起一声叮当。羊羊顺着花盆边的脚印，来到弹弹工坊门口。",
	"铃铛被最后一块弹板弹上了高坡，在彩虹的另一头闪了一下。羊羊抬脚追了上去。",
	"羊羊跑到彩虹尽头，听见叮当声混进了水声里。坡下有一座小木桥。",
	"过了木桥，仔仔朝山坡上的彩棚叫了一声。羊羊顺着石阶爬向屋顶集市。",
	"摊主正在收彩棚，说铃铛滚进了雪里。羊羊、仔仔和枫叶一起跑向亮着灯的驿站。",
	"羊羊、仔仔和枫叶在驿站暖了暖爪子。雪一停，三只小动物就顺着脚印向灯塔出发。",
]
const ADVENTURE_LIMITS := [115.0, 0.0, 100.0, 105.0, 0.0, 105.0, 100.0]
const MARKET_STAGE := 4
const ADVENTURE_RACE_GRADE_TARGETS := {1: 90.0, 4: 105.0}
const ADVENTURE_GRADES := ["S", "A", "B", "C"]
const ADVENTURE_GRADE_COLORS := [Color("#ffe39b"), Color("#caa9ff"), Color("#a4d8ff"), Color("#dcdfed")]
const FINAL_STAGE := 6
const GARDEN_RECORD := "user://garden_spring_time_trial.cfg"
const GARDEN_TRIAL_SEED := 2718
const START_COUNTDOWN := 3.0
const START_MESSAGE_TIME := 1.6
const RADIUS := 0.42
const YANGYANG_COLOR := Color("#ffde99")
const JUMP_SPEED := 5.85
const AIR_DRAG := 0.55
const AIR_DRIVE_FACTOR := 0.22
const JUMP_BUFFER := 0.15
const COYOTE_TIME := 0.09
const UPGRADES = ["灵活转向", "强力刹车", "轻盈起跳"]
const PERKS = ["提高推力", "加速和刹车更强", "跳得更高"]
const RACE_SOUNDS := {
	&"hop": preload("res://art/sfx/hop.wav"),
	&"spring": preload("res://art/sfx/spring.wav"),
	&"bump": preload("res://art/sfx/bump.wav"),
	&"boost": preload("res://art/sfx/boost.wav"),
	&"snack": preload("res://art/sfx/snack.wav"),
	&"victory": preload("res://art/sfx/victory.wav"),
	&"upgrade": preload("res://art/sfx/upgrade.wav"),
}
const RACE_MUSIC := preload("res://art/sfx/race-loop.ogg")

var stage := 0
var solo_trial := false
var racing := false
var race_picker := false
var adventure_intro := false
var adventure_failed := false
var upgrade_pending := false
var reward_remaining := 0
var reward_strength := 1
var last_upgrade := -1
var achievements := Achievements.new()
var adventure_s_mask := 0
var achievement_notices := PackedStringArray()
var stage_actions := Vector3i.ZERO
var brake_held := false
var story_result_open := false
var music_enabled := true
var effects_enabled := true
var branch_entered := false
var branch_cleared := false
var bonus_label: Label
var pause_button: Button
var menu_art: TextureRect
var menu_title: Control
var menu_version: Label
var main_menu_open := false
var game_paused := false
var paused_velocities: Dictionary = {}
var wall_hit_cooldown := 0.0
var impact_sound_cooldown := 0.0
var sound_players: Dictionary[StringName, AudioStreamPlayer] = {}
var music_player := AudioStreamPlayer.new()
var race_difficulty := 0
var grid_time := 0.0
var start_message_time := 0.0
var start_prompt: CenterContainer
var start_number: Label
var start_hint: Label
var race_finishers := 0
var player_place := 0
var opponents: Array[RaceOpponent] = []
var race_racers: Array[RigidBody3D] = []
var race_label: Label
var best_trial := 0.0
var sector_times: Array[float] = []
var run_seed := 2718
var recoveries := 0
var upgrades: Array[int] = [0, 0, 0]
var course: Course
var ball: RigidBody3D
var cat_visual: Node3D
var player_visual_rest_scale := 1.0
var player_racer_name := "羊羊"
var player_marker_color := YANGYANG_COLOR
var selected_race_slot := -1
var jump_pending := 0.0
var ground_grace := 0.0
var takeoff_lock := 0.0
var manual_jump_active := false
var pad_contact := -1
var fall_speed := 0.0
var contact_ring := TorusMesh.new()
var ring_material := StandardMaterial3D.new()
var touch: TouchControls
var footer: Label
enum GraphicsQuality { AUTO = -1, SMOOTH, ECONOMY, BALANCED }
var quality_preference := GraphicsQuality.AUTO
const DISPLAY_SETTINGS := "user://display_settings.cfg"
var hud_card: PanelContainer
var hud_top: VBoxContainer
var shortcuts_visible := true
var result_panel: PanelContainer
var race_standings: VBoxContainer
var race_result_backdrop: ColorRect
var race_result_ambient: TextureRect
var race_result_art: TextureRect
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
var stats: Label
var speed_value: Label
var snack_value: Label
var snack_count := 0
var stage_start_snacks := 0
var progress: ProgressBar
var minimap: RaceMinimap
var branch_banner: Label
var course_hint_label: Label
var race_lineup_open := false
var overlay: CenterContainer
var choices: VBoxContainer
var page_art: TextureRect
var album_frame: PanelContainer
var album_photo: TextureRect
var album_title: Label
var album_status: Label
var album_counter: Label
var album_page := 0
var album_scroll_position := 0
var album_finger := -1
var album_touch_start := Vector2.ZERO


func _ready() -> void:
	achievements.load_progress()
	music_player.stream = RACE_MUSIC
	music_player.volume_db = -23.0
	add_child(music_player)
	for cue in RACE_SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = RACE_SOUNDS[cue]
		add_child(player)
		sound_players[cue] = player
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
	contact_ring.inner_radius = 0.43
	contact_ring.outer_radius = 0.50
	contact_ring.rings = 16
	contact_ring.ring_segments = 5
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.albedo_color = Color("#f2d991")
	var display := ConfigFile.new()
	if display.load(DISPLAY_SETTINGS) == OK:
		var saved_quality := int(display.get_value("display", "quality", display.get_value("display", "economy", GraphicsQuality.AUTO)))
		quality_preference = clampi(saved_quality, GraphicsQuality.AUTO, GraphicsQuality.BALANCED) as GraphicsQuality
		music_enabled = bool(display.get_value("audio", "music", true))
		effects_enabled = bool(display.get_value("audio", "effects", true))
	create_hud()
	var seed_override := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed=") and arg.trim_prefix("--seed=").is_valid_int():
			run_seed = arg.trim_prefix("--seed=").to_int()
			seed_override = true
	if not seed_override:
		read_adventure()
	load_stage()
	show_main_menu()


func bind(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for code: Key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = code
		InputMap.action_add_event(action, event)


func load_stage() -> void:
	story_result_open = false
	brake_held = false
	if not upgrade_pending:
		stage_actions = Vector3i.ZERO
		last_upgrade = -1
	main_menu_open = false
	menu_art.hide()
	menu_title.hide()
	menu_version.hide()
	game_paused = false
	paused_velocities.clear()
	branch_entered = false
	branch_cleared = false
	branch_banner.hide()
	wall_hit_cooldown = 0.0
	impact_sound_cooldown = 0.0
	for player in sound_players.values():
		player.stop()
	for opponent in opponents:
		remove_child(opponent)
		opponent.queue_free()
	opponents.clear()
	race_racers.clear()
	race_finishers = 0
	player_place = 0
	race_picker = false
	race_lineup_open = false
	selected_race_slot = -1
	player_racer_name = "羊羊"
	player_marker_color = YANGYANG_COLOR
	adventure_intro = false
	adventure_failed = false
	grid_time = 0.0
	start_message_time = 0.0
	start_prompt.hide()
	if is_instance_valid(course):
		remove_child(course)
		course.queue_free()
	if is_instance_valid(ball):
		remove_child(ball)
		ball.queue_free()
	course = Course.new()
	add_child(course)
	course.build(stage, GARDEN_TRIAL_SEED if solo_trial or racing else run_seed, racing or (is_adventure() and adventure_is_race()))
	minimap.set_course(course)
	sector_times.clear()
	world.environment.sky = course.make_sky(stage)
	world.environment.fog_light_color = Course.HORIZON[stage]
	ball = make_ball()
	reset_jump()
	if racing or (is_adventure() and adventure_is_race()):
		if is_adventure():
			race_difficulty = 0
		set_starting_grid()
	touch.prepare(true)
	course.finish.body_entered.connect(on_finish)
	for boost_pad in course.boosts:
		boost_pad.body_entered.connect(on_boost)
	for gate in course.rainbow_gates:
		gate.body_entered.connect(on_rainbow_gate.bind(gate))
	for pickup in course.collectibles:
		pickup.body_entered.connect(on_pickup.bind(pickup))
	active = true
	stage_time = 0.0
	clock_running = false
	safe_position = Vector3(0, RADIUS + 0.08, 0)
	peak_speed = 0.0
	acceleration = 0.0
	previous_velocity = Vector3.ZERO
	update_camera(1.0)
	overlay.hide()
	race_result_backdrop.hide()
	race_result_art.texture = null
	race_result_ambient.texture = null
	race_standings = null
	title.text = "%d/%d  ·  %s" % [stage + 1, Course.TITLES.size(), Course.TITLES[stage]] if is_adventure() else Course.TITLES[stage]
	course_hint_label.text = Course.HINTS[stage]
	if is_adventure():
		if upgrade_pending:
			stage_time = splits[-1]
			touch.prepare(false)
			active = false
			ball.freeze = true
			show_upgrade_picker()
		else:
			show_adventure_intro()
	elif racing:
		show_race_lineup()
	else:
		begin_countdown()
	update_render_budget()
	print("GLASSLINE start stage=%d seed=%d trial=%s race=%s" % [stage + 1, GARDEN_TRIAL_SEED if solo_trial or racing else run_seed, solo_trial, racing])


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
	body.contact_monitor = true
	body.max_contacts_reported = 6
	body.body_entered.connect(on_player_contact)
	cat_visual = cat
	player_visual_rest_scale = cat.scale.x
	add_child(body)
	return body

func _physics_process(delta: float) -> void:
	if not active or game_paused:
		return
	if grid_time > 0.0:
		grid_time = maxf(0.0, grid_time - delta)
		if grid_time == 0.0:
			ball.freeze = false
			for opponent in opponents:
				opponent.freeze = false
			touch.take_hop()
			clock_running = not opponents.is_empty()
			start_message_time = START_MESSAGE_TIME
		return
	start_message_time = maxf(0.0, start_message_time - delta)
	wall_hit_cooldown = maxf(0.0, wall_hit_cooldown - delta)
	impact_sound_cooldown = maxf(0.0, impact_sound_cooldown - delta)
	course.advance(delta, ball.position.z)
	for opponent in opponents:
		opponent.drive(course, delta, stage_time, race_difficulty, race_racers)
	var velocity := ball.linear_velocity
	acceleration = (velocity - previous_velocity).length() / delta
	peak_speed = maxf(peak_speed, velocity.length())
	previous_velocity = velocity
	var direction := Input.get_vector("left", "right", "forward", "back")
	direction = (direction + touch.movement).limit_length()
	var distance := -ball.position.z
	var forward := course.forward_at(distance)
	var grip := course.grip_at(distance)
	var drive := forward.cross(Vector3.UP) * direction.x * grip - forward * direction.y
	var wants_hop := touch.take_hop() or Input.is_action_just_pressed("hop")
	clock_running = clock_running or not direction.is_zero_approx() or wants_hop
	if clock_running:
		stage_time += delta
	var lateral := absf(ball.position.x - course.center_at(distance))
	var width := course.width_at(distance)
	if ball.position.y < -7.0 or lateral > width + 1.25:
		recoveries += 1
		ball.linear_velocity = Vector3.ZERO
		ball.angular_velocity = Vector3.ZERO
		ball.position = safe_position
		reset_jump()
		return
	var planar := Vector3(velocity.x, 0, velocity.z)
	ball.apply_central_force(Vector3.RIGHT * course.wind_at(distance))
	var grounded := on_ground() and velocity.y < 1.2 and takeoff_lock <= 0.0
	update_branch(distance, not grounded)
	update_jump(delta, wants_hop, grounded, forward)
	if manual_jump_active:
		ball.apply_central_force(-planar * manual_jump_drag())
	if grounded and lateral < width - RADIUS:
		safe_position = ball.position + Vector3.UP * 0.065
	var snack_bonus := snack_acceleration()
	var cap := course.speed_limit(ball.position) * snack_bonus
	if grounded and cap < 8.0 and planar.length() > cap:
		ball.apply_central_force(-planar.normalized() * (planar.length() - cap) * 6.0)
	if course.garden and sector_times.size() < Course.Garden.SPLITS.size():
		if distance >= Course.Garden.SPLITS[sector_times.size()]:
			sector_times.append(stage_time)
	var braking := Input.is_action_pressed("brake") or touch.braking
	if braking and not brake_held and planar.length_squared() > 0.25:
		stage_actions.z += 1
	brake_held = braking
	if braking:
		var brake_strength := 4.0 + upgrades[1] * 1.7
		var brake_cap := 44.0 + upgrades[1] * 5.0
		ball.apply_central_force((-planar * brake_strength * grip).limit_length(brake_cap))
	elif drive.length_squared() > 0 and planar.dot(drive.normalized()) < cap:
		var power := 19.0 + upgrades[0] * 3.0 + upgrades[1] * 2.0
		var drive_factor := AIR_DRIVE_FACTOR if manual_jump_active else (1.0 if grounded else 0.38)
		ball.apply_central_force(drive * power * snack_bonus * drive_factor)


func reset_jump() -> void:
	jump_pending = 0.0
	ground_grace = 0.0
	takeoff_lock = 0.0
	manual_jump_active = false
	pad_contact = -1
	fall_speed = 0.0


func update_jump(delta: float, pressed: bool, grounded: bool, forward: Vector3) -> void:
	jump_pending = JUMP_BUFFER if pressed else maxf(0.0, jump_pending - delta)
	takeoff_lock = maxf(0.0, takeoff_lock - delta)
	ground_grace = COYOTE_TIME if grounded else maxf(0.0, ground_grace - delta)
	if grounded:
		manual_jump_active = false
		if fall_speed > 3.3:
			pulse_jump(0.64, true)
		fall_speed = 0.0
	elif ball.linear_velocity.y < -0.2:
		fall_speed = maxf(fall_speed, -ball.linear_velocity.y)
		ball.apply_central_force(Vector3.DOWN * 6.2)

	var spring := course.spring_index(ball.position)
	if grounded and spring >= 0 and spring != pad_contact:
		pad_contact = spring
		var push := course.spring_forward_impulse(ball.linear_velocity.dot(forward), 1.5)
		launch(course.spring_launch_speed(JUMP_SPEED + 0.7), forward * push)
	elif ground_grace > 0.0 and jump_pending > 0.0:
		launch(manual_jump_speed(), Vector3.ZERO)
		manual_jump_active = true
	if spring < 0:
		pad_contact = -1


func manual_jump_speed() -> float:
	# The upgrade never exceeds +1.05 m/s, even with ranks from older saves.
	return JUMP_SPEED + 1.05 * (1.0 - pow(0.66, upgrades[2]))


func manual_jump_drag() -> float:
	return AIR_DRAG - 0.12 * (1.0 - pow(0.82, upgrades[2]))


func launch(up_speed: float, forward_impulse: Vector3) -> void:
	stage_actions.x += 1
	var lift := maxf(0.0, up_speed - ball.linear_velocity.y)
	ball.apply_central_impulse(Vector3.UP * lift + forward_impulse)
	jump_pending = 0.0
	ground_grace = 0.0
	takeoff_lock = 0.15
	play_sound(&"spring" if not forward_impulse.is_zero_approx() else &"hop")
	pulse_jump(0.51, false)


func pulse_jump(size: float, landed: bool) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = contact_ring
	ring.material_override = ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	course.add_child(ring)
	ring.global_position = ball.global_position - Vector3.UP * (RADIUS - 0.075)
	ring.scale = Vector3(size, 0.24, size)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(size * 3.2, 0.04, size * 3.2), 0.25)
	tween.tween_callback(ring.queue_free)
	var base := player_visual_rest_scale
	# The mesh briefly squashes or stretches while its spherical collider stays fixed.
	var stretch := 0.78 if landed else 1.17
	cat_visual.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)) * base
	cat_visual.create_tween().tween_property(cat_visual, "scale", Vector3.ONE * base, 0.17)


func on_ground() -> bool:
	var origin := ball.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * (RADIUS + 0.13), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.normal.y > 0.55


func _process(delta: float) -> void:
	if not is_instance_valid(ball):
		return
	update_camera(1.0 - exp(-8.0 * delta))
	var show_shortcuts := not touch.touch_device
	if shortcuts_visible != show_shortcuts:
		shortcuts_visible = show_shortcuts
		for button: Button in choices.find_children("*", "Button", true, false):
			var caption: String = button.get_meta("desktop_caption", button.text)
			button.text = caption if show_shortcuts else caption.get_slice("  ·  ", 0)
	update_render_budget()
	var racing_view := active and not game_paused and not overlay.visible
	if DisplayServer.get_name() != "headless":
		var play_music := racing_view and music_enabled
		if play_music and not music_player.playing:
			music_player.play()
		if music_player.playing and music_player.stream_paused == play_music:
			music_player.stream_paused = not play_music
	hud_card.visible = racing_view
	minimap.visible = racing_view
	pause_button.visible = racing_view
	footer.visible = racing_view and show_shortcuts
	start_prompt.visible = active and not game_paused and (grid_time > 0.0 or start_message_time > 0.0)
	if start_prompt.visible:
		start_number.text = str(ceili(grid_time)) if grid_time > 0.0 else "开始！"
		start_hint.text = "向前拖动摇杆加速" if touch.touch_device else "按方向键加速"

	if not racing_view:
		return
	update_bonus_label()
	update_branch_banner(-ball.position.z)
	stats.text = time_text(stage_time)
	var velocity := ball.linear_velocity
	speed_value.text = str(roundi(Vector2(velocity.x, velocity.z).length() * 3.6))
	snack_value.text = "%d/10  ·  +%d%%" % [snack_count, snack_count]
	if not opponents.is_empty():
		race_label.text = "第 %d / %d 名%s" % [
			race_place(), race_racers.size(), "  ·  目标第一" if is_adventure() else "  ·  " + player_racer_name]
	elif solo_trial:
		race_label.text = "最佳 %s" % time_text(best_trial) if best_trial > 0 else ""
	else:
		race_label.text = "限时 %s" % time_text(ADVENTURE_LIMITS[stage])
	race_label.visible = not race_label.text.is_empty()
	progress.value = clampf(-ball.position.z / course.goal_distance, 0.0, 1.0)
	progress.queue_redraw()
	minimap.redraw_racers(delta)
	if lab_visible:
		var backend := str(ProjectSettings.get_setting("physics/3d/physics_engine"))
		lab.text = "物理引擎 %s  |  %d 赫兹  |  连续碰撞检测开启\n最高速度 %05.1f 米/秒  |  加速度 %05.1f 米/秒²\n位置 %s" % [
			backend, Engine.physics_ticks_per_second, peak_speed, acceleration, str(ball.position.snapped(Vector3.ONE * 0.01)),
		]


func draw_progress_markers() -> void:
	var radius := progress.size.y * 0.28
	var inset := radius + 3.0
	var bar_width := maxf(progress.size.x - inset * 2.0, 0.0)
	var middle := progress.size.y * 0.5
	for i in opponents.size():
		var rival := opponents[i]
		var fraction := 1.0 if rival.finish_order > 0 else clampf(-rival.position.z / course.goal_distance, 0.0, 1.0)
		var lane := float(i % 3 - 1) * radius * 0.88
		var marker := Vector2(inset + fraction * bar_width, middle + lane)
		progress.draw_circle(marker, radius * 0.71, Color("#152a3c"), true, -1.0, true)
		progress.draw_circle(marker, radius * 0.50, rival.marker_color, true, -1.0, true)
	var player := Vector2(inset + progress.value * bar_width, middle)
	progress.draw_circle(player, radius + 2.0, Color("#152a3c"), true, -1.0, true)
	progress.draw_circle(player, radius, player_marker_color, true, -1.0, true)


func update_camera(weight: float) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	camera.keep_aspect = Camera3D.KEEP_WIDTH if viewport_size.y > viewport_size.x else Camera3D.KEEP_HEIGHT
	var target := ball.position
	var heading := course.forward_at(-target.z)
	camera.position = camera.position.lerp(target - heading * 7.3 + Vector3.UP * 5.0, weight)
	camera.look_at(target + heading * 5.5 - Vector3.UP * 0.65)


func on_boost(body: Node3D) -> void:
	if active and not game_paused and body == ball:
		apply_boost.call_deferred()


func on_rainbow_gate(body: Node3D, gate: Area3D) -> void:
	if not active or game_paused or not body is RigidBody3D:
		return
	var racer := body as RigidBody3D
	if racer != ball and (not racer is RaceOpponent or (racer as RaceOpponent).finish_order > 0):
		return
	var forward := course.forward_at(-gate.position.z)
	var passed: Dictionary = gate.get_meta("passed_racers")
	var racer_id := racer.get_instance_id()
	if passed.has(racer_id) or racer.linear_velocity.dot(forward) <= 0.5:
		return
	passed[racer_id] = true
	var impulse := forward * course.rainbow_gate_impulse(racer.position.x - gate.position.x)
	racer.apply_central_impulse.call_deferred(impulse)
	if racer == ball:
		play_sound(&"boost")


func on_pickup(body: Node3D, pickup: Area3D) -> void:
	if not active or game_paused or body != ball or not is_instance_valid(pickup) or pickup.get_meta("collected", false):
		return
	pickup.set_meta("collected", true)
	snack_count = mini(snack_count + 1, 10)
	pickup.set_deferred("monitoring", false)
	pickup.hide()
	play_sound(&"snack", -13.0)


func snack_acceleration() -> float:
	return 1.0 + mini(snack_count, 10) * 0.01


func apply_boost() -> void:
	if active and not game_paused:
		var forward := course.forward_at(-ball.position.z)
		var needed := maxf(3.0, 21.0 - ball.linear_velocity.dot(forward))
		ball.apply_central_impulse(forward * needed)
		play_sound(&"boost")


func on_player_contact(body: Node) -> void:
	if not active or game_paused:
		return
	if wall_hit_cooldown <= 0.0 and body.is_in_group("course_wall"):
		wall_hit_cooldown = 0.26
		apply_wall_slowdown.call_deferred(ball)
	if impact_sound_cooldown <= 0.0 and not body.is_in_group("course_floor"):
		var speed := Vector2(previous_velocity.x, previous_velocity.z).length()
		if speed >= 1.8:
			impact_sound_cooldown = 0.22
			stage_actions.y += 1
			play_sound(&"bump", -8.0 + linear_to_db(clampf(speed / 10.0, 0.3, 1.0)))


func play_sound(cue: StringName, volume_db := -9.0) -> void:
	if not effects_enabled or DisplayServer.get_name() == "headless":
		return
	var player := sound_players[cue]
	player.volume_db = volume_db
	player.play()


func apply_wall_slowdown(racer: RigidBody3D) -> void:
	if is_instance_valid(racer) and racer == ball and active and not game_paused:
		var velocity := racer.linear_velocity
		racer.linear_velocity = Vector3(velocity.x * 0.46, velocity.y, velocity.z * 0.46)


func update_branch(distance: float, airborne := false) -> void:
	var route := course.bonus_route
	if branch_cleared or route == Vector3.ZERO:
		return
	var lateral := (ball.position.x - course.center_at(distance)) * route.z
	# A jump can carry the ball over the low divider. Use the horizontal
	# corridor with a little extra room in the air instead of requiring
	# continuous contact with the marked floor.
	var inside := lateral >= (1.05 if airborne else 1.65)
	if distance < route.x - 1.5 or not inside:
		branch_entered = false
		return
	if distance >= route.x - 0.5 and distance <= route.x + 6.0:
		branch_entered = true
	elif branch_entered and distance >= route.y:
		branch_cleared = true
		update_branch_banner(distance)


func update_branch_banner(distance: float) -> void:
	var route := course.bonus_route
	var route_name := "奖励路线" if is_adventure() else "特殊路线"
	if branch_cleared:
		branch_banner.text = route_name + "已完成"
	elif route != Vector3.ZERO and distance >= route.x - 65.0 and distance < route.y:
		var direction := "左侧" if route.z < 0.0 else "右侧"
		branch_banner.text = route_name + "进行中" if branch_entered else "%s在%s · 沿紫色标线" % [route_name, direction]
	else:
		branch_banner.hide()
		return
	branch_banner.show()


func update_bonus_label() -> void:
	var effects := PackedStringArray()
	if is_adventure():
		for index in upgrades.size():
			if upgrades[index] > 0:
				effects.append("%s %d 级" % [UPGRADES[index], upgrades[index]])
	bonus_label.text = "  /  ".join(effects)
	bonus_label.visible = not effects.is_empty()


func on_finish(body: Node3D) -> void:
	if not active or game_paused:
		return
	if body == ball:
		if course.garden and sector_times.size() != Course.Garden.SPLITS.size():
			return
		if not opponents.is_empty():
			player_place = race_finishers + 1
		active = false
		finish_stage.call_deferred()
	elif body is RaceOpponent and not opponents.is_empty():
		var opponent := body as RaceOpponent
		if opponent.finish_order > 0 or (course.garden and opponent.passed_splits != Course.Garden.SPLITS.size()):
			return
		race_finishers += 1
		opponent.finish_time = stage_time
		opponent.finish_order = race_finishers
		opponent.set_deferred("freeze", true)
		opponent.set_deferred("collision_layer", 0)


func finish_stage() -> void:
	touch.prepare(false)
	ball.freeze = true
	if not racing:
		for opponent in opponents:
			opponent.freeze = true
	if is_adventure():
		var qualified: bool = player_place == 1 if adventure_is_race() else stage_time <= ADVENTURE_LIMITS[stage]
		if not qualified:
			adventure_failed = true
			var result := "本关第 %d 名" % player_place if adventure_is_race() else "本关用时 " + time_text(stage_time)
			show_story_result("再试一次", result + "\n" + adventure_target())
			add_choice("重跑本关  ·  R", retry_adventure_stage)
			add_choice("单图计时  ·  T", open_trial_picker)
			return
	splits.append(stage_time)
	if is_adventure():
		play_sound(&"victory")
		record_adventure_achievements()
	print("GLASSLINE clear stage=%d seed=%d time=%.2f total=%.2f" % [stage + 1, run_seed, stage_time, completed_time()])
	if racing:
		finish_race()
	elif solo_trial:
		finish_trial()
	elif stage == FINAL_STAGE:
		DirAccess.remove_absolute(ADVENTURE_SAVE)
		show_homecoming()
	else:
		upgrade_pending = true
		reward_remaining = 2 if branch_cleared else 1
		reward_strength = 1
		save_adventure()
		show_upgrade_picker()


func show_upgrade_picker() -> void:
	show_story_result(Course.TITLES[stage] + " · 过关", ADVENTURE_TRANSITIONS[stage], true)
	if last_upgrade >= 0:
		var feedback := label(choices, "已强化 · %s %d 级" % [UPGRADES[last_upgrade], upgrades[last_upgrade]],
			32 if get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x else 22, Color("#ffdb83"))
		feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if reward_remaining > 0:
		var portrait := get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
		label(choices, "还可强化 %d 次" % reward_remaining, 36 if portrait else 23, Color("#e3effa"))
		var options := HBoxContainer.new()
		options.add_theme_constant_override("separation", 8)
		choices.add_child(options)
		for index in UPGRADES.size():
			var button := add_choice("%s\n%s" % [UPGRADES[index], PERKS[index]], pick_upgrade.bind(index), options)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	show_achievement_notice()
	add_choice("进入下一关 · " + Course.TITLES[stage + 1], advance_adventure).disabled = reward_remaining > 0
	add_choice("主菜单", show_main_menu)


func adventure_grade_index(course_index: int, elapsed: float, collisions := 0) -> int:
	var target: float = ADVENTURE_RACE_GRADE_TARGETS.get(course_index, ADVENTURE_LIMITS[course_index])
	if elapsed <= target * 0.70 and collisions <= 5:
		return 0
	if elapsed <= target * 0.85:
		return 1
	if elapsed <= target * 0.96:
		return 2
	return 3


func show_story_result(heading: String, detail: String, cleared := false, illustration := "") -> void:
	show_panel(heading, detail)
	story_result_open = true
	race_result_backdrop.color = Course.HORIZON[stage].darkened(0.82)
	var filename: String = ADVENTURE_RESULT_ART[stage] if illustration.is_empty() else illustration
	if not filename.is_empty():
		race_result_art.texture = load("res://art/adventure-results/" + filename) as Texture2D
	race_result_ambient.texture = race_result_art.texture
	race_result_backdrop.show()
	result_panel.add_theme_stylebox_override("panel", panel_style(Color("#17263af5"), 20, 18))
	var title_label: Label = choices.get_child(0)
	title_label.add_theme_color_override("font_color", Color("#ffe1a2"))
	title_label.add_theme_color_override("font_outline_color", Color("#47334c"))
	title_label.add_theme_constant_override("outline_size", 4)
	var story_copy: Label = choices.get_child(1)
	story_copy.add_theme_color_override("font_color", Color("#f8f1ec"))
	story_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var summary_row := HBoxContainer.new()
	summary_row.add_theme_constant_override("separation", 16)
	choices.add_child(summary_row)
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_stretch_ratio = 2.0
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	summary_row.add_child(grid)
	var summary := ["本关用时  " + time_text(stage_time), "跳跃次数  %d" % stage_actions.x,
		"碰撞次数  %d" % stage_actions.y, "刹车次数  %d" % stage_actions.z]
	for item in summary:
		label(grid, item, 25, Color("#e3effa")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if cleared:
		var grade := adventure_grade_index(stage, stage_time, stage_actions.y)
		var color: Color = ADVENTURE_GRADE_COLORS[grade]
		var badge := PanelContainer.new()
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var trim := panel_style(color, 18, 0)
		trim.content_margin_left = 12
		trim.content_margin_right = 12
		trim.set_border_width_all(2)
		trim.border_color = color.lightened(0.6)
		badge.add_theme_stylebox_override("panel", trim)
		summary_row.add_child(badge)
		var rating := HBoxContainer.new()
		rating.alignment = BoxContainer.ALIGNMENT_CENTER
		rating.add_theme_constant_override("separation", 12)
		badge.add_child(rating)
		var caption := label(rating, "过关评价", 19, Color("#3c3352"))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var letter := label(rating, ADVENTURE_GRADES[grade], 65, Color("#20263e"))
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	refresh_story_layout.call_deferred()


func refresh_story_layout() -> void:
	if story_result_open:
		resize_story_result(get_viewport().get_visible_rect().size)


func resize_story_result(dimensions: Vector2) -> void:
	var portrait := dimensions.y > dimensions.x
	var title_label: Label = choices.get_child(0)
	title_label.add_theme_font_size_override("font_size", 76 if portrait else 46)
	choices.get_child(1).add_theme_font_size_override("font_size", 39 if portrait else 25)
	var summary_row: HBoxContainer = choices.get_child(2)
	for metric: Label in summary_row.get_child(0).get_children():
		metric.add_theme_font_size_override("font_size", 38 if portrait else 25)
	if summary_row.get_child_count() > 1:
		var badge: PanelContainer = summary_row.get_child(1)
		var rating: HBoxContainer = badge.get_child(0)
		rating.get_child(0).add_theme_font_size_override("font_size", 30 if portrait else 18)
		rating.get_child(1).add_theme_font_size_override("font_size", 108 if portrait else 72)
	result_panel.custom_minimum_size.x = dimensions.x * (0.90 if portrait else 0.53)
	var panel_height := result_panel.get_combined_minimum_size().y
	var art_height := minf(dimensions.x * 0.72, maxf(0.0, dimensions.y - panel_height - 26.0)) if portrait else 0.0
	race_result_ambient.visible = not portrait
	race_result_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if portrait else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	race_result_art.offset_left = 0.0 if portrait else dimensions.x * 0.56
	race_result_art.offset_right = 0.0 if portrait else -20.0
	race_result_art.offset_bottom = art_height - dimensions.y if portrait else 0.0
	overlay.offset_top = maxf(0.0, art_height - 9.0)
	overlay.offset_bottom = minf(0.0, art_height + panel_height + 10.0 - dimensions.y) if portrait else 0.0
	overlay.offset_right = 0.0 if portrait else -dimensions.x * 0.43


func show_homecoming() -> void:
	var ending := "在灯塔道别后，大家各自回家。\n羊羊把铃铛放在窗台，蜷进熟悉的软垫。\n往后的日子，晒晒太阳，等饭，听雨。"
	show_story_result("羊羊回家了", ending, true, "homecoming.webp")
	var viewport_size := get_viewport().get_visible_rect().size
	var detail_size := 32 if viewport_size.y > viewport_size.x else 22
	label(choices, "总用时  " + time_text(completed_time()), detail_size, Color("#e3effa"))
	var split_labels := PackedStringArray()
	for split in splits:
		split_labels.append(time_text(split))
	for offset in range(0, split_labels.size(), 4):
		label(choices, "分段用时  " + " / ".join(split_labels.slice(offset, offset + 4)), detail_size, Color("#e3effa"))
	show_achievement_notice()
	add_choice("新开一局  ·  N", new_run.bind(true))
	add_choice("再跑一次  ·  R", new_run.bind(false))


func pick_upgrade(index: int) -> void:
	if not is_adventure() or not upgrade_pending or reward_remaining <= 0 or race_picker or main_menu_open or stage >= FINAL_STAGE or index < 0 or index >= upgrades.size():
		return
	upgrades[index] += reward_strength
	last_upgrade = index
	reward_remaining -= 1
	save_adventure()
	show_upgrade_picker()
	play_sound(&"upgrade")


func advance_adventure() -> void:
	if not is_adventure() or not upgrade_pending or reward_remaining != 0 or not story_result_open:
		return
	stage += 1
	upgrade_pending = false
	reward_strength = 1
	save_adventure()
	load_stage()


func is_adventure() -> bool:
	return not racing and not solo_trial


func adventure_is_race() -> bool:
	return ADVENTURE_LIMITS[stage] == 0.0


func adventure_target() -> String:
	if stage == MARKET_STAGE:
		return "通关目标：获得第一名"
	if adventure_is_race():
		return "通关目标：抢在仔仔前完赛"
	return "通关目标：%s 内完赛" % time_text(ADVENTURE_LIMITS[stage])


func show_adventure_intro() -> void:
	adventure_intro = true
	active = false
	ball.freeze = true
	touch.prepare(false)
	show_panel(Course.TITLES[stage], ADVENTURE_STORIES[stage] + "\n\n" + adventure_target() + "\n" + Course.HINTS[stage])
	add_choice("出发  ·  回车", begin_adventure_stage)
	add_choice("主菜单", show_main_menu)


func begin_adventure_stage() -> void:
	if not adventure_intro:
		return
	stage_start_snacks = snack_count
	adventure_intro = false
	main_menu_open = false
	menu_art.hide()
	menu_title.hide()
	active = true
	overlay.hide()
	begin_countdown()
	save_adventure()


func begin_countdown() -> void:
	grid_time = START_COUNTDOWN
	ball.freeze = true
	touch.prepare(true)


func retry_adventure_stage() -> void:
	if adventure_failed:
		snack_count = stage_start_snacks
		load_stage()


func save_adventure() -> void:
	var save := ConfigFile.new()
	save.set_value("adventure", "seed", run_seed)
	save.set_value("adventure", "stage", stage)
	save.set_value("adventure", "splits", splits)
	save.set_value("adventure", "upgrades", upgrades)
	save.set_value("adventure", "snacks", snack_count)
	save.set_value("adventure", "pending", upgrade_pending)
	save.set_value("adventure", "reward_remaining", reward_remaining)
	save.set_value("adventure", "reward_strength", reward_strength)
	save.set_value("adventure", "stage_actions", stage_actions)
	save.set_value("adventure", "last_upgrade", last_upgrade)
	save.set_value("adventure", "s_mask", adventure_s_mask)
	if save.save(ADVENTURE_SAVE) != OK:
		push_warning("Could not save adventure progress")


func read_adventure() -> void:
	var save := ConfigFile.new()
	if save.load(ADVENTURE_SAVE) != OK:
		return
	var saved_stage: int = int(save.get_value("adventure", "stage", -1))
	var pending: bool = bool(save.get_value("adventure", "pending", false))
	var times: Variant = save.get_value("adventure", "splits", [])
	var perks: Variant = save.get_value("adventure", "upgrades", [])
	if saved_stage < 0 or saved_stage >= ADVENTURE_STORIES.size() or (pending and saved_stage == FINAL_STAGE):
		return
	if not times is Array or not perks is Array or times.size() != saved_stage + int(pending) or perks.size() != 3:
		return
	var perk_total := 0
	for value in perks:
		if not value is int or value < 0 or value > (saved_stage + int(pending)) * 4:
			return
		perk_total += value
	if perk_total < saved_stage or perk_total > (saved_stage + int(pending)) * 4:
		return
	for value in times:
		if not value is float or not is_finite(value) or value <= 0.0:
			return
	stage = saved_stage
	run_seed = int(save.get_value("adventure", "seed", GARDEN_TRIAL_SEED))
	upgrade_pending = pending
	reward_strength = clampi(int(save.get_value("adventure", "reward_strength", 1)), 1, 2) if pending else 1
	reward_remaining = clampi(int(save.get_value("adventure", "reward_remaining", 1)), 0, 2) if pending else 0
	var recorded: Variant = save.get_value("adventure", "stage_actions", Vector3i.ZERO)
	stage_actions = recorded if pending and recorded is Vector3i else Vector3i.ZERO
	last_upgrade = clampi(int(save.get_value("adventure", "last_upgrade", -1)), -1, UPGRADES.size() - 1) if pending else -1
	splits.assign(times)
	upgrades.assign(perks)
	snack_count = clampi(int(save.get_value("adventure", "snacks", 0)), 0, 10)
	adventure_s_mask = int(save.get_value("adventure", "s_mask", 0)) & ((1 << times.size()) - 1)
	var observed: Array[String] = []
	for index in times.size():
		observed.append(Achievements.STAGE_IDS[index])
	achievements.earn(observed)


func resume_adventure() -> void:
	racing = false
	solo_trial = false
	reset_run()
	read_adventure()
	load_stage()


func set_starting_grid() -> void:
	ball.collision_mask = 3
	ball.freeze = true
	race_racers.append(ball)
	if not racing:
		add_rival(Vector3(-1.52, RADIUS + 0.04, 0.0), RaceOpponent.Animal.DOG, RaceOpponent.RACER_NAME, Color("#ce793e"))
		if stage == MARKET_STAGE:
			var maple := add_rival(Vector3(1.52, RADIUS + 0.04, 0.0), RaceOpponent.Animal.CAT, "枫叶", Color("#edf1f7"))
			maple.preferred_side = 1.0
		return
	var names := ["团子", "豆豆", "桃桃", "栗子", "米粒", "棉花", "铃铃", "奶糖", "果果", "糯米"]
	names.shuffle()
	var colors := [Color("#ad8cf0"), Color("#69d0a1"), Color("#f488b5"), Color("#72b6fa"), Color("#6ad6de")]
	colors.shuffle()
	colors.push_front(Color("#edf1f7"))
	colors.push_front(Color("#ef965e"))
	var introductions := ["大姨家的浅褐色泰迪", "菜菜家的长毛高地猫", "喜欢蹦蹦跳的兔子", "过弯很稳的小熊",
		"爱找近路的狐狸", "跑一路吃一路的熊猫", "最爱钻小缝的小鼠"]
	var grid := [Vector2(-1.65, 0), Vector2(1.65, 0), Vector2(-2.6, 1.55),
		Vector2(-1.3, 1.55), Vector2(0, 1.55), Vector2(1.3, 1.55), Vector2(2.6, 1.55)]
	for i in grid.size():
		var slot: Vector2 = grid[i]
		var display_name: String = RaceOpponent.RACER_NAME if i == 0 else ("枫叶" if i == 1 else names[i - 2])
		var rival := add_rival(Vector3(slot.x, RADIUS + 0.04, slot.y), i, display_name, colors[i])
		rival.introduction = introductions[i]
		rival.preferred_side = -1.0 if slot.x <= 0 else 1.0
		rival.pace_offset = randf_range(-0.045, 0.045)


func add_rival(at: Vector3, animal: RaceOpponent.Animal, display_name: String, tint: Color) -> RaceOpponent:
	var opponent := RaceOpponent.new()
	opponent.setup(at, UI_FONT, animal, display_name, tint)
	opponent.freeze = true
	add_child(opponent)
	opponents.append(opponent)
	race_racers.append(opponent)
	return opponent


func race_place() -> int:
	if player_place > 0:
		return player_place
	var place := 1
	for opponent in opponents:
		if opponent.finish_order > 0 or opponent.passed_splits > sector_times.size() or (
			opponent.passed_splits == sector_times.size() and opponent.position.z < ball.position.z - 0.03):
			place += 1
	return place


func finish_race() -> void:
	var medals: Array[String] = []
	if player_place >= 1 and player_place <= 3:
		medals.append("podium")
	if player_place == 1:
		medals.append("gold")
	elif player_place == 2:
		medals.append("silver")
	achievement_notices.append_array(achievements.earn(medals))
	var projected: Dictionary[RaceOpponent, float] = {}
	for opponent in opponents:
		if opponent.finish_order == 0:
			projected[opponent] = opponent.projected_finish_time(course, stage_time, race_difficulty)
		opponent.freeze = true
	var sorted := opponents.duplicate()
	sorted.sort_custom(func(a: RaceOpponent, b: RaceOpponent) -> bool:
		if a.finish_order != b.finish_order:
			if a.finish_order == 0 or b.finish_order == 0:
				return a.finish_order > b.finish_order
			return a.finish_order < b.finish_order
		if a.finish_order == 0 and projected[a] != projected[b]:
			return projected[a] < projected[b]
		return a.get_index() < b.get_index())
	show_panel("第 %d 名    %s" % [player_place, time_text(stage_time)], Course.TITLES[stage] + " · 完赛榜")
	race_result_backdrop.color = Course.HORIZON[stage].darkened(0.82)
	race_result_art.texture = load("res://art/race-results/%02d.webp" % (stage + 1)) as Texture2D
	race_result_ambient.texture = race_result_art.texture
	race_result_backdrop.show()
	result_panel.add_theme_stylebox_override("panel", panel_style(Color("#101e30f5"), 20, 19))
	for heading: Label in choices.get_children():
		heading.add_theme_color_override("font_color", Color("#f2f5ff"))
	race_standings = VBoxContainer.new()
	race_standings.add_theme_constant_override("separation", 5)
	choices.add_child(race_standings)
	sorted.insert(player_place - 1, null)
	for i in sorted.size():
		var opponent: RaceOpponent = sorted[i]
		var is_player := opponent == null
		var racer_name := player_racer_name if is_player else opponent.racer_name
		var simulated := projected.has(opponent)
		var result_time := stage_time if is_player else projected.get(opponent, opponent.finish_time) as float
		var racer_color := player_marker_color if is_player else opponent.marker_color
		add_finish_entry(i + 1, racer_name, time_text(result_time), simulated, racer_color, is_player)
	show_achievement_notice()
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	choices.add_child(actions)
	add_choice("再跑一次  ·  R", start_race.bind(stage, race_difficulty), actions).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_choice("选择比赛  ·  C", open_race_picker, actions).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resize_race_results(get_viewport().get_visible_rect().size)


func add_finish_entry(rank: int, racer_name: String, time_display: String, simulated: bool, racer_color: Color, is_player: bool) -> void:
	var card := PanelContainer.new()
	var tint := Color("#23354d") if rank % 2 else Color("#1c2d44")
	var award_colors := [Color("#ffcf69"), Color("#ccddf5"), Color("#efae82")]
	var rank_color: Color = award_colors[rank - 1] if rank <= 3 else Color("#c4d2e4")
	var style := panel_style(Color("#45365e") if is_player else tint, 10, 0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	if is_player:
		style.set_border_width_all(2)
		style.border_color = Color("#ba93ee")
	card.add_theme_stylebox_override("panel", style)
	race_standings.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 13)
	card.add_child(row)
	var place := label(row, str(rank), 28, rank_color)
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var badge := Control.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rank <= 3:
		badge.draw.connect(draw_finish_badge.bind(badge, rank))
	row.add_child(badge)
	var swatch := Panel.new()
	swatch.add_theme_stylebox_override("panel", panel_style(racer_color, 12, 0))
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	label(row, racer_name + " · 你" if is_player else racer_name, 28, Color("#ffffff")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(row, time_display, 28, Color("#ffffff")).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label(row, "模拟" if simulated else "", 18, Color("#bdcde1")).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func resize_race_results(dimensions: Vector2) -> void:
	var portrait := dimensions.y > dimensions.x
	var tall := portrait and dimensions.y >= 1600.0
	var art_height := minf(dimensions.x * 0.62, maxf(0.0, dimensions.y - (1180.0 if tall else 925.0))) if portrait else 0.0
	race_result_ambient.visible = not portrait
	race_result_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	race_result_art.offset_left = 0.0 if portrait else dimensions.x * 0.57 + 9.0
	race_result_art.offset_right = 0.0 if portrait else -24.0
	race_result_art.offset_bottom = art_height - dimensions.y if portrait else 0.0
	overlay.offset_top = art_height
	overlay.offset_right = 0.0 if portrait else -dimensions.x * 0.43
	result_panel.custom_minimum_size.x = dimensions.x * (0.93 if portrait else 0.52)
	choices.get_child(0).add_theme_font_size_override("font_size", 59 if tall else 37)
	choices.get_child(1).add_theme_font_size_override("font_size", 39 if tall else 24)
	var font_size := 53 if tall else (43 if portrait else 30)
	for card: PanelContainer in race_standings.get_children():
		card.custom_minimum_size.y = 100 if tall else (73 if portrait else 48)
		var row: HBoxContainer = card.get_child(0)
		row.get_child(0).custom_minimum_size.x = 72 if portrait else 47
		row.get_child(1).custom_minimum_size = Vector2.ONE * (74 if tall else (58 if portrait else 38))
		row.get_child(2).custom_minimum_size = Vector2.ONE * (25 if portrait else 16)
		row.get_child(4).custom_minimum_size.x = 170 if portrait else 105
		row.get_child(5).custom_minimum_size.x = 134 if portrait else 70
		for column in [0, 3, 4, 5]:
			var text: Label = row.get_child(column)
			text.add_theme_font_size_override("font_size", roundi(font_size * 0.68) if column == 5 else font_size)
	var actions: HBoxContainer = choices.get_child(-1)
	for button: Button in actions.get_children():
		button.custom_minimum_size.y = 104 if tall else (74 if portrait else 55)
		button.add_theme_font_size_override("font_size", 38 if tall else (30 if portrait else 24))


func draw_finish_badge(badge: Control, rank: int) -> void:
	var center := badge.size * 0.5
	var unit := badge.size.y * 0.5
	if rank == 1:
		var crown := PackedVector2Array([Vector2(-0.88, -0.36), Vector2(-0.41, -0.10), Vector2(0, -0.73),
			Vector2(0.41, -0.10), Vector2(0.88, -0.36), Vector2(0.66, 0.56), Vector2(-0.66, 0.56)])
		for i in crown.size():
			crown[i] = center + crown[i] * unit
		badge.draw_colored_polygon(crown, Color("#bc761c"))
		var inner := PackedVector2Array()
		for point in crown:
			inner.append(center + (point - center) * 0.79)
		badge.draw_colored_polygon(inner, Color("#ffce54"))
		badge.draw_circle(center + Vector2(0, 0.21) * unit, unit * 0.13, Color("#a54e57"), true, -1.0, true)
		return
	badge.draw_colored_polygon(PackedVector2Array([center + Vector2(-0.55, -0.89) * unit,
		center + Vector2(0.55, -0.89) * unit, center + Vector2(0.15, 0.19) * unit,
		center + Vector2(-0.15, 0.19) * unit]), Color("#765a98"))
	var medal := center + Vector2(0, 0.25) * unit
	badge.draw_circle(medal, unit * 0.62, Color("#607793") if rank == 2 else Color("#974c32"), true, -1.0, true)
	badge.draw_circle(medal, unit * 0.48, Color("#c5d6e7") if rank == 2 else Color("#dc9a6b"), true, -1.0, true)
	var font_size := roundi(unit * 0.84)
	var numeral := str(rank)
	var width := INTERFACE_FONT.get_string_size(numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	badge.draw_string(INTERFACE_FONT, medal + Vector2(-width * 0.5, unit * 0.30), numeral,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#41364a"))


func show_course_picker(mode: String, description: String, select_course: Callable) -> void:
	main_menu_open = false
	race_lineup_open = false
	menu_art.hide()
	menu_title.hide()
	race_picker = true
	active = false
	touch.prepare(false)
	for racer in race_racers:
		racer.freeze = true
	ball.freeze = true
	show_panel(mode, description)
	var map_grid := GridContainer.new()
	map_grid.columns = 2
	map_grid.add_theme_constant_override("h_separation", 10)
	map_grid.add_theme_constant_override("v_separation", 10)
	choices.add_child(map_grid)
	for index in range(Course.TITLES.size()):
		add_choice(Course.TITLES[index], select_course.bind(index), map_grid)
	add_choice("返回闯关", resume_adventure)


func open_race_picker() -> void:
	show_course_picker("动物竞速", "和仔仔、枫叶及其他小动物同场竞速。", open_race_difficulty)


func open_race_difficulty(course_index: int) -> void:
	show_panel(Course.TITLES[course_index], Course.HINTS[course_index])
	add_choice("轻松", start_race.bind(course_index, 0))
	add_choice("挑战", start_race.bind(course_index, 1))
	add_choice("选择比赛  ·  C", open_race_picker)
	add_choice("返回闯关", resume_adventure)


func open_trial_picker() -> void:
	show_course_picker("单图计时", "", start_trial)


func show_race_lineup() -> void:
	race_lineup_open = true
	active = false
	touch.prepare(false)
	show_panel(Course.TITLES[stage], "选择你的角色")
	var lineup := GridContainer.new()
	lineup.columns = 2
	lineup.add_theme_constant_override("h_separation", 24)
	lineup.add_theme_constant_override("v_separation", 10)
	choices.add_child(lineup)
	var roles := ButtonGroup.new()
	var portraits := load("res://art/racer-portraits.webp") as Texture2D
	add_lineup_entry(lineup, roles, -1, "羊羊", "我们家的小公主", YANGYANG_COLOR, portraits)
	for i in opponents.size():
		var opponent := opponents[i]
		add_lineup_entry(lineup, roles, i, opponent.racer_name, opponent.introduction, opponent.marker_color, portraits)
	add_choice("出发  ·  回车", begin_lineup_race)
	add_choice("返回选关", open_race_picker)


func add_lineup_entry(lineup: GridContainer, roles: ButtonGroup, slot: int, racer_name: String, introduction: String, color: Color, portraits: Texture2D) -> void:
	var dimensions := get_viewport().get_visible_rect().size
	var portrait := dimensions.y > dimensions.x
	var entry := VBoxContainer.new()
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.add_theme_constant_override("separation", 2)
	lineup.add_child(entry)
	var heading := HBoxContainer.new()
	entry.add_child(heading)
	var swatch := ColorRect.new()
	swatch.color = color
	swatch.custom_minimum_size = Vector2.ONE * (22 if portrait else 14)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := PanelContainer.new()
	border.add_theme_stylebox_override("panel", panel_style(Color("#293a53"), 4, 2))
	border.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(border)
	border.add_child(swatch)
	var button := Button.new()
	button.text = racer_name
	button.add_theme_font_override("font", MENU_FONT)
	# Portrait centers in the shared garden illustration, measured on a 640 × 360 preview.
	var centers := [Vector2(513, 139), Vector2(558, 94), Vector2(413, 103), Vector2(225, 140),
		Vector2(293, 74), Vector2(73, 130), Vector2(151, 94), Vector2(290, 165)]
	var portrait_size := 51.0 if slot == 6 else 69.0
	var region := Rect2(centers[slot + 1] - Vector2.ONE * portrait_size * 0.5, Vector2.ONE * portrait_size)
	var scale_to_atlas := portraits.get_size() / Vector2(640, 360)
	var avatar := AtlasTexture.new()
	avatar.atlas = portraits
	avatar.region = Rect2(region.position * scale_to_atlas, region.size * scale_to_atlas)
	avatar.filter_clip = true
	button.icon = avatar
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 64 if portrait else 42)
	button.toggle_mode = true
	button.button_group = roles
	button.button_pressed = selected_race_slot == slot
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 76 if portrait else 50
	button.add_theme_font_size_override("font_size", 31 if portrait else 20)
	button.add_theme_stylebox_override("normal", panel_style(Color("#40566e"), 8, 4))
	var selected_style := panel_style(Color("#5c3976"), 8, 4)
	button.add_theme_stylebox_override("pressed", selected_style)
	button.add_theme_stylebox_override("hover_pressed", selected_style)
	button.pressed.connect(func(): selected_race_slot = slot)
	heading.add_child(button)
	label(entry, introduction, 26 if portrait else 16)


func begin_lineup_race() -> void:
	if not race_lineup_open:
		return
	if selected_race_slot >= 0:
		achievement_notices = achievements.earn(["swap"])
		var replacement := opponents[selected_race_slot]
		player_racer_name = replacement.racer_name
		player_marker_color = replacement.marker_color
		var selected_visual := replacement.visual
		cat_visual.reparent(replacement, false)
		replacement.visual = cat_visual
		selected_visual.reparent(ball, false)
		cat_visual = selected_visual
		player_visual_rest_scale = selected_visual.scale.x
		replacement.set_racer_identity("羊羊", YANGYANG_COLOR)
	race_lineup_open = false
	active = true
	overlay.hide()
	begin_countdown()


func start_race(course_index: int, difficulty: int) -> void:
	reset_run()
	sector_times.clear()
	solo_trial = false
	racing = true
	stage = course_index
	race_difficulty = difficulty
	load_stage()


func finish_trial() -> void:
	if best_trial == 0.0 or stage_time < best_trial:
		best_trial = stage_time
		var record := ConfigFile.new()
		record.load(GARDEN_RECORD)
		record.set_value(trial_record_key(), "best", best_trial)
		if record.save(GARDEN_RECORD) != OK:
			push_warning("Could not save time trial record")
	var boundaries := sector_times.duplicate()
	boundaries.append(stage_time)
	var segments := PackedStringArray()
	for i in range(boundaries.size()):
		segments.append(time_text(boundaries[i] - (boundaries[i - 1] if i > 0 else 0.0)))
	show_panel("用时 " + time_text(stage_time), "分段  " + " / ".join(segments))
	add_choice("再跑一次  ·  R", start_trial.bind(stage))
	add_choice("单图计时  ·  T", open_trial_picker)
	add_choice("返回闯关", resume_adventure)


func trial_record_key() -> String:
	return "garden" if stage == 0 else "course_%d" % stage


func start_trial(course_index := 0) -> void:
	reset_run()
	racing = false
	solo_trial = true
	stage = course_index
	best_trial = 0.0
	var record := ConfigFile.new()
	if record.load(GARDEN_RECORD) == OK:
		best_trial = maxf(0.0, float(record.get_value(trial_record_key(), "best", 0.0)))
	load_stage()


func reset_run() -> void:
	adventure_s_mask = 0
	achievement_notices.clear()
	stage = 0
	recoveries = 0
	splits.clear()
	upgrades = [0, 0, 0]
	snack_count = 0
	upgrade_pending = false
	reward_strength = 1
	reward_remaining = 0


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
	solo_trial = false
	racing = false
	reset_run()
	save_adventure()
	load_stage()


func show_main_menu() -> void:
	race_lineup_open = false
	main_menu_open = true
	game_paused = false
	paused_velocities.clear()
	active = false
	touch.prepare(false)
	ball.freeze = true
	for opponent in opponents:
		opponent.freeze = true
	show_panel("", "")
	menu_art.show()
	menu_title.show()
	menu_version.show()
	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 12)
	actions.add_theme_constant_override("v_separation", 10)
	choices.add_child(actions)
	add_choice("继续探险  ·  回车", resume_adventure, actions)
	add_choice("新开探险  ·  N", new_run.bind(true), actions)
	add_choice("动物竞速  ·  C", open_race_picker, actions)
	add_choice("单图计时  ·  T", open_trial_picker, actions)
	add_choice("设置", show_audio_settings.bind(false), actions)
	add_choice("成就与图鉴", show_collection.bind(false), actions)


func record_adventure_achievements() -> void:
	var earned: Array[String] = [Achievements.STAGE_IDS[stage]]
	if adventure_grade_index(stage, stage_time, stage_actions.y) == 0:
		adventure_s_mask |= 1 << stage
		earned.append("first_s")
	if stage == FINAL_STAGE:
		earned.append("adventure")
		if adventure_s_mask == (1 << (FINAL_STAGE + 1)) - 1:
			earned.append("all_s")
	achievement_notices = achievements.earn(earned)


func show_achievement_notice() -> void:
	if achievement_notices.is_empty():
		return
	var portrait := get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
	var notice := label(choices, "成就解锁 · " + "、".join(achievement_notices), 28 if portrait else 18, Color("#ffe19a"))
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func show_collection(gallery: bool) -> void:
	main_menu_open = false
	menu_art.hide()
	menu_title.hide()
	if gallery:
		show_album()
		return
	show_illustrated_page("成就")
	var portrait := get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
	var scroll := CollectionScroll.new()
	scroll.name = "CollectionScroll"
	resize_collection_scroll(scroll, get_viewport().get_visible_rect().size)
	scroll.scroll_deadzone = 8
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	choices.add_child(scroll)
	var list := VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for id in Achievements.ENTRIES:
		var entry: Array = Achievements.ENTRIES[id]
		var unlocked: bool = achievements.has(id)
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_stylebox_override("panel", panel_style(Color("#e9dfd4"), 9, 8))
		list.add_child(row)
		var copy := VBoxContainer.new()
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(copy)
		var heading := HBoxContainer.new()
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.add_child(heading)
		var achievement_name := label(heading, entry[0], 46 if portrait else 30)
		achievement_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		achievement_name.add_theme_font_override("font", MENU_FONT)
		var status := label(heading, "已解锁" if unlocked else "未解锁", 35 if portrait else 23,
			Color("#18583d") if unlocked else Color("#683947"))
		status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var condition := label(copy, entry[1], 35 if portrait else 23, Color("#564962"))
		condition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tabs := HBoxContainer.new()
	choices.add_child(tabs)
	add_choice("图鉴", show_collection.bind(true), tabs).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_choice("主菜单", show_main_menu, tabs).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func resize_collection_scroll(scroll: ScrollContainer, dimensions: Vector2) -> void:
	var portrait := dimensions.y > dimensions.x
	var height := minf(1650, dimensions.y * 0.69) if portrait else minf(475, dimensions.y * 0.68)
	scroll.custom_minimum_size = Vector2(minf(dimensions.x * 0.88, 1080 if portrait else 820), height)


func show_illustrated_page(heading: String, artwork := "collection-backdrop.webp") -> void:
	show_panel("", "")
	page_art.texture = load("res://art/" + artwork) as Texture2D
	page_art.show()
	result_panel.add_theme_stylebox_override("panel", panel_style(Color.TRANSPARENT, 0, 20))
	if not heading.is_empty():
		var portrait := get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
		label(choices, heading, 37 if portrait else 24).add_theme_font_override("font", MENU_FONT)


func show_album() -> void:
	show_illustrated_page("")
	var scroll := CollectionScroll.new()
	scroll.name = "AlbumOverview"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.track_taps = true
	choices.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "Photos"
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for index in Achievements.GALLERY.size():
		var entry: Array = Achievements.GALLERY[index]
		var tile := Button.new()
		tile.clip_contents = true
		tile.tooltip_text = entry[0]
		tile.add_theme_stylebox_override("normal", panel_style(Color("#e9dfd4"), 10, 0))
		tile.pressed.connect(open_album_detail.bind(index), CONNECT_DEFERRED)
		grid.add_child(tile)
		if not entry[1].is_empty() and achievements.has(entry[1]):
			var thumbnail := TextureRect.new()
			thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
			thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			thumbnail.texture = load(entry[2]) as Texture2D
			tile.add_child(thumbnail)
			thumbnail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			var status := label(tile, "待补充" if entry[1].is_empty() else "未解锁", 28, Color("#683947"))
			status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.tapped.connect(func(point: Vector2):
		for tile: Button in grid.get_children():
			if tile.get_global_rect().has_point(point):
				tile.pressed.emit()
				return)
	resize_album_overview(scroll, get_viewport().get_visible_rect().size)
	scroll.set_deferred("scroll_vertical", album_scroll_position)
	var tabs := HBoxContainer.new()
	choices.add_child(tabs)
	add_choice("成就", show_collection.bind(false), tabs).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_choice("主菜单", show_main_menu, tabs).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func resize_album_overview(scroll: ScrollContainer, dimensions: Vector2) -> void:
	var portrait := dimensions.y > dimensions.x
	var width := minf(dimensions.x * 0.89, 1120 if portrait else 960)
	var height := minf(dimensions.y * 0.72, 1750 if portrait else 530)
	scroll.custom_minimum_size = Vector2(width, height)
	var grid := scroll.get_node("Photos") as GridContainer
	grid.columns = 3 if portrait else 5
	var edge := floorf((width - 24.0 - 8.0 * (grid.columns - 1)) / grid.columns)
	for tile: Button in grid.get_children():
		tile.custom_minimum_size = Vector2(edge, edge)


func open_album_detail(index: int) -> void:
	var overview := choices.get_node_or_null("AlbumOverview") as ScrollContainer
	if overview == null:
		return
	album_scroll_position = overview.scroll_vertical
	album_page = index
	show_illustrated_page("")
	var dimensions := get_viewport().get_visible_rect().size
	var portrait := dimensions.y > dimensions.x
	album_title = label(choices, "", 43 if portrait else 27)
	album_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	album_title.add_theme_font_override("font", MENU_FONT)

	album_frame = PanelContainer.new()
	album_frame.add_theme_stylebox_override("panel", panel_style(Color("#e9dfd4"), 16, 12))
	album_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choices.add_child(album_frame)
	album_photo = TextureRect.new()
	album_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	album_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	album_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	album_frame.add_child(album_photo)
	album_status = label(album_frame, "", 36 if portrait else 23, Color("#683947"))
	album_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	album_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	album_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resize_album(dimensions)

	var navigation := HBoxContainer.new()
	choices.add_child(navigation)
	var previous := add_choice("<", turn_album_page.bind(-1), navigation)
	previous.tooltip_text = "前一图"
	album_counter = label(navigation, "", 32 if portrait else 20)
	album_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	album_counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	album_counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var next := add_choice(">", turn_album_page.bind(1), navigation)
	next.tooltip_text = "后一图"
	add_choice("返回图鉴", show_album)
	turn_album_page(0)


func resize_album(dimensions: Vector2) -> void:
	var portrait := dimensions.y > dimensions.x
	album_frame.custom_minimum_size = Vector2(
		minf(dimensions.x * 0.84, 1040 if portrait else 760),
		minf(dimensions.y * (0.53 if portrait else 0.46), 1250 if portrait else 400))


func turn_album_page(offset: int) -> void:
	album_page = posmod(album_page + offset, Achievements.GALLERY.size())
	var entry: Array = Achievements.GALLERY[album_page]
	var id: String = entry[1]
	var unlocked := not id.is_empty() and achievements.has(id)
	album_title.text = "" if id.is_empty() else entry[0]
	album_counter.text = "%d / %d" % [album_page + 1, Achievements.GALLERY.size()]
	album_photo.texture = load(entry[2]) as Texture2D if unlocked else null
	album_status.visible = not unlocked
	if not unlocked:
		album_status.text = "待补充" if id.is_empty() else "未解锁\n" + Achievements.ENTRIES[id][1]


func _input(event: InputEvent) -> void:
	if not is_instance_valid(album_frame) or not album_frame.is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_ESCAPE]:
		if not event.echo:
			if event.physical_keycode == KEY_ESCAPE:
				show_album()
			else:
				turn_album_page(-1 if event.physical_keycode == KEY_LEFT else 1)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed and album_finger == -1 and album_frame.get_global_rect().has_point(event.position):
			album_finger = event.index
			album_touch_start = event.position
		elif not event.pressed and event.index == album_finger:
			album_finger = -1
			var movement: Vector2 = event.position - album_touch_start
			if not event.canceled and absf(movement.x) >= album_frame.size.x * 0.1 and absf(movement.x) > absf(movement.y):
				turn_album_page(1 if movement.x < 0 else -1)
			get_viewport().set_input_as_handled()


func version_caption() -> String:
	var version := "v" + str(ProjectSettings.get_setting("application/config/version"))
	if OS.has_feature("web"):
		var build: Variant = JavaScriptBridge.eval("document.querySelector('meta[name=game-build]')?.content || ''", true)
		if build is String and build.length() == 7 and build.is_valid_hex_number():
			version += " · " + build
	return version


func toggle_pause() -> void:
	if not active:
		show_main_menu()
		return
	if game_paused:
		game_paused = false
		for racer: RigidBody3D in paused_velocities:
			var velocities: Array = paused_velocities[racer]
			racer.freeze = false
			racer.linear_velocity = velocities[0]
			racer.angular_velocity = velocities[1]
		paused_velocities.clear()
		touch.prepare(true)
		overlay.hide()
		return
	game_paused = true
	var bodies: Array[RigidBody3D] = [ball]
	bodies.append_array(opponents)
	for racer in bodies:
		if not racer.freeze:
			paused_velocities[racer] = [racer.linear_velocity, racer.angular_velocity]
			racer.freeze = true
	touch.prepare(false)
	show_pause_menu()


func show_pause_menu() -> void:
	show_panel("已暂停 · " + Course.TITLES[stage], Course.HINTS[stage])
	add_choice("继续  ·  Esc", toggle_pause)
	add_choice("设置", show_audio_settings.bind(true))
	add_choice("主菜单", show_main_menu)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ESCAPE:
		if page_art.visible:
			if game_paused:
				show_pause_menu()
			else:
				show_main_menu()
		elif not main_menu_open:
			toggle_pause()
		return
	if game_paused:
		return
	match event.physical_keycode:
		KEY_F1:
			lab_visible = not lab_visible
			lab.visible = lab_visible
		KEY_ENTER, KEY_KP_ENTER:
			if main_menu_open:
				resume_adventure()
			elif race_lineup_open:
				begin_lineup_race()
			elif adventure_intro and not race_picker:
				begin_adventure_stage()
		KEY_R:
			if adventure_failed and not race_picker:
				retry_adventure_stage()
			elif overlay.visible and racing and not race_picker:
				start_race(stage, race_difficulty)
			elif overlay.visible and solo_trial and not race_picker:
				start_trial(stage)
			elif stage == FINAL_STAGE and overlay.visible and not race_picker:
				new_run(false)
		KEY_C:
			open_race_picker()
		KEY_T:
			open_trial_picker()
		KEY_N:
			new_run(true)
		KEY_1, KEY_2, KEY_3:
			if overlay.visible and upgrade_pending:
				pick_upgrade(event.physical_keycode - KEY_1)


func show_audio_settings(from_pause: bool) -> void:
	main_menu_open = false
	menu_art.hide()
	menu_title.hide()
	show_illustrated_page("设置", "settings-backdrop.webp")
	var portrait := get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
	label(choices, "画质", 33 if portrait else 23)
	var quality_options := HBoxContainer.new()
	choices.add_child(quality_options)
	var group := ButtonGroup.new()
	var selected_style := panel_style(Color("#236651"), 13, 8)
	var captions := {
		GraphicsQuality.AUTO: "自动",
		GraphicsQuality.ECONOMY: "省电",
		GraphicsQuality.BALANCED: "标准",
		GraphicsQuality.SMOOTH: "流畅",
	}
	for mode: GraphicsQuality in captions:
		var option := add_choice(captions[mode], select_graphics_quality.bind(mode), quality_options)
		option.toggle_mode = true
		option.button_group = group
		option.set_pressed_no_signal(quality_preference == mode)
		option.add_theme_stylebox_override("pressed", selected_style)
		option.add_theme_stylebox_override("hover_pressed", selected_style)
	add_choice("音乐：%s" % ("开" if music_enabled else "关"), toggle_audio.bind(true, from_pause))
	add_choice("音效：%s" % ("开" if effects_enabled else "关"), toggle_audio.bind(false, from_pause))
	add_choice("返回", show_pause_menu if from_pause else show_main_menu)


func toggle_audio(music: bool, from_pause: bool) -> void:
	if music:
		music_enabled = not music_enabled
	else:
		effects_enabled = not effects_enabled
		if not effects_enabled:
			for player in sound_players.values():
				player.stop()
	save_settings()
	show_audio_settings(from_pause)


func save_settings() -> void:
	var display := ConfigFile.new()
	display.set_value("display", "quality", quality_preference)
	display.set_value("audio", "music", music_enabled)
	display.set_value("audio", "effects", effects_enabled)
	display.save(DISPLAY_SETTINGS)


func select_graphics_quality(mode: GraphicsQuality) -> void:
	quality_preference = mode
	save_settings()
	update_render_budget()


func update_render_budget() -> void:
	var mode := quality_preference
	if mode == GraphicsQuality.AUTO:
		mode = GraphicsQuality.ECONOMY if touch.touch_device else GraphicsQuality.SMOOTH
	var caps := [60, 30, 45]
	var scales := [1.0, 0.70, 0.85]
	var frame_limit: int = caps[mode] if active and not game_paused else 15
	if Engine.max_fps != frame_limit:
		Engine.max_fps = frame_limit
	var viewport := get_viewport()
	var render_scale: float = scales[mode]
	if not is_equal_approx(viewport.scaling_3d_scale, render_scale):
		viewport.scaling_3d_scale = render_scale
	var shadows := mode != GraphicsQuality.ECONOMY
	if course.sun.shadow_enabled != shadows:
		course.sun.shadow_enabled = shadows


func create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ui_theme := Theme.new()
	ui_theme.default_font = INTERFACE_FONT
	hud.theme = ui_theme
	layer.add_child(hud)
	hud_card = PanelContainer.new()
	hud_card.position = Vector2(28, 26)
	hud_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_card.add_theme_stylebox_override("panel", panel_style(Color("#152a3ce8"), 22, 19))
	hud.add_child(hud_card)
	hud_top = VBoxContainer.new()
	hud_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_top.add_theme_constant_override("separation", 9)
	hud_card.add_child(hud_top)
	var course_heading := HBoxContainer.new()
	course_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	course_heading.add_theme_constant_override("separation", 18)
	hud_top.add_child(course_heading)
	title = hud_label(course_heading, "", Color("#e2eaf1"))
	course_hint_label = hud_label(course_heading, "", Color("#c4d5e2"))
	course_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	course_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	course_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var telemetry := HBoxContainer.new()
	telemetry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	telemetry.add_theme_constant_override("separation", 22)
	hud_top.add_child(telemetry)
	speed_value = telemetry_value(telemetry, "速度 · 公里/时", Color("#ffde99"), true)
	stats = telemetry_value(telemetry, "用时", Color("#ffffff"), true)
	snack_value = telemetry_value(telemetry, "零食", Color("#b8dfd0"), false)
	race_label = hud_label(hud_top, "", Color("#d8e5ed"))
	progress = ProgressBar.new()
	progress.max_value = 1.0
	progress.step = 0.0
	progress.show_percentage = false
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.add_theme_stylebox_override("background", panel_style(Color("#3b5367"), 10, 0))
	progress.add_theme_stylebox_override("fill", panel_style(Color("#786644"), 10, 0))
	progress.draw.connect(draw_progress_markers)
	hud_top.add_child(progress)
	branch_banner = hud_label(hud_top, "奖励路线已完成", Color("#31204b"))
	branch_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	branch_banner.add_theme_stylebox_override("normal", panel_style(Color("#e3bbff"), 8, 4))
	branch_banner.hide()
	bonus_label = hud_label(hud_top, "", Color("#f0dafa"))
	bonus_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab = hud_label(hud_top, "", Color("#a9edff"))
	lab.hide()
	pause_button = Button.new()
	pause_button.text = "暂停"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.add_theme_stylebox_override("normal", panel_style(Color("#152a3ce8"), 17, 12))
	pause_button.pressed.connect(toggle_pause)
	hud.add_child(pause_button)
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap = RaceMinimap.new()
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(minimap)
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.hide()
	var map_background := Panel.new()
	map_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_background.add_theme_stylebox_override("panel", panel_style(Color("#152a3cdd"), 18, 0))
	minimap.add_child(map_background)
	minimap.move_child(map_background, 0)
	map_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimap.markers.draw.connect(func(): minimap.draw_racers(ball, opponents, player_marker_color))
	footer = label(hud, "方向键 / WASD 移动    Shift 刹车    空格 跳跃    Esc 暂停", 17)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	footer.position += Vector2(34, -31)
	touch = TouchControls.new()
	hud.add_child(touch)
	start_prompt = CenterContainer.new()
	hud.add_child(start_prompt)
	start_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var start_card := PanelContainer.new()
	start_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_card.add_theme_stylebox_override("panel", panel_style(Color("#163149eb"), 24, 22))
	start_prompt.add_child(start_card)
	var start_copy := VBoxContainer.new()
	start_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_card.add_child(start_copy)
	start_number = label(start_copy, "3", 124, Color("#ffd18a"))
	start_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_number.add_theme_constant_override("outline_size", 0)
	start_hint = label(start_copy, "", 36, Color.WHITE)
	start_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_hint.add_theme_constant_override("outline_size", 0)
	start_prompt.hide()
	menu_art = TextureRect.new()
	hud.add_child(menu_art)
	menu_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_art.modulate = Color("#b7b2bc")
	menu_art.texture = MENU_LANDSCAPE
	menu_art.hide()
	menu_title = MenuLogo.new()
	hud.add_child(menu_title)
	menu_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	menu_title.hide()
	menu_version = label(hud, version_caption(), 19, Color("#fff1d3"))
	menu_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu_version.add_theme_color_override("font_outline_color", Color("#292034"))
	menu_version.add_theme_constant_override("outline_size", 5)
	menu_version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	menu_version.offset_left = -380
	menu_version.offset_right = -26
	menu_version.offset_top = -64
	menu_version.offset_bottom = -17
	menu_version.hide()
	race_result_backdrop = ColorRect.new()
	race_result_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(race_result_backdrop)
	race_result_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	race_result_backdrop.hide()
	race_result_ambient = TextureRect.new()
	race_result_ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race_result_ambient.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	race_result_ambient.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	race_result_ambient.modulate.a = 0.23
	race_result_backdrop.add_child(race_result_ambient)
	race_result_ambient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	race_result_art = TextureRect.new()
	race_result_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	race_result_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	race_result_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	race_result_backdrop.add_child(race_result_art)
	race_result_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_art = TextureRect.new()
	page_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	page_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hud.add_child(page_art)
	page_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_art.hide()
	overlay = CenterContainer.new()
	hud.add_child(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


func hud_label(parent: Control, value: String, ink: Color) -> Label:
	var item := label(parent, value, 20, ink)
	item.add_theme_constant_override("outline_size", 0)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item


func telemetry_value(parent: HBoxContainer, caption: String, ink: Color, featured: bool) -> Label:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 1)
	parent.add_child(stack)
	var heading := hud_label(stack, caption, Color("#b7c7d3"))
	heading.set_meta("telemetry_caption", true)
	var value := hud_label(stack, "0", ink)
	if featured:
		value.add_theme_font_override("font", UI_FONT)
	return value


func resize_hud() -> void:
	var dimensions := get_viewport().get_visible_rect().size
	var portrait := dimensions.y > dimensions.x
	menu_art.texture = MENU_PORTRAIT if portrait else MENU_LANDSCAPE
	menu_version.add_theme_font_size_override("font_size", 31 if portrait else 19)
	overlay.offset_top = dimensions.y * 0.52 if main_menu_open else 0.0
	menu_title.offset_top = dimensions.y * (0.47 if portrait else 0.425)
	menu_title.offset_bottom = dimensions.y * (0.68 if portrait else 0.62)
	menu_title.offset_left = dimensions.x * (0.08 if portrait else 0.20)
	menu_title.offset_right = -menu_title.offset_left
	start_number.add_theme_font_size_override("font_size", 142 if portrait else 110)
	start_hint.add_theme_font_size_override("font_size", 46 if portrait else 32)
	hud_card.custom_minimum_size.x = 790 if portrait else 430
	title.add_theme_font_size_override("font_size", 35 if portrait else 21)
	course_hint_label.add_theme_font_size_override("font_size", 27 if portrait else 17)
	stats.add_theme_font_size_override("font_size", 59 if portrait else 34)
	speed_value.add_theme_font_size_override("font_size", 66 if portrait else 38)
	snack_value.add_theme_font_size_override("font_size", 33 if portrait else 21)
	race_label.add_theme_font_size_override("font_size", 31 if portrait else 20)
	progress.custom_minimum_size.y = 30 if portrait else 20
	branch_banner.add_theme_font_size_override("font_size", 29 if portrait else 18)
	bonus_label.add_theme_font_size_override("font_size", 27 if portrait else 17)
	for text: Label in hud_top.find_children("*", "Label", true, false):
		if text.has_meta("telemetry_caption"):
			text.add_theme_font_size_override("font_size", 30 if portrait else 16)
	pause_button.offset_left = -171 if portrait else -130
	pause_button.offset_right = -28
	pause_button.offset_top = 26
	pause_button.offset_bottom = 130 if portrait else 80
	pause_button.add_theme_font_size_override("font_size", 34 if portrait else 21)
	minimap.offset_left = -343 if portrait else -218
	minimap.offset_right = -28
	minimap.offset_top = 151 if portrait else 97
	minimap.offset_bottom = 548 if portrait else 351
	var collection_scroll := choices.get_node_or_null("CollectionScroll") as ScrollContainer
	if collection_scroll != null:
		resize_collection_scroll(collection_scroll, dimensions)
	var overview := choices.get_node_or_null("AlbumOverview") as ScrollContainer
	if overview != null:
		resize_album_overview(overview, dimensions)
	if is_instance_valid(album_frame):
		resize_album(dimensions)
	if is_instance_valid(race_standings):
		resize_race_results(dimensions)
	elif story_result_open:
		resize_story_result(dimensions)
	else:
		result_panel.custom_minimum_size.x = 880 if portrait else 470


func label(parent: Control, value: String, size: int, color := Color("#41364a")) -> Label:
	var item := Label.new()
	item.text = value
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_outline_color", Color("#fff7ed"))
	item.add_theme_constant_override("outline_size", 0)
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
	page_art.hide()
	album_frame = null
	album_finger = -1
	menu_version.visible = main_menu_open
	story_result_open = false
	race_standings = null
	race_result_backdrop.hide()
	race_result_art.texture = null
	race_result_ambient.texture = null
	overlay.offset_right = 0.0
	overlay.offset_bottom = 0.0
	var portrait := get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
	result_panel.custom_minimum_size.x = 880 if portrait else 470
	result_panel.add_theme_stylebox_override("panel", panel_style(Color.TRANSPARENT if main_menu_open else Color("#f6eee5"), 16, 27))
	overlay.offset_top = get_viewport().get_visible_rect().size.y * 0.52 if main_menu_open else 0.0
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	if not heading.is_empty():
		var heading_label := label(choices, heading, 52 if portrait else 31, course.accent.darkened(0.51))
		heading_label.add_theme_font_override("font", MENU_FONT)
	if not detail.is_empty():
		label(choices, detail, 34 if portrait else 22)
	overlay.show()


func add_choice(text: String, callback: Callable, container: Container = null) -> Button:
	var button := Button.new()
	button.set_meta("desktop_caption", text)
	button.text = text.get_slice("  ·  ", 0) if touch.touch_device else text
	var dimensions := get_viewport().get_visible_rect().size
	var portrait := dimensions.y > dimensions.x
	button.custom_minimum_size.y = (130 if portrait else 66) if main_menu_open else (144 if portrait else 76)
	button.add_theme_font_size_override("font_size", 40 if portrait else 25)
	button.add_theme_font_override("font", MENU_FONT)
	button.add_theme_stylebox_override("normal", panel_style(Color("#53394e") if main_menu_open else Color("#263d56"), 13, 8))
	button.add_theme_stylebox_override("hover", panel_style(Color("#39536d"), 7, 6))
	button.add_theme_stylebox_override("pressed", panel_style(Color("#477089"), 7, 6))
	button.pressed.connect(callback)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var parent := container if container != null else choices
	parent.add_child(button)
	return button


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(touch):
		album_finger = -1
		touch.reset_input()
		touch.queue_redraw()
