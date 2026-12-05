extends RigidBody3D

const Garden := preload("res://garden_course.gd")
const Course := preload("res://course.gd")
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


func setup(at: Vector3, font: Font, animal := Animal.DOG,
		display_name := RACER_NAME, coat_color := Color("#ce793e")) -> void:
	racer_name = display_name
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
	number.text = racer_name
	number.font_size = 42
	number.outline_size = 10
	number.modulate = Color("#fff7e0")
	number.outline_modulate = Color("#342e45")
	number.pixel_size = 0.009
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(number)
	number.top_level = true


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
	var target := desired_x(course, distance, tangent, elapsed)
	for racer in racers:
		if racer == self or racer.freeze:
			continue
		var ahead := (racer.position - position).dot(tangent)
		var side := racer.position.x - position.x
		if ahead > 0.05 and ahead < 4.5 and absf(side) < 1.2:
			target += (-1.0 if side > 0.0 else 1.0) * (1.0 - ahead / 4.5) * 1.35
	target = clampf(target, home - half + 0.8, home + half - 0.8)
	var steering := clampf((target - position.x - linear_velocity.x * 0.25) * 0.33 - tangent.x * 0.52, -0.88, 0.88)
	var direction := (tangent + across * steering * course.grip_at(distance)).normalized()
	var variation := 0.28 * sin(elapsed * 0.91)
	var pace := 1.04
	if difficulty == 0:
		pace = 0.88 if course.garden else 0.72
	var cap: float = course.speed_limit(position) * (pace + pace_offset) + variation
	var slow_for_turn := course.in_bend(distance + 5.0) or course.grip_at(distance + 6.0) < 1.0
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
	var hurdle := course.approaching_snow_hurdle(distance, maxf(1.1, planar.length() * 0.22))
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


func desired_x(course: Course, z: float, tangent: Vector3, elapsed: float) -> float:
	var side := preferred_side
	var drift := side * 0.65 + sin(elapsed * 0.41) * 0.28
	var target := course.center_at(z + 5.0) + drift
	if course.garden:
		var lane := Garden.lane(z + 5.0, side)
		if z > 435.0 and z < 555.0:
			return lane + side * 0.30
		for barrier: Vector2 in Garden.CHICANES:
			if barrier.x - z > -2.0 and barrier.x - z < 19.0:
				return Garden.center(z + 4.0) + barrier.y * 2.95
	var obstacles: Array[AnimatableBody3D] = course.garden.gates if course.garden else course.movers
	for obstacle in obstacles:
		var ahead := (obstacle.position - position).dot(tangent)
		if ahead > -0.65 and ahead < (11.0 if course.garden else 7.0):
			var midpoint := course.center_at(-obstacle.position.z)
			return midpoint + (-1.0 if obstacle.position.x > midpoint else 1.0) * (2.85 if course.garden else 2.65)
	return course.market_target(z, target)


func _process(_delta: float) -> void:
	if number:
		number.global_position = global_position + Vector3.UP * 0.86


func build_animal(animal: Animal, coat_color: Color) -> void:
	sphere = SphereMesh.new()
	sphere.radial_segments = 14
	sphere.rings = 7
	var coat := paint(coat_color.to_html(false))
	var marks := paint("#fae2b6")
	var ink := paint("#403338")
	piece(Vector3(0, -0.04, -0.12), Vector3(0.89, 0.86, 0.85), coat)
	piece(Vector3(0, 0.13, 0.54), Vector3(0.60, 0.56, 0.51), coat)
	piece(Vector3(0, -0.20, 0.81), Vector3(0.39, 0.29, 0.28), marks)
	piece(Vector3(0, -0.087, 1.065), Vector3(0.125, 0.072, 0.044), ink)
	var ear_size := Vector3(0.18, 0.21, 0.12)
	match animal:
		Animal.RABBIT: ear_size = Vector3(0.18, 0.56, 0.13)
		Animal.BEAR, Animal.PANDA: ear_size = Vector3(0.25, 0.23, 0.16)
		Animal.MOUSE: ear_size = Vector3(0.32, 0.29, 0.12)
		Animal.FOX: ear_size = Vector3(0.20, 0.29, 0.15)
		Animal.DOG: ear_size = Vector3(0.18, 0.34, 0.12)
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
			add_child(ear)
		else:
			var ear := piece(ear_at, ear_size, ink if animal == Animal.PANDA else marks)
			ear.rotation.z = -side * 0.35
		if animal == Animal.PANDA:
			piece(Vector3(side * 0.205, 0.22, 0.94), Vector3(0.18, 0.19, 0.09), ink)
		piece(Vector3(side * 0.205, 0.22, 1.00), Vector3(0.061, 0.075, 0.041), ink)
		piece(Vector3(side * 0.245, -0.52, 0.59), Vector3(0.18, 0.14, 0.19), marks)
	var tail_size := Vector3(0.19, 0.39, 0.18)
	match animal:
		Animal.RABBIT, Animal.BEAR, Animal.PANDA: tail_size = Vector3(0.22, 0.22, 0.22)
		Animal.CAT, Animal.MOUSE: tail_size = Vector3(0.10, 0.49, 0.12)
		Animal.FOX: tail_size = Vector3(0.29, 0.55, 0.26)
	var tail := piece(Vector3(0.65, -0.19, -0.48), tail_size, marks)
	tail.rotation.z = -0.76


func piece(at: Vector3, radii: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = sphere
	part.position = at * 0.43
	part.scale = radii * 0.86
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func paint(color: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	material.roughness = 0.85
	return material
