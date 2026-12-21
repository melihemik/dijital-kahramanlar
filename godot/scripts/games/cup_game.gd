class_name CupGame
extends GameScreen
## Bardak Oyunu: hedef nesne bir bardağın altına saklanır, bardaklar karıştırılır,
## doğru bardağı bulan takım puan kazanır (grup başına 3 tur).

const SLOT_X := [-2.4, 0.0, 2.4]
const LIFT_Y := 1.5
const CUP_HEIGHT := 1.55
const SWAP_SECONDS := 0.48
const SCENE_Y := -0.4
const PAIRS := [[0, 1], [1, 2], [0, 2]]
const CAMERA_POS := Vector3(0, 4.3, 7.0)
## Kameranın baktığı noktaya uzaklığı ve orada sığması gereken yarı genişlik (masa + pay).
const CAMERA_DISTANCE := 8.215
const TABLE_HALF_WIDTH := 5.0

var _rounds := 3
var _shuffle_count := 6
var _score_correct := 20
var _score_wrong := -10
var _phase := "idle"
var _target_cup := 0
var _picked_cup := -1
var _icon_index := 0
var _last_icon := -1
var _last_target := -1
var _busy := false
var _final_pending := false
var _round_timers: Array[Timer] = []
var _completion_scheduled := false

# Bardak durumu (web: stateRef)
var _cups: Array = []
var _slots := [0, 1, 2]
var _swap: Dictionary = {}
var _queue: Array = []
var _hovered := -1

# Düğümler
var _column: VBoxContainer
var _banner_slot: Control
var _banner: PanelContainer
var _banner_label: Label
var _banner_viewport: SubViewport
var _banner_model_holder: Node3D
var _canvas_box: PanelContainer
var _canvas_bg: ColorRect
var _viewport_container: SubViewportContainer
var _viewport: SubViewport
var _camera: Camera3D
var _scene_root: Node3D
var _cup_nodes: Array[Node3D] = []
var _cup_materials: Array[StandardMaterial3D] = []
var _token: Node3D
var _token_model: Node3D
var _chip_label: Label
var _status_label: Label


class CupInput extends SubViewportContainer:
	var game: CupGame

	func _gui_input(event: InputEvent) -> void:
		if game:
			game.board_input(event)


func build_game() -> void:
	_rounds = maxi(1, int(QuestionBank.as_number(game.get("roundsPerGroup"), 3)))
	_shuffle_count = clampi(int(QuestionBank.as_number(game.get("shuffleCount"), 6)), 4, 6)
	_score_correct = int(QuestionBank.as_number(game.get("pointsPerCorrect"), 20))
	_score_wrong = int(QuestionBank.as_number(game.get("pointsPerWrong"), -10))
	for i in 3:
		_cups.append({"x": SLOT_X[i], "y": 0.0, "z": 0.0, "slot": i})

	_column = UI.vbox(16, BoxContainer.ALIGNMENT_CENTER)
	_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_column.offset_top = 8
	_column.offset_bottom = -16
	stage.add_child(_column)

	_banner_slot = Control.new()
	_banner_slot.custom_minimum_size = Vector2(0, 52)
	_banner_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_banner_slot)
	_build_banner()

	_canvas_box = PanelContainer.new()
	var frame_style := InkBox.make(Color.TRANSPARENT, 5.0, 10.0, Vector2.ZERO)
	frame_style.shadow_color = Color(0.169, 0.086, 0.075, 0.22)
	_canvas_box.add_theme_stylebox_override("panel", frame_style)
	# Uygulama düzeni: sahne kutusu kalan alanın tamamını kaplar.
	_canvas_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas_box.custom_minimum_size = Vector2(0, 240)
	_canvas_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas_box.resized.connect(_fit_camera)
	_column.add_child(_canvas_box)
	_canvas_bg = ColorRect.new()
	_canvas_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_material := ShaderMaterial.new()
	bg_material.shader = preload("res://shaders/radial_bg.gdshader")
	_canvas_bg.material = bg_material
	_canvas_bg.resized.connect(func() -> void: bg_material.set_shader_parameter("rect_size", _canvas_bg.size))
	_canvas_box.add_child(_canvas_bg)
	_viewport_container = CupInput.new()
	_viewport_container.game = self
	_viewport_container.stretch = true
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas_box.add_child(_viewport_container)
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport_container.add_child(_viewport)
	_build_scene()

	var meta := UI.vbox(8, BoxContainer.ALIGNMENT_CENTER)
	_column.add_child(meta)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI.flat_style(Pal.FG, 4, Pal.INK, 0, Vector2(10, 2)))
	chip.custom_minimum_size = Vector2(120, 42)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_chip_label = UI.label("0 / 3", 24)
	chip.add_child(_chip_label)
	meta.add_child(chip)
	_status_label = UI.label("", 23.2, Color(0.169, 0.086, 0.075, 0.84))
	_status_label.custom_minimum_size = Vector2(0, 32)
	meta.add_child(_status_label)

	var reset := add_corner_reset(stage, 0.0, 0.0)
	reset.z_index = 8
	stage.resized.connect(_layout)
	_layout.call_deferred()

	Game.session_changed.connect(_refresh_chip)
	_refresh_chip()
	var played := _played_rounds()
	if played >= _rounds:
		_phase = "complete"
		_status_label.text = "Tur tamamlandı"
	else:
		_start_round(played)


func _layout() -> void:
	var view := get_viewport_rect().size
	_fit_camera()
	_status_label.add_theme_font_size_override("font_size", int(round(clampf(view.x * 0.015, 18.4, 23.2))))


## Web'deki 43° görüş açısı korunur; sahne kutusu daraldığında açı büyür ki
## masa ve üç bardak kadrajdan taşmasın.
func _fit_camera() -> void:
	if _camera == null or _canvas_box.size.y <= 0.0:
		return
	var aspect := maxf(0.3, _canvas_box.size.x / _canvas_box.size.y)
	var needed := rad_to_deg(2.0 * atan(TABLE_HALF_WIDTH / (CAMERA_DISTANCE * aspect)))
	_camera.fov = clampf(needed, 43.0, 80.0)


func _played_rounds() -> int:
	return int(QuestionBank.as_number(Game.active_turn().get("questionIndex"), 0))


func _refresh_chip() -> void:
	_chip_label.text = "%d / %d" % [_played_rounds(), _rounds]


# ---------------------------------------------------------------------------
# Hedef başlığı (HEDEF NESNE)
# ---------------------------------------------------------------------------

func _build_banner() -> void:
	_banner = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.094, 0.063, 0.055, 0.94)
	style.set_border_width_all(3)
	style.border_color = Pal.GOLD
	style.set_corner_radius_all(12)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 9
	style.shadow_offset = Vector2(0, 6)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	_banner.add_theme_stylebox_override("panel", style)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.custom_minimum_size = Vector2(0, 52)
	_banner.z_index = 10
	_banner_slot.add_child(_banner)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.add_child(row)
	var icon_box := SubViewportContainer.new()
	icon_box.stretch = true
	icon_box.stretch_shrink = 1
	icon_box.custom_minimum_size = Vector2(38, 38)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon_box)
	_banner_viewport = SubViewport.new()
	_banner_viewport.transparent_bg = true
	_banner_viewport.own_world_3d = true
	_banner_viewport.msaa_3d = Viewport.MSAA_4X
	icon_box.add_child(_banner_viewport)
	var world := Node3D.new()
	_banner_viewport.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.75
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	world.add_child(world_env)
	var light := DirectionalLight3D.new()
	light.light_energy = 0.9
	world.add_child(light)
	light.look_at_from_position(Vector3(2, 3, 2), Vector3.ZERO, Vector3.UP)
	var camera := Camera3D.new()
	camera.fov = 40.0
	world.add_child(camera)
	camera.look_at_from_position(Vector3(0, 0.2, 1.65), Vector3.ZERO, Vector3.UP)
	_banner_model_holder = Node3D.new()
	_banner_model_holder.position = Vector3(0, -0.15, 0)
	_banner_model_holder.scale = Vector3.ONE * 0.62
	world.add_child(_banner_model_holder)

	var texts := UI.vbox(0, BoxContainer.ALIGNMENT_CENTER)
	row.add_child(texts)
	var sub := UI.label("HEDEF NESNE", 12, Pal.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	var sub_font := FontVariation.new()
	sub_font.base_font = UI.font()
	sub_font.spacing_glyph = 1
	sub_font.variation_embolden = 0.6
	sub.add_theme_font_override("font", sub_font)
	texts.add_child(sub)
	_banner_label = UI.label("", 21, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	var title_font := FontVariation.new()
	title_font.base_font = UI.font()
	title_font.variation_embolden = 0.8
	_banner_label.add_theme_font_override("font", title_font)
	texts.add_child(_banner_label)
	_banner.visible = false
	_banner_slot.resized.connect(_center_banner)
	_banner.resized.connect(_center_banner)


func _center_banner() -> void:
	var banner_size := _banner.get_combined_minimum_size()
	_banner.size = banner_size
	_banner.position = Vector2((_banner_slot.size.x - banner_size.x) * 0.5, 0)
	_banner.pivot_offset = banner_size * 0.5


func _show_banner(visible_now: bool) -> void:
	var was_visible := _banner.visible
	_banner.visible = visible_now
	if not visible_now:
		return
	var icon: Dictionary = QuestionBank.CUP_ICON_OPTIONS[_icon_index]
	if _banner_label.text != String(icon.label) or _banner_model_holder.get_child_count() == 0:
		_banner_label.text = String(icon.label)
		for child in _banner_model_holder.get_children():
			child.queue_free()
		_banner_model_holder.add_child(TechProps.make(String(icon.id)))
		_center_banner.call_deferred()
	if was_visible:
		return
	# Web: bannerPopIn 0.3s cubic-bezier(0.18, 0.89, 0.32, 1.28)
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(0.92, 0.92)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_banner, "modulate:a", 1.0, 0.3)
	tween.tween_method(func(t: float) -> void:
		var e := UI.cubic_bezier(t, 0.18, 0.89, 0.32, 1.28)
		_banner.scale = Vector2.ONE * lerpf(0.92, 1.0, e)
		_banner.position.y = lerpf(-8.0, 0.0, e)
	, 0.0, 1.0, 0.3)


# ---------------------------------------------------------------------------
# 3B sahne
# ---------------------------------------------------------------------------

func _build_scene() -> void:
	var world := Node3D.new()
	_viewport.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff8ee")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	world.add_child(world_env)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.25
	key.shadow_enabled = true
	key.shadow_bias = 0.03
	key.shadow_blur = 1.0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 20.0
	world.add_child(key)
	key.look_at_from_position(Vector3(4, 11, 5), Vector3.ZERO, Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.4
	fill.light_color = Color("#bad7f2")
	world.add_child(fill)
	fill.look_at_from_position(Vector3(-5, 5, 4), Vector3.ZERO, Vector3.UP)
	var front := DirectionalLight3D.new()
	front.light_energy = 0.3
	world.add_child(front)
	front.look_at_from_position(Vector3(0, 4, 6), Vector3.ZERO, Vector3.UP)
	_camera = Camera3D.new()
	_camera.fov = 43.0
	world.add_child(_camera)
	_camera.look_at_from_position(CAMERA_POS, Vector3.ZERO, Vector3.UP)

	_scene_root = Node3D.new()
	_scene_root.position.y = SCENE_Y
	world.add_child(_scene_root)
	_build_table()
	_token = Node3D.new()
	_scene_root.add_child(_token)
	TechProps.cylinder(_token, 0.54, 0.58, 0.07, 36, Color.WHITE, Vector3(0, 0.035, 0), 0.2, 0.15)
	TechProps.torus(_token, 0.53, 0.03, Pal.GOLD, Vector3(0, 0.07, 0), Vector3(PI / 2.0, 0, 0), 0.2, 0.7)
	for i in 3:
		var cup := _build_cup()
		_scene_root.add_child(cup)
		_cup_nodes.append(cup)
	_apply_cup_transforms()
	MeshKit.enable_shadows(_scene_root)


func _build_table() -> void:
	var wood := Color("#935c34")
	TechProps.box(_scene_root, Vector3(8.6, 0.35, 4.4), wood, Vector3(0, -0.175, 0), 0.38, 0.04)
	TechProps.box(_scene_root, Vector3(8.8, 0.12, 4.5), Color("#6e3c1b"), Vector3(0, -0.40, 0), 0.45, 0.08)
	for leg in [Vector3(-3.8, -1.8, -1.8), Vector3(3.8, -1.8, -1.8), Vector3(-3.8, -1.8, 1.8), Vector3(3.8, -1.8, 1.8)]:
		TechProps.cylinder(_scene_root, 0.18, 0.14, 3.2, 16, Color("#5a2d10"), leg, 0.5)


func _build_cup() -> Node3D:
	var cup := Node3D.new()
	var red := Color("#d90429")
	var body := MeshKit.mat(red, 0.28, 0.12)
	body.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cup_materials.append(body)
	var outer := CylinderMesh.new()
	outer.top_radius = 0.6
	outer.bottom_radius = 0.8
	outer.height = CUP_HEIGHT
	outer.radial_segments = 40
	outer.rings = 1
	outer.cap_top = false
	outer.cap_bottom = false
	var outer_node := MeshKit.mesh_instance(outer, body)
	outer_node.position.y = CUP_HEIGHT * 0.5
	cup.add_child(outer_node)
	var inner := CylinderMesh.new()
	inner.top_radius = 0.57
	inner.bottom_radius = 0.77
	inner.height = CUP_HEIGHT - 0.04
	inner.radial_segments = 40
	inner.rings = 1
	inner.cap_top = false
	inner.cap_bottom = false
	var inner_material := MeshKit.mat(Color("#7a0014"), 0.5, 0.05)
	inner_material.cull_mode = BaseMaterial3D.CULL_FRONT
	var inner_node := MeshKit.mesh_instance(inner, inner_material)
	inner_node.position.y = CUP_HEIGHT * 0.5 + 0.02
	cup.add_child(inner_node)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.6
	cap.bottom_radius = 0.6
	cap.height = 0.06
	cap.radial_segments = 40
	var cap_node := MeshKit.mesh_instance(cap, body)
	cap_node.position.y = CUP_HEIGHT + 0.01
	cup.add_child(cap_node)
	_add_torus(cup, 0.6 * 0.88, 0.035, body, CUP_HEIGHT + 0.04)
	_add_torus(cup, 0.8, 0.04, body, 0.04)
	var gold := MeshKit.mat(Pal.GOLD, 0.22, 0.65)
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	for band in [[0.705, 0.715, 0.09, 0.75], [0.648, 0.655, 0.05, 1.1]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = band[0]
		mesh.bottom_radius = band[1]
		mesh.height = band[2]
		mesh.radial_segments = 40
		mesh.rings = 1
		mesh.cap_top = false
		mesh.cap_bottom = false
		var band_node := MeshKit.mesh_instance(mesh, gold)
		band_node.position.y = band[3]
		cup.add_child(band_node)
	return cup


func _add_torus(parent: Node3D, radius: float, tube: float, mat: Material, y: float) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - tube
	mesh.outer_radius = radius + tube
	mesh.rings = 40
	mesh.ring_segments = 16
	var node := MeshKit.mesh_instance(mesh, mat)
	node.position.y = y
	parent.add_child(node)


func _apply_cup_transforms() -> void:
	for i in 3:
		_cup_nodes[i].position = Vector3(_cups[i].x, _cups[i].y, _cups[i].z)
	var target: Dictionary = _cups[_target_cup]
	_token.position = Vector3(target.x, 0.0, target.z)


func _set_token_model() -> void:
	if _token_model:
		_token_model.queue_free()
	_token_model = TechProps.make(String(QuestionBank.CUP_ICON_OPTIONS[_icon_index].id))
	MeshKit.enable_shadows(_token_model)
	_token.add_child(_token_model)


# ---------------------------------------------------------------------------
# Tur akışı
# ---------------------------------------------------------------------------

func _clear_round_timers() -> void:
	for timer in _round_timers:
		if is_instance_valid(timer):
			timer.queue_free()
	_round_timers.clear()


func _round_after(seconds: float, callback: Callable) -> void:
	_round_timers.append(after(seconds, callback))


func _set_phase(next_phase: String, status: String) -> void:
	_phase = next_phase
	_status_label.text = status
	_show_banner(next_phase in ["peek-up", "peek-down", "result"])
	_update_hover(-1)


func _start_round(round_index: int) -> void:
	_clear_round_timers()
	_final_pending = false
	_busy = false
	_picked_cup = -1
	var icons := [0, 1, 2]
	var icon_choices := icons.filter(func(i: int) -> bool: return i != _last_icon)
	_icon_index = QuestionBank.random_from(icon_choices if not icon_choices.is_empty() else icons, 0)
	var cup_choices := [0, 1, 2].filter(func(i: int) -> bool: return i != _last_target)
	_target_cup = QuestionBank.random_from(cup_choices if not cup_choices.is_empty() else [0, 1, 2], 0)
	_last_icon = _icon_index
	_last_target = _target_cup
	# Web: "peek-up" başında bardaklar kendi yuvalarına döner
	_slots = [0, 1, 2]
	for i in 3:
		_cups[i].x = SLOT_X[i]
		_cups[i].z = 0.0
		_cups[i].slot = i
	_swap = {}
	_queue = []
	_set_token_model()
	_set_phase("peek-up", "Tur %d/%d - Dikkatle İzle!" % [round_index + 1, _rounds])
	_round_after(2.0, func() -> void: _set_phase("peek-down", "Bardak Kapatılıyor..."))
	_round_after(2.6, func() -> void:
		_set_phase("shuffle", "Karıştırılıyor...")
		_begin_shuffle()
	)


func _begin_shuffle() -> void:
	_queue = []
	for i in _shuffle_count:
		_queue.append(PAIRS[randi() % PAIRS.size()])
	_next_swap()


func _next_swap() -> void:
	if _queue.is_empty():
		_swap = {}
		_set_phase("guess", "Hangi bardakta? Bir bardak seç!")
		return
	var pair: Array = _queue.pop_front()
	var slot_a: int = pair[0]
	var slot_b: int = pair[1]
	var cup_a: int = _slots[slot_a]
	var cup_b: int = _slots[slot_b]
	_slots[slot_a] = cup_b
	_slots[slot_b] = cup_a
	_cups[cup_a].slot = slot_b
	_cups[cup_b].slot = slot_a
	_swap = {
		"cupA": cup_a, "cupB": cup_b,
		"fromXA": SLOT_X[slot_a], "toXA": SLOT_X[slot_b],
		"fromXB": SLOT_X[slot_b], "toXB": SLOT_X[slot_a],
		"elapsed": 0.0,
		"arcSign": 1.0 if randf() > 0.5 else -1.0,
	}


func _can_guess() -> bool:
	return _phase == "guess" and is_turn_active() and not _busy


func _pick(cup_id: int) -> void:
	if not _can_guess():
		return
	_busy = true
	_clear_round_timers()
	_picked_cup = cup_id
	_set_phase("result", _status_label.text)
	var is_correct := cup_id == _target_cup
	var expected := _played_rounds() + 1
	var next_round := Game.answer_cup(is_correct)
	var resolved := next_round if next_round >= 0 else expected
	if is_correct:
		_status_label.text = "%d. bulundu (+%d)" % [resolved, _score_correct]
	else:
		_status_label.text = "%d. bulunamadı (%d)" % [resolved, _score_wrong]
	if resolved >= _rounds and not _completion_scheduled:
		_completion_scheduled = true
		after(2.6, complete_turn)
	_round_after(1.8, func() -> void:
		if resolved >= _rounds:
			_final_pending = true
			if is_correct:
				_status_label.text = "Son bardak bulundu! (+%d)" % _score_correct
			else:
				_status_label.text = "Son bardak bulunamadı! (%d)" % _score_wrong
			return
		_start_round(resolved)
	)


# ---------------------------------------------------------------------------
# Fare ile bardak seçimi
# ---------------------------------------------------------------------------

func board_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_hover(_cup_at(event.position) if _can_guess() else -1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cup := _cup_at(event.position)
		if cup >= 0:
			_pick(cup)
	elif event is InputEventScreenTouch and event.pressed:
		var touched := _cup_at(event.position)
		if touched >= 0:
			_pick(touched)


func _update_hover(cup: int) -> void:
	if cup == _hovered:
		return
	_hovered = cup
	_viewport_container.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if cup >= 0 else Control.CURSOR_ARROW
	for i in _cup_materials.size():
		var mat := _cup_materials[i]
		mat.emission_enabled = i == cup
		mat.emission = Color("#ff4d6d")
		mat.emission_energy_multiplier = 0.35


## Ekrandaki noktaya karşılık gelen bardağı ışın-silindir kesişimiyle bulur.
func _cup_at(point: Vector2) -> int:
	if _camera == null:
		return -1
	var origin := _camera.project_ray_origin(point)
	var direction := _camera.project_ray_normal(point)
	var best := -1
	var best_t := INF
	for i in 3:
		var base := _scene_root.position + Vector3(_cups[i].x, _cups[i].y, _cups[i].z)
		var t := _ray_cylinder(origin, direction, base, 0.8, CUP_HEIGHT + 0.08)
		if t >= 0.0 and t < best_t:
			best_t = t
			best = i
	return best


func _ray_cylinder(origin: Vector3, direction: Vector3, base: Vector3, radius: float, height: float) -> float:
	var ox := origin.x - base.x
	var oz := origin.z - base.z
	var a := direction.x * direction.x + direction.z * direction.z
	var b := 2.0 * (ox * direction.x + oz * direction.z)
	var c := ox * ox + oz * oz - radius * radius
	var best := -1.0
	if a > 1e-6:
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var root := sqrt(disc)
			for t in [(-b - root) / (2.0 * a), (-b + root) / (2.0 * a)]:
				if t > 0.0:
					var y: float = origin.y + direction.y * t - base.y
					if y >= 0.0 and y <= height and (best < 0.0 or t < best):
						best = t
	# Üst kapak
	if absf(direction.y) > 1e-6:
		var t_cap := (base.y + height - origin.y) / direction.y
		if t_cap > 0.0:
			var hit := origin + direction * t_cap - base
			if hit.x * hit.x + hit.z * hit.z <= 0.62 * 0.62 and (best < 0.0 or t_cap < best):
				best = t_cap
	return best


# ---------------------------------------------------------------------------
# Kare güncellemesi
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _cup_nodes.is_empty():
		return
	if not _swap.is_empty():
		_swap.elapsed = float(_swap.elapsed) + delta
		var progress := clampf(_swap.elapsed / SWAP_SECONDS, 0.0, 1.0)
		var p := UI.ease_in_out_cubic(progress)
		var cup_a: int = _swap.cupA
		var cup_b: int = _swap.cupB
		_cups[cup_a].x = lerpf(_swap.fromXA, _swap.toXA, p)
		_cups[cup_a].z = sin(p * PI) * 0.95 * _swap.arcSign
		_cups[cup_b].x = lerpf(_swap.fromXB, _swap.toXB, p)
		_cups[cup_b].z = -sin(p * PI) * 0.95 * _swap.arcSign
		if progress >= 1.0:
			_cups[cup_a].x = _swap.toXA
			_cups[cup_a].z = 0.0
			_cups[cup_b].x = _swap.toXB
			_cups[cup_b].z = 0.0
			_swap = {}
			if _phase == "shuffle":
				_next_swap()
	for i in 3:
		var lifted := (_phase == "peek-up" and i == _target_cup) or (_phase == "result" and (i == _target_cup or i == _picked_cup))
		var target_y := LIFT_Y if lifted else 0.0
		_cups[i].y = lerpf(_cups[i].y, target_y, minf(1.0, delta * 8.0))
	_apply_cup_transforms()
