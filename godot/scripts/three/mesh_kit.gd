class_name MeshKit
## Prosedürel 3B model yardımcıları: döndürme (lathe), boru, yuvarlatılmış kutu,
## yuvarlatılmış dikdörtgen, mürekkep dış hattı ve malzemeler.

const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")

static var _material_cache := {}


static func build(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Godot ön yüzleri saat yönünde sarar; üçgenin yönünü normale göre düzeltir.
static func _add_tri(indices: PackedInt32Array, verts: PackedVector3Array, normals: PackedVector3Array, a: int, b: int, c: int) -> void:
	var cross := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if cross.length_squared() < 1e-14:
		return
	var n := normals[a] + normals[b] + normals[c]
	if cross.dot(n) > 0.0:
		indices.append_array([a, c, b])
	else:
		indices.append_array([a, b, c])


static func _grid_indices(indices: PackedInt32Array, verts: PackedVector3Array, normals: PackedVector3Array, rows: int, cols: int, offset: int = 0) -> void:
	for i in rows - 1:
		for j in cols - 1:
			var v00 := offset + i * cols + j
			var v01 := v00 + 1
			var v10 := v00 + cols
			var v11 := v10 + 1
			_add_tri(indices, verts, normals, v00, v10, v11)
			_add_tri(indices, verts, normals, v00, v11, v01)


## profile: üstten alta (yarıçap, y) noktaları; Y ekseni etrafında döndürülür.
static func lathe(profile: PackedVector2Array, segments: int = 48) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var count := profile.size()
	for i in count:
		var prev := profile[maxi(0, i - 1)]
		var next := profile[mini(count - 1, i + 1)]
		var tangent := next - prev
		var n2 := Vector2(-tangent.y, tangent.x).normalized()
		if n2 == Vector2.ZERO:
			n2 = Vector2(1, 0)
		for j in segments + 1:
			var angle := TAU * float(j) / segments
			var c := cos(angle)
			var s := sin(angle)
			verts.append(Vector3(profile[i].x * c, profile[i].y, profile[i].x * s))
			normals.append(Vector3(n2.x * c, n2.y, n2.x * s).normalized())
			uvs.append(Vector2(float(j) / segments, float(i) / maxf(1.0, count - 1.0)))
	var indices := PackedInt32Array()
	_grid_indices(indices, verts, normals, count, segments + 1)
	return build(verts, normals, uvs, indices)


## Yol boyunca boru (ip, sap, bacak vb.).
static func tube(points: PackedVector3Array, radius: float, sides: int = 8, caps: bool = true) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var count := points.size()
	# Paralel taşınan çerçeve: dik teğetlerde bile halkalar aniden dönmez (boru büzülmez).
	var normal := Vector3.ZERO
	var last_tangent := Vector3.FORWARD
	for i in count:
		var tangent := (points[mini(count - 1, i + 1)] - points[maxi(0, i - 1)]).normalized()
		if tangent == Vector3.ZERO:
			tangent = last_tangent
		last_tangent = tangent
		var projected := normal - tangent * normal.dot(tangent)
		if i == 0 or projected.length_squared() < 1e-8:
			var reference := Vector3.UP if absf(tangent.dot(Vector3.UP)) <= 0.95 else Vector3.RIGHT
			projected = reference.cross(tangent)
		normal = projected.normalized()
		var binormal := tangent.cross(normal).normalized()
		for j in sides + 1:
			var angle := TAU * float(j) / sides
			var dir := (normal * cos(angle) + binormal * sin(angle)).normalized()
			verts.append(points[i] + dir * radius)
			normals.append(dir)
			uvs.append(Vector2(float(j) / sides, float(i) / maxf(1.0, count - 1.0)))
	var indices := PackedInt32Array()
	_grid_indices(indices, verts, normals, count, sides + 1)
	if caps:
		for end in [0, count - 1]:
			var tangent := (points[mini(count - 1, end + 1)] - points[maxi(0, end - 1)]).normalized()
			var cap_normal := -tangent if end == 0 else tangent
			var center_index := verts.size()
			verts.append(points[end])
			normals.append(cap_normal)
			uvs.append(Vector2(0.5, 0.5))
			var ring_start := verts.size()
			for j in sides + 1:
				verts.append(verts[end * (sides + 1) + j])
				normals.append(cap_normal)
				uvs.append(Vector2.ZERO)
			for j in sides:
				_add_tri(indices, verts, normals, center_index, ring_start + j, ring_start + j + 1)
	return build(verts, normals, uvs, indices)


static func _rounded_coords(half: float, radius: float, seg: int) -> PackedFloat32Array:
	var list := PackedFloat32Array()
	for k in seg + 1:
		var theta := PI * 0.5 * float(k) / seg
		list.append(-(half - radius) - radius * cos(theta))
	for k in seg + 1:
		var theta := PI * 0.5 * float(k) / seg
		list.append((half - radius) + radius * sin(theta))
	return list


## Kenarları yuvarlatılmış kutu (yumuşak normallerle).
static func rounded_box(size: Vector3, radius: float, seg: int = 4) -> ArrayMesh:
	var half := size * 0.5
	radius = minf(radius, minf(half.x, minf(half.y, half.z)) - 0.0001)
	radius = maxf(radius, 0.0001)
	var inner := half - Vector3.ONE * radius
	var xs := _rounded_coords(half.x, radius, seg)
	var ys := _rounded_coords(half.y, radius, seg)
	var zs := _rounded_coords(half.z, radius, seg)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# [sabit eksen, işaret, u ekseni, v ekseni]
	var faces := [[2, 1.0, 0, 1], [2, -1.0, 0, 1], [0, 1.0, 2, 1], [0, -1.0, 2, 1], [1, 1.0, 0, 2], [1, -1.0, 0, 2]]
	var lists := [xs, ys, zs]
	for face in faces:
		var axis: int = face[0]
		var sign_value: float = face[1]
		var u_axis: int = face[2]
		var v_axis: int = face[3]
		var u_list: PackedFloat32Array = lists[u_axis]
		var v_list: PackedFloat32Array = lists[v_axis]
		var offset := verts.size()
		for i in v_list.size():
			for j in u_list.size():
				var p := Vector3.ZERO
				p[axis] = half[axis] * sign_value
				p[u_axis] = u_list[j]
				p[v_axis] = v_list[i]
				var clamped := Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
				var dir := (p - clamped).normalized()
				verts.append(clamped + dir * radius)
				normals.append(dir)
				uvs.append(Vector2((u_list[j] + half[u_axis]) / size[u_axis], 1.0 - (v_list[i] + half[v_axis]) / size[v_axis]))
		_grid_indices(indices, verts, normals, v_list.size(), u_list.size(), offset)
	return build(verts, normals, uvs, indices)


## XY düzleminde, +Z'ye bakan yuvarlatılmış dikdörtgen.
static func rounded_rect(width: float, height: float, radius: float, seg: int = 6) -> ArrayMesh:
	radius = minf(radius, minf(width, height) * 0.5)
	var hw := width * 0.5
	var hh := height * 0.5
	var outline := PackedVector2Array()
	var corners := [Vector2(hw - radius, hh - radius), Vector2(-hw + radius, hh - radius), Vector2(-hw + radius, -hh + radius), Vector2(hw - radius, -hh + radius)]
	for c in 4:
		for k in seg + 1:
			var angle := PI * 0.5 * (c + float(k) / seg)
			outline.append(corners[c] + Vector2(cos(angle), sin(angle)) * radius)
	var verts := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.BACK])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	for point in outline:
		verts.append(Vector3(point.x, point.y, 0.0))
		normals.append(Vector3.BACK)
		uvs.append(Vector2(point.x / width + 0.5, 0.5 - point.y / height))
	var indices := PackedInt32Array()
	for i in outline.size():
		_add_tri(indices, verts, normals, 0, 1 + i, 1 + (i + 1) % outline.size())
	return build(verts, normals, uvs, indices)


## Basit küre (lathe ile).
static func sphere(radius: float, segments: int = 32, rings: int = 16) -> ArrayMesh:
	var profile := PackedVector2Array()
	for i in rings + 1:
		var t := PI * float(i) / rings
		profile.append(Vector2(sin(t) * radius, cos(t) * radius))
	return lathe(profile, segments)


# ---------------------------------------------------------------------------
# Malzemeler
# ---------------------------------------------------------------------------

static func outline_material(thickness: float = 0.02, color: Color = Pal.INK) -> ShaderMaterial:
	var key := "outline_%.4f_%s" % [thickness, color.to_html()]
	if _material_cache.has(key):
		return _material_cache[key]
	var material := ShaderMaterial.new()
	material.shader = OUTLINE_SHADER
	material.set_shader_parameter("thickness", thickness)
	material.set_shader_parameter("outline_color", color)
	_material_cache[key] = material
	return material


static func mat(color: Color, roughness: float = 0.55, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func glossy(color: Color) -> StandardMaterial3D:
	var material := mat(color, 0.28, 0.0)
	material.clearcoat_enabled = true
	material.clearcoat = 0.8
	material.clearcoat_roughness = 0.15
	material.rim_enabled = true
	material.rim = 0.25
	material.rim_tint = 0.6
	return material


static func unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


static func emissive(color: Color, energy: float = 1.5) -> StandardMaterial3D:
	var material := mat(color, 0.4)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func mesh_instance(mesh: Mesh, material: Material = null, outline: float = 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	if material != null:
		node.material_override = material
	if outline > 0.0:
		node.material_overlay = outline_material(outline)
	return node


## Yumuşak yuvarlak gölge lekesi (yerleştirilen düzlemde, -Y yönünde bakar).
static func blob_shadow(radius: float, alpha: float = 0.35) -> MeshInstance3D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, alpha))
	gradient.set_color(1, Color(0, 0, 0, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := PlaneMesh.new()
	quad.size = Vector2(radius * 2.0, radius * 2.0)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Alt sahnelerdeki modeller için GLB yükleyici (önbellekli).
static func load_model(path: String) -> Node3D:
	var scene: PackedScene = load(path)
	if scene == null:
		return Node3D.new()
	return scene.instantiate()


## Düz gölgelendirilmiş (flat shading) alçak poligonlu silindir; three.js CylinderGeometry ile
## aynı köşe düzeni. top_mod(angle) üst halkadaki köşelerin yarıçap çarpanını verir
## (angle = atan2(z, x), web sürümündeki kumsal/çimen dalgalanması için).
static func low_poly_cylinder(radius_top: float, radius_bottom: float, height: float, segments: int, top_mod: Callable = Callable(), bottom_mod: Callable = Callable()) -> ArrayMesh:
	var half := height * 0.5
	var top: Array[Vector3] = []
	var bottom: Array[Vector3] = []
	for i in segments + 1:
		var theta := TAU * float(i) / segments
		var tp := Vector3(radius_top * sin(theta), half, radius_top * cos(theta))
		var bp := Vector3(radius_bottom * sin(theta), -half, radius_bottom * cos(theta))
		if top_mod.is_valid():
			var m: float = top_mod.call(atan2(tp.z, tp.x))
			tp = Vector3(tp.x * m, tp.y, tp.z * m)
		if bottom_mod.is_valid():
			var mb: float = bottom_mod.call(atan2(bp.z, bp.x))
			bp = Vector3(bp.x * mb, bp.y, bp.z * mb)
		top.append(tp)
		bottom.append(bp)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in segments:
		var mid := (top[i] + top[i + 1] + bottom[i] + bottom[i + 1]) * 0.25
		var radial := Vector3(mid.x, 0.0, mid.z)
		_st_tri(st, top[i], top[i + 1], bottom[i + 1], radial)
		_st_tri(st, top[i], bottom[i + 1], bottom[i], radial)
		_st_tri(st, Vector3(0, half, 0), top[i + 1], top[i], Vector3.UP)
		_st_tri(st, Vector3(0, -half, 0), bottom[i], bottom[i + 1], Vector3.DOWN)
	st.generate_normals()
	return st.commit()


## Üçgeni, normali verilen dış yöne bakacak şekilde ekler (Godot: saat yönü ön yüz).
static func _st_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-12:
		return
	if normal.dot(outward) > 0.0:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
	else:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)


## Yukarı bakan düz halka (three.js RingGeometry, -90° X döndürülmüş hâli).
static func ring(inner: float, outer: float, segments: int = 32) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in segments + 1:
		var angle := TAU * float(i) / segments
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		verts.append(dir * inner)
		verts.append(dir * outer)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		uvs.append(Vector2(float(i) / segments, 0.0))
		uvs.append(Vector2(float(i) / segments, 1.0))
	var indices := PackedInt32Array()
	for i in segments:
		var a := i * 2
		_add_tri(indices, verts, normals, a, a + 1, a + 3)
		_add_tri(indices, verts, normals, a, a + 3, a + 2)
	return build(verts, normals, uvs, indices)


## Bir sahnedeki tüm MeshInstance3D düğümlerinin gölge ayarlarını açar.
static func enable_shadows(root: Node) -> void:
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## İçe aktarılmış modeldeki AnimationPlayer'ı bulur.
static func find_animation_player(root: Node) -> AnimationPlayer:
	var players := root.find_children("*", "AnimationPlayer", true, false)
	return players[0] if players.size() > 0 else null


## XY düzlemindeki basit çokgeni Z ekseninde kalınlaştırır (ön yüz +Z, düz gölgeleme).
static func extrude(polygon: PackedVector2Array, depth: float) -> ArrayMesh:
	var half := depth * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tris := Geometry2D.triangulate_polygon(polygon)
	for i in range(0, tris.size(), 3):
		var a := polygon[tris[i]]
		var b := polygon[tris[i + 1]]
		var c := polygon[tris[i + 2]]
		_st_tri(st, Vector3(a.x, a.y, half), Vector3(b.x, b.y, half), Vector3(c.x, c.y, half), Vector3.BACK)
		_st_tri(st, Vector3(a.x, a.y, -half), Vector3(b.x, b.y, -half), Vector3(c.x, c.y, -half), Vector3.FORWARD)
	var count := polygon.size()
	var area := 0.0
	for i in count:
		var p := polygon[i]
		var q := polygon[(i + 1) % count]
		area += p.x * q.y - q.x * p.y
	for i in count:
		var p := polygon[i]
		var q := polygon[(i + 1) % count]
		var edge := q - p
		var out2 := Vector2(edge.y, -edge.x) if area > 0.0 else Vector2(-edge.y, edge.x)
		var outward := Vector3(out2.x, out2.y, 0.0)
		var p0 := Vector3(p.x, p.y, half)
		var q0 := Vector3(q.x, q.y, half)
		var p1 := Vector3(p.x, p.y, -half)
		var q1 := Vector3(q.x, q.y, -half)
		_st_tri(st, p0, q0, q1, outward)
		_st_tri(st, p0, q1, p1, outward)
	st.generate_normals()
	return st.commit()


## Yukarı bakan kesik çizgili halka (SVG stroke-dasharray karşılığı).
static func dashed_ring(inner: float, outer: float, dashes: int, fill_ratio: float, steps_per_dash: int = 4) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var period := TAU / dashes
	for d in dashes:
		var start := period * d
		var span := period * fill_ratio
		for s in steps_per_dash:
			var a0 := start + span * float(s) / steps_per_dash
			var a1 := start + span * float(s + 1) / steps_per_dash
			var d0 := Vector3(cos(a0), 0.0, sin(a0))
			var d1 := Vector3(cos(a1), 0.0, sin(a1))
			_st_tri(st, d0 * inner, d0 * outer, d1 * outer, Vector3.UP)
			_st_tri(st, d0 * inner, d1 * outer, d1 * inner, Vector3.UP)
	st.generate_normals()
	return st.commit()


## İkinci dereceden Bezier eğrisini örnekler (SVG Q komutu).
static func quad_bezier(p0: Vector2, control: Vector2, p1: Vector2, steps: int = 12) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var u := 1.0 - t
		points.append(p0 * (u * u) + control * (2.0 * u * t) + p1 * (t * t))
	return points
