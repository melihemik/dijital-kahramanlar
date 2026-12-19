class_name TechProps
## Bardak oyunundaki hedef nesneler (web sürümündeki Computer3D, WifiRouter3D,
## InternetGlobe3D bileşenlerinin birebir karşılıkları) ve basit geometri yardımcıları.


## Kendi Y ekseninde dönen düğüm (dünya küresi).
class Spinner extends Node3D:
	var speed := 0.8

	func _process(delta: float) -> void:
		rotation.y += delta * speed


static func make(icon_id: String) -> Node3D:
	match icon_id:
		"wifi":
			return router()
		"computer":
			return computer()
	return globe()


# ---------------------------------------------------------------------------
# Geometri yardımcıları (three.js ölçüleriyle)
# ---------------------------------------------------------------------------

static func box(parent: Node3D, size: Vector3, color: Color, at: Vector3, roughness: float = 0.5, metallic: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshKit.mesh_instance(mesh, MeshKit.unshaded(color) if unshaded else MeshKit.mat(color, roughness, metallic))
	node.position = at
	parent.add_child(node)
	return node


static func cylinder(parent: Node3D, top_r: float, bottom_r: float, height: float, segments: int, color: Color, at: Vector3, roughness: float = 0.5, metallic: float = 0.0, open: bool = false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	mesh.cap_top = not open
	mesh.cap_bottom = not open
	var material := MeshKit.mat(color, roughness, metallic)
	if open:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshKit.mesh_instance(mesh, material)
	node.position = at
	parent.add_child(node)
	return node


static func sphere(parent: Node3D, radius: float, color: Color, at: Vector3, roughness: float = 0.5, metallic: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var node := MeshKit.mesh_instance(mesh, MeshKit.unshaded(color) if unshaded else MeshKit.mat(color, roughness, metallic))
	node.position = at
	parent.add_child(node)
	return node


## three.js TorusGeometry (XY düzleminde) karşılığı; rotation three.js açılarıyla verilir.
static func torus(parent: Node3D, radius: float, tube: float, color: Color, at: Vector3, rotation_xyz: Vector3 = Vector3.ZERO, roughness: float = 0.3, metallic: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - tube
	mesh.outer_radius = radius + tube
	mesh.rings = 40
	mesh.ring_segments = 12
	var node := MeshKit.mesh_instance(mesh, MeshKit.unshaded(color) if unshaded else MeshKit.mat(color, roughness, metallic))
	# Godot halkası XZ düzleminde; three.js halkası XY düzleminde (X ekseninde +90°).
	var holder := Node3D.new()
	holder.rotation_order = EULER_ORDER_XYZ
	holder.rotation = rotation_xyz
	holder.position = at
	node.rotation.x = PI / 2.0
	holder.add_child(node)
	parent.add_child(holder)
	return node


## Yay biçimli halka parçası (three.js TorusGeometry arc parametresi).
static func arc(parent: Node3D, radius: float, tube: float, arc_length: float, color: Color, at: Vector3, rotation_xyz: Vector3 = Vector3.ZERO, roughness: float = 0.3, metallic: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	var points := PackedVector3Array()
	var steps := 32
	for i in steps + 1:
		var angle := arc_length * float(i) / steps
		points.append(Vector3(cos(angle) * radius, sin(angle) * radius, 0.0))
	var node := MeshKit.mesh_instance(MeshKit.tube(points, tube, 10, true), MeshKit.unshaded(color) if unshaded else MeshKit.mat(color, roughness, metallic))
	node.rotation_order = EULER_ORDER_XYZ
	node.rotation = rotation_xyz
	node.position = at
	parent.add_child(node)
	return node


static func quad(parent: Node3D, size: Vector2, color: Color, at: Vector3) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var node := MeshKit.mesh_instance(mesh, MeshKit.unshaded(color))
	node.position = at
	parent.add_child(node)
	return node


# ---------------------------------------------------------------------------
# Modeller
# ---------------------------------------------------------------------------

static func computer() -> Node3D:
	var root := Node3D.new()
	root.position.y = 0.08
	var monitor := Node3D.new()
	monitor.position = Vector3(0, 0.38, 0)
	monitor.rotation.x = -0.22
	root.add_child(monitor)
	box(monitor, Vector3(0.58, 0.46, 0.30), Color("#e2dfd7"), Vector3.ZERO, 0.38)
	quad(monitor, Vector2(0.46, 0.36), Color("#001833"), Vector3(0, 0, 0.152))
	quad(monitor, Vector2(0.42, 0.32), Color("#00f5d4"), Vector3(0, 0, 0.154))
	box(monitor, Vector3(0.045, 0.045, 0.01), Color("#001833"), Vector3(-0.09, 0.04, 0.156), 0.5, 0.0, true)
	box(monitor, Vector3(0.045, 0.045, 0.01), Color("#001833"), Vector3(0.09, 0.04, 0.156), 0.5, 0.0, true)
	box(monitor, Vector3(0.14, 0.035, 0.01), Color("#001833"), Vector3(0, -0.05, 0.156), 0.5, 0.0, true)
	cylinder(root, 0.06, 0.08, 0.12, 16, Color("#8d99ae"), Vector3(0, 0.14, -0.02), 0.3, 0.5)
	box(root, Vector3(0.34, 0.03, 0.28), Color("#c8c6be"), Vector3(0, 0.07, 0.02), 0.4)
	var keyboard := box(root, Vector3(0.50, 0.03, 0.16), Color("#d4d2cb"), Vector3(0, 0.03, 0.25), 0.5)
	keyboard.rotation.x = -0.18
	var keys := box(root, Vector3(0.46, 0.015, 0.13), Color("#3d405b"), Vector3(0, 0.048, 0.25), 0.6)
	keys.rotation.x = -0.18
	box(root, Vector3(0.06, 0.03, 0.09), Color("#e0ded8"), Vector3(0.32, 0.025, 0.25), 0.4)
	return root


static func router() -> Node3D:
	var root := Node3D.new()
	root.position.y = 0.08
	box(root, Vector3(0.62, 0.13, 0.36), Color("#1e1e24"), Vector3(0, 0.10, 0), 0.3, 0.25)
	box(root, Vector3(0.54, 0.015, 0.28), Color("#2b2d42"), Vector3(0, 0.17, 0), 0.4)
	var leds := [-0.18, -0.09, 0.0, 0.09, 0.18]
	for i in leds.size():
		sphere(root, 0.018, Color("#00f5d4") if i == 2 else Color("#48cae4"), Vector3(leds[i], 0.10, 0.185), 0.5, 0.0, true)
	for side in [-1.0, 1.0]:
		var antenna := Node3D.new()
		antenna.position = Vector3(0.24 * side, 0.16, -0.12)
		antenna.rotation_order = EULER_ORDER_XYZ
		antenna.rotation = Vector3(0.1, 0, -0.22 * side)
		root.add_child(antenna)
		cylinder(antenna, 0.02, 0.025, 0.52, 12, Color("#111115"), Vector3(0, 0.26, 0), 0.3)
		sphere(antenna, 0.028, Color("#ffd166"), Vector3(0, 0.52, 0), 0.2, 0.6)
	var arcs := Node3D.new()
	arcs.position = Vector3(0, 0.22, 0.04)
	root.add_child(arcs)
	var arc_colors := [Color("#00f5d4"), Color("#48cae4"), Color("#90e0ef")]
	var arc_radii := [0.12, 0.20, 0.28]
	for i in 3:
		arc(arcs, arc_radii[i], 0.016, PI * 0.6, arc_colors[i], Vector3.ZERO, Vector3(0, 0, PI * 0.2), 0.3, 0.0, true)
	return root


static func globe() -> Node3D:
	var root := Node3D.new()
	root.position.y = 0.08
	var brass := Color("#d4a373")
	cylinder(root, 0.28, 0.32, 0.06, 28, brass, Vector3(0, 0.03, 0), 0.25, 0.65)
	cylinder(root, 0.04, 0.05, 0.22, 16, brass, Vector3(0, 0.16, 0), 0.25, 0.65)
	arc(root, 0.35, 0.026, PI * 1.05, brass, Vector3(0, 0.44, 0), Vector3(0, 0, -PI * 0.35), 0.25, 0.65)
	var tilt := Node3D.new()
	tilt.position = Vector3(0, 0.44, 0)
	tilt.rotation_order = EULER_ORDER_XYZ
	tilt.rotation = Vector3(0.35, 0, 0.2)
	root.add_child(tilt)
	# three.js'te dönüş rotation.y üzerinden (XYZ sırası); aynı ekseni korumak için
	# eğik düğümün içinde Y ekseninde döndürüyoruz.
	var spinner := Spinner.new()
	tilt.add_child(spinner)
	sphere(spinner, 0.28, Color("#0077b6"), Vector3.ZERO, 0.35, 0.1)
	spinner.add_child(_grid_lines(0.284, 16, 12, Color(0.565, 0.878, 0.937, 0.35)))
	sphere(spinner, 0.11, Color("#38b000"), Vector3(0.14, 0.12, 0.18), 0.6)
	sphere(spinner, 0.10, Color("#38b000"), Vector3(-0.15, 0.05, 0.18), 0.6)
	sphere(spinner, 0.09, Color("#70e000"), Vector3(0.02, -0.14, 0.20), 0.6)
	sphere(spinner, 0.12, Color("#38b000"), Vector3(-0.16, 0.14, -0.14), 0.6)
	torus(spinner, 0.40, 0.018, Color("#ffd166"), Vector3.ZERO, Vector3(PI / 2.8, 0, 0), 0.3, 0.0, true)
	return root


## Tel kafes küre (enlem/boylam çizgileri).
static func _grid_lines(radius: float, width_segments: int, height_segments: int, color: Color) -> MeshInstance3D:
	var verts := PackedVector3Array()
	for j in range(1, height_segments):
		var phi := PI * float(j) / height_segments
		var y := cos(phi) * radius
		var r := sin(phi) * radius
		for i in width_segments:
			var a0 := TAU * float(i) / width_segments
			var a1 := TAU * float(i + 1) / width_segments
			verts.append(Vector3(cos(a0) * r, y, sin(a0) * r))
			verts.append(Vector3(cos(a1) * r, y, sin(a1) * r))
	for i in width_segments:
		var a := TAU * float(i) / width_segments
		for j in height_segments:
			var p0 := PI * float(j) / height_segments
			var p1 := PI * float(j + 1) / height_segments
			verts.append(Vector3(cos(a) * sin(p0), cos(p0), sin(a) * sin(p0)) * radius)
			verts.append(Vector3(cos(a) * sin(p1), cos(p1), sin(a) * sin(p1)) * radius)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MeshKit.unshaded(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
