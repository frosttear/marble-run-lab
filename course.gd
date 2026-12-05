extends Node3D

const Garden := preload("res://garden_course.gd")
const RoundedBlock := preload("res://art/rounded_block.gd")
const CourseScenery := preload("res://course_scenery.gd")
const DECK_COLORS = [Color("#c6b197"), Color("#dfebe7"), Color("#eee3ec"), Color("#b78a60"), Color("#d1a486"), Color("#e4eef6"), Color("#bcbbb2")]
const DECK_SHADER := preload("res://art/deck.gdshader")
const SKY_TOP = [Color("#96becd"), Color("#98c8ce"), Color("#acb6d5"), Color("#72abb5"), Color("#9e8abd"), Color("#7195bc"), Color("#576b9b")]
const SKY_SHADER := preload("res://art/course_sky.gdshader")
const HORIZON = [Color("#f5ece2"), Color("#e7f1e9"), Color("#f2e7ee"), Color("#d9ead5"), Color("#f5d8bf"), Color("#e9f3ff"), Color("#ffdabb")]
const KEY_COLORS = [Color("#ffdbc2"), Color("#e1fbef"), Color("#ffc8dc"), Color("#fff0bd"), Color("#ffcc91"), Color("#d9eeff"), Color("#ffcf9b")]
const TITLES = ["积木花园", "弹弹工坊", "彩虹坡道", "溪谷木桥", "屋顶集市", "雪坡驿站", "灯塔终点"]
const HINTS = [
	"沿着弯道前进，留意分岔和分段拱门。",
	"看准时机，从移动挡板之间穿过去。",
	"沿绿色加速带冲上坡道，看准时机绕过挡板。",
	"过桥时避开横移挡板，沿绿色加速带冲刺。",
	"绕过摊位，抓住货箱移开的时机。",
	"浅蓝色路面容易打滑，提前转向和刹车。",
	"沿海边坡道前进，穿过最后一组挡板。",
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
var boosts: Array[Area3D] = []
var goal_distance: float
var workshop := false
var snowy := false
const ICE_STRETCHES := [Vector2(177, 255), Vector2(402, 509), Vector2(668, 730)]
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
			build_workshop(phase, rng)
		2:
			build_rainbow(mirror, phase, rng)
		3:
			build_creek(phase, rng)
		4:
			build_market(mirror, phase)
		5:
			build_snow(phase, rng)
		6:
			build_lighthouse(phase, rng)
	platform_lights(stage)
	if stage != 0:
		build_pickups(stage)
	if not garden:
		backstop()
		var scenery_count := ceili(goal_distance / 110.0)
		for i in range(scenery_count):
			var scenery := CourseScenery.new()
			scenery.position.z = -i * 110.0
			add_child(scenery)
			scenery.build(stage, run_seed + i)


func build_workshop(phase: float, rng: RandomNumberGenerator) -> void:
	workshop = true
	# Sorting line, loading ramps, assembly floor, then the launch straight.
	track(0, -3, 154, 0, 0, WIDTH)
	for z: float in [22, 49, 79, 109, 137]:
		sweeper(z, phase + z * 0.13, rng.randf_range(0.75, 1.05))
	track(0, 154, 191, 0, 2.8, WIDTH)
	track(0, 191, 230, 2.8, 2.8, WIDTH)
	track(0, 230, 276, 2.8, 0, WIDTH)
	track(0, 276, 327, 0, 0, WIDTH)
	for z: float in [201, 218]:
		add_crossing_gate(z, 2.8, phase)
	peg_rows(291.0, 3, 0, rng)
	add_boost_pad(310, 0, 0, 4.8)

	track(0, 327, 480, 0, 0, WIDTH)
	for z: float in [350, 403, 450]:
		add_crossing_gate(z, 0, phase)
	for z: float in [369, 424, 469]:
		peg_rows(z, 3, 0, rng)
	add_boost_pad(388, 0, 0, 2.4)
	add_boost_pad(440, 0, 0, 2.4)

	track(0, 480, 518, 0, 1.5, WIDTH)
	track(0, 518, 551, 1.5, 0, WIDTH)
	track(0, 551, 657, 0, 0, WIDTH)
	for z: float in [570, 602, 631]:
		add_crossing_gate(z, 0, phase)
	add_boost_pad(553, 0, 0, 4.0)
	add_boost_pad(618, 0, 0, 2.4)
	add_boost_pad(640, 0, 0, 4.0)
	add_finish(650, 0)


func build_rainbow(side: float, phase: float, rng: RandomNumberGenerator) -> void:
	# A wide opening lets players learn the marked boost lanes.
	track(0, -3, 118, 0, 0, WIDTH)
	for z: float in [29, 62, 98]:
		barrier(side * 2.25, z, 0, Vector3(1.9, 0.90, 0.95))
		add_boost_pad(z - 9.0, 0, -side * 2.0, 2.5)
		side = -side

	# Climb to the ridge, then pick a line through the staggered columns.
	track(0, 118, 172, 0, 4.6, WIDTH)
	track(0, 172, 237, 4.6, 4.6, WIDTH)
	for z: float in [186, 210, 228]:
		peg_rows(z, 3, 4.6, rng)
	add_boost_pad(174, 4.6, 0, 3.0)
	track(0, 237, 296, 4.6, 0, WIDTH)

	# The lower crossing trades easier sightlines for moving obstacles.
	track(0, 296, 447, 0, 0, WIDTH)
	for z: float in [318, 360, 410]:
		add_crossing_gate(z, 0, phase)
	for z: float in [341, 387, 433]:
		peg_rows(z, 3, 0, rng)
	add_boost_pad(304, 0, 0, 3.4)
	add_boost_pad(377, 0, -1.9, 2.6)
	add_boost_pad(422, 0, 1.9, 2.6)

	# Two rollers lead to the alternating pads on the finishing straight.
	track(0, 447, 480, 0, 2.2, WIDTH)
	track(0, 480, 515, 2.2, 0, WIDTH)
	track(0, 515, 548, 0, 2.6, WIDTH)
	track(0, 548, 588, 2.6, 0, WIDTH)
	track(0, 588, 717, 0, 0, WIDTH)
	for z: float in [608, 644, 678]:
		barrier(side * 2.35, z, 0, Vector3(2.05, 0.80, 0.9))
		add_boost_pad(z + 8.0, 0, -side * 1.85, 2.7)
		side = -side
	add_boost_pad(698, 0, 0, 3.6)
	add_finish(710, 0)


func build_creek(phase: float, rng: RandomNumberGenerator) -> void:
	track(0, -3, 126, 0, 0, WIDTH)
	for z: float in [30, 65, 99]:
		peg_rows(z, 2, 0, rng)
	track(0, 126, 165, 0, 3.2, WIDTH)
	track(0, 165, 290, 3.2, 3.2, WIDTH)
	for z: float in [183, 215, 252, 279]:
		add_crossing_gate(z, 3.2, phase)
	add_boost_pad(235, 3.2, 0, 3.8)
	track(0, 290, 332, 3.2, 0, WIDTH)
	track(0, 332, 475, 0, 0, WIDTH)
	for z: float in [354, 400, 448]:
		peg_rows(z, 3, 0, rng)
		add_boost_pad(z + 12, 0, 0, 3.0)
	track(0, 475, 511, 0, 2.2, WIDTH)
	track(0, 511, 611, 2.2, 2.2, WIDTH)
	for z: float in [527, 551, 579, 602]:
		add_crossing_gate(z, 2.2, phase + PI)
	track(0, 611, 653, 2.2, 0, WIDTH)
	track(0, 653, 747, 0, 0, WIDTH)
	for z: float in [675, 708]:
		add_crossing_gate(z, 0, phase)
	add_boost_pad(695, 0, 0, 3.8)
	add_boost_pad(723, 0, 0, 4.6)
	add_finish(740, 0)


func build_market(side: float, phase: float) -> void:
	track(0, -3, 145, 0, 0, WIDTH)
	market_stalls([22.0, 48.0, 74.0, 104.0, 129.0], side, 0)
	track(0, 145, 180, 0, 3.8, WIDTH)
	track(0, 180, 303, 3.8, 3.8, WIDTH)
	for z: float in [196, 228, 263, 291]:
		add_crossing_gate(z, 3.8, phase)
	add_boost_pad(246, 3.8, 0, 3.5)
	track(0, 303, 343, 3.8, 0, WIDTH)

	track(0, 343, 528, 0, 0, WIDTH)
	market_stalls([360.0, 386.0, 427.0, 468.0, 509.0], -side, 0)
	for z: float in [407, 448, 490]:
		add_crossing_gate(z, 0, phase + PI)
	track(0, 528, 560, 0, 2.4, WIDTH)
	track(0, 560, 612, 2.4, 2.4, WIDTH)
	market_stalls([575.0, 598.0], side, 2.4)
	track(0, 612, 647, 2.4, 0, WIDTH)
	track(0, 647, 787, 0, 0, WIDTH)
	for z: float in [665, 705, 748]:
		add_crossing_gate(z, 0, phase)
	market_stalls([685.0, 725.0, 765.0], -side, 0)
	add_boost_pad(774, 0, 0, 3.4)
	add_finish(780, 0)


func market_stalls(distances: Array[float], first_side: float, floor_y: float) -> void:
	var side := first_side
	for z in distances:
		var body := StaticBody3D.new()
		body.position = Vector3(side * 2.65, floor_y + 0.53, -z)
		add_child(body)
		toy_block(body, Vector3(1.95, 1.06, 1.55), Color("#ae6d59"), true)
		var awning := toy_block(body, Vector3(2.12, 0.14, 1.65), Color("#f3aa77"), false)
		awning.position.y = 0.56
		for offset: float in [-0.68, 0.0, 0.68]:
			var stripe := box(body, Vector3(0.28, 0.035, 1.48), Color("#ffedd2"), false)
			stripe.position = Vector3(offset, 0.64, 0)
		add_boost_pad(z - 8.0, floor_y, -side * 1.85, 2.35)
		side = -side


func build_snow(phase: float, rng: RandomNumberGenerator) -> void:
	snowy = true
	track(0, -3, 110, 0, 0, WIDTH)
	track(0, 110, 160, 0, 4.4, WIDTH)
	track(0, 160, 274, 4.4, 4.4, WIDTH)
	track(0, 274, 339, 4.4, 0, WIDTH)
	track(0, 339, 552, 0, 0, WIDTH)
	track(0, 552, 599, 0, 3.6, WIDTH)
	track(0, 599, 742, 3.6, 3.6, WIDTH)
	track(0, 742, 799, 3.6, 0, WIDTH)
	track(0, 799, 837, 0, 0, WIDTH)
	for z: float in [44, 84, 365, 531, 820]:
		peg_rows(z, 2, 0, rng)
	for z: float in [201, 239]:
		add_crossing_gate(z, 4.4, phase)
	for z: float in [421, 459, 491]:
		add_crossing_gate(z, 0, phase)
	for z: float in [692, 718]:
		add_crossing_gate(z, 3.6, phase)
	for i in ICE_STRETCHES.size():
		var stretch: Vector2 = ICE_STRETCHES[i]
		var y: float = [4.4, 0.0, 3.6][i]
		strip((stretch.x + stretch.y) * 0.5, y + 0.016, WIDTH - 0.1, stretch.y - stretch.x, Color("#81c6e8"))
	add_boost_pad(383, 0, 0, 3.8)
	add_boost_pad(808, 0, 0, 3.2)
	add_finish(830, 0)


func grip_at(z: float) -> float:
	if snowy:
		for stretch: Vector2 in ICE_STRETCHES:
			if z >= stretch.x and z <= stretch.y:
				return 0.48
	return 1.0


func build_lighthouse(phase: float, rng: RandomNumberGenerator) -> void:
	track(0, -3, 162, 0, 0, WIDTH)
	for z: float in [34, 76, 119, 145]:
		add_crossing_gate(z, 0, phase)
	add_boost_pad(98, 0, 0, 3.0)
	track(0, 162, 216, 0, 4.0, WIDTH)
	track(0, 216, 345, 4.0, 4.0, WIDTH)
	for z: float in [233, 274, 320]:
		peg_rows(z, 3, 4, rng)
	add_boost_pad(299, 4, 0, 3.0)
	track(0, 345, 406, 4.0, 0, WIDTH)
	track(0, 406, 597, 0, 0, WIDTH)
	for z: float in [429, 475, 523, 568]:
		add_crossing_gate(z, 0, phase + PI)
	for z: float in [452, 500, 547]:
		add_boost_pad(z, 0, 0, 3.1)
	track(0, 597, 647, 0, 5.2, WIDTH)
	track(0, 647, 887, 5.2, 5.2, WIDTH)
	for z: float in [670, 733, 805]:
		peg_rows(z, 3, 5.2, rng)
	for z: float in [704, 772, 837]:
		add_crossing_gate(z, 5.2, phase)
	add_boost_pad(853, 5.2, 0, 4.4)
	for i in range(5):
		var band := toy_block(self, Vector3(3.3 - i * 0.24, 1.8, 3.1 - i * 0.2),
			Color("#e48369") if i % 2 == 0 else Color("#fff4d8"), false)
		band.position = Vector3(-7, 6.1 + i * 1.8, -876)
	var lantern := box(self, Vector3(2.05, 1.2, 1.95), Color("#fff1a3"), false, true)
	lantern.position = Vector3(-7, 14.8, -876)
	add_finish(880, 5.2)


func add_crossing_gate(z: float, floor_y: float, phase: float) -> void:
	var body := moving_box(Vector3(0, floor_y + 0.42, -z), Vector3(2.75, 0.84, 0.75), DANGER)
	configure_motion(body, 2.2, 0.92, phase + z * 0.12)
	strip(z, floor_y + 0.015, 7.7, 0.16, DANGER)


func add_boost_pad(z: float, floor_y: float, x: float, width: float) -> void:
	strip(z, floor_y + 0.015, width, 2.4, BOOST, x)
	boosts.append(sensor(Vector3(x, floor_y + 0.65, -z), Vector3(width, 1.4, 2.4)))


func forward_at(z: float) -> Vector3:
	return Garden.heading(z) if garden else Vector3.FORWARD


func center_at(z: float) -> float:
	return Garden.center(z) if garden else 0.0


func width_at(z: float) -> float:
	return Garden.half_width(z) if garden else WIDTH / 2.0


func speed_limit(position: Vector3) -> float:
	if not garden:
		return 9.6 if workshop else 11.0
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
	var snack_positions: Array[Vector3] = []
	if stage == 1:
		for z in [9.0, 39.0, 93.0, 123.0, 283.0, 316.0, 381.0, 460.0, 586.0, 625.0]:
			snack_positions.append(Vector3(0, 1.1, -z))
	elif stage == 2:
		for z in [15.0, 48.0, 83.0, 304.0, 351.0, 394.0, 437.0, 598.0, 635.0, 694.0]:
			snack_positions.append(Vector3(0, 1.1, -z))
	elif stage == 3:
		for z: float in [18, 78, 113, 198, 266, 381, 425, 539, 590, 719]:
			var y := 3.2 if z >= 165 and z <= 290 else (2.2 if z >= 511 and z <= 611 else 0.0)
			snack_positions.append(Vector3(0, y + 1.1, -z))
	elif stage == 4:
		for z: float in [12, 63, 113, 212, 275, 374, 459, 588, 693, 758]:
			var y := 3.8 if z >= 180 and z <= 303 else (2.4 if z >= 560 and z <= 612 else 0.0)
			snack_positions.append(Vector3(0, y + 1.1, -z))
	elif stage == 5:
		for z: float in [23, 67, 103, 188, 225, 391, 478, 616, 706, 813]:
			var y := 4.4 if z >= 160 and z <= 274 else (3.6 if z >= 599 and z <= 742 else 0.0)
			snack_positions.append(Vector3(0, y + 1.1, -z))
	else:
		for z: float in [15, 68, 135, 249, 307, 449, 549, 687, 752, 862]:
			var y := 4.0 if z >= 216 and z <= 345 else (5.2 if z >= 647 else 0.0)
			snack_positions.append(Vector3(0, y + 1.1, -z))
	for position in snack_positions:
		add_pickup(position)


func add_pickup(at: Vector3) -> void:
	var area := Area3D.new()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	area.set_meta("pickup_kind", "snack")
	add_child(area)
	var hit := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.62
	hit.shape = sphere
	area.add_child(hit)
	var visual := Node3D.new()
	area.add_child(visual)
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
	var count := maxi(1, ceili(length / 1.8))
	var span := length / count
	var rail_positions: Array[PackedVector3Array] = []
	var topper_positions: Array[PackedVector3Array] = []
	for i in BUMPERS.size():
		rail_positions.append(PackedVector3Array())
		topper_positions.append(PackedVector3Array())
	for side: float in [-1.0, 1.0]:
		var edge := StaticBody3D.new()
		slab.add_child(edge)
		edge.position = Vector3(side * (width / 2 + 0.14), 2.5, 0)
		add_box_collision(edge, Vector3(0.76, 7.0, length + 0.40))
		for i in range(count):
			var color_index := posmod(roundi(start) + i + (2 if side > 0 else 0), BUMPERS.size())
			var at := Vector3(side * (width / 2 + 0.37), 0.64, -length / 2 + (i + 0.5) * span)
			rail_positions[color_index].append(at)
			if i % 3 == 1:
				topper_positions[color_index].append(at + Vector3.UP * 0.59)
	var rail_mesh := RoundedBlock.make(Vector3(0.78, 0.90, span + 0.025))
	var topper_mesh := RoundedBlock.make(Vector3(0.59, 0.48, 0.66))
	for i in BUMPERS.size():
		var tint: Color = BUMPERS[i]
		add_track_instances(slab, rail_mesh, tint, rail_positions[i])
		add_track_instances(slab, topper_mesh, tint.darkened(0.10), topper_positions[i])
	var marks := PackedVector3Array()
	for i in range(1, ceili(length / 3)):
		marks.append(Vector3(0, 0.28, length / 2 - i * 3))
	var mark_mesh := BoxMesh.new()
	mark_mesh.size = Vector3(0.08, 0.016, 0.6)
	add_track_instances(slab, mark_mesh, accent.darkened(0.25), marks)


func add_track_instances(parent: Node3D, mesh: Mesh, tint: Color, positions: PackedVector3Array) -> void:
	if positions.is_empty():
		return
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = positions.size()
	for i in positions.size():
		instances.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = instances
	visual.material_override = make_material(tint, false)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)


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
