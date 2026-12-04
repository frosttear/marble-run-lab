extends RefCounted


static func make(size: Vector3) -> ArrayMesh:
	var half := size * 0.5
	var radius := minf(minf(half.x, half.y), half.z) * 0.36
	var core := half - Vector3.ONE * radius
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in range(3):
		var u_axis := (axis + 1) % 3
		var v_axis := (axis + 2) % 3
		var u := edge_steps(half[u_axis], radius)
		var v := edge_steps(half[v_axis], radius)
		for side: float in [-1.0, 1.0]:
			for row in range(v.size() - 1):
				for col in range(u.size() - 1):
					var a := Vector2(u[col], v[row])
					var b := Vector2(u[col + 1], v[row])
					var c := Vector2(u[col + 1], v[row + 1])
					var d := Vector2(u[col], v[row + 1])
					var face := [a, c, b, a, d, c] if side > 0 else [a, b, c, a, c, d]
					for uv: Vector2 in face:
						var point := Vector3.ZERO
						point[axis] = side * half[axis]
						point[u_axis] = uv.x
						point[v_axis] = uv.y
						var center := point.clamp(-core, core)
						var normal := (point - center).normalized()
						surface.set_normal(normal)
						surface.add_vertex(center + normal * radius)
	return surface.commit()


static func edge_steps(half: float, radius: float) -> PackedFloat32Array:
	return PackedFloat32Array([
		-half, -half + radius * 0.5, -half + radius,
		half - radius, half - radius * 0.5, half,
	])
