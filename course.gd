extends Node3D

const CourseScenery := preload("res://course_scenery.gd")
const DECK_COLORS = [Color("#bc9478"), Color("#466173"), Color("#826591")]
const DECK_SHADER := preload("res://art/deck.gdshader")
const SKY_TOP = [Color("#354e75"), Color("#355761"), Color("#423662")]
const HORIZON = [Color("#e6a382"), Color("#9bc1bb"), Color("#d4909d")]
const KEY_COLORS = [Color("#ffdbc2"), Color("#e1fbef"), Color("#ffc8dc")]
const TITLES = ["BRAKE LINE", "CROSS CURRENT", "LONG FLIGHT"]
const HINTS = [
	"Brake on the descent. Stay centered across the narrow bridge.",
	"Pass between the sweepers. Ride the moving platform or hop across its edges.",
	"Hit the green boost strip straight. The ramp launches you over the gap.",
]
const PALETTES = [Color("#51e6cf"), Color("#ffaa70"), Color("#ada5ff"), Color("#72bfff")]
const DANGER = Color("#ff6679")
const BOOST = Color("#bdff73")
const FINISH = Color("#fff3a2")

var accent: Color
var finish: Area3D
var boost: Area3D
var goal_distance: float
var movers: Array[AnimatableBody3D] = []
var elapsed := 0.0
var deck_material: ShaderMaterial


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
			track(0, -3, 9, 0, 0, 7)
			track(0, 9, 20, 0, -2.8, 7)
			track(0, 20, 25, -2.8, -2.8, 7)
			track(0, 25, 37, -2.8, -2.8, rng.randf_range(2.15, 2.85))
			track(0, 37, 51, -2.8, -2.8, 7)
			barrier(mirror * 1.8, 42, -2.8, Vector3(2.1, 0.85, 0.65))
			add_finish(47, -2.8)
		1:
			track(0, -3, 23, 0, 0, 8)
			sweeper(10, phase, rng.randf_range(1.05, 1.45))
			sweeper(17, phase + PI, rng.randf_range(1.05, 1.45))
			var ferry := moving_box(Vector3(0, -0.35, -26), Vector3(3.0, 0.55, 5.6), accent)
			configure_motion(ferry, 1.9, 1.15, phase)
			track(0, 29, 49, 0, 0, 8)
			sweeper(37, phase + PI / 2, 1.2)
			add_finish(45, 0)
		2:
			track(0, -3, 19, 0, 0, 8)
			barrier(mirror * 2.55, 9, 0, Vector3(2.0, 0.8, 0.7))
			strip(16, 0.015, 7.8, 2.0, BOOST)
			boost = sensor(Vector3(0, 0.65, -16), Vector3(8, 1.4, 2))
			track(0, 19, 24, 0, 2.1, 8)
			track(0, 24 + rng.randf_range(5.0, 6.0), 43, 0.15, 0.15, 9)
			track(0, 43, 56, 0.15, 0.15, 6)
			add_finish(52, 0.15)
	platform_lights(stage)
	var scenery := CourseScenery.new()
	add_child(scenery)
	scenery.build(stage)


func advance(delta: float) -> void:
	elapsed += delta
	for body in movers:
		var origin: Vector3 = body.get_meta("origin")
		var amplitude: float = body.get_meta("amplitude")
		var frequency: float = body.get_meta("frequency")
		var phase: float = body.get_meta("phase")
		body.position.x = origin.x + amplitude * sin(elapsed * frequency + phase)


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
		var rail := box(slab, Vector3(0.085, 0.026, length), accent, false, true)
		rail.position = Vector3(side * (width / 2 - 0.08), 0.277, 0)
		var fascia := box(slab, Vector3(0.06, 0.13, length), Color("#243247"), false)
		fascia.position = Vector3(side * width / 2, -0.13, 0)
		for i in range(ceili(length / 4.5)):
			var inset := box(slab, Vector3(0.22, 0.023, 0.36), Color("#ffe0b1"), false, true)
			inset.position = Vector3(side * (width / 2 - 0.27), 0.278, length / 2 - 0.65 - i * 4.5)
	# The painted center markers help judge forward speed and the slope.
	for i in range(1, ceili(length / 3)):
		var mark := box(slab, Vector3(0.08, 0.016, 0.6), accent.darkened(0.25), false)
		mark.position = Vector3(0, 0.28, length / 2 - i * 3)


func barrier(x: float, distance: float, floor_y: float, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(x, floor_y + size.y / 2, -distance)
	add_child(body)
	box(body, size, DANGER, true, true)
	stripe_hazard(body, size)


func sweeper(distance: float, phase: float, frequency: float) -> void:
	var body := moving_box(Vector3(0, 0.42, -distance), Vector3(2.35, 0.84, 0.65), DANGER)
	configure_motion(body, 2.4, frequency, phase)
	strip(distance, 0.014, 7.8, 0.13, DANGER)


func moving_box(at: Vector3, size: Vector3, color: Color) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.position = at
	add_child(body)
	box(body, size, color, true, true)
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


func add_finish(distance: float, y: float) -> void:
	goal_distance = distance
	finish = sensor(Vector3(0, y + 2.2, -distance), Vector3(5.8, 4.4, 1.0))
	strip(distance, y + 0.02, 5.8, 0.9, FINISH)
	for x: float in [-2.6, 2.6]:
		var foot := box(self, Vector3(0.56, 0.32, 0.55), Color("#62506a"), false)
		foot.position = Vector3(x, y + 0.16, -distance)
		var pillar := box(self, Vector3(0.29, 3.4, 0.28), FINISH, false, true)
		pillar.position = Vector3(x, y + 1.7, -distance)
	var lintel := box(self, Vector3(5.4, 0.16, 0.18), FINISH, false, true)
	lintel.position = Vector3(0, y + 3.4, -distance)
	var sign_root := Node3D.new()
	sign_root.position = Vector3(0, y + 3.41, -distance + 0.17)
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


func strip(distance: float, y: float, width: float, depth: float, color: Color) -> void:
	var paint := box(self, Vector3(width, 0.022, depth), color, false, true)
	paint.position = Vector3(0, y, -distance)


func box(parent: Node3D, size: Vector3, color: Color, solid := true, luminous := false) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	var geometry := BoxMesh.new()
	geometry.size = size
	model.mesh = geometry
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.62
	if luminous:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.29
	model.material_override = material
	parent.add_child(model)
	if solid:
		var hitbox := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		hitbox.shape = shape
		parent.add_child(hitbox)
	return model


func platform_lights(stage: int) -> void:
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52, -28, 0)
	key.light_color = KEY_COLORS[stage]
	key.light_energy = 1.05
	key.shadow_enabled = true
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-34, 148, 0)
	fill.light_color = accent
	fill.light_energy = 0.45
	add_child(fill)


func make_sky(stage: int) -> Sky:
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = SKY_TOP[stage]
	material.sky_horizon_color = HORIZON[stage]
	material.ground_horizon_color = HORIZON[stage].darkened(0.16)
	material.ground_bottom_color = SKY_TOP[stage].darkened(0.46)
	material.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	return sky


func stripe_hazard(body: Node3D, size: Vector3) -> void:
	for i in range(4):
		var slash := box(body, Vector3(0.11, size.y * 0.68, 0.018), Color("#502d47"), false)
		slash.position = Vector3((i - 1.5) * size.x / 5, 0, size.z / 2)
		slash.rotation.z = -0.42
