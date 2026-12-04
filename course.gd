extends Node3D

const Garden := preload("res://garden_course.gd")
const RoundedBlock := preload("res://art/rounded_block.gd")
const CourseScenery := preload("res://course_scenery.gd")
const DECK_COLORS = [Color("#c6b197"), Color("#dfebe7"), Color("#eee3ec")]
const DECK_SHADER := preload("res://art/deck.gdshader")
const SKY_TOP = [Color("#96becd"), Color("#98c8ce"), Color("#acb6d5")]
const SKY_SHADER := preload("res://art/course_sky.gdshader")
const HORIZON = [Color("#f5ece2"), Color("#e7f1e9"), Color("#f2e7ee")]
const KEY_COLORS = [Color("#ffdbc2"), Color("#e1fbef"), Color("#ffc8dc")]
const TITLES = ["积木花园", "弹弹工坊", "彩虹坡道"]
const HINTS = [
	"沿着弯道前进，留意分岔和分段拱门。",
	"看准时机，从移动挡板之间穿过去。",
	"沿绿色加速带冲上坡道。",
]
const PALETTES = [Color("#51e6cf"), Color("#ffaa70"), Color("#ada5ff"), Color("#72bfff")]
const DANGER = Color("#e07873")
const BUMPERS = [Color("#e88886"), Color("#f3c46c"), Color("#81c1aa"), Color("#8ebce5"), Color("#b7a1d7")]
const WIDTH := 8.0
const BOOST = Color("#bdff73")
const FINISH = Color("#fff3a2")

var garden: Garden
var accent: Color
var finish: Area3D
var boost: Area3D
var boosts: Array[Area3D] = []
var goal_distance: float
var movers: Array[AnimatableBody3D] = []
var elapsed := 0.0
var deck_material: ShaderMaterial
var toy_meshes: Dictionary = {}
var collectibles: Array[Area3D] = []
var collectible_visuals: Array[Node3D] = []


func build(stage: int, run_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, stage])
	accent = PALETTES[posmod(run_seed + stage, PALETTES.size())]
	deck_material = ShaderMaterial.new()
	deck_material.shader = DECK_SHADER
	deck_material.set_shader_parameter("deck", DECK_COLORS[stage].lerp(accent, 0.08))
	deck_material.set_shader_parameter("surface_kind", stage)
	var mirror := -1.0 if rng.randi_range(0, 1) == 0 else 1.0
	var phase := rng.randf_range(0, TAU)
	match stage:
		0:
			garden = Garden.new()
			add_child(garden)
			garden.build(deck_material, run_seed)
			collectibles.append_array(garden.collectibles)
			collectible_visuals.append_array(garden.collectible_visuals)
			boosts.append_array(garden.boosts)
			add_finish(Garden.LENGTH, Garden.height(Garden.LENGTH), Garden.center(Garden.LENGTH), Garden.WIDTH * 2)
		1:
			track(0, -3, 23, 0, 0, 8)
			sweeper(10, phase, rng.randf_range(1.05, 1.45))
			sweeper(17, phase + PI, rng.randf_range(1.05, 1.45))
			track(0, 23, 29, 0, 0, WIDTH)
			var ferry := moving_box(Vector3(0, 0.40, -26), Vector3(2.9, 0.8, 2.1), accent)
			configure_motion(ferry, 2.1, 1.15, phase)
			track(0, 29, 49, 0, 0, 8)
			sweeper(37, phase + PI / 2, 1.2)
			add_finish(45, 0)
		2:
			track(0, -3, 19, 0, 0, 8)
			barrier(mirror * 2.55, 9, 0, Vector3(2.0, 0.8, 0.7))
			strip(16, 0.015, 7.8, 2.0, BOOST)
			boost = sensor(Vector3(0, 0.65, -16), Vector3(8, 1.4, 2))
			boosts.append(boost)
			track(0, 19, 24, 0, 1.30, WIDTH)
			track(0, 24, 29, 1.30, 0.0, WIDTH)
			track(0, 29, 43, 0, 0, WIDTH)
			peg_rows(36.0, 2, 0, rng)
			track(0, 43, 56, 0, 0, WIDTH)
			add_finish(52, 0)
	platform_lights(stage)
	if stage != 0:
		build_pickups(stage)
		if stage == 1:
			for z in [13.0, 33.0]:
				var pad := sensor(Vector3(0, 0.65, -z), Vector3(7.8, 1.4, 1.8))
				strip(z, 0.015, 7.7, 1.7, Color("#67e6bc"))
				boosts.append(pad)
	if not garden:
		backstop()
		var scenery := CourseScenery.new()
		add_child(scenery)
		scenery.build(stage, run_seed)


func forward_at(z: float) -> Vector3:
	return Garden.heading(z) if garden else Vector3.FORWARD


func center_at(z: float) -> float:
	return Garden.center(z) if garden else 0.0


func width_at(z: float) -> float:
	return Garden.half_width(z) if garden else WIDTH / 2.0


func speed_limit(position: Vector3) -> float:
	if not garden:
		return 11.0
	var distance := -position.z
	var lateral := position.x - center_at(distance)
	if absf(lateral) > width_at(distance) - 1.08:
		return 7.8
	if distance > Garden.FORK_START and distance < Garden.FORK_END and lateral < -1.65:
		return 13.3
	return 11.0


func advance(delta: float) -> void:
	elapsed += delta
	for visual in collectible_visuals:
		if is_instance_valid(visual):
			visual.rotate_y(delta * 1.8)
	if garden:
		garden.advance(delta)
	for body in movers:
		var origin: Vector3 = body.get_meta("origin")
		var amplitude: float = body.get_meta("amplitude")
		var frequency: float = body.get_meta("frequency")
		var phase: float = body.get_meta("phase")
		body.position.x = origin.x + amplitude * sin(elapsed * frequency + phase)


func build_pickups(stage: int) -> void:
	var coin_positions: Array[Vector3] = []
	var snack_positions: Array[Vector3] = []
	if stage == 1:
		for z in [4.0, 6.0, 15.0, 18.0, 26.0, 29.0, 37.0, 40.0, 42.0]:
			coin_positions.append(Vector3(0, 1.0, -z))
		for z in [2.0, 5.0, 9.0, 13.0, 17.0, 22.0, 27.0, 32.0, 36.0, 41.0]:
			snack_positions.append(Vector3(0, 1.1, -z))
	else:
		for z in [4.0, 6.0, 11.0, 13.0, 20.0, 22.0, 31.0, 33.0, 40.0, 42.0, 48.0, 50.0]:
			coin_positions.append(Vector3(0, 1.0, -z))
		for z in [5.0, 9.0, 14.0, 18.0, 23.0, 27.0, 32.0, 37.0, 44.0, 49.0]:
			snack_positions.append(Vector3(0, 1.1, -z))
	for position in coin_positions:
		add_pickup(position, false)
	for position in snack_positions:
		add_pickup(position, true)


func add_pickup(at: Vector3, is_snack: bool) -> void:
	var area := Area3D.new()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	area.set_meta("pickup_kind", "snack" if is_snack else "coin")
	add_child(area)
	var hit := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.62 if is_snack else 0.48
	hit.shape = sphere
	area.add_child(hit)
	var visual := Node3D.new()
	area.add_child(visual)
	if is_snack:
		var bite := SphereMesh.new()
		bite.radius = 0.27
		bite.height = 0.54
		var mesh := MeshInstance3D.new()
		mesh.mesh = bite
		mesh.material_override = make_material(Color("#f2c879"), true)
		visual.add_child(mesh)
		var fish_tail := box(visual, Vector3(0.18, 0.25, 0.12), Color("#ed9f69"), false, true)
		fish_tail.position.x = -0.27
		fish_tail.rotation.z = 0.65
	else:
		var coin := CylinderMesh.new()
		coin.top_radius = 0.34
		coin.bottom_radius = 0.34
		coin.height = 0.09
		coin.radial_segments = 20
		var mesh := MeshInstance3D.new()
		mesh.mesh = coin
		mesh.material_override = make_material(Color("#ffd85e"), true)
		visual.add_child(mesh)
		var center := SphereMesh.new()
		center.radius = 0.15
		center.height = 0.30
		var mark := MeshInstance3D.new()
		mark.mesh = center
		mark.material_override = make_material(Color("#fff3af"), true)
		mark.position.z = -0.055
		visual.add_child(mark)
	collectibles.append(area)
	collectible_visuals.append(visual)


func track(x: float, start: float, end: float, low: float, high: float, width: float) -> void:
	var angle := atan2(high - low, end - start)
	var basis := Basis(Vector3.RIGHT, angle)
	var top := Vector3(x, (low + high) / 2, -(start + end) / 2)
	var length := Vector2(end - start, high - low).length()
	var slab := StaticBody3D.new()
	slab.transform = Transform3D(basis, top - basis.y * 0.27)
	add_child(slab)
	var deck := box(slab, Vector3(width, 0.54, length), Color.WHITE)
	deck.material_override = deck_material
	for side: float in [-1.0, 1.0]:
		var edge := StaticBody3D.new()
		slab.add_child(edge)
		edge.position = Vector3(side * (width / 2 + 0.14), 2.5, 0)
		add_box_collision(edge, Vector3(0.76, 7.0, length + 0.40))
		var count := maxi(1, ceili(length / 1.8))
		var span := length / count
		for i in range(count):
			var tint: Color = BUMPERS[posmod(roundi(start) + i + (2 if side > 0 else 0), BUMPERS.size())]
			var trim := toy_block(slab, Vector3(0.78, 0.90, span + 0.025), tint, false)
			trim.position = Vector3(side * (width / 2 + 0.37), 0.64, -length / 2 + (i + 0.5) * span)
			if i % 3 == 1:
				var topper := toy_block(slab, Vector3(0.59, 0.48, 0.66), tint.darkened(0.10), false)
				topper.position = trim.position + Vector3(0, 0.59, 0)
	# The painted center markers help judge forward speed and the slope.
	for i in range(1, ceili(length / 3)):
		var mark := box(slab, Vector3(0.08, 0.016, 0.6), accent.darkened(0.25), false)
		mark.position = Vector3(0, 0.28, length / 2 - i * 3)


func barrier(x: float, distance: float, floor_y: float, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(x, floor_y + size.y / 2, -distance)
	add_child(body)
	toy_block(body, size, DANGER, true)
	stripe_hazard(body, size)


func sweeper(distance: float, phase: float, frequency: float) -> void:
	var body := moving_box(Vector3(0, 0.42, -distance), Vector3(2.35, 0.84, 0.65), DANGER)
	configure_motion(body, 2.4, frequency, phase)
	strip(distance, 0.014, 7.8, 0.13, DANGER)


func moving_box(at: Vector3, size: Vector3, color: Color) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.position = at
	add_child(body)
	toy_block(body, size, color, true)
	if color == DANGER:
		stripe_hazard(body, size)
	else:
		var deck := box(body, Vector3(size.x - 0.28, 0.018, size.z - 0.28), Color("#557872"), false)
		deck.position.y = size.y / 2
	return body


func configure_motion(body: AnimatableBody3D, amplitude: float, frequency: float, phase: float) -> void:
	body.set_meta("origin", body.position)
	body.set_meta("amplitude", amplitude)
	body.set_meta("frequency", frequency)
	body.set_meta("phase", phase)
	body.position.x += amplitude * sin(phase)
	movers.append(body)


func add_finish(distance: float, y: float, x_center := 0.0, width := WIDTH) -> void:
	goal_distance = distance
	finish = sensor(Vector3(x_center, y + 2.2, -distance), Vector3(width + 0.2, 6.0, 1.0))
	strip(distance, y + 0.02, width, 0.9, FINISH, x_center)
	for x: float in [x_center - width / 2 + 0.18, x_center + width / 2 - 0.18]:
		var foot := box(self, Vector3(0.56, 0.32, 0.55), Color("#62506a"), false)
		foot.position = Vector3(x, y + 0.16, -distance)
		var pillar := box(self, Vector3(0.29, 3.4, 0.28), FINISH, false, true)
		pillar.position = Vector3(x, y + 1.7, -distance)
	var lintel := box(self, Vector3(width - 0.1, 0.28, 0.32), FINISH, false, true)
	lintel.position = Vector3(x_center, y + 3.4, -distance)
	var sign_root := Node3D.new()
	sign_root.position = Vector3(x_center, y + 3.41, -distance + 0.17)
	add_child(sign_root)
	box(sign_root, Vector3(1.9, 0.82, 0.26), Color("#413044"), false)
	for i in range(4):
		paw_dot(sign_root, Vector3((i - 1.5) * 0.17, 0.13 + sin(i * PI / 3) * 0.12, 0.155), Vector3(0.13, 0.17, 0.10))
	paw_dot(sign_root, Vector3(0, -0.075, 0.155), Vector3(0.37, 0.235, 0.106))


func paw_dot(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	var pad := MeshInstance3D.new()
	pad.mesh = mesh
	pad.position = at
	pad.scale = size
	var glow := StandardMaterial3D.new()
	glow.albedo_color = FINISH
	glow.emission_enabled = true
	glow.emission = FINISH
	glow.emission_energy_multiplier = 0.22
	pad.material_override = glow
	parent.add_child(pad)


func sensor(at: Vector3, size: Vector3) -> Area3D:
	var area := Area3D.new()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	add_child(area)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	area.add_child(collision)
	return area


func strip(distance: float, y: float, width: float, depth: float, color: Color, x := 0.0) -> void:
	var paint := box(self, Vector3(width, 0.022, depth), color, false, true)
	paint.position = Vector3(x, y, -distance)


func backstop() -> void:
	var wall := StaticBody3D.new()
	wall.position = Vector3(0, 0.25, 2.7)
	add_child(wall)
	toy_block(wall, Vector3(WIDTH + 0.72, 0.52, 0.54), Color("#ad9acc"), false)
	add_box_collision(wall, Vector3(WIDTH + 0.72, 5.5, 0.54))


func peg_rows(distance: float, rows: int, y: float, rng: RandomNumberGenerator) -> void:
	var geometry := CapsuleMesh.new()
	geometry.radius = 0.25
	geometry.height = 1.05
	geometry.radial_segments = 14
	geometry.rings = 6
	for row in range(rows):
		var row_offset := rng.randf_range(-0.16, 0.16)
		for lane: float in [-3.0, -1.55, 1.55, 3.0]:
			var body := StaticBody3D.new()
			body.position = Vector3(lane + row_offset, y + 0.525, -distance - row * 1.55)
			add_child(body)
			var part := MeshInstance3D.new()
			part.mesh = geometry
			var finish_color: Color = BUMPERS[rng.randi_range(0, BUMPERS.size() - 1)]
			part.material_override = make_material(finish_color, false)
			body.add_child(part)
			var hit := CollisionShape3D.new()
			var collider := CapsuleShape3D.new()
			collider.radius = geometry.radius
			collider.height = geometry.height
			hit.shape = collider
			body.add_child(hit)


func toy_block(parent: Node3D, size: Vector3, tint: Color, solid: bool) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	if not toy_meshes.has(size):
		toy_meshes[size] = RoundedBlock.make(size)
	model.mesh = toy_meshes[size]
	model.material_override = make_material(tint, false)
	parent.add_child(model)
	if solid:
		add_box_collision(parent, size)
	return model


func add_box_collision(parent: Node3D, size: Vector3) -> void:
	var hitbox := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hitbox.shape = shape
	parent.add_child(hitbox)


func make_material(color: Color, luminous: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.64
	if luminous:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.22
	return material


func box(parent: Node3D, size: Vector3, color: Color, solid := true, luminous := false) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	var geometry := BoxMesh.new()
	geometry.size = size
	model.mesh = geometry
	model.material_override = make_material(color, luminous)
	parent.add_child(model)
	if solid:
		add_box_collision(parent, size)
	return model


func platform_lights(stage: int) -> void:
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52, -28, 0)
	key.light_color = KEY_COLORS[stage]
	key.light_energy = 0.76
	key.shadow_enabled = true
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-34, 148, 0)
	fill.light_color = accent
	fill.light_energy = 0.17
	add_child(fill)


func make_sky(stage: int) -> Sky:
	var material := ShaderMaterial.new()
	material.shader = SKY_SHADER
	material.set_shader_parameter("zenith", SKY_TOP[stage])
	material.set_shader_parameter("horizon", HORIZON[stage])
	material.set_shader_parameter("nadir", SKY_TOP[stage].darkened(0.56))
	material.set_shader_parameter("cloud_tint", Color("#fff8f1"))
	material.set_shader_parameter("night", 0.15 if stage == 2 else 0.0)
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	return sky


func stripe_hazard(body: Node3D, size: Vector3) -> void:
	for i in range(4):
		var slash := box(body, Vector3(0.11, size.y * 0.68, 0.018), Color("#502d47"), false)
		slash.position = Vector3((i - 1.5) * size.x / 5, 0, size.z / 2)
		slash.rotation.z = -0.42
