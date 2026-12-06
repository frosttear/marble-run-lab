extends Node3D

const LENGTH := 914.0
const SPLITS := [213.0, 434.0, 700.0]
const FORK_START := 453.0
const FORK_END := 541.0
# Each pair identifies a chicane by distance and the side containing its opening.
const CHICANES := [Vector2(31, -1), Vector2(57, 1), Vector2(685, -1)]
const MOVING_GATES := [247.0, 331.0, 407.0]
const SPRINGS := [Vector2(163.0, 0.0), Vector2(374.0, -2.5), Vector2(752.0, 0.0),
	Vector2(798.0, 2.15), Vector2(842.0, -2.15)]
# Distance, lateral offset, and shape index for the late-sector obstacles.
const LATE_OBSTACLES := [
	Vector3(462, 5.35, 0), Vector3(485, 1.95, 1), Vector3(505, 5.35, 2), Vector3(532, 1.9, 0),
	Vector3(567, -2.7, 1), Vector3(581, 2.8, 2), Vector3(596, -2.95, 0), Vector3(614, 2.7, 1),
	Vector3(644, -2.85, 2), Vector3(646, 3.2, 0), Vector3(660, 2.9, 1), Vector3(674, -3.0, 0),
	Vector3(709, 2.8, 2), Vector3(725, -3.0, 0), Vector3(737, 2.8, 1), Vector3(762, -3.0, 2),
	Vector3(775, 2.9, 0), Vector3(807, -2.9, 1), Vector3(819, 2.9, 2), Vector3(830, -2.9, 0),
	Vector3(855, 2.8, 1), Vector3(871, -2.9, 2), Vector3(883, 2.85, 0), Vector3(899, -2.8, 1),
]
const OBSTACLE_COLORS := [
	Color("#e36951"), Color("#418bb8"), Color("#e6a63b"),
	Color("#9364b7"), Color("#389c80"), Color("#d36195"),
]
const SPRING_DEPTH := 4.5
const SPRING_WIDTH := 3.4
const SECTION_COLORS := [Color("#dbc2ab"), Color("#8cb9b7"), Color("#b9c990"), Color("#c4a7ca")]
const CENTERS := [
	Vector2(0, 0), Vector2(78, 0), Vector2(132, 17), Vector2(189, -13),
	Vector2(247, 9), Vector2(298, 30), Vector2(352, -6), Vector2(403, 0),
	Vector2(440, 0), Vector2(564, 0), Vector2(616, -25), Vector2(669, 12),
	Vector2(723, -18), Vector2(777, 14), Vector2(825, 29), Vector2(868, 7),
	Vector2(914, 7),
]
const WIDTH := 5.2
const STEP := 2.5
const WALL_HEIGHT := 10.0
const WALL_INSET := 0.32
const WALL_DEPTH := 1.0
const WALL_OVERLAP := 0.16
const COLORS := [Color("#e48680"), Color("#e7ba69"), Color("#78b6a1"), Color("#89b4db"), Color("#b09acd")]
const RoundedBlock := preload("res://art/rounded_block.gd")

var block := RoundedBlock.make(Vector3.ONE)
var marker := BoxMesh.new()
var foliage := SphereMesh.new()
var planter := CylinderMesh.new()
var batches: Dictionary = {}
var palette: Dictionary = {}
var gates: Array[AnimatableBody3D] = []
var pendulums: Array[AnimatableBody3D] = []
var turntables: Array[AnimatableBody3D] = []
var collectibles: Array[Area3D] = []
var collectible_visuals: Array[Node3D] = []
var boosts: Array[Area3D] = []
var stage_clock := 0.0


static func center(z: float) -> float:
	for i in range(1, CENTERS.size()):
		var current: Vector2 = CENTERS[i]
		if z <= current.x:
			var previous: Vector2 = CENTERS[i - 1]
			return lerpf(previous.y, current.y, smoothstep(previous.x, current.x, z))
	return CENTERS[-1].y


static func height(z: float) -> float:
	# Long, mild grades keep the entire route traversable at low speed.
	var ramp := smoothstep(260.0, 310.0, z) - smoothstep(342.0, 397.0, z)
	var hill := smoothstep(630.0, 675.0, z) - smoothstep(718.0, 752.0, z)
	var rollers := 0.52 * sin((z - 742.0) * 0.32) * (smoothstep(742.0, 757.0, z) - smoothstep(851.0, 865.0, z))
	return 2.3 * ramp + 1.6 * hill + rollers


static func half_width(z: float) -> float:
	return WIDTH + 1.9 * (smoothstep(426.0, 452.0, z) - smoothstep(542.0, 563.0, z))


static func heading(z: float) -> Vector3:
	return Vector3(center(z + 1.0) - center(z - 1.0), 0, -2.0).normalized()


static func lane(z: float, side: float) -> float:
	return center(z) + side * 3.45 * (smoothstep(438.0, 453.0, z) - smoothstep(540.0, 556.0, z))


func advance(delta: float) -> void:
	stage_clock += delta
	for visual in collectible_visuals:
		if is_instance_valid(visual):
			visual.rotate_y(delta * 1.8)
	for i in range(gates.size()):
		var z: float = MOVING_GATES[i]
		gates[i].position.x = center(z) + 2.9 * sin(stage_clock * (1.12 + i * 0.17) + i * 2.08)

	for i in range(pendulums.size()):
		pendulums[i].rotation.z = 0.72 * sin(stage_clock * (1.05 + i * 0.19) + i * PI)
	for i in range(turntables.size()):
		turntables[i].rotate_y(delta * (0.85 if i == 0 else -1.18))


func spring_index(position: Vector3) -> int:
	var z := -position.z
	for i in range(SPRINGS.size()):
		var pad: Vector2 = SPRINGS[i]
		if absf(z - pad.x) <= SPRING_DEPTH * 0.5 and absf(position.x - center(z) - pad.y) <= SPRING_WIDTH * 0.5:
			return i
	return -1


func build(deck: Material, seed_value: int) -> void:
	foliage.radial_segments = 12
	foliage.rings = 6
	planter.radial_segments = 14
	planter.top_radius = 0.50
	planter.bottom_radius = 0.43
	planter.height = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "garden"])
	for chunk in range(16):
		var start := -5.0 + chunk * 60.0
		build_road(start, start + 60.0, deck)
		build_props(start, rng)
		flush_props()

	for distance in SPLITS:
		put_gate(distance, Color("#a594d2"))
	fork()
	for i in range(MOVING_GATES.size()):
		build_gate(MOVING_GATES[i], i)
	for pad: Vector2 in SPRINGS:
		build_spring(pad)
	for barrier: Vector2 in CHICANES:
		chicane(barrier.x, barrier.y)
	build_late_obstacles()
	build_pendulum(625.0)
	build_pendulum(892.0)
	build_turntable(606.0)
	build_turntable(863.0)
	build_pickups()
	build_boost_pads()
	build_shortcut_signs()
	build_boost_lane()
	flush_props()


func build_pickups() -> void:
	for i in range(10):
		var z := 30.0 + i * 88.0
		var side := -1.55 if i % 2 == 0 else 1.55
		add_pickup(Vector3(center(z) + side, height(z) + 1.12, -z))
		z += 3.2
		add_pickup(Vector3(center(z) + side, height(z) + 1.12, -z))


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
	var fish := SphereMesh.new()
	fish.radius = 0.28
	fish.height = 0.56
	var body := MeshInstance3D.new()
	body.mesh = fish
	body.material_override = pickup_material(Color("#f2c879"))
	visual.add_child(body)
	var tail := SphereMesh.new()
	tail.radius = 0.14
	tail.height = 0.28
	var fin := MeshInstance3D.new()
	fin.mesh = tail
	fin.position.x = -0.28
	fin.scale = Vector3(0.8, 1.2, 0.5)
	fin.material_override = pickup_material(Color("#ed9f69"))
	visual.add_child(fin)
	collectibles.append(area)
	collectible_visuals.append(visual)


func pickup_material(tint: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = tint
	result.roughness = 0.25
	result.metallic = 0.25
	result.emission_enabled = true
	result.emission = tint
	result.emission_energy_multiplier = 0.5
	return result


func build_shortcut_signs() -> void:
	for z in [446.0, 470.0, 525.0, 548.0]:
		var p := Vector3(lane(z, -1.0), height(z) + 2.2, -z)
		put(block, p, Vector3(1.35, 0.38, 0.18), Color("#7bd9aa"))
		for arrow in range(3):
			put(marker, p + Vector3(0, 0, -0.12 - arrow * 0.18), Vector3(0.24, 0.08, 0.12), Color("#fff2ad"))


func build_boost_lane() -> void:
	for z in [457.0, 469.0, 481.0, 493.0, 505.0, 517.0, 529.0]:
		var p := Vector3(lane(z, -1.0), height(z) + 0.045, -z)
		put(marker, p, Vector3(3.35, 0.04, 4.3), Color("#60e7be"))
		put(marker, p + Vector3(0, 0.04, 0), Vector3(0.28, 0.04, 2.5), Color("#eaffc6"))


func build_boost_pads() -> void:
	for z in [181.0, 291.0, 468.0, 632.0, 786.0]:
		var side := -3.35 if z >= FORK_START and z <= FORK_END else 0.0
		var x := center(z) + side
		var area := Area3D.new()
		area.position = Vector3(x, height(z) + 0.56, -z)
		area.collision_layer = 0
		area.collision_mask = 2
		var hit := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(3.0, 1.3, 2.8)
		hit.shape = shape
		area.add_child(hit)
		add_child(area)
		boosts.append(area)
		for arrow in range(3):
			put(marker, Vector3(x, height(z) + 0.085, -z - (arrow - 1) * 0.72), Vector3(1.8, 0.045, 0.18), Color("#63e8bd"))


func build_road(start: float, end: float, deck: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walls := StaticBody3D.new()
	walls.name = "AirWalls"
	walls.add_to_group("course_wall")
	add_child(walls)
	var shoulders := SurfaceTool.new()
	shoulders.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(roundi((end - start) / STEP)):
		var a := start + i * STEP
		var b := a + STEP
		quad(surface, edge(a, -1, 0.0), edge(a, 1, 0.0), edge(b, 1, 0.0), edge(b, -1, 0.0))
		for side: float in [-1.0, 1.0]:
			var front := edge(a, side, 0.0)
			var back := edge(b, side, 0.0)
			var inset_front := edge(a, side, -1.08) + Vector3.UP * 0.012
			var inset_back := edge(b, side, -1.08) + Vector3.UP * 0.012
			var lift := Vector3.UP * 0.012
			if side < 0:
				quad(shoulders, front + lift, inset_front, inset_back, back + lift)
			else:
				quad(shoulders, inset_front, front + lift, back + lift, inset_back)
			add_air_wall(walls, front, back, side)
	surface.generate_normals()
	var mesh := surface.commit()
	var road := MeshInstance3D.new()
	road.mesh = mesh
	road.material_override = deck
	add_child(road)
	shoulders.generate_normals()
	var trim := MeshInstance3D.new()
	trim.mesh = shoulders.commit()
	var distance := (start + end) * 0.5
	var section := int(distance >= SPLITS[0]) + int(distance >= SPLITS[1]) + int(distance >= SPLITS[2])
	trim.material_override = material(SECTION_COLORS[section].darkened(0.20))
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trim)
	var collision := mesh.get_faces()
	if start < 0:
		var left := edge(-3.5, -1, 0.0)
		var right := edge(-3.5, 1, 0.0)
		collision.append_array([left, right, right + Vector3.UP * 5.5, left, right + Vector3.UP * 5.5, left + Vector3.UP * 5.5])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(collision)
	var body := StaticBody3D.new()
	body.add_to_group("course_floor")
	var hit := CollisionShape3D.new()
	hit.shape = shape
	body.add_child(hit)
	add_child(body)


func add_air_wall(parent: StaticBody3D, front: Vector3, back: Vector3, side: float) -> void:
	# Extend both ends so curved pieces and independently built chunks overlap.
	var overlap := (back - front).normalized() * WALL_OVERLAP
	var wall := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for endpoint: Vector3 in [front - overlap, back + overlap]:
		var inner := endpoint - Vector3.RIGHT * side * WALL_INSET
		var outer := inner + Vector3.RIGHT * side * WALL_DEPTH
		points.append_array([inner - Vector3.UP, outer - Vector3.UP,
			inner + Vector3.UP * WALL_HEIGHT, outer + Vector3.UP * WALL_HEIGHT])
	wall.points = points
	var collider := CollisionShape3D.new()
	collider.shape = wall
	parent.add_child(collider)


func edge(z: float, side: float, inset: float) -> Vector3:
	return Vector3(center(z) + side * (half_width(z) + inset), height(z), -z)


func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a, c, b, a, d, c]:
		surface.add_vertex(p)


func build_props(start: float, rng: RandomNumberGenerator) -> void:
	for i in range(24):
		var z := start + STEP * (i + 0.5)
		var tangent := heading(z)
		for side: float in [-1, 1]:
			var rail := edge(z, side, 0.30) + Vector3.UP * 0.37
			put(block, rail, Vector3(0.74, 0.76, 2.7), COLORS[posmod(i + roundi(start / 10.0) + (2 if side > 0 else 0), COLORS.size())], atan2(-tangent.x, -tangent.z))
		if i % 2 == 0:
			put(marker, Vector3(center(z), height(z) + 0.024, -z), Vector3(0.12, 0.021, 1.4), Color("#a894c7"), atan2(-tangent.x, -tangent.z))
		if i % 5 == 3:
			var side := -1.0 if i % 2 == 0 else 1.0
			var origin := edge(z, side, rng.randf_range(2.6, 5.7))
			origin.y -= 0.39
			var tint: Color = COLORS[rng.randi_range(0, COLORS.size() - 1)]
			put(planter, origin + Vector3.UP * 0.1, Vector3(2.1, 0.78, 2.1), tint)
			put(planter, origin + Vector3.UP * 1.29, Vector3(0.19, 1.72, 0.19), Color("#967467"))
			put(foliage, origin + Vector3.UP * 2.21, Vector3(1.83, 1.47, 1.76), tint.lerp(Color("#83b18a"), 0.68))
			put(block, origin + Vector3(side * 2.3, 0.30, -1.4), Vector3(1.3, 1.25, 1.6), tint, rng.randf_range(-0.3, 0.3))
	# Low garden bed underneath each section, clear of the driving surface.
	var distance := start + 30.0
	var section := int(distance >= SPLITS[0]) + int(distance >= SPLITS[1]) + int(distance >= SPLITS[2])
	put(marker, Vector3(center(distance), -1.5, -distance), Vector3(84, 0.28, 60.08), SECTION_COLORS[section])


func fork() -> void:
	for i in range(22):
		var z := FORK_START + (FORK_END - FORK_START) * (i + 0.5) / 22.0
		var width := lerpf(0.31, 2.3, smoothstep(0.0, 15.0, z - FORK_START) * smoothstep(0.0, 15.0, FORK_END - z))
		put(block, Vector3(center(z), height(z) + 0.41, -z), Vector3(width, 0.82, 4.05), Color("#d49fbd"))
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(width, 0.82, 4.03)
		collider.shape = shape
		body.add_child(collider)
		body.position = Vector3(center(z), height(z) + 0.41, -z)
		add_child(body)
		for side: float in [-1, 1]:
			var tint := Color("#79b398") if side < 0 else Color("#c394a5")
			put(marker, Vector3(lane(z, side), height(z) + 0.024, -z), Vector3(0.26, 0.02, 1.45), tint)
	# A narrower inside approach leads to the faster green lane.
	for z: float in [446, 475, 496, 516]:
		var side := -1.0 if z == 446.0 else 1.0
		var body := StaticBody3D.new()
		body.position = Vector3(lane(z, side) + (0.91 if z == 446.0 else -1.32), height(z) + 0.49, -z)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.3, 0.98, 1.24)
		collision.shape = shape
		body.add_child(collision)
		add_child(body)
		put(block, body.position, shape.size, Color("#e4ac6f"))


func build_pendulum(z: float) -> void:
	var base := Vector3(center(z), height(z), -z)
	var pivot := AnimatableBody3D.new()
	pivot.position = base + Vector3.UP * 4.0
	add_child(pivot)
	var frame := Color("#62639a")
	for side: float in [-1.0, 1.0]:
		put(block, base + Vector3(side * 4.75, 2.0, 0), Vector3(0.55, 4.15, 0.65), frame)
	put(block, base + Vector3.UP * 4.0, Vector3(10.0, 0.46, 0.66), frame)
	mechanism_box(pivot, Vector3.DOWN * 1.62, Vector3(0.26, 3.24, 0.30), Color("#c7a15d"))
	mechanism_box(pivot, Vector3.DOWN * 3.34, Vector3(1.65, 1.28, 1.25), Color("#f37e62"))
	pendulums.append(pivot)


func build_turntable(z: float) -> void:
	var base := Vector3(center(z), height(z), -z)
	var rotor := AnimatableBody3D.new()
	rotor.position = base
	add_child(rotor)
	var deck := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.65
	disc.bottom_radius = 2.65
	disc.height = 0.24
	deck.mesh = disc
	deck.material_override = material(Color("#607ebc"))
	rotor.add_child(deck)
	var hit := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = disc.top_radius
	shape.height = disc.height
	hit.shape = shape
	rotor.add_child(hit)
	mechanism_box(rotor, Vector3.UP * 0.42, Vector3(4.8, 0.56, 0.40), Color("#f8b654"))
	for side: float in [-1.0, 1.0]:
		mechanism_box(rotor, Vector3(side * 2.2, 0.47, 0), Vector3(0.46, 0.63, 0.55), Color("#f5e1a5"))
	turntables.append(rotor)


func mechanism_box(body: AnimatableBody3D, at: Vector3, size: Vector3, tint: Color) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = block
	visual.position = at
	visual.scale = size
	visual.material_override = material(tint)
	body.add_child(visual)
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	hit.position = at
	body.add_child(hit)


func build_late_obstacles() -> void:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 20
	cylinder.height = 1.0
	# A six-sided column shares its visible outline with the convex collider.
	var hex_mesh := CylinderMesh.new()
	hex_mesh.radial_segments = 6
	hex_mesh.height = 1.0
	var hex_shape := hex_mesh.create_convex_shape()
	for i in range(LATE_OBSTACLES.size()):
		var entry: Vector3 = LATE_OBSTACLES[i]
		var size := Vector3(1.65, 1.08, 1.65)
		var mesh: Mesh = cylinder
		var collision: Shape3D
		var yaw := 0.0
		match int(entry.z):
			0:
				var drum := CylinderShape3D.new()
				drum.radius = size.x * 0.5
				drum.height = size.y
				collision = drum
			1:
				mesh = hex_mesh
				size = Vector3(1.65, 1.42, 1.65)
				var prism := ConvexPolygonShape3D.new()
				var points := PackedVector3Array()
				for point in hex_shape.points:
					points.append(point * size)
				prism.points = points
				collision = prism
				yaw = PI / 6.0
			2:
				mesh = block
				size = Vector3(2.32, 0.76, 1.04)
				var beam := BoxShape3D.new()
				beam.size = size
				collision = beam
				yaw = 0.42 * signf(entry.y)
		var at := Vector3(center(entry.x) + entry.y, height(entry.x) + size.y * 0.5 - 0.09, -entry.x)
		var body := StaticBody3D.new()
		body.position = at
		body.rotation.y = yaw
		var hit := CollisionShape3D.new()
		hit.shape = collision
		body.add_child(hit)
		add_child(body)
		var tint: Color = OBSTACLE_COLORS[i % OBSTACLE_COLORS.size()]
		put(mesh, at, size, tint, yaw)
		put(mesh, at + Vector3.UP * (size.y * 0.5 + 0.02),
			Vector3(size.x * 0.67, 0.08, size.z * 0.67), tint.lightened(0.42), yaw)


func build_gate(distance: float, index: int) -> void:
	var gate := AnimatableBody3D.new()
	gate.position = Vector3(center(distance), height(distance) + 0.48, -distance)
	var size := Vector3(2.86, 0.86, 1.12)
	var shape := BoxShape3D.new()
	shape.size = size
	var hit := CollisionShape3D.new()
	hit.shape = shape
	gate.add_child(hit)
	var face := MeshInstance3D.new()
	face.mesh = block
	face.scale = size
	face.material_override = material(Color("#e18f79") if index % 2 == 0 else Color("#b48bc5"))
	gate.add_child(face)
	add_child(gate)
	gates.append(gate)
	var y := height(distance)
	put(marker, Vector3(center(distance), y + 0.035, -distance),
		Vector3(half_width(distance) * 1.93, 0.03, 0.26), Color("#c48372"))


func build_spring(pad: Vector2) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var start := pad.x - SPRING_DEPTH * 0.5 + i * SPRING_DEPTH / 6.0
		var end := start + SPRING_DEPTH / 6.0
		var half := SPRING_WIDTH * 0.5
		quad(surface,
			Vector3(center(start) + pad.y - half, height(start) + 0.055, -start),
			Vector3(center(start) + pad.y + half, height(start) + 0.055, -start),
			Vector3(center(end) + pad.y + half, height(end) + 0.055, -end),
			Vector3(center(end) + pad.y - half, height(end) + 0.055, -end))
	surface.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.material_override = material(Color("#4c9c99"))
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	for row: float in [-1.04, 0.0, 1.04]:
		for side: float in [-1.0, 1.0]:
			var z := pad.x + row
			put(marker, Vector3(center(z) + pad.y + side * 0.41, height(z) + 0.087, -z),
				Vector3(1.05, 0.028, 0.16), Color("#ffefb1"), side * 0.42)


func chicane(z: float, open_side: float) -> void:
	var tint := Color("#e29077")
	var size := Vector3(6.15, 0.88, 1.1)
	var at := Vector3(center(z) - open_side * 1.98, height(z) + 0.44, -z)
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var collision := BoxShape3D.new()
	collision.size = size
	collider.shape = collision
	body.position = at
	body.add_child(collider)
	add_child(body)
	put(block, at, size, tint)
	for i in range(5):
		put(marker, at + Vector3(-2.4 + 1.2 * i, 0, 0.555), Vector3(0.23, 0.27, 0.01), Color("#fff0de"))
	for i in range(5):
		var marking := z - 10 + i * 1.57
		var position := Vector3(center(marking) + open_side * 2.7, height(marking) + 0.025, -marking)
		put(marker, position, Vector3(0.49, 0.02, 0.69), Color("#87ae99"))


func put_gate(z: float, tint: Color) -> void:
	for side: float in [-1, 1]:
		var p := edge(z, side, 0.35)
		put(block, p + Vector3.UP * 1.52, Vector3(0.62, 3.3, 0.58), tint)
	put(block, Vector3(center(z), height(z) + 3.44, -z), Vector3(half_width(z) * 2 + 1.35, 0.48, 0.59), tint)
	put(marker, Vector3(center(z), height(z) + 0.025, -z), Vector3(half_width(z) * 2, 0.022, 0.65), tint)


func put(mesh: Mesh, at: Vector3, size: Vector3, tint: Color, yaw := 0.0) -> void:
	var key := [mesh.get_instance_id(), tint]
	if not batches.has(key):
		batches[key] = {"mesh": mesh, "tint": tint, "transforms": []}
	var basis := Basis(Vector3.UP, yaw).scaled_local(size)
	batches[key]["transforms"].append(Transform3D(basis, at))


func flush_props() -> void:
	for batch: Dictionary in batches.values():
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = batch.mesh
		instances.instance_count = batch.transforms.size()
		for i in range(instances.instance_count):
			instances.set_instance_transform(i, batch.transforms[i])
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = instances
		visual.material_override = material(batch.tint)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(visual)
	batches.clear()


func material(tint: Color) -> StandardMaterial3D:
	if not palette.has(tint):
		var result := StandardMaterial3D.new()
		result.albedo_color = tint
		result.roughness = 0.73
		palette[tint] = result
	return palette[tint]
