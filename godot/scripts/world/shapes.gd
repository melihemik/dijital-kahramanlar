class_name Shapes
## Çalışma anında üretilen yumuşak kenarlı levhalar (tabela, kart, yapboz parçası).


## Saat yönünün tersine dönen yuvarlak köşeli dikdörtgen.
static func rounded(width: float, height: float, radius: float, steps: int = 6) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(radius, minf(width, height) * 0.5)
	var corners := [Vector2(width * 0.5 - r, height * 0.5 - r), Vector2(-width * 0.5 + r, height * 0.5 - r), Vector2(-width * 0.5 + r, -height * 0.5 + r), Vector2(width * 0.5 - r, -height * 0.5 + r)]
	for c in 4:
		for i in steps + 1:
			var a := PI * 0.5 * (c + float(i) / steps)
			points.append(corners[c] + Vector2(cos(a), sin(a)) * r)
	return points


static func circle(radius: float, steps: int = 40) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps:
		points.append(Vector2.from_angle(TAU * i / steps) * radius)
	return points


static func _normals(outline: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := outline.size()
	for i in count:
		var before := (outline[i] - outline[(i - 1 + count) % count]).normalized()
		var next := (outline[(i + 1) % count] - outline[i]).normalized()
		var a := Vector2(before.y, -before.x)
		var b := Vector2(next.y, -next.x)
		var n := (a + b).normalized()
		if n == Vector2.ZERO:
			n = a
		# Keskin köşede pah kalınlığı korunur.
		result.append(n / maxf(0.55, n.dot(a)))
	return result


## Verilen çerçeveden kalın, pahlı levha üretir. Yüzey 0: ön yüz ve ön pah (uv resme göre),
## yüzey 1: yanlar ve arka. Çerçeve saat yönünün tersine olmalı; ön taraf +Z.
static func slab(outline: PackedVector2Array, depth: float, bevel: float, picture: Rect2 = Rect2(), rings: int = 3) -> ArrayMesh:
	var normals := _normals(outline)
	var count := outline.size()
	var frame := picture
	if frame.size == Vector2.ZERO:
		var low := Vector2.INF
		var high := -Vector2.INF
		for p in outline:
			low = low.min(p)
			high = high.max(p)
		frame = Rect2(low, high - low)
	var mesh := ArrayMesh.new()
	for half in 2:
		var side := 1.0 if half == 0 else -1.0
		var vertices := PackedVector3Array()
		var directions := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		var inner := PackedVector2Array()
		for i in count:
			inner.append(outline[i] - normals[i] * bevel)
		# Düz yüz
		for i in count:
			vertices.append(Vector3(inner[i].x, inner[i].y, side * depth * 0.5))
			directions.append(Vector3(0, 0, side))
			uvs.append(_uv(inner[i], frame))
		var flat := Geometry2D.triangulate_polygon(inner)
		for t in range(0, flat.size(), 3):
			var a := inner[flat[t]]
			var b := inner[flat[t + 1]]
			var c := inner[flat[t + 2]]
			var ccw := (b - a).cross(c - a) > 0.0
			if ccw == (side > 0.0):
				indices.append_array([flat[t], flat[t + 2], flat[t + 1]])
			else:
				indices.append_array([flat[t], flat[t + 1], flat[t + 2]])
		# Pah halkaları (arka yarıda yan duvar da buraya bağlanır)
		var levels: Array[Vector2] = []
		for k in rings + 1:
			var a := PI * 0.5 * k / rings
			levels.append(Vector2(a, depth * 0.5 - bevel * (1.0 - cos(a))))
		if half == 1:
			levels.append(Vector2(PI * 0.5, -(depth * 0.5 - bevel)))
		var base := vertices.size()
		for level in levels:
			for i in count:
				var p := outline[i] - normals[i] * bevel * (1.0 - sin(level.x))
				vertices.append(Vector3(p.x, p.y, side * level.y))
				var flat_normal := normals[i].normalized() * sin(level.x)
				directions.append(Vector3(flat_normal.x, flat_normal.y, side * cos(level.x)).normalized())
				uvs.append(_uv(p, frame))
		for k in levels.size() - 1:
			for i in count:
				var j := (i + 1) % count
				var a := base + k * count + i
				var b := base + k * count + j
				var c := base + (k + 1) * count + j
				var d := base + (k + 1) * count + i
				if side > 0.0:
					indices.append_array([a, b, c, a, c, d])
				else:
					indices.append_array([a, c, b, a, d, c])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = directions
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _uv(p: Vector2, frame: Rect2) -> Vector2:
	return Vector2((p.x - frame.position.x) / frame.size.x, 1.0 - (p.y - frame.position.y) / frame.size.y)


static func instance(parent: Node, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	parent.add_child(node)
	node.position = at
	return node


## İki nokta arasında ince çubuk (ip, sap).
static func rod(parent: Node, from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 8
	mesh.rings = 0
	var node := instance(parent, mesh, material, (from + to) * 0.5)
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	node.basis = Basis(side, up, side.cross(up))
	return node
