extends SceneTree

var game
var tick := 0
var launches := 0
var in_takeoff := false
var buffered := false
var apex := 0.0


func _initialize() -> void:
	call_deferred("setup")


func setup() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var base: float = game.manual_jump_speed()
	game.upgrades[2] = 1
	var first: float = game.manual_jump_speed()
	game.upgrades[2] = 2
	var second_gain: float = game.manual_jump_speed() - first
	game.upgrades[2] = 20
	if second_gain <= 0.0 or second_gain >= first - base or game.manual_jump_speed() > base + 1.05:
		printerr("FAIL: jump upgrade must give diminishing returns with a capped maximum")
		quit(1)
		return
	game.upgrades[2] = 0
	game.begin_adventure_stage()
	physics_frame.connect(step)


func step() -> void:
	if game.grid_time > 0.0:
		return
	tick += 1
	if tick == 20:
		game.touch.hop_requested = true
	var ball: RigidBody3D = game.ball
	if game.takeoff_lock > 0.0 and not in_takeoff:
		launches += 1
		if ball.linear_velocity.y < 4.9 or launches > 2:
			printerr("FAIL: expected one clear impulse per press")
			quit(1)
			return
	in_takeoff = game.takeoff_lock > 0.0
	apex = maxf(apex, ball.position.y)
	if launches == 1 and not buffered and ball.linear_velocity.y < -2.0 and ball.position.y < 1.0:
		buffered = true
		game.touch.hop_requested = true
	if tick > 340:
		if launches != 2 or apex < 1.75 or ball.position.y > 0.55:
			printerr("FAIL: jump height, buffered landing jump or ground settle: ", launches, " ", apex)
			quit(1)
			return
		print("PASS: touch takeoff, buffered second jump on landing, and ground settle")
		quit()
