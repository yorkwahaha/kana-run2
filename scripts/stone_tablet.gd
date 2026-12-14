extends RefCounted
## Shared, opaque chiseled 3D stone stele geometry. Base sits at y = 0.
const WIDTH := 1.72
const HEIGHT := 2.25
const FRONT := 0.34
const BACK := -0.34
const SHADER = preload("res://shaders/stone_tablet.gdshader")


static func make_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Heavy standing stele: broad solid base, chiseled sides, notched stone crown.
	var outline := PackedVector2Array([
		Vector2(-0.50, 0.00),
		Vector2(0.50, 0.00),
		Vector2(0.49, 0.16),
		Vector2(0.45, 0.19),
		Vector2(0.44, 0.84),
		Vector2(0.32, 0.98),
		Vector2(0.18, 1.00),
		Vector2(-0.20, 1.00),
		Vector2(-0.34, 0.97),
		Vector2(-0.45, 0.82),
		Vector2(-0.45, 0.19),
		Vector2(-0.49, 0.16),
	])
	var cy := HEIGHT * 0.5
	for i in outline.size():
		var p := outline[i] * Vector2(WIDTH, HEIGHT)
		var q := outline[(i + 1) % outline.size()] * Vector2(WIDTH, HEIGHT)
		# Front beveled face (inset slightly toward top/sides)
		var a := Vector3(p.x * 0.87, lerpf(cy, p.y, 0.90), FRONT)
		var b := Vector3(q.x * 0.87, lerpf(cy, q.y, 0.90), FRONT)
		# Mid ridge (full width)
		var c := Vector3(p.x, p.y, 0.06)
		var d := Vector3(q.x, q.y, 0.06)
		# Rear stone body
		var e := Vector3(p.x * 0.94, lerpf(cy, p.y, 0.96), BACK)
		var f := Vector3(q.x * 0.94, lerpf(cy, q.y, 0.96), BACK)
		_triangle(surface, Vector3(0.0, cy, FRONT), a, b)
		_triangle(surface, a, c, d)
		_triangle(surface, a, d, b)
		_triangle(surface, c, e, f)
		_triangle(surface, c, f, d)
		_triangle(surface, Vector3(0.0, cy, BACK), f, e)
	surface.generate_normals()
	return surface.commit()


static func make_shard_mesh() -> ArrayMesh:
	## Irregular jagged rock chunk centered at origin for explosive stone shatter.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array([
		Vector3(0.0, 0.58, 0.12),
		Vector3(0.52, 0.14, 0.36),
		Vector3(0.34, -0.48, 0.24),
		Vector3(-0.42, -0.44, 0.30),
		Vector3(-0.54, 0.18, 0.10),
		Vector3(0.06, 0.10, -0.46),
	])
	var faces := [
		[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 1],
		[5, 2, 1], [5, 3, 2], [5, 4, 3], [5, 1, 4],
	]
	for tri in faces:
		_triangle(surface, pts[tri[0]], pts[tri[1]], pts[tri[2]])
	return surface.commit()


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	surface.set_normal(normal)
	for vertex in [a, b, c]:
		surface.add_vertex(vertex)
