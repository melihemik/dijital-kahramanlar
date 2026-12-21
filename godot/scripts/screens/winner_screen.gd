class_name WinnerScreen
extends Control
## Kazanan ekranı (web: WinnerScreen): kazanan başlığı, iki grubun puanı ve "Yeniden Başla".
## Godot sürümünde başlığın üstünde salınan 3D altın kupa ve hafif bir konfeti yağmuru vardır.

const GOLD := Color("#ffc63a")
const PLINTH := Color("#3a201b")
const STAR_RED := Color("#d72d2d")

var _title: Label
var _scores: HBoxContainer
var _trophy_box: SubViewportContainer
var _trophy: Node3D
var _confetti: CPUParticles2D
var _score_labels := {}
var _time := 0.0


func _ready() -> void:
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.background())
	_confetti = _make_confetti()
	add_child(_confetti)

	# web: .winner-panel { display: grid; justify-items: center; gap: 28px }
	var panel := UI.vbox(28, BoxContainer.ALIGNMENT_CENTER)
	UI.center_in(self, panel)

	var trophy_row := Control.new()
	trophy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophy_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_child(trophy_row)
	_trophy_box = _make_trophy_view()
	UI.full_rect(_trophy_box)
	trophy_row.add_child(_trophy_box)
	var twinkles := Twinkles.new()
	UI.full_rect(twinkles)
	trophy_row.add_child(twinkles)

	_title = UI.wrap_label(Game.winner_text(), 108.8)
	_title.size_flags_horizontal = Control.SIZE_FILL
	panel.add_child(_title)

	# web: .winner-scores { grid 1fr 1fr; gap 24px; width: min(680px, 100%) }
	_scores = UI.hbox(24)
	_scores.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_child(_scores)
	for group_key in ["A", "B"]:
		_scores.add_child(_score_box(group_key))

	var restart := PixelButton.create("Yeniden Başla", "start")
	restart.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart.pressed.connect(Game.reset_progress)
	panel.add_child(restart)

	get_viewport().size_changed.connect(_layout)
	Game.session_changed.connect(_refresh)
	_layout()


func _refresh() -> void:
	_title.text = Game.winner_text()
	for group_key in _score_labels:
		_score_labels[group_key].text = str(Game.group_score(group_key))


func _layout() -> void:
	var view := get_viewport_rect().size
	_title.add_theme_font_size_override("font_size", int(round(clampf(view.x * 0.08, 48.0, 108.8))))
	_title.custom_minimum_size.x = minf(view.x - 56.0, 1400.0)
	# Uygulama düzeni: skor kutuları, oyun ekranlarının başlığı gibi tüm genişliği kaplar.
	_scores.custom_minimum_size.x = maxf(320.0, view.x - 56.0)
	var trophy_height := clampf(view.y * 0.22, 120.0, 240.0)
	(_trophy_box.get_parent() as Control).custom_minimum_size = Vector2(trophy_height * 1.15, trophy_height)
	_confetti.position = Vector2(view.x * 0.5, -40.0)
	_confetti.emission_rect_extents = Vector2(view.x * 0.5, 8.0)


func _process(delta: float) -> void:
	_time += delta
	if _trophy:
		_trophy.rotation.y = sin(_time * 0.9) * 0.55
		_trophy.position.y = sin(_time * 1.8) * 0.035


func _score_box(group_key: String) -> PanelContainer:
	var box := PanelContainer.new()
	var style := InkBox.make(Pal.FG, 5.0, 8.0, Vector2(12, 12))
	style.shadow_color = Color(0.169, 0.086, 0.075, 0.24)
	box.add_theme_stylebox_override("panel", style)
	box.custom_minimum_size = Vector2(0, 128)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := UI.vbox(2, BoxContainer.ALIGNMENT_CENTER)
	box.add_child(column)
	column.add_child(UI.label(Game.group_name(group_key), 25.6))
	var score := UI.label(str(Game.group_score(group_key)), 57.6)
	_score_labels[group_key] = score
	column.add_child(score)
	return box


# ---------------------------------------------------------------------------
# 3D kupa
# ---------------------------------------------------------------------------

func _make_trophy_view() -> SubViewportContainer:
	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	container.add_child(viewport)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#fffaf0")
	sky_material.sky_horizon_color = Color("#ffd27a")
	sky_material.ground_horizon_color = Color("#ffe0ae")
	sky_material.ground_bottom_color = Color("#e3a462")
	sky_material.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.55
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 4.0
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	viewport.add_child(world_env)

	var camera := Camera3D.new()
	camera.fov = 30.0
	var eye := Vector3(0, 0.98, 3.75)
	camera.transform = Transform3D(Basis.looking_at(Vector3(0, 0.55, 0) - eye, Vector3.UP), eye)
	viewport.add_child(camera)

	var key := DirectionalLight3D.new()
	key.light_color = Color("#fff1d6")
	key.light_energy = 1.25
	key.rotation_degrees = Vector3(-38, -32, 0)
	viewport.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#ffd9b7")
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-12, 60, 0)
	viewport.add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#fff6e6")
	rim.light_energy = 0.9
	rim.rotation_degrees = Vector3(-20, 165, 0)
	viewport.add_child(rim)

	_trophy = Node3D.new()
	viewport.add_child(_trophy)
	_build_trophy(_trophy)
	return container


static func _gold() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GOLD
	mat.metallic = 1.0
	mat.roughness = 0.28
	mat.metallic_specular = 0.6
	return mat


static func _build_trophy(root: Node3D) -> void:
	var gold := _gold()
	# Kupa gövdesi: içten (kase dibi) ağza, ağızdan dışa ve aşağı; ayak ve kaide (y yukarı).
	var profile := PackedVector2Array([
		Vector2(0.0, 0.66), Vector2(0.2, 0.69), Vector2(0.34, 0.8), Vector2(0.42, 0.96),
		Vector2(0.455, 1.12), Vector2(0.47, 1.24), Vector2(0.515, 1.275), Vector2(0.55, 1.245),
		Vector2(0.53, 1.12), Vector2(0.5, 0.96), Vector2(0.43, 0.8), Vector2(0.31, 0.66),
		Vector2(0.17, 0.57), Vector2(0.09, 0.5), Vector2(0.07, 0.42), Vector2(0.07, 0.33),
		Vector2(0.12, 0.29), Vector2(0.145, 0.25), Vector2(0.1, 0.205), Vector2(0.1, 0.16),
		Vector2(0.28, 0.135), Vector2(0.34, 0.1), Vector2(0.345, 0.02), Vector2(0.33, 0.0),
		Vector2(0.0, 0.0),
	])
	root.add_child(MeshKit.mesh_instance(MeshKit.lathe(profile, 64), gold))

	# Kulplar
	for side in [-1.0, 1.0]:
		var points := PackedVector3Array()
		for i in 19:
			var t := i / 18.0
			var p0 := Vector2(0.5, 1.1)
			var p1 := Vector2(0.9, 1.16)
			var p2 := Vector2(0.84, 0.72)
			var p3 := Vector2(0.38, 0.76)
			var u := 1.0 - t
			var p := p0 * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t
			points.append(Vector3(p.x * side, p.y, 0.0))
		root.add_child(MeshKit.mesh_instance(MeshKit.tube(points, 0.042, 12), gold))

	# Ön yüzde kırmızı yıldız
	var star := PackedVector2Array()
	for i in 10:
		var angle := PI * 0.5 + TAU * i / 10.0
		var radius := 0.15 if i % 2 == 0 else 0.065
		star.append(Vector2(cos(angle), sin(angle)) * radius)
	var star_material := StandardMaterial3D.new()
	star_material.albedo_color = STAR_RED
	star_material.roughness = 0.3
	star_material.emission_enabled = true
	star_material.emission = STAR_RED
	star_material.emission_energy_multiplier = 0.25
	var star_mesh := MeshKit.mesh_instance(MeshKit.extrude(star, 0.05), star_material)
	star_mesh.position = Vector3(0, 0.99, 0.505)
	star_mesh.rotation.x = 0.19  # kase yüzeyinin eğimine yaslanır
	root.add_child(star_mesh)

	# Koyu kaide ve altın plaket
	var plinth_material := StandardMaterial3D.new()
	plinth_material.albedo_color = PLINTH
	plinth_material.roughness = 0.5
	var plinth := MeshKit.mesh_instance(MeshKit.rounded_box(Vector3(0.84, 0.26, 0.84), 0.05), plinth_material)
	plinth.position = Vector3(0, -0.13, 0)
	root.add_child(plinth)
	var plate := MeshKit.mesh_instance(MeshKit.rounded_box(Vector3(0.46, 0.12, 0.03), 0.012), gold)
	plate.position = Vector3(0, -0.13, 0.422)
	root.add_child(plate)


# ---------------------------------------------------------------------------
# Süsler
# ---------------------------------------------------------------------------

## Kupanın çevresinde yanıp sönen dört köşeli parıltılar.
class Twinkles extends Control:
	const SPOTS := [
		[Vector2(0.16, 0.22), 1.0, 0.0], [Vector2(0.86, 0.16), 0.8, 1.3], [Vector2(0.9, 0.62), 0.65, 2.2],
		[Vector2(0.1, 0.66), 0.7, 3.1], [Vector2(0.74, 0.04), 0.55, 0.7],
	]
	var _time := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var unit := size.y * 0.075
		for spot in SPOTS:
			var phase: float = sin(_time * 2.4 + float(spot[2]))
			var k := maxf(0.0, phase)
			if k <= 0.02:
				continue
			var center: Vector2 = (spot[0] as Vector2) * size
			var r: float = unit * float(spot[1]) * (0.5 + 0.5 * k)
			var color := Color(1.0, 0.953, 0.875, k)
			var points := PackedVector2Array([
				center + Vector2(0, -r), center + Vector2(r * 0.22, -r * 0.22), center + Vector2(r, 0),
				center + Vector2(r * 0.22, r * 0.22), center + Vector2(0, r), center + Vector2(-r * 0.22, r * 0.22),
				center + Vector2(-r, 0), center + Vector2(-r * 0.22, -r * 0.22),
			])
			draw_colored_polygon(points, color)
			draw_circle(center, r * 0.16, Color(Pal.GOLD, k))


## Ekranın üstünden süzülen hafif konfeti (web'deki mini konfeti renkleri).
func _make_confetti() -> CPUParticles2D:
	var image := Image.create(16, 12, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var shade := Color(0.74, 0.7, 0.69)
	image.fill_rect(Rect2i(13, 0, 3, 12), shade)
	image.fill_rect(Rect2i(0, 9, 16, 3), shade)
	var particles := CPUParticles2D.new()
	particles.texture = ImageTexture.create_from_image(image)
	particles.amount = 70
	particles.lifetime = 10.0
	particles.preprocess = 8.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.direction = Vector2(0, 1)
	particles.spread = 18.0
	particles.gravity = Vector2(0, 26)
	particles.initial_velocity_min = 50.0
	particles.initial_velocity_max = 110.0
	particles.angular_velocity_min = -180.0
	particles.angular_velocity_max = 180.0
	particles.angle_min = 0.0
	particles.angle_max = 360.0
	particles.scale_amount_min = 0.75
	particles.scale_amount_max = 1.15
	particles.damping_min = 4.0
	particles.damping_max = 10.0
	var gradient := Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in Pal.CONFETTI.size():
		offsets.append(float(i) / Pal.CONFETTI.size())
		colors.append(Pal.CONFETTI[i])
	gradient.offsets = offsets
	gradient.colors = colors
	particles.color_initial_ramp = gradient
	return particles
