extends Node3D

var materials: Dictionary = {}
var cube := BoxMesh.new()
var rounded := SphereMesh.new()
var wheel := TorusMesh.new()


func build(stage: int) -> void:
	rounded.radial_segments = 10
	rounded.rings = 5
	wheel.inner_radius = 0.43
	wheel.outer_radius = 0.50
	wheel.rings = 24
	wheel.ring_segments = 8
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + stage
	for side: float in [-1.0, 1.0]:
		for i in range(6):
			var near := Vector3(side * rng.randf_range(5.8, 8.5), -2.2 - rng.randf_range(0.2, 1.6), 1.0 - i * 10.5)
			var far := near + Vector3(side * rng.randf_range(6.0, 12.0), rng.randf_range(-3.0, 0.8), -6)
			match stage:
				0:
					garden(near, rng.randf_range(0.85, 1.25), i % 2 == 0)
					garden(far, rng.randf_range(1.5, 2.1), i % 2 != 0)
				1:
					machine(near, i % 2 == 0)
					shape(cube, far + Vector3.DOWN * 3, Vector3(3.5, 8, 3.5), "#284252")
				2:
					crystals(near, 1.0, side)
					crystals(far, 1.75, -side)
	if stage == 2:
		var halo := shape(wheel, Vector3(2, 4.6, -64), Vector3.ONE * 10, "#ffbb91", true)
		halo.rotation.x = PI / 2.0
		halo.rotation.z = 0.27


func garden(at: Vector3, size: float, gold: bool) -> void:
	shape(rounded, at + Vector3.DOWN * (size * 1.52), Vector3(4.7, 3.8, 4.4) * size, "#60545f")
	shape(rounded, at, Vector3(4.3, 1.12, 4.0) * size, "#739b6b")
	var crown := "#e49380" if gold else "#7cad8c"
	shape(cube, at + Vector3.UP * (1.26 * size), Vector3(0.25, 2.4, 0.25) * size, "#705055")
	shape(rounded, at + Vector3.UP * (2.47 * size), Vector3(2.6, 2.2, 2.4) * size, crown)
	shape(rounded, at + Vector3(-0.65, 2.12, 0.37) * size, Vector3(1.8, 1.4, 1.7) * size, crown)
	shape(rounded, at + Vector3(0.83, 2.28, 0.22) * size, Vector3(1.55, 1.40, 1.4) * size, crown)
	for i in range(4):
		var angle := i * TAU / 4.0
		var offset := Vector3(cos(angle), 0.49, sin(angle)) * size
		shape(rounded, at + offset, Vector3(0.47, 0.26, 0.47) * size, "#ffd477" if gold else "#f3c1ae")


func machine(at: Vector3, orange: bool) -> void:
	var light := "#ffb472" if orange else "#81e7db"
	shape(cube, at + Vector3.DOWN * 2.7, Vector3(2.7, 5.4, 2.8), "#2c465a")
	shape(cube, at, Vector3(3.1, 0.36, 3.1), "#51848c")
	shape(cube, at + Vector3.UP * 0.65, Vector3(0.46, 1.45, 0.54), "#385266")
	var rim := shape(wheel, at + Vector3.UP * 2.0, Vector3.ONE * 2.7, light, true)
	rim.rotation.x = PI / 2
	var inner := shape(wheel, at + Vector3.UP * 2.0, Vector3.ONE * 2.2, "#244456")
	inner.rotation.x = PI / 2
	for i in range(3):
		var rotor := shape(cube, at + Vector3.UP * 2.0, Vector3(1.7, 0.16, 0.13), "#69919a")
		rotor.rotation.z = i * PI / 3
	shape(rounded, at + Vector3(0, 2.0, 0.12), Vector3.ONE * 0.4, light, true)


func crystals(at: Vector3, size: float, side: float) -> void:
	shape(rounded, at + Vector3.DOWN * (size * 1.25), Vector3(3.0, 3.0, 3.2) * size, "#4f476e")
	shape(rounded, at, Vector3(3.0, 0.8, 2.9) * size, "#7973a8")
	for i in range(3):
		var position := at + Vector3((float(i) - 1.0) * 0.58, 0.82 + 0.34 * i, 0.20 * i) * size
		var crystal := shape(rounded, position, Vector3(0.65, 1.95 + i * 0.27, 0.67) * size, "#9c99f1" if i == 1 else "#d884b4", i == 1)
		crystal.rotation.z = side * (i - 1.2) * 0.31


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
