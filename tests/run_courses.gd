extends SceneTree

const Garden := preload("res://garden_course.gd")

var game
var frame := 0
var brake_frames := 0
var speed_before_braking := 0.0
var braking_verified := false
var initial_cat_rotation: Quaternion
var model_rolled := false
var garden_verified := false
var spring_verified := false
var solo_trial := false
var head_to_head := false
var map_index := 0

func _initialize() -> void:
	call_deferred("setup")

func setup() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	solo_trial = "--trial" in OS.get_cmdline_user_args()
	head_to_head = "--race" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			map_index = int(arg.trim_prefix("--map="))
	if head_to_head:
		game.start_race(map_index, 0)
		game.begin_lineup_race()
	elif solo_trial:
		game.start_trial(map_index)
	else:
		game.begin_adventure_stage()
	var cat := game.ball.get_node_or_null("Tabby") as Node3D
	if not cat or cat.find_children("*", "MeshInstance3D", true, false).is_empty():
		printerr("FAIL: cat needs a 3D mesh attached to the ball")
		quit(1)
		return
	initial_cat_rotation = cat.global_basis.orthonormalized().get_rotation_quaternion()
	physics_frame.connect(step)

func step() -> void:
	frame += 1
	if frame > 78000 or game.recoveries > 0:
		printerr("FAIL stage=", game.stage + 1, " pos=", game.ball.position, " recoveries=", game.recoveries)
		quit(1)
		return
	if game.adventure_failed:
		printerr("FAIL: adventure requirement not met at stage ", game.stage + 1)
		quit(1)
		return
	if game.adventure_intro:
		game.begin_adventure_stage.call_deferred()
		return
	if not game.active:
		Input.action_release("forward")
		Input.action_release("left")
		Input.action_release("right")
		Input.action_release("hop")
		Input.action_release("brake")
		if game.overlay.visible:
			if game.stage == 0:
				garden_verified = game.stage_time >= 60 and game.stage_time <= 120 and game.sector_times.size() == 3 and spring_verified
				if not garden_verified:
					printerr("FAIL: garden timing or sector markers")
					quit(1)
					return
			if head_to_head:
				if game.player_place < 1 or game.player_place > game.race_racers.size():
					printerr("FAIL: missing placement for player who finished head to head")
					quit(1)
					return
				print("HEAD TO HEAD PASS: player finished in place ", game.player_place)
				quit()
				return
			if solo_trial:
				var record := ConfigFile.new()
				if record.load(game.GARDEN_RECORD) != OK or game.best_trial <= 0.0 or not is_equal_approx(float(record.get_value(game.trial_record_key(), "best", 0.0)), game.best_trial):
					printerr("FAIL: solo trial did not persist the best time")
					quit(1)
					return
				print("TRIAL PASS: map ", game.stage + 1, " in ", game.stage_time, "s with a local record")
				quit()
				return
			if game.stage == game.FINAL_STAGE:
				if not garden_verified or not model_rolled or not braking_verified or game.peak_speed < 15.0 or game.upgrades[1] < game.FINAL_STAGE:
					printerr("FAIL: expected a rolling cat mesh, working brakes, a boost, and applied perks")
					quit(1)
					return
				var ending := game.choices.get_child(0) as Label
				if not ending or ending.text != "羊羊回家了" or FileAccess.file_exists(game.ADVENTURE_SAVE):
					printerr("FAIL: missing campaign homecoming")
					quit(1)
					return
				print("SMOKE PASS: all finish sensors reached and ending shown")
				quit()
			else:
				if game.reward_remaining > 0:
					game.pick_upgrade.call_deferred(1)
				else:
					game.advance_adventure.call_deferred()
		return
	var ball_pos: Vector3 = game.ball.position
	var velocity: Vector3 = game.ball.linear_velocity
	var distance := -ball_pos.z
	Input.action_press("forward")
	if game.stage == 0 and not model_rolled and distance > 0.1:
		var cat := game.ball.get_node("Tabby") as Node3D
		var spin := cat.global_basis.orthonormalized().get_rotation_quaternion()
		model_rolled = initial_cat_rotation.angle_to(spin) > 1.0
	if game.stage == 0 and distance > 20.0 and brake_frames < 32:
		if brake_frames == 0:
			speed_before_braking = velocity.length()
		brake_frames += 1
		Input.action_press("brake")
	else:
		Input.action_release("brake")
		if brake_frames == 32 and not braking_verified:
			braking_verified = velocity.length() < speed_before_braking - 2.0
	var x_target := 0.0
	if game.stage == 0:
		spring_verified = spring_verified or (game.pad_contact >= 0 and velocity.y > 4.5)
		var side := -1.0 if "--inner" in OS.get_cmdline_user_args() else 1.0
		var tangent := Garden.heading(distance)
		x_target = Garden.lane(distance + 5.0, side)
		for barrier: Vector2 in Garden.CHICANES:
			var lead := barrier.x - distance
			if lead > -2.3 and lead < 19.0:
				x_target = Garden.center(distance + 4.0) + barrier.y * 3.12
				break
		if side < 0 and distance > 440.0 and distance < 450.0:
			x_target -= 0.57
		var predicted := ball_pos.x + velocity.x * 0.25
		var steer := clampf((x_target - predicted) * 0.31 - tangent.x * 0.54, -0.85, 0.85)
		set_action_strength("left", -steer)
		set_action_strength("right", steer)
		return
	if game.course.snowy or game.course.in_bend(distance) or game.course.in_bend(distance + 6.0):
		var forward: Vector3 = game.course.forward_at(distance)
		var target: float = game.course.center_at(distance + 2.0)
		var steer := clampf((target - ball_pos.x - velocity.x * 0.22) * 0.65 - forward.x * 0.82, -0.95, 0.95)
		set_action_strength("left", -steer)
		set_action_strength("right", steer)
		var limit := 9.2 if game.course.grip_at(distance + 6.0) < 1.0 or game.course.in_bend(distance + 6.0) else 14.0
		set_action("brake", Vector2(velocity.x, velocity.z).length() > limit)
		set_action("hop", game.course.approaching_snow_hurdle(distance, maxf(1.3, velocity.length() * 0.24)))
		return
	if game.stage > 0:
		for hazard: AnimatableBody3D in game.course.movers:
			var ahead := -hazard.position.z - distance
			if ahead > -1.0 and ahead < 11.0:
				x_target = -2.8 if hazard.position.x >= 0 else 2.8
				break
	x_target = game.course.market_target(distance, x_target)
	if game.stage == 2 and ((distance > 172.0 and distance < 185.0) or (distance > 601.0 and distance < 616.0)):
		x_target = 3.05
	if game.course.bridge and distance > 565 and distance < 582:
		x_target = -1.65
	elif game.course.bridge and distance > 241 and distance < 255:
		x_target = 1.65
	var error := x_target - ball_pos.x - velocity.x * 0.25
	set_action("left", error < -0.12)
	set_action("right", error > 0.12)
	Input.action_release("hop")

func set_action(action: StringName, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func set_action_strength(action: StringName, strength: float) -> void:
	if strength > 0.02:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)
