class_name Decor
## Sahne kurma yardımcıları: model yerleştirme, serpiştirme, su, zemin, bulut.


static func put(parent: Node, model_name: String, at: Vector3, yaw: float = 0.0, size: float = 1.0) -> Node3D:
	var node := Assets.model(model_name)
	parent.add_child(node)
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * size
	return node


static func tinted(parent: Node, model_name: String, at: Vector3, color: Color, yaw: float = 0.0, size: float = 1.0, only_kind: String = "") -> Node3D:
	var node := put(parent, model_name, at, yaw, size)
	Assets.tint_model(node, color, only_kind)
	return node


## Aynı modelden çok sayıda (tek çizim çağrısıyla).
static func scatter(parent: Node, model_name: String, spots: Array[Transform3D], shadows: bool = false) -> MultiMeshInstance3D:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.mesh = Assets.mesh(model_name)
	mesh.instance_count = spots.size()
	for i in spots.size():
		mesh.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func spot(at: Vector3, yaw: float = 0.0, size: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)


## Halka biçimli alana rastgele yerleşim (iç yarıçap, dış yarıçap).
static func ring_spots(rng: RandomNumberGenerator, count: int, inner: float, outer: float, height: float, small: float, large: float, center: Vector3 = Vector3.ZERO) -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for i in int(count * Quality.density()):
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(inner * inner, outer * outer))
		spots.append(spot(center + Vector3(cos(a) * r, height, sin(a) * r), rng.randf() * TAU, rng.randf_range(small, large)))
	return spots


static func plane(parent: Node, size: Vector2, at: Vector3, material: Material, cells: int = 0) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.subdivide_width = cells
	mesh.subdivide_depth = cells
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = at
	return node


static func shader(path: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % path)
	for key in params:
		m.set_shader_parameter(key, params[key])
	return m


static func sea(parent: Node, height: float = 0.0, params: Dictionary = {}, side: float = 260.0) -> MeshInstance3D:
	var water := shader("water_toon", params)
	# Saydamların hepsinden önce çizilir; yoksa uzaktaki halka ve parıltıların üstünü boyar.
	water.render_priority = -100
	return plane(parent, Vector2(side, side), Vector3(0, height, 0), water, 90)


static func ground(parent: Node, side: float, height: float, a: Color, b: Color, c: Color) -> MeshInstance3D:
	return plane(parent, Vector2(side, side), Vector3(0, height, 0), shader("ground_toon", {"color_a": a, "color_b": b, "color_c": c}))


static func solid(color: Color, rough: float = 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic_specular = 0.35
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.rim_enabled = true
	m.rim = 0.2
	return m


static func ball(parent: Node, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	parent.add_child(node)
	node.position = at
	return node


## Yavaşça süzülen bulutlar.
static func clouds(parent: Node, count: int, low: Vector3, high: Vector3, small: float = 1.0, large: float = 2.2, speed: float = 0.25) -> Drift:
	var field := Drift.new()
	parent.add_child(field)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in count:
		var at := Vector3(lerpf(low.x, high.x, (i + rng.randf()) / count), rng.randf_range(low.y, high.y), rng.randf_range(low.z, high.z))
		var node := put(field, ["cloud_a", "cloud_b", "cloud_c"][i % 3], at, rng.randf_range(-20, 20), rng.randf_range(small, large))
		for part in Assets.meshes_in(node):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.low = low.x
	field.high = high.x
	field.speed = speed
	return field


## Kendi ekseninde hafifçe inip çıkan ve sallanan nesne.
static func bob(node: Node3D, height: float = 0.12, speed: float = 1.0, tilt: float = 2.0) -> Bob:
	var bobber := Bob.new()
	bobber.height = height
	bobber.speed = speed
	bobber.tilt = deg_to_rad(tilt)
	node.add_child(bobber)
	return bobber


## Bulutlar bir uçta usulca büyür, öbür uçta küçülür; uçlar ekranda kalsa da belirip kayboldukları görünmez.
class Drift extends Node3D:
	var low := -40.0
	var high := 40.0
	var speed := 0.25
	var _sizes: Array[float] = []

	func _process(delta: float) -> void:
		var edge := (high - low) * 0.05
		for i in get_child_count():
			var cloud := get_child(i) as Node3D
			if _sizes.size() <= i:
				_sizes.append(cloud.scale.y)
			cloud.position.x += speed * delta
			if cloud.position.x > high:
				cloud.position.x = low
			var room := minf(cloud.position.x - low, high - cloud.position.x)
			cloud.scale = Vector3.ONE * _sizes[i] * maxf(0.001, smoothstep(0.0, edge, room))


class Bob extends Node:
	var height := 0.12
	var speed := 1.0
	var tilt := 0.03
	var _time := randf() * TAU
	var _home := Vector3.ZERO
	var _turn := Vector3.ZERO
	var _host: Node3D

	func _ready() -> void:
		_host = get_parent() as Node3D
		rehome()

	func rehome() -> void:
		_home = _host.position
		_turn = _host.rotation

	func _process(delta: float) -> void:
		_time += delta * speed
		_host.position.y = _home.y + sin(_time * 1.7) * height
		_host.rotation.x = _turn.x + sin(_time * 1.1) * tilt
		_host.rotation.z = _turn.z + cos(_time * 1.3) * tilt
