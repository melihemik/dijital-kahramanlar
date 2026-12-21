class_name BalloonGame
extends GameScreen
## Balon Oyunu: doğru cevabı taşıyan balonu patlat.
## Fizik web sürümüyle aynı (piksel uzayında), balonlar 3B olarak çizilir.

const PALETTES := [
	[Color("#ff598f"), Color("#ff9ebb"), Color("#c9184a")],
	[Color("#00b4d8"), Color("#90e0ef"), Color("#0077b6")],
	[Color("#ffb703"), Color("#ffe169"), Color("#fb8500")],
	[Color("#06d6a0"), Color("#80ed99"), Color("#059669")],
	[Color("#a370f7"), Color("#d8bbff"), Color("#7928ca")],
]
const PX := 175.0  # 1 dünya birimi = 175 px (balon genişliği)
const BODY_H := 215.0
const TOP_RY := 86.0
const BOTTOM_RY := 129.0

var _layer: BalloonLayer
var _viewport: SubViewport
var _camera: Camera3D
var _world: Node3D
var _balloons: Array = []
var _choices: Array = []
var _question_id := ""
var _question_label: Label
var _panel: PanelContainer
var _entrance_start := 0.0
var _spawn_start := 0.0
var _hover_index := -1
var _shake_index := -1
var _shake_start := -10.0
var _reset_button: PixelButton
var _body_mesh: ArrayMesh
var _knot_mesh: ArrayMesh
var _string_mesh: ArrayMesh


## Yalnızca balonların üzerinde girdi alan katman.
class BalloonLayer extends SubViewportContainer:
	var game: BalloonGame

	func _has_point(point: Vector2) -> bool:
		return game != null and game.balloon_at(point) >= 0

	func _gui_input(event: InputEvent) -> void:
		if game == null:
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var index := game.balloon_at(event.position)
			if index >= 0:
				game.on_balloon_clicked(index)
				accept_event()
		elif event is InputEventScreenTouch and event.pressed:
			var touch_index := game.balloon_at(event.position)
			if touch_index >= 0:
				game.on_balloon_clicked(touch_index)
				accept_event()


func build_game() -> void:
	_build_meshes()
	# Soru paneli (balonların önünde, girdiyi engellemez)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", InkBox.make(Pal.FG, 5.0, 8.0, Vector2(28, 14)))
	_panel.z_index = 10
	var column := UI.vbox(4, BoxContainer.ALIGNMENT_CENTER)
	_panel.add_child(column)
	var chapter := UI.label("KAPI 1", 17.6, Pal.RED)
	var spaced := FontVariation.new()
	spaced.base_font = UI.font()
	spaced.spacing_glyph = 2
	chapter.add_theme_font_override("font", spaced)
	column.add_child(chapter)
	_question_label = UI.wrap_label("", 33.6)
	_question_label.add_theme_constant_override("line_spacing", 5)
	column.add_child(_question_label)
	var subtitle := UI.label("Doğru cevabı taşıyan balonu patlat.", 16.8, Pal.with_alpha(Pal.INK, 0.75))
	column.add_child(subtitle)
	var holder := UI.hbox(0, BoxContainer.ALIGNMENT_CENTER)
	holder.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	holder.offset_top = 12
	holder.z_index = 10
	_panel.custom_minimum_size = Vector2(0, 0)
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.add_child(_panel)
	stage.add_child(holder)
	stage.resized.connect(_layout_panel)
	_layout_panel()

	# 3B balon katmanı (tam ekran, şeffaf)
	_layer = BalloonLayer.new()
	_layer.game = self
	_layer.stretch = true
	_layer.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UI.full_rect(_layer)
	add_child(_layer)
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.handle_input_locally = false
	_layer.add_child(_viewport)
	_world = Node3D.new()
	_viewport.add_child(_world)
	_setup_world()

	# Sıfırlama butonu balonların ve soru bandının üstünde (web: z-index 150)
	_reset_button = make_reset_button()
	# Soru bandı z 10 + 10 = 20'de çizilir; buton onun da üstünde kalmalı.
	_reset_button.z_index = 30
	add_child(_reset_button)
	_panel.resized.connect(_place_reset)
	_place_reset.call_deferred()

	Game.session_changed.connect(_on_session_changed)
	resized.connect(_update_camera)
	_update_camera()
	_on_session_changed()


func _layout_panel() -> void:
	if _panel == null:
		return
	# Uygulama düzeni: soru paneli, başlıkla aynı hizada sahnenin tüm genişliğine yayılan
	# bir banttır; sıfırlama butonu bandın sağ ucunda durur, metin ortada kalır.
	var width := maxf(320.0, stage.size.x)
	_panel.custom_minimum_size.x = width
	_question_label.custom_minimum_size.x = minf(width - 66.0 - 2.0 * 80.0, 1100.0)
	_place_reset.call_deferred()


## Sıfırlama butonunu soru bandının sağ ucuna, dikeyde ortalı yerleştirir.
func _place_reset() -> void:
	if _reset_button == null or _panel == null:
		return
	var panel_rect := _panel.get_global_rect()
	var local := panel_rect.position - global_position
	var button_size := _reset_button.get_combined_minimum_size()
	_reset_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_reset_button.position = Vector2(local.x + panel_rect.size.x - button_size.x - 22.0,
		local.y + (panel_rect.size.y - button_size.y) * 0.5)
	_reset_button.size = button_size


func _setup_world() -> void:
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.position = Vector3(0, 0, 40)
	_camera.near = 0.1
	_camera.far = 100.0
	_world.add_child(_camera)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(1.0, 0.96, 0.92)
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	_world.add_child(world_env)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.05
	key.position = Vector3(-6, 8, 30)
	_world.add_child(key)
	key.look_at(Vector3(0, 0, 0))
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.35
	fill.light_color = Color(1.0, 0.9, 0.85)
	fill.position = Vector3(8, -3, 20)
	_world.add_child(fill)
	fill.look_at(Vector3(0, 0, 0))


func _update_camera() -> void:
	if _camera:
		_camera.size = maxf(1.0, size.y) / PX


func _build_meshes() -> void:
	var profile := PackedVector2Array()
	var steps := 28
	for i in steps + 1:
		var t := PI * 0.5 * float(i) / steps
		profile.append(Vector2(0.5 * sin(t), TOP_RY / PX * cos(t)))
	for i in range(1, steps + 1):
		var t := PI * 0.5 + PI * 0.5 * float(i) / steps
		var r := 0.5 * sin(t)
		var y := BOTTOM_RY / PX * cos(t)
		# Alt uca doğru hafif sivrilme (gerçek balon boynu)
		var pinch := smoothstep(0.55, 1.0, float(i) / steps)
		profile.append(Vector2(r * (1.0 - pinch * 0.18), y))
	_body_mesh = MeshKit.lathe(profile, 48)
	var knot := PackedVector2Array([
		Vector2(0.0, 0.03), Vector2(0.035, 0.028), Vector2(0.066, 0.0), Vector2(0.062, -0.05),
		Vector2(0.048, -0.075), Vector2(0.0, -0.08),
	])
	_knot_mesh = MeshKit.lathe(knot, 20)
	# İp: SVG "M12,0 Q4,25 16,50 T12,85"
	var points := PackedVector3Array()
	var a := [Vector2(0, 0), Vector2(-8, 25), Vector2(4, 50)]
	var b := [Vector2(4, 50), Vector2(16, 75), Vector2(0, 85)]
	for curve in [a, b]:
		for i in 13:
			var t := float(i) / 12.0
			var p: Vector2 = curve[0].lerp(curve[1], t).lerp(curve[1].lerp(curve[2], t), t)
			if curve == b and i == 0:
				continue
			points.append(Vector3(p.x / PX, -p.y / PX, 0.0))
	_string_mesh = MeshKit.tube(points, 1.6 / PX, 6, false)


func _make_balloon(index: int, text: String) -> Dictionary:
	var palette: Array = PALETTES[index % PALETTES.size()]
	var root := Node3D.new()
	_world.add_child(root)
	var body_material := MeshKit.glossy(palette[0])
	body_material.emission_enabled = true
	body_material.emission = palette[1]
	body_material.emission_energy_multiplier = 0.0
	var body := MeshKit.mesh_instance(_body_mesh, body_material, 5.0 / PX)
	root.add_child(body)
	# Parlamalar (web: .balloon-shine-main / .balloon-shine-sec)
	var shine_main := MeshKit.mesh_instance(MeshKit.sphere(1.0, 16, 8), MeshKit.unshaded(Color(1, 1, 1, 0.75)))
	shine_main.scale = Vector3(17, 30, 4) / PX
	shine_main.position = Vector3(-0.27, 0.2, 0.36)
	shine_main.rotation = Vector3(0, -0.45, deg_to_rad(35))
	body.add_child(shine_main)
	var shine_sec := MeshKit.mesh_instance(MeshKit.sphere(1.0, 12, 6), MeshKit.unshaded(Color(1, 1, 1, 0.45)))
	shine_sec.scale = Vector3(8, 14, 3) / PX
	shine_sec.position = Vector3(0.27, 0.22, 0.37)
	shine_sec.rotation = Vector3(0, 0.5, deg_to_rad(-25))
	body.add_child(shine_sec)
	var knot := MeshKit.mesh_instance(_knot_mesh, MeshKit.mat(palette[2], 0.4), 3.5 / PX)
	knot.position = Vector3(0, -BOTTOM_RY / PX + 0.012, 0)
	root.add_child(knot)
	var string_node := MeshKit.mesh_instance(_string_mesh, MeshKit.unshaded(Pal.INK))
	string_node.position = Vector3(0, -BOTTOM_RY / PX - 0.06, 0)
	root.add_child(string_node)

	# Etiket (koyu kutu + yazı)
	var label_group := Node3D.new()
	label_group.position = Vector3(0, (TOP_RY - BODY_H * 0.5) / PX, 0.52)
	root.add_child(label_group)
	var font_size := 15.2 if text.length() > 24 else (17.3 if text.length() > 14 else 19.5)
	var font := UI.font()
	var text_size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, 126.0, int(round(font_size)), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	var line_count := maxi(1, int(round(text_size.y / maxf(1.0, font.get_height(int(round(font_size)))))))
	var box_w := minf(154.0, text_size.x + 28.0)
	var box_h := line_count * font_size * 1.25 + 16.0
	var shadow := MeshKit.mesh_instance(MeshKit.rounded_rect(box_w / PX, box_h / PX, 8.0 / PX), MeshKit.unshaded(Color(0, 0, 0, 0.4)))
	shadow.position = Vector3(0, -5.0 / PX, -0.004)
	label_group.add_child(shadow)
	var box := MeshKit.mesh_instance(MeshKit.rounded_rect(box_w / PX, box_h / PX, 8.0 / PX), MeshKit.unshaded(Pal.INK))
	label_group.add_child(box)
	var label := Label3D.new()
	label.text = text
	label.font = font
	label.font_size = int(round(font_size * 2.0))
	label.pixel_size = 1.0 / PX / 2.0
	label.width = 126.0 * 2.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = font_size * 0.25 * 2.0
	label.modulate = Color.WHITE
	label.outline_size = 0
	label.position = Vector3(0, 0, 0.004)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label_group.add_child(label)
	return {
		"root": root, "material": body_material, "palette": palette,
		"baseX": 80.0, "y": 800.0, "baseSpeed": 55.0, "speedWaveFreq": 0.6, "speedWaveAmp": 9.0,
		"speedWavePhase": 0.2, "swayAmp": 16.0, "swayFreq": 0.5, "swayPhase": 0.2, "tiltAmp": 2.5,
		"swayTime": 0.0, "curX": 0.0, "tilt": 0.0,
	}


func _on_session_changed() -> void:
	if not is_turn_active():
		return
	var question := Game.current_question("balloon")
	var question_id := String(question.get("id", ""))
	if question_id == _question_id and not _balloons.is_empty():
		return
	_question_id = question_id
	var text := String(question.get("question", ""))
	_question_label.text = text if text != "" else "Soru yükleniyor..."
	_choices = _build_choices(question)
	for balloon in _balloons:
		balloon.root.queue_free()
	_balloons.clear()
	for i in _choices.size():
		_balloons.append(_make_balloon(i, String(_choices[i].get("text", "Seçenek"))))
	_reset_positions()


func _build_choices(question: Dictionary) -> Array:
	var raw := QuestionBank.answer_choices(question)
	var correct: Variant = null
	var wrongs: Array = []
	for choice in raw:
		if choice.get("isCorrect", false) and correct == null:
			correct = choice
		elif not choice.get("isCorrect", false):
			wrongs.append(choice)
	if correct == null:
		correct = {"text": "Doğru Seçenek", "isCorrect": true}
	if wrongs.size() < 4:
		var pool: Array = []
		for fallback in QuestionBank.fallback_questions("balloon", group_key):
			for option in QuestionBank.answer_choices(fallback):
				var text := String(option.get("text", ""))
				if option.get("isCorrect", false) or text == "" or text == correct.text:
					continue
				var exists := false
				for item in wrongs + pool:
					if item.get("text") == text:
						exists = true
				if not exists:
					pool.append(option)
		wrongs.append_array(QuestionBank.shuffled(pool).slice(0, 4 - wrongs.size()))
	var selected := QuestionBank.shuffled(wrongs).slice(0, 4)
	return QuestionBank.shuffled([correct] + selected)


func _reset_positions() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_entrance_start = now
	_spawn_start = now
	var w := size.x
	var h := size.y
	var usable := maxf(400.0, w - 220.0)
	var band := usable / 5.0
	var vertical := QuestionBank.shuffled([h * 0.92, h * 1.02, h * 1.12, h * 1.22, h * 1.32])
	var lanes := QuestionBank.shuffled([0, 1, 2, 3, 4])
	for i in _balloons.size():
		var b: Dictionary = _balloons[i]
		var slot_x: float = 25.0 + lanes[i] * band + randf() * maxf(10.0, band - 180.0)
		b.baseX = clampf(slot_x, 20.0, w - 195.0)
		b.y = vertical[i] + (randf() * 20.0 - 10.0)
		b.baseSpeed = 45.0 + randf() * 20.0
		b.speedWaveFreq = 0.45 + randf() * 0.35
		b.speedWaveAmp = 8.0 + randf() * 6.0
		b.speedWavePhase = randf() * TAU
		b.swayAmp = 14.0 + randf() * 8.0
		b.swayFreq = 0.45 + randf() * 0.3
		b.swayPhase = randf() * TAU
		b.tiltAmp = 2.0 + randf() * 2.0
		b.swayTime = randf() * 10.0


func _process(delta: float) -> void:
	if _balloons.is_empty():
		return
	var dt := minf(delta, 0.08)
	var now := Time.get_ticks_msec() / 1000.0
	var w := size.x
	var h := size.y
	var entrance := now - _entrance_start
	var boost := 0.0
	if entrance < 1.2:
		var p := 1.0 - entrance / 1.2
		boost = p * p * 350.0
	var gust := sin(Time.get_ticks_msec() / 2400.0) * 5.0
	for i in _balloons.size():
		var b: Dictionary = _balloons[i]
		var speed_wave: float = sin(b.swayTime * b.speedWaveFreq + b.speedWavePhase) * b.speedWaveAmp
		var speed: float = maxf(30.0, b.baseSpeed + speed_wave + gust + boost)
		b.y -= speed * dt
		b.swayTime += dt
		var sway: float = sin(b.swayTime * b.swayFreq + b.swayPhase) * b.swayAmp
		b.tilt = sin(b.swayTime * b.swayFreq + b.swayPhase) * b.tiltAmp
		b.curX = clampf(b.baseX + sway, 16.0, w - 195.0)
		if b.y < -260.0:
			b.y = h + 30.0 + randf() * 70.0
			b.baseX = 20.0 + randf() * (w - 200.0)
			b.baseSpeed = 45.0 + randf() * 20.0
			b.speedWaveFreq = 0.45 + randf() * 0.35
			b.speedWaveAmp = 8.0 + randf() * 6.0
			b.speedWavePhase = randf() * TAU
			b.swayFreq = 0.45 + randf() * 0.3
			b.swayPhase = randf() * TAU
			b.swayAmp = 14.0 + randf() * 8.0
		_apply_transform(i, b, now, w, h)


func _apply_transform(index: int, b: Dictionary, now: float, w: float, h: float) -> void:
	var root: Node3D = b.root
	var offset_x := 0.0
	var extra_tilt := 0.0
	var glow := 0.0
	var scale_value := 1.0
	var spawn_t := (now - _spawn_start) / 0.38
	if index == _shake_index and now - _shake_start < 0.45:
		var t := (now - _shake_start) / 0.45
		var keys := [[0.0, 0.0, 0.0], [0.2, -14.0, -6.0], [0.4, 14.0, 6.0], [0.6, -8.0, -3.0], [0.8, 8.0, 3.0], [1.0, 0.0, 0.0]]
		for k in keys.size() - 1:
			if t >= keys[k][0] and t <= keys[k + 1][0]:
				var local := UI.cubic_bezier((t - keys[k][0]) / (keys[k + 1][0] - keys[k][0]), 0.42, 0.0, 0.58, 1.0)
				offset_x = lerpf(keys[k][1], keys[k + 1][1], local)
				extra_tilt = lerpf(keys[k][2], keys[k + 1][2], local)
				break
		b.material.emission = Color("#dc2626")
		glow = 0.9 * (1.0 - t)
	elif spawn_t < 1.0:
		if spawn_t < 0.65:
			scale_value = lerpf(0.35, 1.08, UI.cubic_bezier(spawn_t / 0.65, 0.175, 0.885, 0.32, 1.275))
		else:
			scale_value = lerpf(1.08, 1.0, UI.cubic_bezier((spawn_t - 0.65) / 0.35, 0.175, 0.885, 0.32, 1.275))
	if index == _hover_index and glow <= 0.0:
		b.material.emission = b.palette[1]
		glow = 0.28
	b.material.emission_energy_multiplier = glow
	var center := Vector2(b.curX + PX * 0.5 + offset_x, b.y + TOP_RY)
	root.position = Vector3((center.x - w * 0.5) / PX, (h * 0.5 - center.y) / PX, index * 1.6)
	root.rotation = Vector3(0.0, sin(b.swayTime * 0.7 + index) * 0.12, -deg_to_rad(b.tilt + extra_tilt))
	root.scale = Vector3.ONE * scale_value


## Ekran noktasındaki en üstteki balonun indeksi (-1: yok).
func balloon_at(point: Vector2) -> int:
	for i in range(_balloons.size() - 1, -1, -1):
		var b: Dictionary = _balloons[i]
		var center := Vector2(b.curX + PX * 0.5, b.y + BODY_H * 0.5)
		var d := Vector2((point.x - center.x) / (PX * 0.55), (point.y - center.y) / (BODY_H * 0.55))
		if d.length_squared() <= 1.0:
			return i
		var string_top: float = b.y + BODY_H
		if absf(point.x - center.x) < 22.0 and point.y >= string_top and point.y <= string_top + 95.0:
			return i
	return -1


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not _balloons.is_empty():
		_hover_index = balloon_at(event.position)


func on_balloon_clicked(index: int) -> void:
	if index < 0 or index >= _choices.size() or not is_turn_active():
		return
	var choice: Dictionary = _choices[index]
	if choice.get("isCorrect", false):
		Sound.play_pop()
		_spawn_pop(index)
		UI.burst(self, stage.global_position - global_position + stage.size * 0.5)
		Game.answer_balloon(true)
	else:
		_shake_index = index
		_shake_start = Time.get_ticks_msec() / 1000.0
		Game.answer_balloon(false)


func _spawn_pop(index: int) -> void:
	var b: Dictionary = _balloons[index]
	var particles := CPUParticles3D.new()
	var piece := BoxMesh.new()
	piece.size = Vector3(0.09, 0.06, 0.02)
	piece.material = MeshKit.mat(b.palette[0], 0.4)
	particles.mesh = piece
	particles.amount = 26
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.lifetime = 0.8
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 180.0
	particles.initial_velocity_min = 2.2
	particles.initial_velocity_max = 4.6
	particles.gravity = Vector3(0, -7, 0)
	particles.angular_velocity_min = -540.0
	particles.angular_velocity_max = 540.0
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.4
	particles.position = (b.root as Node3D).position + Vector3(0, 0, 1.0)
	_world.add_child(particles)
	particles.emitting = true
	get_tree().create_timer(1.2).timeout.connect(particles.queue_free)
