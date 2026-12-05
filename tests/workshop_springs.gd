extends SceneTree

var game


func _initialize() -> void:
	call_deferred("check_springs")


func check_springs() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for pad: float in [386.0, 425.0]:
		for approach: float in [2.0, 9.6, 14.0]:
			game.start_trial(1)
			var ball: RigidBody3D = game.ball
			ball.position = Vector3(0, game.RADIUS + 0.01, -(pad - 1.85))
			while game.grid_time > 0.0:
				await physics_frame
			ball.linear_velocity = Vector3.FORWARD * approach
			var hurdle := pad + 4.0
			var crossed := false
			for i in 280:
				await physics_frame
				var z := -ball.position.z
				if absf(z - hurdle) < 0.85 and ball.position.y < 1.12:
					printerr("SPRING FAIL: insufficient clearance at ", hurdle, " with approach ", approach)
					quit(1)
					return
				if z > hurdle + 0.85:
					crossed = true
					break
			if not crossed:
				printerr("SPRING FAIL: did not cross hurdle ", hurdle, " with approach ", approach)
				quit(1)
				return
			print("SPRING PASS: hurdle ", hurdle, " at ", approach, " m/s approach")
	quit()
