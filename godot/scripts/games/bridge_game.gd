class_name BridgeGame
extends GameScreen
## Köprü (Boşluk Doldurma): her doğru cevapta robot bir sonraki taşa zıplar;
## 5 taş tamamlanınca hedef adaya geçer ve dans eder.

const STONES := [
	Vector3(-3.36, -0.15, 0.25), Vector3(-1.68, -0.15, -0.25), Vector3(0.0, -0.15, 0.25),
	Vector3(1.68, -0.15, -0.25), Vector3(3.36, -0.15, 0.25),
]
const ROCK_MODELS := ["rock-a", "rock-b", "rock-c", "rock-a", "rock-b"]
const ROCK_SCALES := [
	Vector3(0.34, 0.22, 0.34), Vector3(0.34, 0.175, 0.34), Vector3(0.40, 0.27, 0.40),
	Vector3(0.34, 0.22, 0.34), Vector3(0.34, 0.175, 0.34),
]
const ROCK_ROT_Y := [0.2, -0.85, 1.35, -1.9, 0.95]
const START_POS := Vector3(-5.2, 0.48, 0.0)
const FINISH_POS := Vector3(5.2, 0.48, 0.0)
## Robotun adadaki ayak yüksekliği (çimen platosunun üstü).
const ISLAND_FOOT_Y := 0.07
const PANEL_SHAKE := [0.0, -10.0, 10.0, -7.0, 7.0, 0.0]
const MODEL_DIR := "res://assets/models/"
const CAMERA_POS := Vector3(0, 4.4, 8.8)
## Kameranın baktığı noktadaki uzaklığı ve orada görünmesi gereken yarı genişlik
## (robotun duraklarından adaların içine kadar).
const CAMERA_DISTANCE := 9.84
const CAMERA_HALF_WIDTH := 7.6

var _target_steps := 5
var _solved := 0
var _question: Dictionary = {}
var _question_id := ""
var _locked := false
var _finished_island := false
var _completion_timer: Timer

# 3B sahne
var _frame: PanelContainer
var _viewport: SubViewport
var _world: Node3D
var _camera: Camera3D
var _water: MeshInstance3D
var _robot: Node3D
var _anim: AnimationPlayer
var _active_action := ""
var _robot_target := START_POS
var _jump_start := START_POS
var _jump_progress := 1.0
var _target_ring: MeshInstance3D
var _current_ring: MeshInstance3D
var _time := 0.0

# Soru paneli
var _panel: PanelContainer
var _title: Label
var _step_label: Label
var _question_text: RichTextLabel
var _options_row: HBoxContainer
var _option_buttons: Array[PixelButton] = []
var _options: Array = []
var _shake_started := -1.0
var _panel_width := 680.0
var _text_size := 32.0
var _panel_place_queued := false


func build_game() -> void:
	_target_steps = maxi(1, int(QuestionBank.as_number(game.get("targetSteps"), 5)))
	_frame = PanelContainer.new()
	var frame_style := InkBox.make(Color("#1a8fa8"), 5.0, 8.0, Vector2.ZERO)
	frame_style.shadow_color = Pal.INK_SHADOW
	_frame.add_theme_stylebox_override("panel", frame_style)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_frame)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.positional_shadow_atlas_size = 1024
	container.add_child(_viewport)
	_world = Node3D.new()
	_viewport.add_child(_world)
	_build_scene()

	var reset := make_reset_button()
	reset.z_index = 12
	stage.add_child(reset)
	_build_panel()
	stage.resized.connect(func() -> void: _layout(reset))
	_layout.call_deferred(reset)

	Game.session_changed.connect(_on_session_changed)
	_sync_from_session(true)


# ---------------------------------------------------------------------------
# Yerleşim
# ---------------------------------------------------------------------------

func _layout(reset: Control) -> void:
	var view := get_viewport_rect().size
	# Uygulama düzeni: 3B sahne başlıkla aynı hizada, sahnenin tüm genişliğini kaplar.
	var width := stage.size.x
	_frame.position = Vector2.ZERO
	_frame.size = Vector2(width, stage.size.y)
	var reset_size := reset.get_combined_minimum_size()
	reset.position = Vector2(width - reset_size.x - 14.0, 14.0)
	reset.size = reset_size
	_fit_camera()
	# Web: clamp() ile ölçeklenen yazı boyutları
	_text_size = clampf(view.x * 0.02, 23.2, 32.0)
	_title.add_theme_font_size_override("font_size", int(round(clampf(view.x * 0.029, 30.4, 43.2))))
	var option_size := int(round(clampf(view.x * 0.0155, 17.6, 23.2)))
	for button in _option_buttons:
		button.set_font_size(option_size)
	_question_text.add_theme_font_size_override("normal_font_size", int(round(_text_size)))
	_question_text.add_theme_constant_override("line_separation", int(round(_text_size * 0.3)))
	_panel_width = minf(clampf(width * 0.42, 680.0, 860.0), width - 48.0)
	_panel.custom_minimum_size.x = _panel_width
	_render_question_text()
	_place_panel(0.0)


## Geniş ekranda web'deki 46° görüş açısı korunur; sahne daraldıkça açı büyür ki
## iki ada ve robot her en-boy oranında kadrajda kalsın.
func _fit_camera() -> void:
	if _camera == null or _frame.size.y <= 0.0:
		return
	var aspect := maxf(0.3, _frame.size.x / _frame.size.y)
	var needed := rad_to_deg(2.0 * atan(CAMERA_HALF_WIDTH / (CAMERA_DISTANCE * aspect)))
	_camera.fov = clampf(needed, 46.0, 82.0)


func _place_panel(shake: float) -> void:
	# Web: position absolute; bottom 24px; left 50%; translateX(-50%)
	_panel.offset_left = -_panel_width * 0.5 + shake
	_panel.offset_right = _panel_width * 0.5 + shake
	_panel.offset_bottom = -24.0
	_panel.offset_top = -24.0


func _queue_panel_place() -> void:
	if not _panel_place_queued:
		_panel_place_queued = true
		(func() -> void:
			_panel_place_queued = false
			_place_panel(0.0)
		).call_deferred()


# ---------------------------------------------------------------------------
# Soru paneli
# ---------------------------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	var style := InkBox.make(Color(1.0, 0.973, 0.925, 0.96), 5.0, 8.0, Vector2(18, 16))
	style.shadow_color = Pal.INK_SHADOW_SOFT
	style.gloss = 0.2
	style.gloss_end = 0.45
	_panel.add_theme_stylebox_override("panel", style)
	_panel.z_index = 10
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stage.add_child(_panel)
	_panel.minimum_size_changed.connect(_queue_panel_place)
	var column := UI.vbox(12)
	_panel.add_child(column)

	var top := UI.hbox(10)
	column.add_child(top)
	_title = UI.label("Boşluk Doldurma", 43.2, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	var chip := PanelContainer.new()
	var chip_style := InkBox.make(Pal.BLUE, 4.0, 0.0, Vector2(10, 6))
	chip_style.shadow_color = Color.TRANSPARENT
	chip_style.gloss = 0.2
	chip_style.gloss_end = 0.42
	chip_style.inset_dark = 6.0
	chip_style.inset_dark_color = Pal.BLUE_CHIP_DARK
	chip.add_theme_stylebox_override("panel", chip_style)
	chip.custom_minimum_size = Vector2(92, 48)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_step_label = UI.label("1 / 5", 24.8, Pal.FG)
	chip.add_child(_step_label)
	top.add_child(chip)

	_question_text = RichTextLabel.new()
	_question_text.fit_content = true
	_question_text.scroll_active = false
	_question_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_question_text.add_theme_font_override("normal_font", UI.font())
	_question_text.add_theme_color_override("default_color", Pal.INK)
	_question_text.add_theme_font_size_override("normal_font_size", 32)
	column.add_child(_question_text)

	_options_row = UI.hbox(10)
	column.add_child(_options_row)


func _rebuild_options() -> void:
	for button in _option_buttons:
		button.queue_free()
	_option_buttons.clear()
	var option_size := int(round(clampf(get_viewport_rect().size.x * 0.0155, 17.6, 23.2)))
	for choice in _options:
		var button := PixelButton.create(String(choice.get("text", "")), "normal", "bridge")
		button.uppercase = false
		button.compact = true
		button.wrap_text = true
		button.min_box = Vector2(0, 62)
		button.pad = Vector2(14, 12)
		button.set_font_size(option_size)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_choose.bind(choice))
		_options_row.add_child(button)
		_option_buttons.append(button)
	_refresh_buttons()


func _refresh_buttons() -> void:
	var disabled := _locked or _solved >= _target_steps
	for button in _option_buttons:
		button.disabled = disabled
		button.mouse_default_cursor_shape = Control.CURSOR_WAIT if disabled else Control.CURSOR_POINTING_HAND
		button.queue_redraw()


func _blank_texture(font_size: int) -> Dictionary:
	# Web: .bridge-blank → yeşil "____", 4px mürekkep alt çizgi, 0 5px kenar boşluğu
	var font := UI.font()
	var text_width := ceilf(font.get_string_size("____", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var box_width := maxf(72.0, text_width + 16.0)
	var width := int(box_width + 10.0)
	var height := int(round(font_size * 0.62))
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var bar := maxi(2, int(round(font_size / 15.0)))
	image.fill_rect(Rect2i(5 + 8, 1, int(text_width), bar), Color("#1f7a3a"))
	image.fill_rect(Rect2i(5, height - 4, int(box_width), 4), Pal.INK)
	return {"texture": ImageTexture.create_from_image(image), "size": Vector2i(width, height)}


func _render_question_text() -> void:
	if _question_text == null:
		return
	_question_text.clear()
	var font_size := int(round(_text_size))
	var blank := _blank_texture(font_size)
	var parts := String(_question.get("question", "")).split("____")
	for i in parts.size():
		_question_text.add_text(parts[i])
		if i < parts.size() - 1:
			var size_px: Vector2i = blank.size
			_question_text.add_image(blank.texture, size_px.x, size_px.y, Color.WHITE,
				(INLINE_ALIGNMENT_TOP_TO | INLINE_ALIGNMENT_TO_BASELINE) as InlineAlignment)


# ---------------------------------------------------------------------------
# Oturum ve cevaplar
# ---------------------------------------------------------------------------

func _on_session_changed() -> void:
	if is_turn_active():
		_sync_from_session(false)


func _sync_from_session(initial: bool) -> void:
	var turn := Game.active_turn()
	var solved := clampi(int(QuestionBank.as_number(turn.get("questionIndex"), 0)), 0, _target_steps)
	var question := Game.current_question("bridge")
	var question_id := String(question.get("id", ""))
	var solved_changed := solved != _solved
	_solved = solved
	if initial or question_id != _question_id or solved_changed:
		_question = question
		_question_id = question_id
		_options = QuestionBank.shuffled(QuestionBank.answer_choices(question))
		_rebuild_options()
		_render_question_text()
		if not initial:
			_locked = false
	_step_label.text = "%d / %d" % [mini(mini(_solved + 1, _target_steps), _target_steps), _target_steps]
	_update_robot_target()
	_update_rings()
	_refresh_buttons()
	if _solved >= _target_steps and _completion_timer == null:
		after(0.7, func() -> void:
			_finished_island = true
			_update_robot_target()
			_start_jump()
			after(0.6, func() -> void: _play_action("Dance", 0.25))
		)
		_completion_timer = after(2.6, complete_turn)


func _choose(choice: Dictionary) -> void:
	if not is_turn_active() or _locked or _solved >= _target_steps:
		return
	_locked = true
	_refresh_buttons()
	if bool(choice.get("isCorrect", false)):
		UI.burst(self, stage.global_position - global_position + stage.size * 0.5)
		Game.answer_bridge(true)
		_start_jump()
	else:
		_shake_started = _time
		_play_action("No", 0.12)
		after(1.25, func() -> void:
			if _active_action == "No":
				_play_action("Idle", 0.25)
		)
		Game.answer_bridge(false)
		# Web: yanlış cevaptan sonra seçenekler yeniden karışır
		_options = QuestionBank.shuffled(_options)
		_rebuild_options()
	after(0.35, func() -> void:
		_locked = false
		_refresh_buttons()
	)


# ---------------------------------------------------------------------------
# 3B sahne
# ---------------------------------------------------------------------------

func _build_scene() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#1a8fa8")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.93, 0.97, 1.0)
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 4.0
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	_world.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 26.0
	_world.add_child(sun)
	sun.look_at_from_position(Vector3(6, 12, 6), Vector3.ZERO, Vector3.UP)

	_camera = Camera3D.new()
	_camera.fov = 46.0
	_camera.near = 0.1
	_camera.far = 200.0
	_world.add_child(_camera)
	_camera.look_at_from_position(CAMERA_POS, Vector3.ZERO, Vector3.UP)

	# Deniz tabanı (saydam suyun altında derinlik hissi) ve su yüzeyi
	var floor_plane := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(240, 240)
	floor_plane.mesh = floor_mesh
	floor_plane.material_override = MeshKit.unshaded(Color("#0b5f86"))
	floor_plane.position.y = -1.4
	_world.add_child(floor_plane)
	_water = MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	# Web: 80x40 düzlem; ufka kadar uzansın diye daha geniş tutuldu
	water_mesh.size = Vector2(240, 240)
	water_mesh.subdivide_width = 160
	water_mesh.subdivide_depth = 160
	_water.mesh = water_mesh
	var water_material := ShaderMaterial.new()
	water_material.shader = preload("res://shaders/water.gdshader")
	_water.material_override = water_material
	_water.position.y = -0.22
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(_water)

	_world.add_child(_build_island(Vector3(-5.6, -0.2, 0), false))
	_world.add_child(_build_island(Vector3(5.6, -0.2, 0), true))

	for i in STONES.size():
		var rock_root := Node3D.new()
		rock_root.position = STONES[i]
		_world.add_child(rock_root)
		var rock := _model(ROCK_MODELS[i])
		rock.scale = ROCK_SCALES[i]
		rock.rotation.y = ROCK_ROT_Y[i]
		rock_root.add_child(rock)
		var foam := MeshKit.mesh_instance(MeshKit.ring(0.62, 0.78, 16), MeshKit.unshaded(Color(0.831, 0.945, 0.976, 0.35)))
		foam.position.y = -0.05
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rock_root.add_child(foam)

	_target_ring = MeshKit.mesh_instance(MeshKit.ring(0.55, 0.68, 24), MeshKit.unshaded(Color(0.29, 0.871, 0.502, 0.85)))
	_current_ring = MeshKit.mesh_instance(MeshKit.ring(0.52, 0.65, 24), MeshKit.unshaded(Color(0.376, 0.647, 0.98, 0.75)))
	for ring in [_target_ring, _current_ring]:
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		_world.add_child(ring)

	_robot = Node3D.new()
	_robot.rotation_order = EULER_ORDER_XYZ
	_world.add_child(_robot)
	var robot_model := _model("robot")
	robot_model.scale = Vector3.ONE * 0.32
	_robot.add_child(robot_model)
	_anim = MeshKit.find_animation_player(robot_model)
	if _anim:
		for loop_name in ["Idle", "Dance", "Walking", "Running"]:
			if _anim.has_animation(loop_name):
				_anim.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
		for once_name in ["Jump", "No", "Yes", "ThumbsUp"]:
			if _anim.has_animation(once_name):
				_anim.get_animation(once_name).loop_mode = Animation.LOOP_NONE
	_robot.position = _foot_position(START_POS)
	_robot.rotation = Vector3(0, PI / 2.0, 0)
	_play_action("Idle", 0.0)


func _model(model_name: String) -> Node3D:
	var node := MeshKit.load_model(MODEL_DIR + model_name + ".glb")
	MeshKit.enable_shadows(node)
	return node


func _build_island(at: Vector3, destination: bool) -> Node3D:
	var island := Node3D.new()
	island.position = at
	var reef := MeshKit.mesh_instance(MeshKit.low_poly_cylinder(2.7, 3.2, 0.35, 9), MeshKit.mat(Color("#264448"), 0.92))
	reef.position.y = -0.22
	island.add_child(reef)
	var foam := MeshKit.mesh_instance(MeshKit.ring(2.65, 2.95, 18), MeshKit.unshaded(Color(0.878, 0.969, 0.98, 0.4)))
	foam.position.y = -0.19
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	island.add_child(foam)
	var beach_mod := func(angle: float) -> float: return 1.0 + 0.12 * sin(angle * 2.5) + 0.06 * cos(angle * 4.0)
	var beach := MeshKit.mesh_instance(MeshKit.low_poly_cylinder(2.3, 2.8, 0.34, 9, beach_mod), MeshKit.mat(Color("#e5c875"), 0.92))
	beach.position.y = -0.04
	island.add_child(beach)
	var grass_mod := func(angle: float) -> float: return 1.0 + 0.1 * sin(angle * 3.0)
	var grass := MeshKit.mesh_instance(MeshKit.low_poly_cylinder(1.65, 2.05, 0.16, 9, grass_mod), MeshKit.mat(Color("#54a83b"), 0.88))
	grass.position.y = 0.18
	island.add_child(grass)
	if not destination:
		_prop(island, "palm-tree", Vector3(-0.85, 0.22, -0.55), 0.36, Vector3(0.08, 0.35, -0.12))
		_prop(island, "grass-plant", Vector3(-0.45, 0.26, -0.45), 0.22)
		_prop(island, "grass-plant", Vector3(-0.7, 0.26, 0.4), 0.2)
		var plank := MeshKit.mesh_instance(MeshKit.rounded_box(Vector3(0.55, 0.05, 0.45), 0.01, 1), MeshKit.mat(Color("#7a4b22"), 0.85))
		plank.position = Vector3(0.9, 0.12, 0)
		plank.rotation.z = -0.05
		island.add_child(plank)
	else:
		_prop(island, "palm-tree", Vector3(0.9, 0.22, -0.55), 0.38, Vector3(-0.08, -0.45, 0.12))
		_prop(island, "chest", Vector3(0.62, 0.26, 0.45), 0.38, Vector3(0, -PI / 3.5, 0))
		_prop(island, "flag", Vector3(0.42, 0.26, -0.45), 0.72, Vector3(0, -PI / 4.0, 0))
		_prop(island, "grass-plant", Vector3(0.18, 0.26, -0.65), 0.24)
		_prop(island, "grass-plant", Vector3(0.3, 0.26, 0.6), 0.2)
	MeshKit.enable_shadows(island)
	for child in [foam]:
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return island


func _prop(parent: Node3D, model_name: String, at: Vector3, uniform_scale: float, rot: Vector3 = Vector3.ZERO) -> void:
	var node := _model(model_name)
	node.position = at
	node.scale = Vector3.ONE * uniform_scale
	node.rotation_order = EULER_ORDER_XYZ
	node.rotation = rot
	parent.add_child(node)


## Web sürümünde robot adada çimenin 0.4 birim üstünde süzülüyordu; ayaklarını
## çimene indirmek için yalnızca ada hedeflerinde yüksekliği düzeltiyoruz.
func _foot_position(target: Vector3) -> Vector3:
	if absf(target.x) >= 5.0:
		return Vector3(target.x, ISLAND_FOOT_Y, target.z)
	return target


func _update_robot_target() -> void:
	var target := START_POS
	if _finished_island:
		target = FINISH_POS
	elif _solved > 0:
		var stone: Vector3 = STONES[mini(_solved - 1, STONES.size() - 1)]
		target = Vector3(stone.x, 0.52, stone.z)
	_robot_target = _foot_position(target)


func _update_rings() -> void:
	_target_ring.visible = _solved < mini(_target_steps, STONES.size())
	if _target_ring.visible:
		_target_ring.position = STONES[_solved] + Vector3(0, 0.45, 0)
	_current_ring.visible = _solved > 0 and _solved - 1 < STONES.size()
	if _current_ring.visible:
		_current_ring.position = STONES[_solved - 1] + Vector3(0, 0.45, 0)


func _start_jump() -> void:
	_jump_start = _robot.position
	_jump_progress = 0.0
	_play_action("Jump", 0.08)


func _play_action(action: String, blend: float) -> void:
	if _anim == null or not _anim.has_animation(action):
		return
	_active_action = action
	_anim.play(action, blend)
	if action == "Jump" or action == "No":
		_anim.seek(0.0, true)


func _process(delta: float) -> void:
	_time += delta
	if _water:
		_water.position.y = -0.22 + sin(_time * 1.2) * 0.035
	if _robot:
		_update_robot(delta)
	if _panel and _shake_started >= 0.0:
		var t := (_time - _shake_started) / 0.38
		if t >= 1.0:
			_shake_started = -1.0
			_place_panel(0.0)
		else:
			_place_panel(PANEL_SHAKE[mini(int(t * 6.0), PANEL_SHAKE.size() - 1)])


func _update_robot(delta: float) -> void:
	if _jump_progress < 1.0:
		_jump_progress = minf(1.0, _jump_progress + delta * 1.4)
		var p := _jump_progress
		var smooth := p * p * (3.0 - 2.0 * p)
		var dest := _robot_target
		var base_y := lerpf(_jump_start.y, dest.y, p)
		_robot.position = Vector3(
			lerpf(_jump_start.x, dest.x, smooth),
			base_y + sin(p * PI) * 1.45,
			lerpf(_jump_start.z, dest.z, smooth))
		var dx := dest.x - _jump_start.x
		var dz := dest.z - _jump_start.z
		if absf(dx) > 0.01 or absf(dz) > 0.01:
			var heading := atan2(dx, dz)
			_robot.rotation.y = lerpf(_robot.rotation.y, heading, minf(1.0, delta * 12.0))
			_robot.rotation.x = -sin(p * PI) * 0.18
		if p >= 1.0:
			_robot.rotation.x = 0.0
			if not _finished_island:
				_play_action("Idle", 0.2)
	else:
		var t := minf(1.0, delta * 10.0)
		_robot.position = _robot.position.lerp(_robot_target, t)
		_robot.rotation.x = lerpf(_robot.rotation.x, 0.0, minf(1.0, delta * 8.0))
		_robot.rotation.y = lerpf(_robot.rotation.y, PI / 2.0, minf(1.0, delta * 6.0))
