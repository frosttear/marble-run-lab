extends RigidBody3D

const Garden := preload("res://garden_course.gd")
const Course := preload("res://course.gd")
const MAPLE_FACE_SHADER := preload("res://art/maple-face.gdshader")
const RACER_NAME := "仔仔"
enum Animal { DOG, CAT, RABBIT, BEAR, FOX, PANDA, MOUSE }

var number: Label3D
var finish_time := -1.0
var finish_order := 0
var distance := 0.0
var passed_splits := 0
var safe := Vector3.ZERO
var stuck_time := 0.0
var spring := -1
var sphere: SphereMesh
var preferred_side := -1.0
var pace_offset := 0.0
var racer_name := RACER_NAME
var introduction := ""
var marker_color := Color.WHITE
var visual: Node3D


func setup(at: Vector3, font: Font, animal := Animal.DOG,
		display_name := RACER_NAME, coat_color := Color("#ce793e")) -> void:
	position = at
	safe = at
	distance = -at.z
	collision_layer = 2
	collision_mask = 3
	continuous_cd = true
	can_sleep = false
	linear_damp = 0.14
	angular_damp = 0.12
	var physics := PhysicsMaterial.new()
	physics.friction = 0.76
	physics.bounce = 0.12
	physics_material_override = physics
	var hit := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.42
	hit.shape = shape
	add_child(hit)
	build_animal(animal, coat_color)
	number = Label3D.new()
	number.font = font
	number.font_size = 42
	number.outline_size = 10
	number.outline_modulate = Color("#342e45")
	number.pixel_size = 0.009
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(number)
	number.top_level = true
	set_racer_identity(display_name, coat_color)


func set_racer_identity(display_name: String, color: Color) -> void:
	racer_name = display_name
	marker_color = color
	number.text = racer_name
	number.modulate = color.lerp(Color.WHITE, 0.2)


func drive(course: Course, delta: float, elapsed: float, difficulty: int, racers: Array[RigidBody3D]) -> void:
	if finish_time >= 0.0:
		return
	distance = -position.z
	if course.garden and passed_splits < Garden.SPLITS.size() and distance >= Garden.SPLITS[passed_splits]:
		passed_splits += 1
	var tangent := course.forward_at(distance)
	var across := tangent.cross(Vector3.UP)
	var planar := Vector3(linear_velocity.x, 0, linear_velocity.z)
	var home := course.center_at(distance)
	var half := course.width_at(distance)
	var query := PhysicsRayQueryParameters3D.create(position, position + Vector3.DOWN * 0.55, 1)
	var grounded := not get_world_3d().direct_space_state.intersect_ray(query).is_empty() and linear_velocity.y < 1.0
	if grounded and absf(position.x - home) < half - 0.75:
		safe = position + Vector3.UP * 0.08
	if position.y < -6.0 or absf(position.x - home) > half + 1.15:
		position = safe
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		return
	var lookahead := clampf(-planar.z * 0.42, 2.5, 7.0)
	var target := desired_x(course, distance, lookahead, elapsed)
	for racer in racers:
		if racer == self or racer.freeze:
			continue
		var ahead := (racer.position - position).dot(tangent)
		var side := racer.position.x - position.x
		if ahead > 0.05 and ahead < 4.5 and absf(side) < 1.2:
			target += (-1.0 if side > 0.0 else 1.0) * (1.0 - ahead / 4.5) * 1.35
	var future_distance := distance + lookahead
	var future_center := course.center_at(future_distance)
	var future_width := course.width_at(future_distance) - 0.85
	target = clampf(target, future_center - future_width, future_center + future_width)
	var lead_time := lookahead / maxf(-planar.z, 5.0)
	var steering := clampf((target - position.x - planar.x * lead_time) * 0.42, -1.15, 1.15)
	var grip := course.grip_at(distance)
	var direction := (tangent + across * steering * grip).normalized()
	var variation := 0.28 * sin(elapsed * 0.91)
	var cap: float = course.speed_limit(position) * pace_factor(course, difficulty) + variation
	var next_tangent := course.forward_at(distance + lookahead + 4.0)
	var on_ice := course.grip_at(future_distance) < 1.0
	var turn_alignment := tangent.dot(next_tangent)
	var slow_for_turn := turn_alignment < (0.98 if on_ice else 0.94) or course.in_bend(future_distance)
	if slow_for_turn:
		cap = minf(cap * 0.90, 8.6)
	apply_central_force(Vector3.RIGHT * course.wind_at(distance))
	if grounded and slow_for_turn and planar.length() > cap + 1.0:
		apply_central_force(-planar * 1.35)
	elif planar.dot(direction) < cap:
		apply_central_force(direction * (19.0 if grounded else 7.2))

	if grounded and absf(linear_velocity.dot(tangent)) < 0.75:
		stuck_time += delta
	else:
		stuck_time = 0.0
	var pad := course.spring_index(position)
	var hurdle := position.x - home < 2.5 and course.approaching_snow_hurdle(distance, maxf(1.1, planar.length() * 0.22))
	if grounded and ((pad >= 0 and pad != spring) or hurdle or stuck_time > 0.65):
		var lift := 5.1
		var push := 1.2
		if pad >= 0:
			lift = maxf(0.0, course.spring_launch_speed(6.55) - linear_velocity.y)
			push = course.spring_forward_impulse(linear_velocity.dot(tangent), push)
		apply_central_impulse(Vector3.UP * lift + tangent * push)
		spring = pad
		stuck_time = 0.0
	if pad < 0:
		spring = -1


func pace_factor(course: Course, difficulty: int) -> float:
	var pace := 1.04
	if difficulty == 0:
		pace = 0.72
		if course.garden:
			pace = 0.88
		elif course.snowy or course.coastal:
			pace = 0.80
	return pace + pace_offset


func projected_finish_time(course: Course, clock: float, difficulty: int) -> float:
	var progress := clampf(-position.z, 0.0, course.goal_distance)
	var pace := pace_factor(course, difficulty)
	var typical_speed := course.speed_limit(Vector3(course.center_at(progress), 0.0, -progress)) * pace
	var average_speed := progress / maxf(clock, 1.0)
	var race_form := clampf(average_speed / typical_speed, 0.60, 1.15)
	var remaining_time := 0.0
	var segment_start := progress
	while segment_start < course.goal_distance:
		var segment_end := minf(segment_start + 12.0, course.goal_distance)
		var midpoint := (segment_start + segment_end) * 0.5
		var length := Vector2(course.center_at(segment_end) - course.center_at(segment_start), segment_end - segment_start).length()
		var speed := course.speed_limit(Vector3(course.center_at(midpoint), 0.0, -midpoint)) * pace
		if course.in_bend(midpoint) or course.grip_at(midpoint) < 1.0:
			speed = minf(speed * 0.9, 8.6)
		speed *= lerpf(1.0, race_form, 0.55)
		if segment_start == progress:
			speed = lerpf(speed, clampf(-linear_velocity.z, speed * 0.5, speed * 1.5), 0.35)
		remaining_time += length / speed
		segment_start = segment_end
	return clock + maxf(0.2, remaining_time)


func desired_x(course: Course, z: float, lookahead: float, elapsed: float) -> float:
	var side := preferred_side
	var drift := side * 0.65 + sin(elapsed * 0.41) * 0.28
	var center := course.center_at(z + lookahead)
	var target := center + drift
	if course.snowy:
		for hurdle: float in Course.SNOW_HURDLES:
			var ahead := hurdle - z
			if ahead > -1.2 and ahead < lookahead + 9.0:
				return center + 2.9 + side * 0.15
	if course.garden:
		var lane := Garden.lane(z + lookahead, side)
		if z > 435.0 and z < 555.0:
			return lane + side * 0.30
		for barrier: Vector2 in Garden.CHICANES:
			if barrier.x - z > -2.0 and barrier.x - z < 19.0:
				return center + barrier.y * 2.95
		# The last sectors alternate wide obstacles along the edges. Hold their shared inside gap.
		if z >= 555.0:
			target = center + drift * 0.28
		for gate in course.garden.gates:
			var ahead := -gate.position.z - z
			if ahead > -1.2 and ahead < 11.0:
				return center + (-2.85 if gate.position.x > course.center_at(-gate.position.z) else 2.85)
	for rotor in course.rotors:
		var ahead := -rotor.position.z - z
		if ahead > -3.1 and ahead < lookahead + 7.0:
			return center + side * 2.9
	var nearest := lookahead + 6.0
	for obstacle in course.movers:
		var obstacle_z := -obstacle.position.z
		var ahead := obstacle_z - z
		if ahead < -1.2 or ahead >= nearest:
			continue
		nearest = ahead
		var travel: Vector3 = obstacle.get_meta("travel")
		if travel.y != 0.0:
			target = center + drift * 0.28
		else:
			var arrival := maxf(ahead, 0.0) / maxf(-linear_velocity.z, 5.0)
			var predicted := course.mover_position_at(obstacle, course.elapsed + arrival)
			var offset := predicted.x - course.center_at(obstacle_z)
			var bypass := -signf(offset) if absf(offset) > 0.35 else side
			target = center + bypass * 2.65
	return course.market_target(z, target)


func _process(_delta: float) -> void:
	if number:
		number.global_position = global_position + Vector3.UP * 0.86


func build_animal(animal: Animal, coat_color: Color) -> void:
	visual = Node3D.new()
	add_child(visual)
	sphere = SphereMesh.new()
	sphere.radial_segments = 14
	sphere.rings = 7
	if animal == Animal.DOG:
		build_teddy()
		return
	var coat := paint(coat_color.to_html(false))
	var marks := paint("#fae2b6")
	var ink := paint("#403338")
	var head: Material = coat
	if animal == Animal.CAT:
		var shading := Gradient.new()
		shading.offsets = PackedFloat32Array([0.0, 0.34, 0.72, 1.0])
		shading.colors = PackedColorArray([Color("#858f9f"), Color("#cbd1da"), Color("#f6f7fa"), Color("#fffdf9")])
		var fur := GradientTexture2D.new()
		fur.gradient = shading
		fur.width = 4
		fur.height = 64
		fur.fill_to = Vector2(0.0, 1.0)
		coat.albedo_color = Color.WHITE
		coat.albedo_texture = fur
		marks.albedo_color = Color("#f6f7fa")
		var face := ShaderMaterial.new()
		face.shader = MAPLE_FACE_SHADER
		face.set_shader_parameter("face_albedo", load("res://art/maple-face.webp") as Texture2D)
		head = face
	piece(Vector3(0, -0.04, -0.12), Vector3(0.89, 0.86, 0.85), coat)
	piece(Vector3(0, 0.13, 0.54), Vector3(0.60, 0.56, 0.51), head)
	if animal == Animal.CAT:
		piece(Vector3(0, -0.34, 0.48), Vector3(0.43, 0.40, 0.35), marks)
		for side: float in [-1.0, 1.0]:
			var ruff := piece(Vector3(side * 0.29, -0.14, 0.46), Vector3(0.28, 0.39, 0.34), coat)
			ruff.rotation.z = side * 0.42
	else:
		piece(Vector3(0, -0.20, 0.81), Vector3(0.39, 0.29, 0.28), marks)
		piece(Vector3(0, -0.087, 1.065), Vector3(0.125, 0.072, 0.044), ink)
	var ear_size := Vector3(0.18, 0.21, 0.12)
	match animal:
		Animal.RABBIT: ear_size = Vector3(0.18, 0.56, 0.13)
		Animal.BEAR, Animal.PANDA: ear_size = Vector3(0.25, 0.23, 0.16)
		Animal.MOUSE: ear_size = Vector3(0.32, 0.29, 0.12)
		Animal.FOX: ear_size = Vector3(0.20, 0.29, 0.15)
	for side: float in [-1.0, 1.0]:
		var ear_at := Vector3(side * 0.40, 0.66, 0.54)
		if animal == Animal.CAT or animal == Animal.FOX:
			var ear := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.025
			cone.bottom_radius = ear_size.x
			cone.height = ear_size.y * 1.6
			cone.radial_segments = 6
			ear.mesh = cone
			ear.position = ear_at * 0.48
			ear.rotation.z = -side * 0.31
			ear.material_override = coat
			visual.add_child(ear)
		else:
			var ear := piece(ear_at, ear_size, ink if animal == Animal.PANDA else marks)
			ear.rotation.z = -side * 0.35
		if animal == Animal.PANDA:
			piece(Vector3(side * 0.205, 0.22, 0.94), Vector3(0.18, 0.19, 0.09), ink)
		if animal != Animal.CAT:
			piece(Vector3(side * 0.205, 0.22, 1.00), Vector3(0.061, 0.075, 0.041), ink)
		piece(Vector3(side * 0.245, -0.52, 0.59), Vector3(0.18, 0.14, 0.19), marks)
	var tail_size := Vector3(0.19, 0.39, 0.18)
	match animal:
		Animal.RABBIT, Animal.BEAR, Animal.PANDA: tail_size = Vector3(0.22, 0.22, 0.22)
		Animal.CAT: tail_size = Vector3(0.26, 0.57, 0.27)
		Animal.MOUSE: tail_size = Vector3(0.10, 0.49, 0.12)
		Animal.FOX: tail_size = Vector3(0.29, 0.55, 0.26)
	var tail := piece(Vector3(0.65, -0.19, -0.48), tail_size, coat if animal == Animal.CAT else marks)
	tail.rotation.z = -0.76


func build_teddy() -> void:
	var coat := paint("#925230")
	var curls := paint("#a86942")
	var muzzle := paint("#b67b55")
	var ink := paint("#33231f")
	piece(Vector3(0, -0.06, -0.12), Vector3(0.89, 0.83, 0.85), coat)
	piece(Vector3(0, 0.19, 0.54), Vector3(0.64, 0.55, 0.52), coat)
	piece(Vector3(0, -0.15, 0.89), Vector3(0.36, 0.24, 0.26), muzzle)
	piece(Vector3(0, -0.055, 1.105), Vector3(0.14, 0.085, 0.045), ink)
	for side: float in [-1.0, 1.0]:
		var ear := piece(Vector3(side * 0.56, 0.07, 0.52), Vector3(0.25, 0.49, 0.28), coat)
		ear.rotation.z = side * 0.19
		piece(Vector3(side * 0.225, 0.24, 1.0), Vector3(0.075, 0.087, 0.052), ink)
		piece(Vector3(side * 0.25, -0.53, 0.66), Vector3(0.21, 0.16, 0.20), curls)
		for i in 4:
			var y := 0.36 - i * 0.19
			piece(Vector3(side * (0.62 + 0.035 * sin(i)), y, 0.67), Vector3(0.16, 0.16, 0.15), curls)
	for i in 7:
		var angle := i * TAU / 7.0
		piece(Vector3(cos(angle) * 0.37, 0.53 + sin(angle) * 0.16, 0.70), Vector3(0.22, 0.22, 0.19), curls)
	piece(Vector3(0.58, -0.14, -0.53), Vector3(0.24, 0.30, 0.23), curls).rotation.z = -0.7


func piece(at: Vector3, radii: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = sphere
	part.position = at * 0.43
	part.scale = radii * 0.86
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(part)
	return part


func paint(color: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	material.roughness = 0.85
	return material
