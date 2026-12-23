class_name Fx
## 3B parçacık patlamaları: konfeti, yıldız, duman, su sıçraması, parıltı.
## Hepsi tek seferliktir ve bitince kendini siler.

static var _meshes := {}
static var _materials := {}


## Parçacıkların boyası; lit: ışık alan (top) ya da kendi renginde (yıldız, kıvılcım).
static func paint(lit: bool) -> StandardMaterial3D:
	var key := "lit" if lit else "flat"
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if lit else BaseMaterial3D.SHADING_MODE_UNSHADED
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.roughness = 0.6
		_materials[key] = m
	return _materials[key]


## Takla atan konfeti kâğıdının boyası.
static func paper() -> ShaderMaterial:
	if not _materials.has("paper"):
		_materials["paper"] = Decor.shader("paper")
	return _materials["paper"]


## Kalın yıldız ağı. Kolların bir yanı biraz koyudur; ışık almadan da kabarık görünür.
static func star_mesh() -> ArrayMesh:
	if not _meshes.has("star"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var corners: Array[Vector3] = []
		for i in 10:
			var a := PI * 0.5 + TAU * i / 10.0
			var r := 1.0 if i % 2 == 0 else 0.5
			corners.append(Vector3(cos(a) * r, sin(a) * r, 0))
		for i in 10:
			var a := corners[i]
			var b := corners[(i + 1) % 10]
			st.set_color(Color.WHITE if i % 2 == 0 else Color(0.84, 0.80, 0.88))
			for side: float in [1.0, -1.0]:
				var tip := Vector3(0, 0, 0.34 * side)
				var n := (a - tip).cross(b - tip).normalized()
				if n.z * side < 0.0:
					n = -n
				st.set_normal(n)
				st.add_vertex(tip)
				st.set_normal(n)
				st.add_vertex(a)
				st.set_normal(n)
				st.add_vertex(b)
		st.set_material(paint(false))
		_meshes["star"] = st.commit()
	return _meshes["star"]


static func _mesh(kind: String) -> Mesh:
	if kind == "star":
		return star_mesh()
	if not _meshes.has(kind):
		var mesh: PrimitiveMesh
		match kind:
			"paper":
				var box := BoxMesh.new()
				box.size = Vector3(1.0, 0.62, 0.06)
				mesh = box
				mesh.material = paper()
			_:
				var ball := SphereMesh.new()
				ball.radius = 0.5
				ball.height = 1.0
				ball.radial_segments = 12
				ball.rings = 6
				mesh = ball
				mesh.material = paint(kind == "ball")
		_meshes[kind] = mesh
	return _meshes[kind]


static func _fade(colors: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([colors[0], colors[1]])
	return gradient


static func _size_curve(points: Array) -> Curve:
	var curve := Curve.new()
	for p: Vector2 in points:
		curve.add_point(p)
	return curve


static func _spawn(parent: Node, at: Vector3, kind: String, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _mesh(kind)
	p.amount = maxi(1, amount)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.96
	p.lifetime_randomness = 0.35
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.position = at
	p.scale_amount_curve = _size_curve([Vector2(0, 0.2), Vector2(0.12, 1.0), Vector2(0.6, 0.9), Vector2(1, 0.0)])
	p.restart()
	p.finished.connect(p.queue_free)
	return p


static func _rainbow(colors: Array) -> Gradient:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var values := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / maxf(1.0, colors.size() - 1.0))
		values.append(colors[i])
	gradient.offsets = offsets
	gradient.colors = values
	return gradient


## Rengârenk kâğıt parçaları.
static func confetti(parent: Node, at: Vector3, amount: int = 60, power: float = 6.0, size: float = 0.14, colors: Array = Pal.CONFETTI) -> CPUParticles3D:
	var p := _spawn(parent, at, "paper", int(amount * Quality.density()), 2.4)
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = power * 0.55
	p.initial_velocity_max = power * 1.15
	p.gravity = Vector3(0, -7.5, 0)
	p.damping_min = 1.0
	p.damping_max = 2.4
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -520.0
	p.angular_velocity_max = 520.0
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.3
	p.color_initial_ramp = _rainbow(colors)
	return p


static func stars(parent: Node, at: Vector3, amount: int = 14, power: float = 3.2, size: float = 0.17, color: Color = Color("#ffd93b")) -> CPUParticles3D:
	var p := _spawn(parent, at, "star", amount, 0.9)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = power * 0.5
	p.initial_velocity_max = power
	p.gravity = Vector3(0, -2.0, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	p.scale_amount_min = size * 0.45
	p.scale_amount_max = size
	p.color_initial_ramp = _rainbow([color, color.lightened(0.55), Color.WHITE])
	return p


## Havai fişek patlaması: dışta top hâlinde açılan kıvılcımlar, içte yıldızlar.
static func firework(parent: Node, at: Vector3, color: Color, power: float = 6.5, size: float = 0.22) -> void:
	for layer in 2:
		var outer := layer == 0
		var p := _spawn(parent, at, "dot" if outer else "star", int((54 if outer else 16) * Quality.density()), 1.35 if outer else 1.1)
		p.explosiveness = 1.0
		p.lifetime_randomness = 0.22
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = power * (0.86 if outer else 0.34)
		p.initial_velocity_max = power * (1.0 if outer else 0.62)
		p.gravity = Vector3(0, -1.9, 0)
		p.damping_min = power * 0.62
		p.damping_max = power * 0.78
		p.scale_amount_min = size * (0.55 if outer else 0.8)
		p.scale_amount_max = size * (1.0 if outer else 1.35)
		p.scale_amount_curve = _size_curve([Vector2(0, 0.5), Vector2(0.15, 1.0), Vector2(0.55, 0.8), Vector2(1, 0.0)])
		p.color_initial_ramp = _rainbow([color, color.lightened(0.35)] if outer else [color.lightened(0.7), Color("#fff3b0")])
	ring(parent, at, power * 0.34, color.lightened(0.5), 0.35)


static func puff(parent: Node, at: Vector3, amount: int = 10, size: float = 0.35, color: Color = Color.WHITE, power: float = 1.6) -> CPUParticles3D:
	var p := _spawn(parent, at, "ball", amount, 0.55)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.35
	p.direction = Vector3.UP
	p.spread = 95.0
	p.initial_velocity_min = power * 0.4
	p.initial_velocity_max = power
	p.gravity = Vector3(0, 0.6, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size * 1.15
	p.color_initial_ramp = _rainbow([color, color.darkened(0.07)])
	return p


static func splash(parent: Node, at: Vector3, amount: int = 22, power: float = 4.2, size: float = 0.17) -> CPUParticles3D:
	var p := _spawn(parent, at, "ball", amount, 0.85)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28
	p.direction = Vector3.UP
	p.spread = 34.0
	p.initial_velocity_min = power * 0.5
	p.initial_velocity_max = power
	p.gravity = Vector3(0, -10.0, 0)
	p.scale_amount_min = size * 0.4
	p.scale_amount_max = size
	p.color_initial_ramp = _rainbow([Color("#e9fcff"), Color("#8fe4ff"), Color("#ffffff")])
	return p


static func ring_paint() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/ring.gdshader")
	return material


## Büyüyüp incelen şok halkası. flat: yere yatık (kameraya dönmez).
static func ring(parent: Node, at: Vector3, radius: float = 1.4, color: Color = Color.WHITE, seconds: float = 0.45, flat: bool = false) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	var material := ring_paint()
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("flat_ring", flat)
	var node := MeshInstance3D.new()
	node.name = "Ring"
	node.mesh = quad
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = at
	if flat:
		node.rotation.x = -PI * 0.5
	var tween := node.create_tween()
	tween.tween_method(func(t: float) -> void: material.set_shader_parameter("t", t), 0.0, 1.0, seconds)
	tween.tween_callback(node.queue_free)


## Çevrede süzülen kalıcı parıltılar (kapatmak için emitting = false).
static func ambient(parent: Node, at: Vector3, extents: Vector3, amount: int = 24, size: float = 0.08, color: Color = Color("#fff3b0"), kind: String = "dot") -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _mesh(kind)
	p.amount = maxi(1, int(amount * Quality.density()))
	p.lifetime = 4.5
	p.preprocess = 4.0
	p.lifetime_randomness = 0.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(0.3, 1.0, 0.0)
	p.spread = 60.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.35
	p.gravity = Vector3.ZERO
	p.scale_amount_min = size * 0.4
	p.scale_amount_max = size
	p.scale_amount_curve = _size_curve([Vector2(0, 0), Vector2(0.25, 1), Vector2(0.75, 1), Vector2(1, 0)])
	p.color = color
	parent.add_child(p)
	p.position = at
	return p
