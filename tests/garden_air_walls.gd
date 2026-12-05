extends SceneTree

const Garden := preload("res://garden_course.gd")
var probes: Array[RigidBody3D] = []
var sides: Array[float] = []
var frames := 0


func _initialize() -> void:
	call_deferred("setup")


func setup() -> void:
	var garden := Garden.new()
	root.add_child(garden)
	garden.build(StandardMaterial3D.new(), 2718)

	# Straight, curved, sloped and widening sections, including chunk seams.
	for distance: float in [12.4, 55.0, 115.0, 132.5, 295.0, 435.0, 475.0, 595.0, 655.0, 835.0, 908.0]:
		for side: float in [-1.0, 1.0]:
			for height: float in [0.45, 2.1, 8.2]:
				var body := RigidBody3D.new()
				body.collision_layer = 2
				body.collision_mask = 1
				body.continuous_cd = true
				body.position = Vector3(
					Garden.center(distance) + side * (Garden.half_width(distance) - 1.4),
					Garden.height(distance) + height, -distance)
				var hit := CollisionShape3D.new()
				var sphere := SphereShape3D.new()
				sphere.radius = 0.42
				hit.shape = sphere
				body.add_child(hit)
				body.linear_velocity = Vector3(side * 28.0, 3.0 if height > 2.0 else 0.0, 0.0)
				root.add_child(body)
				probes.append(body)
				sides.append(side)
	physics_frame.connect(check_probes)


func check_probes() -> void:
	frames += 1
	for i in range(probes.size()):
		var body := probes[i]
		var distance := -body.position.z
		var width := Garden.half_width(distance)
		var lateral := (body.position.x - Garden.center(distance)) * sides[i]
		if lateral > width - 0.42:
			printerr("Air wall penetration at ", body.position, ", outward displacement ", lateral)
			quit(1)
			return
	if frames >= 16:
		print("PASS: ", probes.size(), " high-speed ground and airborne wall impacts")
		quit()
