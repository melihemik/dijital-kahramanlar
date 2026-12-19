class_name MazeModels
## Virüs Avı karakterleri: özgün "Kalkan Bot" (antivirüs robotu) ve web sürümündeki
## virüs simgelerinden (Truva Virüsü, Casus Yazılım, Solucan Virüsü, Fidye Virüsü)
## türetilmiş 3B figürler. Simge koordinatları 44x44 SVG viewBox biriminden dönüştürülür.

## Simge birimi: 44 birim ≈ bir hücre.
const S := 1.22 / 44.0
const SCARED := Color("#1d4ed8")
const SCARED_EYE := Color("#38bdf8")
const CYAN := Color("#38bdf8")
const FIGURE_HEIGHT := 0.56
const FIGURE_TILT := -0.92
## Zemindeki aura halkası (SVG: r=20 kesikli daire) hücre içinde kalır.
const AURA_RADIUS := 0.43

static var _shield_shader: Shader


static func p(x: float, y: float, z: float = 0.0) -> Vector3:
	return Vector3((x - 22.0) * S, (22.0 - y) * S, z * S)


static func poly(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(Vector2((point.x - 22.0) * S, (22.0 - point.y) * S))
	return result


static func path(points: Array, z: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	for point in points:
		result.append(p(point.x, point.y, z))
	return result


# ---------------------------------------------------------------------------
# Malzemeler
# ---------------------------------------------------------------------------

static func body_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.3
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.4
	material.rim_enabled = true
	material.rim = 0.4
	material.rim_tint = 0.5
	return material


static func tint(material: StandardMaterial3D, color: Color, glow: float = 0.4) -> void:
	material.albedo_color = color
	material.emission = color
	material.emission_energy_multiplier = glow


static func eye_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.15
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.55
	return material


static func dark_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.02, 0.02, 0.03)
	material.roughness = 0.2
	material.clearcoat_enabled = true
	material.clearcoat = 0.7
	return material


static func glow_material(color: Color, energy: float = 2.4) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color * 0.4
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func _add(parent: Node3D, mesh: Mesh, material: Material, position: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshKit.mesh_instance(mesh, material)
	node.position = position
	parent.add_child(node)
	return node


static func _light(color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.light_specular = 0.3
	return light


# ---------------------------------------------------------------------------
# Kalkan Bot (oyuncu)
# ---------------------------------------------------------------------------

## Beyaz gövdeli, ekran yüzlü küçük antivirüs robotu: göğsünde altın kalkan amblemi,
## başında altın uçlu anten, altında süzülme halkası. Varsayılan bakış yönü -Z.
static func make_bot() -> Dictionary:
	var root := Node3D.new()
	# Yüksekten bakan kamerada yüz görünsün diye robot kameraya doğru hafifçe yaslanır.
	var lean := Node3D.new()
	lean.rotation.x = -0.42
	root.add_child(lean)
	var pivot := Node3D.new()
	lean.add_child(pivot)
	var body := Node3D.new()
	pivot.add_child(body)

	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color("#eef4fb")
	shell.roughness = 0.24
	shell.emission_enabled = true
	shell.emission = Color("#dbeafe")
	shell.emission_energy_multiplier = 0.12
	shell.rim_enabled = true
	shell.rim = 0.3
	shell.clearcoat_enabled = true
	shell.clearcoat = 0.7
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#facc15")
	gold.roughness = 0.22
	gold.metallic = 0.35
	gold.emission_enabled = true
	gold.emission = Color("#eab308")
	gold.emission_energy_multiplier = 0.45
	var trim := MeshKit.mat(Color("#1e293b"), 0.35, 0.5)

	# Baş: yuvarlatılmış küp ve ekran yüz
	_add(body, MeshKit.rounded_box(Vector3(0.56, 0.44, 0.46), 0.14, 4), shell, Vector3(0, 0.6, 0))
	var screen_material := MeshKit.mat(Color("#0b1220"), 0.1, 0.2)
	screen_material.clearcoat_enabled = true
	screen_material.clearcoat = 1.0
	_add(body, MeshKit.rounded_box(Vector3(0.47, 0.34, 0.08), 0.1, 3), screen_material, Vector3(0, 0.6, -0.205))
	var eye_glow := glow_material(CYAN, 3.4)
	var eyes: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var eye := _add(body, MeshKit.rounded_box(Vector3(0.1, 0.15, 0.03), 0.04, 2), eye_glow, Vector3(side * 0.105, 0.635, -0.25))
		eyes.append(eye)
	var smile := MeshKit.tube(PackedVector3Array([
		Vector3(-0.06, 0.535, -0.252), Vector3(-0.03, 0.518, -0.252), Vector3(0.0, 0.512, -0.252),
		Vector3(0.03, 0.518, -0.252), Vector3(0.06, 0.535, -0.252),
	]), 0.011, 6)
	_add(body, smile, eye_glow)
	for side in [-1.0, 1.0]:
		var ear := CylinderMesh.new()
		ear.top_radius = 0.07
		ear.bottom_radius = 0.07
		ear.height = 0.07
		var ear_node := _add(body, ear, gold, Vector3(side * 0.29, 0.6, 0))
		ear_node.rotation.z = PI * 0.5
		var cap := CylinderMesh.new()
		cap.top_radius = 0.042
		cap.bottom_radius = 0.042
		cap.height = 0.08
		var cap_node := _add(body, cap, glow_material(CYAN, 2.4), Vector3(side * 0.3, 0.6, 0))
		cap_node.rotation.z = PI * 0.5
	var back_emblem := Node3D.new()
	back_emblem.position = Vector3(0, 0.6, 0.235)
	back_emblem.scale = Vector3.ONE * 1.25
	body.add_child(back_emblem)
	_add(back_emblem, MeshKit.extrude(PackedVector2Array([
		Vector2(-0.1, 0.1), Vector2(0.1, 0.1), Vector2(0.1, 0.0), Vector2(0.07, -0.065),
		Vector2(0.0, -0.12), Vector2(-0.07, -0.065), Vector2(-0.1, 0.0),
	]), 0.03), gold)
	var antenna := CylinderMesh.new()
	antenna.top_radius = 0.013
	antenna.bottom_radius = 0.018
	antenna.height = 0.14
	_add(body, antenna, MeshKit.mat(Color("#94a3b8"), 0.3, 0.6), Vector3(0, 0.88, 0))
	var bulb := _add(body, MeshKit.sphere(0.055, 16, 8), gold, Vector3(0, 0.97, 0))

	# Gövde ve göğüs kalkanı
	_add(body, MeshKit.rounded_box(Vector3(0.36, 0.24, 0.3), 0.09, 3), shell, Vector3(0, 0.27, 0))
	_add(body, MeshKit.rounded_box(Vector3(0.3, 0.05, 0.26), 0.02, 2), trim, Vector3(0, 0.385, 0))
	var emblem := Node3D.new()
	emblem.position = Vector3(0, 0.27, -0.17)
	emblem.rotation = Vector3(0, PI, 0)
	body.add_child(emblem)
	var shield_points := PackedVector2Array([
		Vector2(-0.1, 0.1), Vector2(0.1, 0.1), Vector2(0.1, 0.0), Vector2(0.07, -0.065),
		Vector2(0.0, -0.12), Vector2(-0.07, -0.065), Vector2(-0.1, 0.0),
	])
	_add(emblem, MeshKit.extrude(shield_points, 0.045), gold)
	var check := MeshKit.tube(PackedVector3Array([
		Vector3(-0.045, 0.0, 0.028), Vector3(-0.01, -0.04, 0.028), Vector3(0.05, 0.055, 0.028),
	]), 0.015, 6)
	_add(emblem, check, MeshKit.mat(Color("#1d4ed8"), 0.3, 0.1))

	# Süzülme halkası
	var hover := TorusMesh.new()
	hover.inner_radius = 0.15
	hover.outer_radius = 0.19
	hover.rings = 40
	hover.ring_segments = 8
	var hover_node := _add(body, hover, glow_material(CYAN, 2.6), Vector3(0, 0.08, 0))

	# Antivirüs kalkanı baloncuğu
	if _shield_shader == null:
		_shield_shader = load("res://shaders/shield_bubble.gdshader")
	var bubble_material := ShaderMaterial.new()
	bubble_material.shader = _shield_shader
	var bubble := _add(root, MeshKit.sphere(0.6, 40, 20), bubble_material, Vector3(0, 0.5, 0))
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false

	var light := _light(Color("#ffe08a"), 1.1, 1.7)
	light.position = Vector3(0, 0.03, 0)
	root.add_child(light)
	MeshKit.enable_shadows(body)
	hover_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {
		"root": root, "pivot": pivot, "body": body, "eyes": eyes, "bulb": bulb,
		"bubble": bubble, "bubble_material": bubble_material, "light": light,
		"shell": shell, "hover": hover_node,
	}


# ---------------------------------------------------------------------------
# Virüsler
# ---------------------------------------------------------------------------

## Tüm virüslerin ortak iskeleti: zemin aurası (kesikli halka + saydam disk),
## kameraya doğru eğik figür, eve dönüş gözleri ve renkli ışık.
static func make_virus(id: String, color: Color) -> Dictionary:
	var root := Node3D.new()
	var figure := Node3D.new()
	figure.position = Vector3(0, FIGURE_HEIGHT, 0)
	figure.rotation.x = FIGURE_TILT
	root.add_child(figure)
	var flip := Node3D.new()
	figure.add_child(flip)

	var v := {
		"id": id, "root": root, "figure": figure, "flip": flip, "base_color": color,
		"body": [], "eyes": [], "eye_colors": [], "normal_only": [], "scared_only": [],
		"wiggle": [], "iris": null, "pupils": [], "pupil_colors": [], "flips": id == "trojan" or id == "worm",
	}

	var aura := Node3D.new()
	aura.position = Vector3(0, 0.02, 0)
	root.add_child(aura)
	var fill_material := MeshKit.unshaded(Color(color.r, color.g, color.b, 0.2))
	fill_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fill := _add(aura, MeshKit.ring(0.0, AURA_RADIUS, 40), fill_material)
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dashed_fill := 4.0 / 6.0 if id == "trojan" or id == "ransom" else 0.5
	var ring_material := glow_material(color, 2.0)
	ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := _add(aura, MeshKit.dashed_ring(AURA_RADIUS - 0.035, AURA_RADIUS + 0.025, 21, dashed_fill), ring_material)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.aura = aura
	v.ring_material = ring_material

	match id:
		"trojan":
			_trojan(v, color)
		"worm":
			_worm(v, color)
		"ransom":
			_ransom(v, color)
		_:
			_spyware(v, color)
	MeshKit.enable_shadows(figure)

	var returning := _returning_eyes()
	returning.position = Vector3(0, FIGURE_HEIGHT, 0)
	returning.rotation.x = FIGURE_TILT
	returning.visible = false
	root.add_child(returning)
	v.returning = returning

	var light := _light(color, 1.3, 1.7)
	light.position = Vector3(0, 0.45, 0.1)
	root.add_child(light)
	v.light = light
	return v


static func _eye(v: Dictionary, parent: Node3D, radius: float, position: Vector3, normal_color: Color, scared_color: Color) -> MeshInstance3D:
	var material := eye_material(normal_color)
	v.eyes.append(material)
	v.eye_colors.append([normal_color, scared_color])
	return _add(parent, MeshKit.sphere(radius, 20, 10), material, position)


## Truva Virüsü: at başı silüeti (SVG yolundan kalınlaştırılmış), sarı göz.
static func _trojan(v: Dictionary, color: Color) -> void:
	var flip: Node3D = v.flip
	var body := body_material(color)
	v.body.append(body)
	var head := [
		Vector2(12, 34), Vector2(14, 26), Vector2(16, 18), Vector2(22, 10), Vector2(28, 14), Vector2(33, 16),
		Vector2(35, 22), Vector2(31, 24), Vector2(27, 22), Vector2(26, 28), Vector2(32, 34),
	]
	_add(flip, MeshKit.extrude(poly(head), 10.0 * S), body)
	for ear in [[Vector2(21, 11), Vector2(23, 5), Vector2(26, 10)], [Vector2(17, 17), Vector2(14, 12), Vector2(19, 15)]]:
		_add(flip, MeshKit.extrude(poly(ear), 6.0 * S), body)
	_eye(v, flip, 2.7 * S, p(28, 18, 4.8), Color("#fef08a"), SCARED_EYE)
	var mouth := _add(flip, MeshKit.tube(path([Vector2(27, 22), Vector2(31, 24), Vector2(29, 27)], 5.2), 0.85 * S, 6), dark_material())
	v.normal_only.append(mouth)
	var zig := _add(flip, MeshKit.tube(path([Vector2(18, 29), Vector2(21, 27), Vector2(24, 29), Vector2(27, 27)], 5.4), 1.05 * S, 6), glow_material(SCARED_EYE, 2.0))
	v.scared_only.append(zig)


## Solucan Virüsü: büyüyen üç gövde boğumu, antenler, bacaklar ve iki göz.
static func _worm(v: Dictionary, color: Color) -> void:
	var flip: Node3D = v.flip
	var body := body_material(color)
	v.body.append(body)
	for leg in [[Vector2(12, 32), Vector2(8, 36)], [Vector2(18, 30), Vector2(16, 36)], [Vector2(24, 26), Vector2(26, 34)]]:
		_add(flip, MeshKit.tube(path(leg, -1.0), 1.1 * S, 6), body)
	var segments := [[14.0, 28.0, 6.0], [20.0, 24.0, 7.0], [27.0, 19.0, 8.0]]
	var head: Node3D
	for segment in segments:
		var holder := Node3D.new()
		holder.position = p(segment[0], segment[1])
		flip.add_child(holder)
		_add(holder, MeshKit.sphere(float(segment[2]) * S, 28, 14), body)
		v.wiggle.append(holder)
		head = holder
	var origin := head.position
	for antenna in [[Vector2(28, 12), Vector2(33, 7), Vector2(34, 6)], [Vector2(24, 13), Vector2(22, 7), Vector2(22, 6)]]:
		var line := path([antenna[0], antenna[1]], 0.0)
		for i in line.size():
			line[i] -= origin
		_add(head, MeshKit.tube(line, 1.3 * S, 6), body)
		_add(head, MeshKit.sphere(2.1 * S, 12, 6), body, p(antenna[2].x, antenna[2].y) - origin)
	_eye(v, head, 2.8 * S, p(26, 17, 6.4) - origin, Color.WHITE, SCARED_EYE)
	_eye(v, head, 2.2 * S, p(31, 18, 5.8) - origin, Color.WHITE, SCARED_EYE)
	var pupil := dark_material()
	_add(head, MeshKit.sphere(1.4 * S, 12, 6), pupil, p(27, 17, 8.5) - origin)
	_add(head, MeshKit.sphere(1.1 * S, 12, 6), pupil, p(32, 18, 7.5) - origin)


## Fidye Virüsü: asma kilit gövdesi ve kilit halkası, gözler ve sivri diş.
static func _ransom(v: Dictionary, color: Color) -> void:
	var flip: Node3D = v.flip
	var body := body_material(color)
	v.body.append(body)
	_add(flip, MeshKit.rounded_box(Vector3(20.0 * S, 16.0 * S, 12.0 * S), 3.0 * S, 3), body, p(22, 28))
	var shackle: Array = [Vector2(16, 21), Vector2(16, 14)]
	for i in range(1, 16):
		var angle := PI + PI * float(i) / 16.0
		shackle.append(Vector2(22.0 + 6.0 * cos(angle), 14.0 + 6.0 * sin(angle)))
	shackle.append(Vector2(28, 14))
	shackle.append(Vector2(28, 21))
	var metal := body_material(color)
	metal.metallic = 0.45
	metal.roughness = 0.22
	v.body.append(metal)
	_add(flip, MeshKit.tube(path(shackle, 0.0), 1.7 * S, 8), metal)
	var features := Node3D.new()
	flip.add_child(features)
	v.normal_only.append(features)
	for x in [18.0, 26.0]:
		_eye(v, features, 2.3 * S, p(x, 26, 6.4), Color.WHITE, SCARED_EYE)
		_add(features, MeshKit.sphere(1.15 * S, 12, 6), dark_material(), p(x, 26, 8.2))
	_add(features, MeshKit.extrude(poly([Vector2(20, 31), Vector2(24, 31), Vector2(22, 34)]), 1.4 * S), dark_material(), Vector3(0, 0, 6.4 * S))
	var zig := _add(flip, MeshKit.tube(path([Vector2(18, 30), Vector2(20, 28), Vector2(22, 30), Vector2(24, 28), Vector2(26, 30)], 6.6), 1.05 * S, 6), glow_material(SCARED_EYE, 2.0))
	v.scared_only.append(zig)


## Casus Yazılım: badem biçimli göz merceği, renkli iris, kırmızı göz bebeği ve nişangâh çizgileri.
static func _spyware(v: Dictionary, color: Color) -> void:
	var flip: Node3D = v.flip
	var body := body_material(color)
	v.body.append(body)
	var upper := MeshKit.quad_bezier(Vector2(10, 22), Vector2(22, 10), Vector2(34, 22), 14)
	var lower := MeshKit.quad_bezier(Vector2(34, 22), Vector2(22, 34), Vector2(10, 22), 14)
	var outline: Array = []
	for i in upper.size() - 1:
		outline.append(upper[i])
	for i in lower.size() - 1:
		outline.append(lower[i])
	var lens := MeshKit.mat(Color("#1e1b4b"), 0.15, 0.1)
	lens.clearcoat_enabled = true
	lens.clearcoat = 0.9
	_add(flip, MeshKit.extrude(poly(outline), 5.0 * S), lens)
	var rim_points: Array = outline.duplicate()
	rim_points.append(outline[0])
	rim_points.append(outline[1])
	_add(flip, MeshKit.tube(path(rim_points, 0.0), 1.9 * S, 8, false), body)
	var iris := Node3D.new()
	iris.position = p(22, 22, 2.4)
	flip.add_child(iris)
	var iris_ball := _add(iris, MeshKit.sphere(6.0 * S, 28, 14), body)
	iris_ball.scale = Vector3(1, 1, 0.42)
	var pupil_material := eye_material(Color("#ef4444"))
	v.pupils.append(pupil_material)
	v.pupil_colors.append([Color("#ef4444"), SCARED_EYE])
	var pupil := _add(iris, MeshKit.sphere(3.0 * S, 20, 10), pupil_material, Vector3(0, 0, 2.2 * S))
	pupil.scale = Vector3(1, 1, 0.5)
	v.iris = iris
	for tick in [[Vector2(22, 11.5), Vector2(22, 15)], [Vector2(22, 29), Vector2(22, 32.5)], [Vector2(11.5, 22), Vector2(15, 22)], [Vector2(29, 22), Vector2(32.5, 22)]]:
		_add(flip, MeshKit.tube(path(tick, 3.0), 1.05 * S, 6), body)


## Temizlenen virüsün yuvaya dönen gözleri (web: ReturningVirusIcon).
static func _returning_eyes() -> Node3D:
	var group := Node3D.new()
	var white := eye_material(Color.WHITE)
	white.emission = CYAN
	white.emission_energy_multiplier = 0.9
	var pupil := eye_material(Color("#2563eb"))
	var pupils := Node3D.new()
	pupils.name = "Pupils"
	for x in [16.0, 28.0]:
		_add(group, MeshKit.sphere(4.5 * S, 24, 12), white, p(x, 22))
		var dot := _add(pupils, MeshKit.sphere(2.2 * S, 14, 7), pupil, p(x, 22, 3.6))
		dot.scale = Vector3(1, 1, 0.6)
	group.add_child(pupils)
	return group
