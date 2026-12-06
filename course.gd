extends Node3D

const Garden := preload("res://garden_course.gd")
const RoundedBlock := preload("res://art/rounded_block.gd")
const CourseScenery := preload("res://course_scenery.gd")
const DECK_COLORS = [Color("#c6b197"), Color("#dfebe7"), Color("#eee3ec"), Color("#b78a60"), Color("#d1a486"), Color("#e4eef6"), Color("#798795")]
const DECK_SHADER := preload("res://art/deck.gdshader")
const SKY_TOP = [Color("#96becd"), Color("#98c8ce"), Color("#acb6d5"), Color("#72abb5"), Color("#9e8abd"), Color("#7195bc"), Color("#23345d")]
const SKY_SHADER := preload("res://art/course_sky.gdshader")
const OBSTACLE_SURFACE := preload("res://art/obstacle_surface.gdshader")
const HORIZON = [Color("#f5ece2"), Color("#e7f1e9"), Color("#f2e7ee"), Color("#d9ead5"), Color("#f5d8bf"), Color("#e9f3ff"), Color("#e7a58e")]
const KEY_COLORS = [Color("#ffdbc2"), Color("#e1fbef"), Color("#ffc8dc"), Color("#fff0bd"), Color("#ffcc91"), Color("#d9eeff"), Color("#ffcf9b")]
const TITLES = ["积木花园", "弹弹工坊", "彩虹坡道", "溪谷木桥", "屋顶集市", "雪坡驿站", "潮汐灯塔"]
const HINTS = [
	"弯道内侧较快，冲刺段可用弹板跳过低栏。",
	"入弯前减速，踩青色弹板跳过货架。",
	"入弯前减速，对准彩虹门中间可加速。",
	"弯道接窄桥，提前刹车，等摆锤扫过。",
	"过弯后左右绕开摊位，沿空档加速。",
	"冰面弯道提前刹车，低栏可以跳过。",
	"海边弯道先减速，蓝色标线处有侧风。",
]
const PALETTES = [Color("#51e6cf"), Color("#ffaa70"), Color("#ada5ff"), Color("#72bfff")]
const DANGER = Color("#e07873")
const BUMPERS = [Color("#e88886"), Color("#f3c46c"), Color("#81c1aa"), Color("#8ebce5"), Color("#b7a1d7")]
const WIDTH := 8.0
const RAINBOW_GATE_HALF_WIDTH := 3.65
const AIR_WALL_HEIGHT := Garden.WALL_HEIGHT
const BOOST = Color("#bdff73")
const FINISH = Color("#fff3a2")

var garden: Garden
var accent: Color
var finish: Area3D
var sun: DirectionalLight3D
var boosts: Array[Area3D] = []
var rainbow_gates: Array[Area3D] = []
var goal_distance: float
var workshop := false
var snowy := false
const ICE_STRETCHES := [Vector2(144, 260), Vector2(392, 516), Vector2(664, 752)]
const SNOW_HURDLES := [119.0, 323.0, 555.0, 784.0]
const SNOW_LINE := [
	Vector2(112, 0), Vector2(172, 21), Vector2(208, -1), Vector2(254, -24),
	Vector2(302, 0), Vector2(367, 0), Vector2(422, -22), Vector2(465, 11),
	Vector2(511, -9), Vector2(560, 0), Vector2(638, 0), Vector2(686, 22),
	Vector2(724, -14), Vector2(767, 0), Vector2(837, 0),
]
var rotors: Array[AnimatableBody3D] = []
var hammers: Array[AnimatableBody3D] = []
var spring_pads: Array[Vector3] = []
var bend_sections: Array[Vector3] = []
var gusts: Array[Vector3] = []
var bridge := false
var coastal := false
var beacon: Node3D
var bonus_route := Vector3.ZERO
var market_obstacles: Array[Vector2] = []
var movers: Array[AnimatableBody3D] = []
var hanger_balloon: SphereMesh
var hanger_rope: BoxMesh
var hanger_rope_material: StandardMaterial3D
var hanger_colors: Array[StandardMaterial3D] = []
var elapsed := 0.0
var deck_material: ShaderMaterial
var toy_meshes: Dictionary = {}
var obstacle_surfaces: Dictionary[Color, ShaderMaterial] = {}
var log_mesh: CylinderMesh
var course_theme := 0
var road_sections: Array[Vector4] = []
var snack_guides: Array[Vector2] = []
var snack_gate_distances: Array[float] = []
var collectibles: Array[Area3D] = []
var collectible_visuals: Array[Node3D] = []


func build(stage: int, run_seed: int, race_pickups := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, stage])
	course_theme = stage
	coastal = stage == 6
	accent = Color("#6cafc1") if coastal else PALETTES[posmod(run_seed + stage, PALETTES.size())]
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
			for hanger in garden.shortcut_hangers:
				add_balloon_hanger(hanger, 0.19, 0)
			boosts.append_array(garden.boosts)
			for opening: Vector2 in Garden.CHICANES:
				snack_guides.append(Vector2(opening.x - 3.0, opening.y * 3.12))
			snack_guides.append(Vector2(856.0, 0.0))
			lane_hurdle(Garden.center(754.8), 754.8, Garden.height(754.8), 5.2)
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
	build_bonus_route(stage)
	build_air_balloons(stage)
	build_pistons(stage, phase)
	platform_lights(stage)
	build_pickups(race_pickups)
	if not garden:
		if not snowy:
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
	build_bend(154, 191, 0, 2.8, 9.5)
	track(0, 191, 230, 2.8, 2.8, WIDTH)
	build_bend(230, 276, 2.8, 0, -10.0)
	track(0, 276, 327, 0, 0, WIDTH)
	for z: float in [201, 218]:
		add_crossing_gate(z, 2.8, phase)
	peg_rows(291.0, 3, 0, rng)
	add_boost_pad(310, 0, 0, 4.8)

	track(0, 327, 480, 0, 0, WIDTH)
	for z: float in [350, 450]:
		add_crossing_gate(z, 0, phase)
	for z: float in [369, 469]:
		peg_rows(z, 3, 0, rng)
	add_spring_pad(386, 0)
	lane_hurdle(0, 390, 0, 5.0)
	add_spring_pad(425, 0)
	lane_hurdle(0, 429, 0, 5.0)
	crossing_arm(410, 0, 0, true, phase)

	build_bend(480, 518, 0, 1.5, 10.5)
	build_bend(518, 551, 1.5, 0, -8.0)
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
	build_bend(118, 172, 0, 4.6, -14.0)
	track(0, 172, 237, 4.6, 4.6, WIDTH)
	for z: float in [210, 228]:
		peg_rows(z, 3, 4.6, rng)
	add_spring_pad(179, 4.6)
	lane_hurdle(0, 183, 4.6, 4.6)
	build_bend(237, 296, 4.6, 0, 17.0)

	# The lower crossing trades easier sightlines for moving obstacles.
	track(0, 296, 447, 0, 0, WIDTH)
	for z: float in [318, 360, 410]:
		add_crossing_gate(z, 0, phase)
	for z: float in [341, 387, 433]:
		peg_rows(z, 3, 0, rng)
	add_boost_pad(304, 0, 0, 3.4)
	add_boost_pad(377, 0, -1.9, 2.6)
	add_boost_pad(422, 0, 1.9, 2.6)
	add_spring_pad(610, 0)
	lane_hurdle(0, 614, 0, 4.2)

	# Two rollers lead to the alternating pads on the finishing straight.
	build_bend(447, 480, 0, 2.2, 9.0)
	track(0, 480, 515, 2.2, 0, WIDTH)
	build_bend(515, 548, 0, 2.6, -9.5)
	track(0, 548, 588, 2.6, 0, WIDTH)
	track(0, 588, 717, 0, 0, WIDTH)
	for z: float in [608, 644, 678]:
		barrier(side * 2.35, z, 0, Vector3(2.05, 0.80, 0.9))
		add_boost_pad(z + 8.0, 0, -side * 1.85, 2.7)
		side = -side
	add_boost_pad(698, 0, 0, 3.6)
	add_rainbow_gate(74, 0)
	add_rainbow_gate(197, 4.6)
	add_rainbow_gate(567, 2.6)
	add_rainbow_gate(663, 0)
	add_finish(710, 0)


func build_creek(phase: float, rng: RandomNumberGenerator) -> void:
	bridge = true
	track(0, -3, 126, 0, 0, WIDTH)
	for z: float in [30, 65, 99]:
		peg_rows(z, 2, 0, rng)
	build_bend(126, 165, 0, 3.2, 11.0)
	track(0, 165, 290, 3.2, 3.2, 6.2)
	for z: float in [183, 279]:
		add_crossing_gate(z, 3.2, phase)
	crossing_arm(215, 3.2, 0, false, phase)
	lane_hurdle(-1.0, 252, 3.2, 2.6)
	build_bend(290, 332, 3.2, 0, -11.5)
	track(0, 332, 475, 0, 0, WIDTH)
	for z: float in [354, 400, 448]:
		peg_rows(z, 3, 0, rng)
		add_boost_pad(z + 12, 0, 0, 3.0)
	build_bend(475, 511, 0, 2.2, -10.0)
	track(0, 511, 611, 2.2, 2.2, 6.6)
	for z: float in [527, 602]:
		add_crossing_gate(z, 2.2, phase + PI)
	crossing_arm(551, 2.2, 0, false, phase + PI)
	lane_hurdle(1.05, 579, 2.2, 2.6)
	build_bend(611, 653, 2.2, 0, 11.5)
	track(0, 653, 747, 0, 0, WIDTH)
	for z: float in [675, 708]:
		add_crossing_gate(z, 0, phase)
	add_boost_pad(695, 0, 0, 3.8)
	add_boost_pad(723, 0, 0, 4.6)
	add_finish(740, 0)


func build_market(side: float, phase: float) -> void:
	track(0, -3, 145, 0, 0, WIDTH)
	market_stalls([22.0, 48.0, 74.0, 104.0, 129.0], side, 0)
	build_bend(145, 180, 0, 3.8, 10.0)
	track(0, 180, 303, 3.8, 3.8, WIDTH)
	for z: float in [196, 228, 263, 291]:
		add_crossing_gate(z, 3.8, phase)
	add_boost_pad(246, 3.8, 0, 3.5)
	build_bend(303, 343, 3.8, 0, -11.5)

	track(0, 343, 528, 0, 0, WIDTH)
	market_stalls([360.0, 386.0, 427.0, 468.0, 509.0], -side, 0)
	for z: float in [407, 448, 490]:
		add_crossing_gate(z, 0, phase + PI)
	build_bend(528, 560, 0, 2.4, -9.0)
	track(0, 560, 612, 2.4, 2.4, WIDTH)
	market_stalls([575.0, 598.0], side, 2.4)
	build_bend(612, 647, 2.4, 0, 10.0)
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
		body.position = Vector3(side * 1.98, floor_y + 0.53, -z)
		add_child(body)
		obstacle_shell(body, Vector3(4.08, 1.06, 1.55), Color("#ae6d59"), true)
		var awning := obstacle_shell(body, Vector3(4.12, 0.14, 1.65), Color("#f3aa77"), false)
		awning.position.y = 0.56
		for offset: float in [-1.55, -0.78, 0.0, 0.78, 1.55]:
			var stripe := box(body, Vector3(0.28, 0.035, 1.48), Color("#ffedd2"), false)
			stripe.position = Vector3(offset, 0.64, 0)
		market_obstacles.append(Vector2(z, side))
		add_boost_pad(z - 5.0, floor_y, -side * 1.85, 2.35)
		side = -side


func build_snow(phase: float, rng: RandomNumberGenerator) -> void:
	snowy = true
	var ice := deck_material.duplicate() as ShaderMaterial
	ice.set_shader_parameter("deck", Color("#8bd7ef"))
	ice.set_shader_parameter("surface_kind", 7)
	var boundaries := [-4.0, 144.0, 260.0, 392.0, 516.0, 664.0, 752.0, 838.0]
	for i in range(boundaries.size() - 1):
		build_snow_ribbon(boundaries[i], boundaries[i + 1], ice if i % 2 else deck_material, i % 2 != 0)
	for z: float in [42, 81, 347, 591, 811]:
		# These rows are on the wider approaches, with an open center.
		peg_rows(z, 2, snow_height(z), rng)
	for z: float in [130, 374, 647]:
		snow_warning(z)
	for z: float in SNOW_HURDLES:
		snow_hurdle(z)
	for z: float in [278, 532, 770]:
		crossing_arm(z, snow_height(z), snow_center(z), false, phase)
	for z: float in [310, 574, 799]:
		crossing_arm(z, snow_height(z), snow_center(z), true, phase)
	for z: float in [195, 435, 708]:
		var side := -1.0 if z == 435.0 else 1.0
		snow_block(z, side * 2.7, Vector3(2.05, 0.86, 1.2), Color("#cf8266"))
	backstop()
	add_finish(830, snow_height(830))


func snow_center(z: float) -> float:
	for i in range(1, SNOW_LINE.size()):
		var next: Vector2 = SNOW_LINE[i]
		if z <= next.x:
			var previous: Vector2 = SNOW_LINE[i - 1]
			return lerpf(previous.y, next.y, smoothstep(previous.x, next.x, z))
	return SNOW_LINE[-1].y


func snow_height(z: float) -> float:
	var first := smoothstep(65.0, 144.0, z) - smoothstep(150.0, 258.0, z)
	var second := smoothstep(305.0, 391.0, z) - smoothstep(402.0, 515.0, z)
	var third := smoothstep(588.0, 664.0, z) - smoothstep(680.0, 755.0, z)
	return 5.2 * first + 4.0 * second + 4.8 * third


func snow_edge(z: float, side: float) -> Vector3:
	return Vector3(snow_center(z) + side * WIDTH * 0.5, snow_height(z), -z)


func build_snow_ribbon(start: float, end: float, material: Material, slippery: bool) -> void:
	build_ribbon(start, end, snow_edge, material, slippery)


func build_bend(start: float, end: float, low: float, high: float, offset: float) -> void:
	bend_sections.append(Vector3(start, end, offset))
	road_sections.append(Vector4(start, end, low, high))
	var edge := func(z: float, side: float) -> Vector3:
		var t := inverse_lerp(start, end, z)
		return Vector3(bend_offset(t, offset) + side * WIDTH * 0.5, lerpf(low, high, t), -z)
	build_ribbon(start, end, edge, deck_material, false)
	for distance in [start + 0.8, start + 2.5, start + 4.2]:
		var z := float(distance)
		var center: Vector3 = edge.call(z, 0.0)
		var mark := box(self, Vector3(6.8, 0.024, 0.25), Color("#efa64e"), false)
		mark.position = center + Vector3.UP * 0.025

	var shoulder := SurfaceTool.new()
	shoulder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(36):
		var a := lerpf(start, end, float(i) / 36.0)
		var b := lerpf(start, end, float(i + 1) / 36.0)
		var side := bend_outer_side((a + b) * 0.5, Vector3(start, end, offset))
		var inner := side * 0.72
		var outer := side * 0.97
		var left := minf(inner, outer)
		var right := maxf(inner, outer)
		var lift := Vector3.UP * 0.025
		snow_quad(shoulder, edge.call(a, left) + lift, edge.call(a, right) + lift,
			edge.call(b, right) + lift, edge.call(b, left) + lift)
	shoulder.generate_normals()
	var marking := MeshInstance3D.new()
	marking.mesh = shoulder.commit()
	marking.material_override = make_material(Color("#db8658"), false)
	marking.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marking)


func bend_offset(t: float, offset: float) -> float:
	return offset * (1.0 - cos(t * TAU)) * 0.5


func bend_outer_side(z: float, bend: Vector3) -> float:
	var t := inverse_lerp(bend.x, bend.y, z)
	return -signf(bend.z * cos(t * TAU))


func in_bend(z: float) -> bool:
	for bend in bend_sections:
		if z >= bend.x and z <= bend.y:
			return true
	return false


func build_ribbon(start: float, end: float, edge: Callable, material: Material, slippery: bool) -> void:
	var surface := SurfaceTool.new()
	var rails := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := ceili((end - start) / 2.0)
	for i in count:
		var z := lerpf(start, end, float(i) / count)
		var next := lerpf(start, end, float(i + 1) / count)
		snow_quad(surface, edge.call(z, -1.0), edge.call(z, 1.0), edge.call(next, 1.0), edge.call(next, -1.0))
		for side: float in [-1, 1]:
			var front: Vector3 = edge.call(z, side)
			var back: Vector3 = edge.call(next, side)
			snow_quad(rails, front - Vector3.UP, back - Vector3.UP, back + Vector3.UP * AIR_WALL_HEIGHT, front + Vector3.UP * AIR_WALL_HEIGHT)
			if i % 3 == 0:
				var post := toy_block(self, Vector3(0.42, 0.64, 0.55), Color("#3f535f") if coastal else Color("#727ba7"), false)
				post.position = front + Vector3.UP * 0.25
	surface.generate_normals()
	var mesh := surface.commit()
	var road := MeshInstance3D.new()
	road.mesh = mesh
	road.material_override = material
	add_child(road)
	var floor_body := snow_mesh_collision(mesh)
	floor_body.add_to_group("course_floor")
	if slippery:
		var contact := PhysicsMaterial.new()
		contact.friction = 0.06
		contact.rough = true
		floor_body.physics_material_override = contact
	snow_mesh_collision(rails.commit()).add_to_group("course_wall")


func snow_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for vertex: Vector3 in [a, c, b, a, d, c]:
		surface.add_vertex(vertex)


func snow_mesh_collision(mesh: ArrayMesh) -> StaticBody3D:
	var body := StaticBody3D.new()
	var hit := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	hit.shape = shape
	body.add_child(hit)
	add_child(body)
	return body


func snow_warning(z: float) -> void:
	for i in range(3):
		var distance := z + i * 2.4
		var mark := box(self, Vector3(5.2, 0.045, 0.26), Color("#f0a84e"), false)
		mark.position = Vector3(snow_center(distance), snow_height(distance) + 0.03, -distance)
		mark.rotation.y = atan2(-forward_at(distance).x, -forward_at(distance).z)


func snow_block(z: float, offset: float, size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(snow_center(z) + offset, snow_height(z) + size.y * 0.5, -z)
	add_child(body)
	obstacle_shell(body, size, tint, true)
	add_obstacle_trim(body, size)


func snow_hurdle(z: float) -> void:
	# The center is the fast jump line. A narrow side lane stays open.
	snow_block(z, -0.8, Vector3(5.6, 0.66, 0.8), Color("#e3a64e"))
	snow_warning(z - 11.0)
	snack_guides.append(Vector2(z - 4.0, 2.88))
	snack_guides.append(Vector2(z + 1.0, 2.88))


func crossing_arm(z: float, y: float, x: float, rotating: bool, phase: float) -> void:
	var pivot := AnimatableBody3D.new()
	var at := Vector3(x, y, -z)
	pivot.position = at + Vector3.UP * (0.48 if rotating else 3.7)
	pivot.set_meta("initial_phase", phase + z * 0.045)
	add_child(pivot)
	if rotating:
		arm_piece(pivot, Vector3.ZERO, Vector3(4.4, 0.42, 0.46), Color("#da777d"))
		rotors.append(pivot)
	else:
		for side: float in [-1, 1]:
			var post := toy_block(self, Vector3(0.45, 3.8, 0.56), Color("#767ba5"), false)
			post.position = at + Vector3(side * 3.85, 1.9, 0)
		var beam := toy_block(self, Vector3(8.0, 0.28, 0.58), Color("#767ba5"), false)
		beam.position = at + Vector3.UP * 3.7
		arm_piece(pivot, Vector3.DOWN * 1.55, Vector3(0.22, 3.04, 0.31), Color("#bec9e5"))
		arm_piece(pivot, Vector3.DOWN * 3.12, Vector3(1.35, 1.12, 1.02), Color("#ea916f"))
		hammers.append(pivot)


func arm_piece(pivot: AnimatableBody3D, position: Vector3, size: Vector3, tint: Color) -> void:
	var visual := obstacle_shell(pivot, size, tint, false)
	visual.position = position
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	hit.position = position
	pivot.add_child(hit)


func approaching_snow_hurdle(z: float, lookahead: float) -> bool:
	if snowy:
		for hurdle: float in SNOW_HURDLES:
			if hurdle - z >= 0.8 and hurdle - z <= lookahead:
				return true
	return false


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
	build_bend(162, 216, 0, 4, -14.0)
	track(0, 216, 345, 4.0, 4.0, WIDTH)
	for z: float in [233, 274, 320]:
		peg_rows(z, 3, 4, rng)
	add_wind_zone(243, 268, 4, 9.0)
	add_wind_zone(285, 314, 4, -10.0)
	build_bend(345, 406, 4, 0, 17.0)
	track(0, 406, 597, 0, 0, WIDTH)
	for z: float in [429, 475, 523, 568]:
		add_crossing_gate(z, 0, phase + PI)
	for z: float in [452, 500, 547]:
		add_boost_pad(z, 0, 0, 3.1)
	build_bend(597, 647, 0, 5.2, -14.0)
	track(0, 647, 887, 5.2, 5.2, WIDTH)
	for z: float in [670, 733, 805]:
		peg_rows(z, 3, 5.2, rng)
	crossing_arm(704, 5.2, 0, true, phase)
	crossing_arm(772, 5.2, 0, false, phase)
	add_wind_zone(817, 845, 5.2, 11.0)
	add_boost_pad(853, 5.2, 0, 4.4)
	build_coast_sea()
	build_beacon(Vector3(-9.5, 2.4, -875))
	add_finish(880, 5.2)


func build_coast_sea() -> void:
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(430, 1260)
	ocean.mesh = plane
	ocean.position = Vector3(0, -2.1, -445)
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://art/coast_water.gdshader")
	ocean.material_override = shader
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)


func build_beacon(at: Vector3) -> void:
	coast_cylinder(at + Vector3.UP * 0.45, 1.0, 3.4, 3.8, Color("#4c5968"))
	for band in range(5):
		var radius := 2.3 - band * 0.18
		coast_cylinder(at + Vector3.UP * (2.15 + band * 2.15), 2.18, radius - 0.18, radius,
			Color("#9f4f4b") if band % 2 == 0 else Color("#e2d4bd"))
	coast_cylinder(at + Vector3.UP * 12.1, 0.38, 2.15, 2.15, Color("#394352"))
	coast_cylinder(at + Vector3.UP * 13.0, 1.65, 1.40, 1.40, Color("#ffe7a4"), true)
	coast_cylinder(at + Vector3.UP * 14.25, 1.25, 0.12, 1.82, Color("#384357"))
	for i in range(8):
		var angle := float(i) * TAU / 8.0
		var post := box(self, Vector3(0.12, 1.8, 0.12), Color("#3d4654"), false)
		post.position = at + Vector3(cos(angle) * 1.44, 13.0, sin(angle) * 1.44)
	beacon = Node3D.new()
	beacon.position = at + Vector3.UP * 13.0
	add_child(beacon)
	var sweep := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.height = 38.0
	cone.top_radius = 0.1
	cone.bottom_radius = 3.8
	cone.radial_segments = 14
	sweep.mesh = cone
	sweep.position.x = 20.0
	sweep.rotation.z = PI / 2.0
	var beam := StandardMaterial3D.new()
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.albedo_color = Color(1.0, 0.77, 0.38, 0.10)
	sweep.material_override = beam
	sweep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(sweep)


func coast_cylinder(at: Vector3, height: float, top: float, bottom: float, tint: Color, lit := false) -> void:
	var shape := CylinderMesh.new()
	shape.height = height
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.radial_segments = 24
	var visual := MeshInstance3D.new()
	visual.mesh = shape
	visual.material_override = make_material(tint, lit)
	visual.position = at
	add_child(visual)


func add_spring_pad(z: float, y: float) -> void:
	spring_pads.append(Vector3(0, y, -z))
	strip(z, y + 0.025, 3.5, 3.2, Color("#6dc8ce"))
	for x: float in [-0.9, 0.0, 0.9]:
		strip(z, y + 0.043, 0.16, 2.1, Color("#ffefb1"), x)


func spring_index(position: Vector3) -> int:
	if garden:
		return garden.spring_index(position)
	for i in spring_pads.size():
		var pad := spring_pads[i]
		if absf(position.z - pad.z) < 1.6 and absf(position.x - pad.x) < 1.75:
			return i
	return -1


func spring_launch_speed(normal_speed: float) -> float:
	return 8.6 if workshop else normal_speed


func spring_forward_impulse(current_speed: float, normal_impulse: float) -> float:
	return maxf(normal_impulse, 10.0 - current_speed) if workshop else normal_impulse


func lane_hurdle(x: float, z: float, y: float, width: float) -> void:
	var base := StaticBody3D.new()
	base.position = Vector3(x, y + 0.33, -z)
	add_child(base)
	obstacle_shell(base, Vector3(width, 0.66, 0.85), Color("#df9864"), true)
	if bridge:
		var open_side := -signf(x)
		snack_guides.append(Vector2(z - 4.0, open_side * 1.8))
		snack_guides.append(Vector2(z + 1.0, open_side * 1.8))


func add_wind_zone(start: float, end: float, y: float, force: float) -> void:
	gusts.append(Vector3(start, end, force))
	for z in range(int(start), int(end), 3):
		var arrow := box(self, Vector3(2.55, 0.025, 0.22), Color("#72b9df"), false, true)
		arrow.position = Vector3(0, y + 0.02, -z)
		arrow.rotation.y = signf(force) * 0.42


func wind_at(z: float) -> float:
	for gust in gusts:
		if z >= gust.x and z <= gust.y:
			return gust.z
	return 0.0


func market_target(z: float, fallback: float) -> float:
	for stall in market_obstacles:
		if stall.x - z >= -1.2 and stall.x - z < 12.0:
			return -stall.y * 1.9
	return fallback


func add_crossing_gate(z: float, floor_y: float, phase: float) -> void:
	snack_gate_distances.append(z)
	var body := moving_box(Vector3(0, floor_y + 0.42, -z), Vector3(2.75, 0.84, 0.75), DANGER)
	configure_motion(body, 2.2, 0.92, phase + z * 0.12)
	strip(z, floor_y + 0.015, 7.7, 0.16, DANGER)


func add_boost_pad(z: float, floor_y: float, x: float, width: float) -> void:
	strip(z, floor_y + 0.015, width, 2.4, BOOST, x)
	boosts.append(sensor(Vector3(x, floor_y + 0.65, -z), Vector3(width, 1.4, 2.4)))
	snack_guides.append(Vector2(z - 2.5, x - center_at(z - 2.5)))


func add_rainbow_gate(z: float, floor_y: float) -> void:
	var colors := [Color("#ad89ed"), Color("#83a6ff"), Color("#61d9f3"), Color("#83e4a3"),
		Color("#ffe483"), Color("#ffc075"), Color("#fa879f")]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in colors.size():
		var inner := 2.91 + 0.145 * band
		var outer := inner + 0.145
		for i in 24:
			var a := PI * i / 24.0
			var b := PI * (i + 1) / 24.0
			var from := Vector3(cos(a), sin(a), 0)
			var to := Vector3(cos(b), sin(b), 0)
			for point: Vector3 in [from * inner, to * inner, to * outer, from * inner, to * outer, from * outer]:
				surface.set_color(colors[band])
				surface.add_vertex(point)
	var arch := MeshInstance3D.new()
	arch.mesh = surface.commit()
	arch.position = Vector3(0, floor_y + 0.035, -z)
	arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tint.vertex_color_use_as_albedo = true
	arch.material_override = tint
	add_child(arch)
	for index in 3:
		strip(z - index * 1.05, floor_y + 0.024, 0.9 - index * 0.17, 0.28, Color("#fff399"))
	var gate := sensor(Vector3(0, floor_y + 1.6, -z), Vector3(RAINBOW_GATE_HALF_WIDTH * 2.0, 3.2, 0.65))
	gate.set_meta("passed_racers", {})
	rainbow_gates.append(gate)
	for approach in [10.0, 5.0, 0.0]:
		snack_guides.append(Vector2(z - approach, -center_at(z - approach)))


func rainbow_gate_impulse(offset: float) -> float:
	var alignment := 1.0 - clampf(absf(offset) / RAINBOW_GATE_HALF_WIDTH, 0.0, 1.0)
	return lerpf(5.2, 11.4, alignment)


func build_pistons(stage: int, phase: float) -> void:
	# Distance and deck height. Keep clear of spring landings and branch entries.
	var placements := [
		[Vector2(214, 0), Vector2(561, 0)],
		[Vector2(61, 0), Vector2(587, 0)],
		[Vector2(76, 0), Vector2(399, 0)],
		[Vector2(111, 0), Vector2(564, 2.2)],
		[Vector2(89, 0), Vector2(464, 0)],
		[Vector2(103, 0), Vector2(618, 0)],
		[Vector2(54, 0), Vector2(748, 5.2)]
	]
	var size := Vector3(2.15, 0.86, 1.0)
	for i in placements[stage].size():
		var spot: Vector2 = placements[stage][i]
		var z := spot.x
		var floor_y := Garden.height(z) if garden else (snow_height(z) if snowy else spot.y)
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := center_at(z) + side * width_at(z) * 0.62
		var body := moving_box(Vector3(x, floor_y + 1.64, -z), size, DANGER)
		add_balloon_hanger(body, size.y * 0.5, i)
		configure_motion(body, 1.12, 1.8 + stage * 0.13, phase + i * PI, Vector3.UP)
		strip(z, floor_y + 0.024, size.x + 0.18, size.z + 0.14, DANGER, x)


func build_air_balloons(stage: int) -> void:
	# Each entry is a distance and its road height. These are away from
	# spring-to-hurdle jumps so a marked spring line remains useful.
	var placements := [
		[Vector2(112, 0), Vector2(200, 0), Vector2(568, 0), Vector2(625, 0), Vector2(882, 0)],
		[Vector2(35, 0), Vector2(124, 0), Vector2(208, 2.8), Vector2(463, 0), Vector2(614, 0)],
		[Vector2(44, 0), Vector2(206, 4.6), Vector2(366, 0), Vector2(422, 0), Vector2(663, 0)],
		[Vector2(82, 0), Vector2(191, 3.2), Vector2(372, 0), Vector2(512, 2.2), Vector2(701, 0)],
		[Vector2(61, 0), Vector2(250, 3.8), Vector2(419, 0), Vector2(581, 2.4), Vector2(706, 0)],
		[Vector2(58, 0), Vector2(232, 0), Vector2(416, 0), Vector2(595, 0), Vector2(756, 0)],
		[Vector2(66, 0), Vector2(266, 4), Vector2(484, 0), Vector2(716, 5.2), Vector2(826, 5.2)]
	]
	var mesh := SphereMesh.new()
	mesh.radius = 0.49
	mesh.height = 0.98
	mesh.radial_segments = 16
	mesh.rings = 8
	var collider := SphereShape3D.new()
	collider.radius = mesh.radius
	var payload := obstacle_material(Color("#526180"))
	for i in placements[stage].size():
		var spot: Vector2 = placements[stage][i]
		var floor_y := Garden.height(spot.x) if stage == 0 else (snow_height(spot.x) if snowy else spot.y)
		var side := -1.0 if i % 2 == 0 else 1.0
		for offset in [0.0, side * 1.24]:
			var body := StaticBody3D.new()
			body.position = Vector3(center_at(spot.x) + offset, floor_y + 2.18, -spot.x)
			add_child(body)
			var hit := CollisionShape3D.new()
			hit.shape = collider
			body.add_child(hit)
			var visual := MeshInstance3D.new()
			visual.mesh = mesh
			visual.material_override = payload
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(visual)
			add_balloon_hanger(body, mesh.radius, i)


func add_balloon_hanger(body: Node3D, payload_top: float, color_index: int) -> void:
	if not hanger_balloon:
		hanger_balloon = SphereMesh.new()
		hanger_balloon.radius = 0.45
		hanger_balloon.height = 1.12
		hanger_balloon.radial_segments = 16
		hanger_balloon.rings = 8
		hanger_rope = BoxMesh.new()
		hanger_rope.size = Vector3(0.037, 0.66, 0.037)
		hanger_rope_material = make_material(Color("#654954"), false)
		for color in [Color("#f05386"), Color("#f3a844")]:
			var latex := make_material(color, false)
			latex.roughness = 0.28
			hanger_colors.append(latex)
	var rope := MeshInstance3D.new()
	rope.mesh = hanger_rope
	rope.position.y = payload_top + 0.32
	rope.material_override = hanger_rope_material
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(rope)
	var balloon := MeshInstance3D.new()
	balloon.mesh = hanger_balloon
	balloon.position.y = payload_top + 1.18
	balloon.material_override = hanger_colors[color_index % hanger_colors.size()]
	balloon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(balloon)


func build_bonus_route(stage: int) -> void:
	# Start, end, and side. The garden uses its existing divided left lane.
	var routes := [Vector3(458, 534, -1), Vector3(315, 342, 1), Vector3(365, 385, -1),
		Vector3(406, 437, 1), Vector3(234, 258, -1), Vector3(607, 634, 1)]
	if stage >= routes.size():
		return
	bonus_route = routes[stage]
	for z in range(int(bonus_route.x), int(bonus_route.y), 3):
		var y := 0.0
		match stage:
			0: y = Garden.height(z)
			4: y = 3.8
			5: y = snow_height(z)
		var offset := bonus_route.z * (3.4 if stage == 0 else 2.55)
		strip(z, y + 0.046, 1.4, 1.3, Color("#e5aaef"), center_at(z) + offset)
		if stage != 0 and z >= bonus_route.x + 6.0 and z <= bonus_route.y - 4.0:
			var divider := toy_block(self, Vector3(0.34, 0.43, 2.55), Color("#a56eb8"), false)
			divider.position = Vector3(center_at(z) + bonus_route.z * 1.38, y + 0.21, -z)
			var body := StaticBody3D.new()
			body.position = divider.position
			add_child(body)
			add_box_collision(body, Vector3(0.34, 0.43, 2.55))


func forward_at(z: float) -> Vector3:
	if garden:
		return Garden.heading(z)
	return Vector3(center_at(z + 1.0) - center_at(z - 1.0), 0, -2).normalized()


func center_at(z: float) -> float:
	if snowy:
		return snow_center(z)
	if garden:
		return Garden.center(z)
	for bend in bend_sections:
		if z > bend.x and z < bend.y:
			return bend_offset(inverse_lerp(bend.x, bend.y, z), bend.z)
	return 0.0


func width_at(z: float) -> float:
	if bridge:
		if z >= 165.0 and z <= 290.0:
			return 3.1
		if z >= 511.0 and z <= 611.0:
			return 3.3
	return Garden.half_width(z) if garden else WIDTH / 2.0


func speed_limit(position: Vector3) -> float:
	var distance := -position.z
	if not garden:
		for bend in bend_sections:
			if distance > bend.x and distance < bend.y:
				if (position.x - center_at(distance)) * bend_outer_side(distance, bend) > WIDTH * 0.36:
					return 5.6
				break
		return 9.6 if workshop else 11.0
	var lateral := position.x - center_at(distance)
	if absf(lateral) > width_at(distance) - 1.08:
		return 7.8
	if distance > Garden.FORK_START and distance < Garden.FORK_END and lateral < -1.65:
		return 13.3
	return 11.0


func advance(delta: float, snack_view_z := 0.0) -> void:
	elapsed += delta
	if beacon:
		beacon.rotation.y = elapsed * 0.42
	for rotor in rotors:
		rotor.rotation.y = elapsed * 1.35 + float(rotor.get_meta("initial_phase"))
	for hammer in hammers:
		hammer.rotation.z = sin(elapsed * 1.25 + float(hammer.get_meta("initial_phase"))) * 0.72
	for visual in collectible_visuals:
		if visual.is_visible_in_tree() and absf(visual.global_position.z - snack_view_z) < 90.0:
			visual.rotate_y(delta * 1.8)
	if garden:
		garden.advance(delta)
	for body in movers:
		body.position = mover_position_at(body, elapsed)


func mover_position_at(body: AnimatableBody3D, time: float) -> Vector3:
	var origin: Vector3 = body.get_meta("origin")
	var travel: Vector3 = body.get_meta("travel")
	var frequency: float = body.get_meta("frequency")
	var phase: float = body.get_meta("phase")
	return origin + travel * sin(time * frequency + phase)


func build_pickups(race_pickups: bool) -> void:
	var spacing := 31.0 if race_pickups else 38.0
	var intervals := ceili((goal_distance - 36.0) / spacing)
	var fish := SphereMesh.new()
	fish.radius = 0.27
	fish.height = 0.54
	fish.radial_segments = 12
	fish.rings = 6
	var tail := BoxMesh.new()
	tail.size = Vector3(0.18, 0.25, 0.12)
	var fish_material := make_material(Color("#f2c879"), true)
	var tail_material := make_material(Color("#ed9f69"), true)
	var distances: Array[float] = []
	for guide in snack_guides:
		distances.append(guide.x)
	for row in intervals + 1:
		var z := lerpf(16.0, goal_distance - 20.0, float(row) / intervals)
		for gate in snack_gate_distances:
			if absf(gate - z) < 2.0:
				z = gate - 4.0
				break
		if not snack_guides.any(func(guide: Vector2): return absf(guide.x - z) < 8.0):
			distances.append(z)
	distances.sort()
	for z in distances:
		var x := snack_line_at(z)
		var at := Vector3(x, pickup_floor_height(z) + 0.98, -z)
		add_pickup(at, fish, tail, fish_material, tail_material)
		# Give the opening pack room to spread before the first obstacle.
		if race_pickups and is_equal_approx(z, 16.0):
			for side: float in [-1.0, 1.0]:
				add_pickup(at + Vector3.RIGHT * side * 1.8, fish, tail, fish_material, tail_material)


func snack_line_at(z: float) -> float:
	var center := center_at(z)
	if garden and z >= Garden.FORK_START and z <= Garden.FORK_END:
		return Garden.lane(z, 1.0)
	var turn := clampf((forward_at(z + 5.0).x - forward_at(z - 5.0).x) * 3.0, -0.9, 0.9)
	var offset := turn
	var distance := 12.0
	for guide in snack_guides:
		var gap := absf(guide.x - z)
		if gap < distance:
			distance = gap
			offset = lerpf(turn, guide.y, 1.0 - smoothstep(0.0, 12.0, gap))
	return center + clampf(offset, -width_at(z) + 1.0, width_at(z) - 1.0)


func pickup_floor_height(z: float) -> float:
	if garden:
		return Garden.height(z)
	if snowy:
		return snow_height(z)
	for section in road_sections:
		if z >= section.x and z <= section.y:
			return lerpf(section.z, section.w, inverse_lerp(section.x, section.y, z))
	return 0.0


func add_pickup(at: Vector3, fish: Mesh, tail: Mesh, fish_material: Material, tail_material: Material) -> void:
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
	var mesh := MeshInstance3D.new()
	mesh.mesh = fish
	mesh.material_override = fish_material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(mesh)
	var fish_tail := MeshInstance3D.new()
	fish_tail.mesh = tail
	fish_tail.material_override = tail_material
	fish_tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(fish_tail)
	fish_tail.position.x = -0.27
	fish_tail.rotation.z = 0.65
	collectibles.append(area)
	collectible_visuals.append(visual)


func track(x: float, start: float, end: float, low: float, high: float, width: float) -> void:
	road_sections.append(Vector4(start, end, low, high))
	var angle := atan2(high - low, end - start)
	var basis := Basis(Vector3.RIGHT, angle)
	var top := Vector3(x, (low + high) / 2, -(start + end) / 2)
	var length := Vector2(end - start, high - low).length()
	var slab := StaticBody3D.new()
	slab.add_to_group("course_floor")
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
		edge.add_to_group("course_wall")
		slab.add_child(edge)
		edge.position = Vector3(side * (width / 2 + 0.14), (AIR_WALL_HEIGHT - 1.0) * 0.5 + 0.27, 0)
		add_box_collision(edge, Vector3(0.76, AIR_WALL_HEIGHT + 1.0, length + 0.40))
		for i in range(count):
			var color_index := 0 if coastal else posmod(roundi(start) + i + (2 if side > 0 else 0), BUMPERS.size())
			var at := Vector3(side * (width / 2 + 0.37), 0.64, -length / 2 + (i + 0.5) * span)
			rail_positions[color_index].append(at)
			if i % (5 if coastal else 3) == 1:
				topper_positions[color_index].append(at + Vector3.UP * 0.59)
	var rail_mesh := RoundedBlock.make(Vector3(0.78, 0.90, span + 0.025))
	var topper_mesh := RoundedBlock.make(Vector3(0.59, 0.48, 0.66))
	for i in BUMPERS.size():
		var tint: Color = Color("#566471") if coastal else BUMPERS[i]
		add_track_instances(slab, rail_mesh, tint, rail_positions[i])
		add_track_instances(slab, topper_mesh, Color("#c2995d") if coastal else tint.darkened(0.10), topper_positions[i])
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
	obstacle_shell(body, size, DANGER, true)
	add_obstacle_trim(body, size)


func sweeper(distance: float, phase: float, frequency: float) -> void:
	var body := moving_box(Vector3(0, 0.42, -distance), Vector3(2.35, 0.84, 0.65), DANGER)
	configure_motion(body, 2.4, frequency, phase)
	strip(distance, 0.014, 7.8, 0.13, DANGER)


func moving_box(at: Vector3, size: Vector3, color: Color) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.position = at
	add_child(body)
	obstacle_shell(body, size, color, true)
	if color == DANGER:
		add_obstacle_trim(body, size)
	else:
		var deck := box(body, Vector3(size.x - 0.28, 0.018, size.z - 0.28), Color("#557872"), false)
		deck.position.y = size.y / 2
	return body


func configure_motion(body: AnimatableBody3D, amplitude: float, frequency: float, phase: float, axis := Vector3.RIGHT) -> void:
	var travel := axis * amplitude
	body.set_meta("origin", body.position)
	body.set_meta("travel", travel)
	body.set_meta("frequency", frequency)
	body.set_meta("phase", phase)
	body.position += travel * sin(phase)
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
	var shell: Mesh = geometry
	if course_theme in [1, 3, 4, 5, 6]:
		var post := CylinderMesh.new()
		post.height = 0.98
		post.bottom_radius = 0.25
		post.top_radius = [0.25, 0.21, 0.25, 0.23, 0.19, 0.08, 0.23][course_theme]
		post.radial_segments = 6 if course_theme == 5 else (8 if course_theme in [1, 4] else 14)
		shell = post
	for row in range(rows):
		var row_offset := rng.randf_range(-0.16, 0.16)
		for lane: float in [-3.0, -1.55, 1.55, 3.0]:
			var body := StaticBody3D.new()
			body.position = Vector3(lane + row_offset, y + 0.525, -distance - row * 1.55)
			add_child(body)
			var part := MeshInstance3D.new()
			part.mesh = shell
			var finish_color: Color = BUMPERS[rng.randi_range(0, BUMPERS.size() - 1)]
			if coastal:
				finish_color = Color("#bc9258") if lane < 0 else Color("#637e8d")
			part.material_override = obstacle_material(finish_color)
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
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_color = KEY_COLORS[stage]
	sun.light_energy = 0.76
	sun.shadow_enabled = true
	add_child(sun)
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
	material.set_shader_parameter("night", 0.36 if coastal else (0.15 if stage == 2 else 0.0))
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	return sky


func obstacle_material(tint: Color) -> ShaderMaterial:
	var palette := [Color("#ffffff"), Color("#d39568"), Color("#dab4f5"), Color("#a67b53"),
		Color("#d58d69"), Color("#a0daf3"), Color("#547085")]
	var shade := tint.lerp(palette[course_theme], 0.64 if course_theme in [3, 5, 6] else 0.32)
	if not obstacle_surfaces.has(shade):
		var material := ShaderMaterial.new()
		material.shader = OBSTACLE_SURFACE
		material.set_shader_parameter("course_theme", course_theme)
		material.set_shader_parameter("base_color", shade)
		obstacle_surfaces[shade] = material
	return obstacle_surfaces[shade]


func obstacle_shell(parent: Node3D, size: Vector3, tint: Color, solid: bool) -> MeshInstance3D:
	var shell: MeshInstance3D
	if bridge and size.x >= 0.8 and size.y >= 0.55:
		if not log_mesh:
			log_mesh = CylinderMesh.new()
			log_mesh.top_radius = 0.5
			log_mesh.bottom_radius = 0.5
			log_mesh.height = 1.0
			log_mesh.radial_segments = 16
		shell = MeshInstance3D.new()
		shell.mesh = log_mesh
		shell.rotation.z = PI * 0.5
		shell.scale = Vector3(size.y, size.x, size.z)
		parent.add_child(shell)
		if solid:
			add_box_collision(parent, size)
	else:
		shell = toy_block(parent, size, tint, solid)
	shell.material_override = obstacle_material(tint)
	return shell


func add_obstacle_trim(body: Node3D, size: Vector3) -> void:
	var trim_colors := [Color("#fff0b5"), Color("#546477"), Color("#f5eefb"), Color("#604638"),
		Color("#ffd2a4"), Color("#d6f6ff"), Color("#f5c57a")]
	var color: Color = trim_colors[course_theme]
	if course_theme in [2, 4, 5]:
		# Glazed bands, canvas hems and frosted caps change the readable silhouette.
		var trim := toy_block(body, Vector3(size.x * 0.93, size.y * 0.22, size.z * 1.03), color, false)
		trim.position.y = size.y * 0.37
	else:
		for side: float in [-1.0, 1.0]:
			var casing := toy_block(body, Vector3(size.x * 0.13, size.y * 1.02, size.z * 1.03), color, false)
			casing.position.x = side * size.x * 0.39
