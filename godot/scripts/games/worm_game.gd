class_name WormGame
extends GameScreen
## Solucan Oyunu: 20x12 tahtada yemleri topla, gelen Doğru/Yanlış sorusunu 10 sn içinde cevapla.

const COLS := 20
const ROWS := 12
const FOOD_COLORS := {
	10: [Color("#2b8f49"), Color("#1e5f33")],
	20: [Color("#2b73d8"), Color("#1b4b8e")],
	30: [Color("#d72d2d"), Color("#8f171b")],
}
const DIRECTIONS := {
	"up": Vector2i(0, -1), "right": Vector2i(1, 0), "down": Vector2i(0, 1), "left": Vector2i(-1, 0),
}
const TILT_DEG := 54.0
## Tahtanın oturduğu, sahnenin tamamını kaplayan masa yüzeyi.
const TABLE_COLOR := Color("#e3ae83")
const TABLE_EXTRA := 30
## Tahtanın çevresinde görünen masa payı (dünya birimi).
const BOARD_PAD := 0.45

var _snake: Array[Vector2i] = []
var _from: Array[Vector2i] = []
var _direction := Vector2i(1, 0)
var _foods: Array = []
var _growth := 0
var _pending: Dictionary = {}
var _question_seconds := 0
var _asked_by_value := {10: [], 20: [], 30: []}
var _questions_by_value := {10: [], 20: [], 30: []}
var _food_values: Array = [10, 20, 30]
var _step_seconds := 0.28
var _last_step_time := 0.0
var _drag_active := false
var _drag_origin := Vector2.ZERO

var _card: PanelContainer
var _board_box: SubViewportContainer
var _viewport: SubViewport
var _world: Node3D
var _camera: Camera3D
var _segment_nodes: Array[Node3D] = []
var _food_nodes: Array[Node3D] = []
var _segment_mesh: ArrayMesh
var _body_material: StandardMaterial3D
var _head_material: StandardMaterial3D
var _eyes: Node3D

var _overlay: PanelContainer
var _overlay_timer: Label
var _overlay_text: Label
var _true_button: PixelButton
var _false_button: PixelButton
var _step_timer: Timer
var _question_timer: Timer


class BoardInput extends SubViewportContainer:
	var game: WormGame

	func _gui_input(event: InputEvent) -> void:
		if game:
			game.board_input(event)
			accept_event()


func build_game() -> void:
	_step_seconds = maxf(0.05, QuestionBank.as_number(game.get("stepMs"), 280.0) / 1000.0)
	var values: Array = QuestionBank.as_array(game.get("foodValues"))
	_food_values = []
	for value in (values if not values.is_empty() else [10, 20, 30]):
		var v := int(QuestionBank.as_number(value, 20))
		if not _food_values.has(v):
			_food_values.append(v)
	_build_question_buckets()

	var column := UI.vbox(8)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(column)
	var topbar := UI.hbox(0, BoxContainer.ALIGNMENT_END)
	topbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topbar.add_child(make_reset_button())
	column.add_child(topbar)

	# Uygulama düzeni: tahta, sahnenin kalan alanını kaplayan çerçeveli bir masanın
	# ortasında durur; masa kenarlara kadar uzanır.
	_card = PanelContainer.new()
	var card_style := InkBox.make(TABLE_COLOR, 5.0, 8.0, Vector2.ZERO)
	card_style.shadow_color = Pal.INK_SHADOW
	_card.add_theme_stylebox_override("panel", card_style)
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_card)

	_board_box = BoardInput.new()
	_board_box.game = self
	_board_box.stretch = true
	_board_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.add_child(_board_box)
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_board_box.add_child(_viewport)
	_world = Node3D.new()
	_viewport.add_child(_world)
	_build_world()
	_card.resized.connect(_fit_camera)
	_fit_camera.call_deferred()

	_build_overlay()
	_reset_round()

	_step_timer = Timer.new()
	_step_timer.wait_time = _step_seconds
	_step_timer.timeout.connect(_step)
	add_child(_step_timer)
	_step_timer.start()
	_last_step_time = Time.get_ticks_msec() / 1000.0
	_question_timer = Timer.new()
	_question_timer.wait_time = 1.0
	_question_timer.timeout.connect(_tick_question)
	add_child(_question_timer)


func _build_question_buckets() -> void:
	var questions := Game.questions_for("worm", group_key)
	_questions_by_value = {10: [], 20: [], 30: []}
	for index in questions.size():
		var value := QuestionBank.worm_point_value(questions[index], index)
		if _questions_by_value.has(value):
			_questions_by_value[value].append(questions[index])
		else:
			_questions_by_value[20].append(questions[index])


func _projected_width() -> float:
	return COLS + 0.9


func _projected_height() -> float:
	var tilt := deg_to_rad(TILT_DEG)
	return (ROWS + 0.4) * sin(tilt) + 1.5 * cos(tilt) + 0.5


func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(1.0, 0.97, 0.94)
	environment.ambient_light_energy = 0.42
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	_world.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.66
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55
	sun.directional_shadow_max_distance = 60.0
	_world.add_child(sun)
	sun.rotation = Vector3(deg_to_rad(-62), deg_to_rad(-28), 0)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_world.add_child(_camera)

	# Tahta: mürekkep çerçeve + açık bej ızgaralı üst yüzey
	var frame := MeshKit.mesh_instance(MeshKit.rounded_box(Vector3(COLS + 0.36, 0.5, ROWS + 0.36), 0.08, 2), MeshKit.mat(Pal.INK, 0.8))
	frame.position = Vector3(COLS * 0.5, -0.27, ROWS * 0.5)
	# Tahtanın gölgesi web'deki gibi sağ alta düşen sahte gölgedir (aşağıda).
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(frame)
	var table := MeshInstance3D.new()
	var table_plane := PlaneMesh.new()
	var table_cells := Vector2(COLS + TABLE_EXTRA * 2, ROWS + TABLE_EXTRA * 2)
	table_plane.size = table_cells
	table.mesh = table_plane
	var table_material := ShaderMaterial.new()
	table_material.shader = preload("res://shaders/board_grid.gdshader")
	table_material.set_shader_parameter("cells", table_cells)
	table_material.set_shader_parameter("base_color", TABLE_COLOR)
	table_material.set_shader_parameter("line_color", Color(0.169, 0.086, 0.075, 0.08))
	table_material.set_shader_parameter("checker_strength", 0.0)
	table_material.set_shader_parameter("inner_cells", Vector2(COLS, ROWS))
	table_material.set_shader_parameter("outer_color", TABLE_COLOR)
	table_material.set_shader_parameter("outer_fade", 0.06)
	table.material_override = table_material
	table.position = Vector3(COLS * 0.5, -0.56, ROWS * 0.5)
	table.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(table)
	var top := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(COLS, ROWS)
	top.mesh = plane
	var grid_material := ShaderMaterial.new()
	grid_material.shader = preload("res://shaders/board_grid.gdshader")
	grid_material.set_shader_parameter("cells", Vector2(COLS, ROWS))
	top.material_override = grid_material
	top.position = Vector3(COLS * 0.5, 0.0, ROWS * 0.5)
	_world.add_child(top)
	var shadow := MeshInstance3D.new()
	var shadow_plane := PlaneMesh.new()
	shadow_plane.size = Vector2(COLS + 0.36, ROWS + 0.36)
	shadow.mesh = shadow_plane
	shadow.material_override = MeshKit.unshaded(Color(0.169, 0.086, 0.075, 0.2))
	shadow.position = Vector3(COLS * 0.5 + 0.28, -0.52, ROWS * 0.5 + 0.28)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(shadow)

	_segment_mesh = MeshKit.rounded_box(Vector3(0.9, 0.62, 0.9), 0.18, 3)
	_body_material = MeshKit.mat(Color("#2d88d7"), 0.35)
	_body_material.rim_enabled = true
	_body_material.rim = 0.2
	_head_material = MeshKit.mat(Color("#3fa7e6"), 0.3)
	_head_material.rim_enabled = true
	_head_material.rim = 0.25


func _fit_camera() -> void:
	if _camera == null or _board_box == null:
		return
	var tilt := deg_to_rad(TILT_DEG)
	var center := Vector3(COLS * 0.5, 0.0, ROWS * 0.5 + 0.15)
	var dir := Vector3(0, sin(tilt), cos(tilt))
	_camera.position = center + dir * 40.0
	_camera.look_at(center, Vector3.UP)
	# Tahta görünür alana sığdırılır (çevresinde masa payıyla): alan tahtadan
	# genişse yükseklik, darsa genişlik esas alınır.
	var view := _card.size - Vector2(10, 10) if _card != null else Vector2.ZERO
	var width := _projected_width() + BOARD_PAD * 2.0
	var height := _projected_height() + BOARD_PAD * 2.0
	if view.y > 0.0 and view.x / view.y > width / height:
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		_camera.size = height
	else:
		_camera.keep_aspect = Camera3D.KEEP_WIDTH
		_camera.size = width
	_camera.near = 1.0
	_camera.far = 100.0


func _reset_round() -> void:
	_snake = [Vector2i(7, 6), Vector2i(6, 6), Vector2i(5, 6)]
	_from = _snake.duplicate()
	_direction = Vector2i(1, 0)
	_growth = 0
	_asked_by_value = {10: [], 20: [], 30: []}
	_pending = {}
	var occupied := {}
	for cell in _snake:
		occupied[cell] = true
	_foods = []
	for value in _food_values:
		_foods.append({"cell": _spawn_cell(occupied), "value": value})
	_hide_question()
	_sync_food_nodes()
	_sync_segment_nodes()


func _spawn_cell(occupied: Dictionary) -> Vector2i:
	for attempt in 160:
		var cell := Vector2i(randi() % COLS, randi() % ROWS)
		if not occupied.has(cell):
			occupied[cell] = true
			return cell
	var fallback := Vector2i(randi() % COLS, randi() % ROWS)
	occupied[fallback] = true
	return fallback


func request_direction(next: Vector2i) -> void:
	if not is_turn_active():
		return
	if _direction + next == Vector2i.ZERO and _snake.size() > 1:
		return
	_direction = next


func _input(event: InputEvent) -> void:
	if not is_turn_active() or not (event is InputEventKey) or not event.pressed:
		return
	var key: Key = event.keycode
	var mapping := {
		KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down",
		KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right",
	}
	if mapping.has(key):
		request_direction(DIRECTIONS[mapping[key]])
		get_viewport().set_input_as_handled()


func board_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag_active = event.pressed
		_drag_origin = event.position
	elif event is InputEventMouseMotion and _drag_active:
		var delta: Vector2 = event.position - _drag_origin
		if absf(delta.x) < 14.0 and absf(delta.y) < 14.0:
			return
		if absf(delta.x) > absf(delta.y):
			request_direction(DIRECTIONS.right if delta.x > 0 else DIRECTIONS.left)
		else:
			request_direction(DIRECTIONS.down if delta.y > 0 else DIRECTIONS.up)
		_drag_origin = event.position


func _step() -> void:
	if not is_turn_active():
		return
	var head: Vector2i = _snake[0]
	var next_head := Vector2i(posmod(head.x + _direction.x, COLS), posmod(head.y + _direction.y, ROWS))
	_from = _snake.duplicate()
	var eaten_index := -1
	for i in _foods.size():
		if _foods[i].cell == next_head:
			eaten_index = i
			break
	var next_snake: Array[Vector2i] = [next_head]
	next_snake.append_array(_snake)
	if eaten_index >= 0:
		var food: Dictionary = _foods[eaten_index]
		_ask_question(int(food.value))
		var occupied := {}
		for cell in next_snake:
			occupied[cell] = true
		for i in _foods.size():
			if i != eaten_index:
				occupied[_foods[i].cell] = true
		_foods[eaten_index] = {"cell": _spawn_cell(occupied), "value": food.value}
		_sync_food_nodes()
	if _growth > 0:
		_growth -= 1
	else:
		next_snake.pop_back()
	_snake = next_snake
	while _from.size() < _snake.size():
		_from.append(_from[_from.size() - 1])
	_last_step_time = Time.get_ticks_msec() / 1000.0
	_sync_segment_nodes()


func _ask_question(value: int) -> void:
	var target := value if value in [10, 20, 30] else 20
	var pool: Array = _questions_by_value.get(target, [])
	if pool.is_empty():
		pool = _questions_by_value[10] + _questions_by_value[20] + _questions_by_value[30]
	var picked := QuestionBank.pick_random_without_repeat(pool, _asked_by_value.get(target, []))
	_asked_by_value[target] = picked.askedQuestionIds
	var question: Variant = picked.question
	if question == null:
		question = QuestionBank.normalize_question(QuestionBank.fallback_questions("worm", group_key)[0], 0, group_key, "worm")
	_pending = {
		"value": value,
		"growthGain": maxi(2, int(floor(value / 10.0)) + 1),
		"question": question,
	}
	_question_seconds = 10
	_show_question()
	_question_timer.start()


func _tick_question() -> void:
	if _pending.is_empty():
		_question_timer.stop()
		return
	if _question_seconds <= 1:
		_pending = {}
		_hide_question()
		return
	_question_seconds -= 1
	_overlay_timer.text = "%ds" % _question_seconds


func _answer(is_correct: bool) -> void:
	if _pending.is_empty() or not is_turn_active():
		return
	var pending := _pending
	_pending = {}
	_hide_question()
	if is_correct:
		Game.add_score(int(pending.value))
		UI.burst(self, stage.global_position - global_position + stage.size * 0.5)
		_growth += int(pending.get("growthGain", 1))
	else:
		Game.add_score(-absi(int(pending.value)))


# ---------------------------------------------------------------------------
# Soru katmanı (ekranın altında, yarı saydam)
# ---------------------------------------------------------------------------

func _build_overlay() -> void:
	# Web: .worm-question-overlay (fixed, alt kenar, padding 0 24 20; iç kutu en fazla 900px)
	var holder := UI.hbox(0, BoxContainer.ALIGNMENT_CENTER)
	holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_left = 24
	holder.offset_right = -24
	holder.offset_top = -20
	holder.offset_bottom = -20
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	holder.z_index = 30
	add_child(holder)
	# Bulanık arka plan (backdrop-filter: blur(4px)) + yarı saydam koyu panel
	var frost := PanelContainer.new()
	var frost_style := StyleBoxFlat.new()
	frost_style.bg_color = Color.WHITE
	frost.add_theme_stylebox_override("panel", frost_style)
	var frost_material := ShaderMaterial.new()
	frost_material.shader = preload("res://shaders/frost.gdshader")
	frost.material = frost_material
	frost.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.add_child(frost)
	holder.resized.connect(func() -> void: frost.custom_minimum_size.x = minf(900.0, holder.size.x))
	_overlay = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.082, 0.082, 0.102, 0.72)
	style.set_border_width_all(4)
	style.border_color = Color(1.0, 0.953, 0.875, 0.55)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 8)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	_overlay.add_theme_stylebox_override("panel", style)
	frost.add_child(_overlay)
	var row := UI.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_overlay.add_child(row)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI.flat_style(Pal.RED, 3, Pal.INK, 0, Vector2(8, 6)))
	chip.custom_minimum_size = Vector2(64, 0)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_overlay_timer = UI.label("10s", 24, Pal.FG)
	chip.add_child(_overlay_timer)
	row.add_child(chip)
	_overlay_text = UI.wrap_label("", 20, Pal.FG, HORIZONTAL_ALIGNMENT_LEFT)
	_overlay_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_overlay_text)
	var actions := UI.hbox(10)
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_true_button = PixelButton.create("Doğru", "normal", "green")
	_false_button = PixelButton.create("Yanlış", "normal", "red")
	for button in [_true_button, _false_button]:
		button.min_box = Vector2(96, 48)
		button.pad = Vector2(18, 10)
		button.set_font_size(19)
		actions.add_child(button)
	_true_button.pressed.connect(func() -> void: _answer(_choice_correct("Doğru", true)))
	_false_button.pressed.connect(func() -> void: _answer(_choice_correct("Yanlış", false)))
	row.add_child(actions)
	holder.visible = false
	_overlay.set_meta("holder", holder)


func _choice_correct(text: String, fallback: bool) -> bool:
	for choice in QuestionBank.answer_choices(_pending.get("question", {})):
		if choice.get("text") == text:
			return bool(choice.get("isCorrect", false))
	return fallback


func _show_question() -> void:
	var question: Dictionary = _pending.question
	_overlay_text.text = String(question.get("question", "Soru bulunamadı."))
	_overlay_timer.text = "%ds" % _question_seconds
	for choice in QuestionBank.answer_choices(question):
		if choice.get("text") == "Doğru":
			_true_button.text = "Doğru"
		elif choice.get("text") == "Yanlış":
			_false_button.text = "Yanlış"
	(_overlay.get_meta("holder") as Control).visible = true


func _hide_question() -> void:
	if _overlay:
		(_overlay.get_meta("holder") as Control).visible = false
	if _question_timer:
		_question_timer.stop()


# ---------------------------------------------------------------------------
# 3B nesneler
# ---------------------------------------------------------------------------

func _cell_position(cell: Vector2) -> Vector3:
	return Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)


func _sync_segment_nodes() -> void:
	while _segment_nodes.size() < _snake.size():
		var node := MeshKit.mesh_instance(_segment_mesh, _body_material, 0.035)
		_world.add_child(node)
		_segment_nodes.append(node)
	while _segment_nodes.size() > _snake.size():
		_segment_nodes.pop_back().queue_free()
	for i in _segment_nodes.size():
		(_segment_nodes[i] as MeshInstance3D).material_override = _head_material if i == 0 else _body_material
	if _eyes == null:
		_eyes = Node3D.new()
		for side in [-1.0, 1.0]:
			var eye := MeshKit.mesh_instance(MeshKit.sphere(0.12, 16, 8), MeshKit.mat(Pal.FG, 0.3))
			eye.position = Vector3(side * 0.2, 0.33, -0.18)
			_eyes.add_child(eye)
			var pupil := MeshKit.mesh_instance(MeshKit.sphere(0.06, 12, 6), MeshKit.mat(Pal.INK, 0.4))
			pupil.position = Vector3(side * 0.2, 0.38, -0.25)
			_eyes.add_child(pupil)
	if _segment_nodes.size() > 0 and _eyes.get_parent() != _segment_nodes[0]:
		if _eyes.get_parent():
			_eyes.get_parent().remove_child(_eyes)
		_segment_nodes[0].add_child(_eyes)


func _sync_food_nodes() -> void:
	for node in _food_nodes:
		node.queue_free()
	_food_nodes.clear()
	for food in _foods:
		var value := int(food.value)
		var colors: Array = FOOD_COLORS.get(value, FOOD_COLORS[30])
		var root := Node3D.new()
		root.position = _cell_position(Vector2(food.cell))
		_world.add_child(root)
		var block := MeshKit.mesh_instance(MeshKit.rounded_box(Vector3(0.86, 0.5, 0.86), 0.12, 3), MeshKit.mat(colors[0], 0.35), 0.03)
		block.position.y = 0.25
		root.add_child(block)
		var token := MeshKit.mesh_instance(MeshKit.rounded_box(Vector3(0.64, 0.06, 0.5), 0.03, 2), MeshKit.mat(colors[1], 0.6))
		token.position.y = 0.52
		root.add_child(token)
		var label := Label3D.new()
		label.text = str(value)
		label.font = UI.font()
		label.font_size = 112
		label.pixel_size = 0.0034
		label.modulate = Pal.FG
		label.outline_size = 0
		label.rotation = Vector3(deg_to_rad(-90), 0, 0)
		label.position = Vector3(0, 0.56, 0.02)
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		root.add_child(label)
		_food_nodes.append(root)


func _process(_delta: float) -> void:
	if _segment_nodes.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var progress := clampf((now - _last_step_time) / _step_seconds, 0.0, 1.0)
	for i in _segment_nodes.size():
		var to := Vector2(_snake[i])
		var from := Vector2(_from[i]) if i < _from.size() else to
		var pos := to if absf(from.x - to.x) > 1.5 or absf(from.y - to.y) > 1.5 else from.lerp(to, progress)
		var node := _segment_nodes[i]
		node.position = _cell_position(pos) + Vector3(0, 0.31, 0)
		var squash := 1.0 + 0.06 * sin(progress * PI) if i == 0 else 1.0
		node.scale = Vector3(squash, 1.0, squash)
	var heading := atan2(-float(_direction.x), -float(_direction.y))
	_segment_nodes[0].rotation.y = lerp_angle(_segment_nodes[0].rotation.y, heading, 0.35)
	for i in _food_nodes.size():
		var root := _food_nodes[i]
		root.position.y = 0.04 + sin(now * 3.0 + i * 1.7) * 0.04
