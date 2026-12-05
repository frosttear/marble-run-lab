extends Node3D

const RoundedBlock := preload("res://art/rounded_block.gd")
const TOYS = ["#de929a", "#80bdb5", "#eac482", "#a4a4d9", "#8cb5d3"]
var toy_brick := RoundedBlock.make(Vector3.ONE)

var materials: Dictionary = {}
var cube := BoxMesh.new()
var rounded := SphereMesh.new()
var wheel := TorusMesh.new()
var branch_mesh := CylinderMesh.new()
var rock_meshes: Array[ArrayMesh] = []
var shard_mesh: ArrayMesh
var rotors: Array[Node3D] = []
var rng := RandomNumberGenerator.new()


func build(stage: int, run_seed: int) -> void:
	rng.seed = hash([run_seed, stage, "scenery"])
	for i in range(4):
		rock_meshes.append(make_landform(false))
	if stage == 6:
		build_coast()
		batch_static_props()
		return
	shard_mesh = make_landform(true)
	branch_mesh.radial_segments = 7
	branch_mesh.top_radius = 0.32
	branch_mesh.bottom_radius = 0.5
	branch_mesh.height = 1.0
	rounded.radial_segments = 14
	rounded.rings = 7
	wheel.inner_radius = 0.43
	wheel.outer_radius = 0.50
	wheel.rings = 24
	wheel.ring_segments = 8
	shape(cube, Vector3(0, -3.58, -27), Vector3(170, 0.42, 145), "#69b8bb" if stage == 3 else "#e8e0d3")
	for side: float in [-1.0, 1.0]:
		for i in range(11):
			var x := side * rng.randf_range(11.0, 22.0)
			var z := 5.0 - i * 6.6
			var stack := rng.randi_range(1, 3)
			for j in range(stack):
				var height := rng.randf_range(1.1, 1.75)
				var block := shape(toy_brick, Vector3(x, -2.65 + j * 1.14, z),
					Vector3(rng.randf_range(2.0, 3.6), height, 2.5),
					TOYS[posmod(i + j + stage * 2, TOYS.size())])
				block.rotation.y = rng.randf_range(-0.32, 0.32)
		for i in range(6):
			var near := Vector3(side * rng.randf_range(5.8, 8.5), -2.1 - rng.randf_range(0.1, 0.7), 1.0 - i * 10.5)
			var far := near + Vector3(side * rng.randf_range(6.0, 12.0), rng.randf_range(-0.7, 0.65), -6)
			match stage:
				0:
					garden(near, rng.randf_range(0.85, 1.25), i % 2 == 0)
					garden(far, rng.randf_range(1.5, 2.1), i % 2 != 0)
				1:
					machine(near, i % 2 == 0)
					shape(rock_meshes[i % rock_meshes.size()], far + Vector3.DOWN * 3,
						Vector3(3.5, 8, 3.5), "#284252")
					shape(cube, far + Vector3.UP * 0.4, Vector3(2.7, 0.24, 2.7), "#80b7bb")
				2:
					crystals(near, 1.0, side)
					crystals(far, 1.75, -side)
				3:
					garden(near + Vector3.UP * 0.6, 1.2, false)
					shape(rock_meshes[i % rock_meshes.size()], far,
						Vector3(5.0, 5.5, 7.0), "#66846f")
				4:
					var roof := shape(cube, far + Vector3.UP * 1.8, Vector3(7, 0.45, 8), "#d79475")
					shape(cube, roof.position + Vector3.DOWN * 4.8, Vector3(6.4, 9, 7.4), "#887595")
					for window_z: float in [-2.2, 0.0, 2.2]:
						shape(cube, roof.position + Vector3(-side * 3.23, -1.25, window_z),
							Vector3(0.08, 0.66, 0.81), "#fee5a2", true)
				5:
					shape(rock_meshes[i % rock_meshes.size()], far, Vector3(8, 11, 9), "#a6c3df")
					shape(rounded, near, Vector3(3.2, 1.15, 2.8), "#eef6ff")

	if stage == 2:
		var halo := shape(wheel, Vector3(2, 4.6, -64), Vector3.ONE * 10, "#ffbb91", true)
		halo.rotation.x = PI / 2.0
		halo.rotation.z = 0.27
	batch_static_props()


func build_coast() -> void:
	var slate := ["#3a495b", "#596574", "#4a5967"]
	for i in range(8):
		var z := -i * 15.5
		var cliff := shape(rock_meshes[i % 4], Vector3(-34 + rng.randf_range(-3, 2), -3.1, z),
			Vector3(19.0, rng.randf_range(14.0, 22.0), 23.0), slate[i % slate.size()])
		cliff.rotation.y = rng.randf_range(-0.21, 0.22)
		var reef := shape(rock_meshes[(i + 1) % 4], Vector3(21.5 + rng.randf_range(2, 11), -2.5, z - 7),
			Vector3(7.5, rng.randf_range(2.2, 6.8), 10.2), slate[(i + 1) % slate.size()])
		reef.rotation.y = rng.randf_range(-0.8, 0.8)
		shape(rock_meshes[(i + 2) % 4], reef.position + Vector3(5.2, 0, 3.8),
			Vector3(4.5, 2.2, 4.0), "#738189")
	# Fixed harbor lights mark the shoreline without adding real-time lights.
	for z: float in [-10, -43, -77, -103]:
		shape(cube, Vector3(6.1, -0.7, z), Vector3(0.18, 2.4, 0.18), "#374353")
		shape(cube, Vector3(6.1, 0.59, z), Vector3(0.28, 0.28, 0.23), "#ffd795", true)


func batch_static_props() -> void:
	var groups: Dictionary = {}
	for child in get_children():
		var part := child as MeshInstance3D
		if not part:
			continue
		var key := [part.mesh.get_instance_id(), part.material_override.get_instance_id()]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)

	for parts: Array in groups.values():
		if parts.size() < 3:
			continue
		var first: MeshInstance3D = parts.front()
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = first.mesh
		instances.instance_count = parts.size()
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = instances
		batch.material_override = first.material_override
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in range(parts.size()):
			instances.set_instance_transform(i, parts[i].transform)
			parts[i].queue_free()
		add_child(batch)


func _process(delta: float) -> void:
	for rotor in rotors:
		rotor.rotate_z(delta * float(rotor.get_meta("speed")))


func garden(at: Vector3, size: float, gold: bool) -> void:
	var rock := shape(toy_brick, at + Vector3.DOWN * (size * 0.37), Vector3(3.7, 1.1, 3.7) * size, "#d9ba9e")
	rock.rotation.y = rng.randf_range(0, TAU)
	shape(rounded, at + Vector3.DOWN * (0.04 * size), Vector3(4.0, 0.73, 3.7) * size, "#65906e")
	var trunk_base := at + Vector3.UP * (0.25 * size)
	var trunk_tip := at + Vector3(0.16, 2.1, 0.10) * size
	branch(trunk_base, trunk_tip, 0.24 * size)
	for i in range(5):
		var angle := i * TAU / 5.0 + rng.randf_range(-0.24, 0.24)
		var tip := trunk_tip + Vector3(cos(angle), rng.randf_range(-0.32, 0.48), sin(angle)) * (size * 0.83)
		branch(trunk_base.lerp(trunk_tip, 0.60 + i * 0.075), tip, 0.105 * size)
		var color: String = ["#cf9476", "#f0a98c", "#e5b39c"][i % 3] if gold else ["#5a947f", "#75af87", "#8eb28c"][i % 3]
		var width := rng.randf_range(1.25, 1.82)
		shape(rounded, tip + Vector3.UP * (0.24 * size), Vector3(width, width * 0.74, width) * size, color)

	for i in range(5):
		var angle := i * TAU / 5.0 + rng.randf_range(-0.25, 0.25)
		var at_flower := at + Vector3(cos(angle) * 1.23, 0.31, sin(angle) * 1.05) * size
		shape(rounded, at_flower, Vector3(0.41, 0.22, 0.41) * size, "#4d8066")
		shape(rounded, at_flower + Vector3(0.10, 0.14, 0) * size,
			Vector3(0.16, 0.14, 0.16) * size, "#ffd477" if gold else "#f3c1ae")


func branch(start: Vector3, end: Vector3, width: float) -> void:
	var twig := shape(branch_mesh, (start + end) * 0.5, Vector3(width, start.distance_to(end), width), "#6e5050")
	twig.quaternion = Quaternion(Vector3.UP, (end - start).normalized())


func machine(at: Vector3, orange: bool) -> void:
	var light := "#ffb472" if orange else "#81e7db"
	shape(cube, at + Vector3.DOWN * 2.7, Vector3(2.7, 5.4, 2.8), "#577986")
	shape(cube, at, Vector3(3.1, 0.36, 3.1), "#80b7bb")
	shape(cube, at + Vector3.UP * 0.65, Vector3(0.46, 1.45, 0.54), "#385266")
	var rim := shape(wheel, at + Vector3.UP * 2.0, Vector3.ONE * 2.7, light, true)
	rim.rotation.x = PI / 2
	var inner := shape(wheel, at + Vector3.UP * 2.0, Vector3.ONE * 2.2, "#527880")
	inner.rotation.x = PI / 2
	var rotor := Node3D.new()
	add_child(rotor)
	rotor.position = at + Vector3.UP * 2.0
	rotor.set_meta("speed", rng.randf_range(0.65, 1.05) * (1.0 if orange else -1.0))
	rotors.append(rotor)
	for i in range(4):
		var blade := shape(cube, Vector3.ZERO, Vector3(1.82, 0.17, 0.13), "#69919a")
		blade.rotation.z = i * PI / 4
		blade.reparent(rotor, false)
	shape(rounded, at + Vector3(0, 2.0, 0.12), Vector3.ONE * 0.4, light, true)


func crystals(at: Vector3, size: float, side: float) -> void:
	var rock := shape(rock_meshes[rng.randi_range(0, rock_meshes.size() - 1)],
		at + Vector3.DOWN * (size * 0.65), Vector3(3.0, 3.0, 3.2) * size, "#50476e")
	rock.rotation.y = rng.randf_range(0, TAU)
	shape(rounded, at + Vector3.UP * (0.13 * size), Vector3(2.6, 0.5, 2.6) * size, "#7771a3")
	for i in range(3):
		var position := at + Vector3((float(i) - 1.0) * 0.58, 0.82 + 0.34 * i, 0.20 * i) * size
		var crystal := shape(shard_mesh, position, Vector3(0.65, 1.95 + i * 0.27, 0.67) * size, "#9c99f1" if i == 1 else "#d884b4", i == 1)
		crystal.rotation.z = side * (i - 1.2) * 0.31
		crystal.rotation.y = rng.randf_range(0, TAU)


func shape(mesh: Mesh, at: Vector3, size: Vector3, tint: String, light := false) -> MeshInstance3D:
	if not materials.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(tint)
		material.roughness = 0.81
		material.emission_enabled = light
		material.emission = Color(tint)
		material.emission_energy_multiplier = 0.25
		materials[tint] = material
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = materials[tint]
	model.position = at
	model.scale = size
	# Keep distant meshes out of the directional shadow pass.
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	return model


func make_landform(crystal: bool) -> ArrayMesh:
	var sides := 6 if crystal else 11
	var levels := [-0.52, -0.33, 0.31, 0.56] if crystal else [-0.66, -0.44, -0.12, 0.20, 0.29]
	var widths := [0.06, 0.47, 0.49, 0.01] if crystal else [0.07, 0.27, 0.48, 0.50, 0.16]
	var slices: Array[PackedVector3Array] = []
	for row in range(levels.size()):
		var ring := PackedVector3Array()
		for i in range(sides):
			var angle := TAU * i / sides + (row * 0.18 if not crystal else 0.0)
			var width: float = widths[row] * rng.randf_range(0.81, 1.19)
			var y: float = levels[row] + rng.randf_range(-0.04, 0.04)
			ring.append(Vector3(cos(angle) * width, y, sin(angle) * width))
		slices.append(ring)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for row in range(slices.size() - 1):
		for i in range(sides):
			var next := (i + 1) % sides
			for vertex: Vector3 in [
				slices[row][i], slices[row + 1][next], slices[row + 1][i],
				slices[row][i], slices[row][next], slices[row + 1][next],
			]:
				surface.add_vertex(vertex)
	for i in range(sides):
		var next := (i + 1) % sides
		surface.add_vertex(Vector3(0, levels[-1], 0))
		surface.add_vertex(slices[-1][i])
		surface.add_vertex(slices[-1][next])
		surface.add_vertex(Vector3(0, levels[0], 0))
		surface.add_vertex(slices[0][next])
		surface.add_vertex(slices[0][i])
	surface.generate_normals()
	return surface.commit()
