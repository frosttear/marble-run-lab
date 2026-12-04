extends Node3D

const FUR := preload("res://art/tabby_fur.gdshader")

var sphere: SphereMesh


func build(radius: float) -> void:
	scale = Vector3.ONE * radius
	sphere = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 24
	sphere.rings = 12

	var body_fur := ShaderMaterial.new()
	body_fur.shader = FUR
	var head_fur := body_fur.duplicate() as ShaderMaterial
	head_fur.set_shader_parameter("head", 1.0)
	var cream := color("#e2d9c8")
	var dark := color("#393037")
	var pink := color("#bc7778")
	var silver := color("#a39a99")

	ellipsoid(Vector3(0, -0.05, -0.13), Vector3(0.91, 0.88, 0.83), body_fur)
	ellipsoid(Vector3(0, -0.30, 0.52), Vector3(0.56, 0.53, 0.38), cream)
	ellipsoid(Vector3(0, 0.24, 0.52), Vector3(0.62, 0.55, 0.49), head_fur)

	for side: float in [-1.0, 1.0]:
		var tilt := -side * 0.34
		var ear := ellipsoid(Vector3(side * 0.41, 0.69, 0.48), Vector3(0.205, 0.34, 0.155), silver)
		ear.rotation.z = tilt
		var inner := ellipsoid(Vector3(side * 0.44, 0.73, 0.606), Vector3(0.118, 0.225, 0.047), pink)
		inner.rotation.z = tilt
		ellipsoid(Vector3(side * 0.19, -0.079, 0.915), Vector3(0.215, 0.136, 0.107), cream)
		ellipsoid(Vector3(side * 0.26, -0.42, 0.71), Vector3(0.23, 0.19, 0.19), cream)
		# Closed eyes rise at the center and follow the cheek curvature.
		var eye: PackedVector3Array = []
		for i in range(9):
			var t := i / 8.0
			eye.append(Vector3(side * (0.085 + 0.39 * t), 0.205 + 0.094 * sin(PI * t), 1.011 - 0.155 * t * t))
		tube(eye, 0.021, dark)
		for row in range(2):
			var y := -0.054 - row * 0.055
			tube(PackedVector3Array([
				Vector3(side * 0.24, y, 1.014),
				Vector3(side * 0.45, y + 0.012, 0.959),
				Vector3(side * 0.57, y - 0.023 + row * 0.034, 0.913),
			]), 0.009, cream)

	ellipsoid(Vector3(0, 0.011, 1.013), Vector3(0.097, 0.061, 0.058), pink)
	tube(PackedVector3Array([
		Vector3(-0.12, -0.115, 1.013), Vector3(-0.058, -0.132, 1.018),
		Vector3(0, -0.102, 1.022), Vector3(0.058, -0.132, 1.018),
		Vector3(0.12, -0.115, 1.013),
	]), 0.009, dark)

	var tail: PackedVector3Array = []
	for i in range(33):
		var t := i / 32.0
		var angle := -2.0 + 4.5 * t
		tail.append(Vector3(0.79 * cos(angle), -0.33 - 0.28 * sin(PI * t), 0.69 * sin(angle)))
	tube(tail, 0.145, silver, dark)
	ellipsoid(tail[-1], Vector3.ONE * 0.11, dark)


func ellipsoid(at: Vector3, radii: Vector3, surface: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = sphere
	part.position = at
	part.scale = radii
	part.material_override = surface
	add_child(part)
	return part


func color(hex: String) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color(hex)
	surface.roughness = 0.88
	return surface


func tube(path: PackedVector3Array, radius: float, surface: Material, stripes: Material = null) -> void:
	var mesh := ArrayMesh.new()
	var lips := SurfaceTool.new()
	var bands := SurfaceTool.new()
	lips.begin(Mesh.PRIMITIVE_TRIANGLES)
	bands.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(path.size() - 1):
		var section := bands if stripes and i % 8 >= 5 else lips
		for j in range(8):
			var a := TAU * j / 8
			var b := TAU * (j + 1) / 8
			tube_vertex(section, path, i, a, radius)
			tube_vertex(section, path, i + 1, a, radius)
			tube_vertex(section, path, i + 1, b, radius)
			tube_vertex(section, path, i, a, radius)
			tube_vertex(section, path, i + 1, b, radius)
			tube_vertex(section, path, i, b, radius)

	lips.set_material(surface)
	lips.commit(mesh)
	if stripes:
		bands.set_material(stripes)
		bands.commit(mesh)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	add_child(part)


func tube_vertex(surface: SurfaceTool, path: PackedVector3Array, i: int, angle: float, radius: float) -> void:
	var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
	var axis := tangent.cross(Vector3.UP).normalized()
	var normal := cos(angle) * axis + sin(angle) * tangent.cross(axis)
	surface.set_normal(normal)
	surface.add_vertex(path[i] + normal * radius)
