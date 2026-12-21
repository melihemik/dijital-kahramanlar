class_name MazeGame
extends GameScreen
## Virüs Avı: neon labirentte veri noktalarını topla, antivirüs diskleriyle virüsleri
## temizle. Kurallar web sürümündeki labirent oyunuyla aynıdır (harita, puanlar, canlar,
## virüs kişilikleri); oyuncu karakteri özgün "Kalkan Bot" tasarımıdır.

const COLS := 19
const ROWS := 15
const MAP := [
	"1111111111111111111",
	"1o.......1.......o1",
	"1.11.111.1.111.11.1",
	"1.................1",
	"1.11.1.11111.1.11.1",
	"1....1...1...1....1",
	"1111.111   111.1111",
	"    ...11-11...    ",
	"1111.1.1GGG1.1.1111",
	"1....1.11111.1....1",
	"1.11.1.......1.11.1",
	"1..1...11111...1..1",
	"11.1.1...1...1.1.11",
	"1o...111.3.111...o1",
	"1111111111111111111",
]
const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)
const LEFT := Vector2i(-1, 0)
const RIGHT := Vector2i(1, 0)
## Web sürümündeki sıra (yukarı, aşağı, sol, sağ): eşit uzaklıkta ilk yön seçilir.
const ALL_DIRS := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
const PLAYER_START := Vector2i(9, 13)
const DEN_EXIT := Vector2i(9, 6)
const DEN_HOME := Vector2i(9, 8)
const CORNER_TARGET := Vector2i(17, 1)
const VIRUS_DEFS := [
	{"id": "trojan", "name": "Truva Virüsü", "spawn": Vector2i(9, 8), "releaseDelay": 0, "personality": "chase", "color": Color("#ef4444")},
	{"id": "spyware", "name": "Casus Yazılım", "spawn": Vector2i(8, 8), "releaseDelay": 8, "personality": "ambush", "color": Color("#a855f7")},
	{"id": "worm", "name": "Solucan Virüsü", "spawn": Vector2i(10, 8), "releaseDelay": 16, "personality": "patrol", "color": Color("#22c55e")},
	{"id": "ransom", "name": "Fidye Virüsü", "spawn": Vector2i(9, 7), "releaseDelay": 24, "personality": "corner", "color": Color("#f43f5e")},
]
const TILT_DEG := 60.0
const WALL_HEIGHT := 0.5
const VIEW_MARGIN := 0.32
const PLAYER_GLIDE_MS := 140.0
const VIRUS_GLIDE_MS := 160.0
const FLASH_MS := 2500
const BOARD_BG := Color("#080d1a")
const CYAN := Color("#38bdf8")
const SCARED_LIGHT := Color("#2563eb")
const HIT_RED := Color("#ff4d4d")
const BOT_SCALE := 1.22
## Labirentin dışına her yönde uzanan zemin (hücre sayısı); geniş ekranda kenarlar boş kalmaz.
const GROUND_EXTRA := 30

var _points_dot := 1
var _points_pellet := 10
var _points_virus := 30
var _points_clear := 50
var _step_seconds := 0.18
var _antivirus_ms := 7500
var _max_lives := 3

var _initial_dots: Array[Vector2i] = []
var _dots := {}
var _pellet_cells := {}
var _player := PLAYER_START
var _player_from := PLAYER_START
var _player_dir := RIGHT
var _requested := RIGHT
var _viruses: Array = []
var _lives := 3
var _antivirus_end := 0
var _paused := false
var _hit_active := false
var _step_counter := 0
var _last_step_ms := 0
var _time := 0.0
var _blink_timer := 2.5
var _board_mix := 0.0
var _applied_board_mix := -1.0

var _topbar: HBoxContainer
var _board_area: Control
var _board_holder: Control
var _board_input: SubViewportContainer
var _glow_style: StyleBoxFlat
var _frame_style: InkBox
var _frame_panel: Panel
var _glow_panel: Panel
var _hearts: Array = []
var _chip: PanelContainer
var _chip_spacer: Control
var _chip_style: StyleBoxFlat
var _chip_label: Label
var _toast_label: Label

var _viewport: SubViewport
var _world: Node3D
var _camera: Camera3D
var _wall_material: ShaderMaterial
var _dot_nodes := {}
var _pellet_nodes := {}
var _bot: Dictionary = {}
var _virus_models: Array = []


class BoardInput extends SubViewportContainer:
	var game: MazeGame

	func _gui_input(event: InputEvent) -> void:
		if game:
			game.board_input(event)
			accept_event()


## Web: .pacman-pixel-heart — 16x16 piksel kalp (dolu: kırmızı, kayıp: gri ve soluk).
class PixelHeart extends Control:
	const OUTLINE := [
		Rect2(2, 1, 4, 1), Rect2(10, 1, 4, 1), Rect2(1, 2, 1, 5), Rect2(6, 2, 4, 1), Rect2(14, 2, 1, 5),
		Rect2(2, 7, 1, 2), Rect2(13, 7, 1, 2), Rect2(3, 9, 1, 2), Rect2(12, 9, 1, 2), Rect2(4, 11, 2, 1),
		Rect2(10, 11, 2, 1), Rect2(6, 12, 1, 2), Rect2(9, 12, 1, 2), Rect2(7, 14, 2, 1),
	]
	const FILL := [
		Rect2(2, 2, 4, 5), Rect2(10, 2, 4, 5), Rect2(6, 3, 4, 4), Rect2(3, 7, 10, 2),
		Rect2(4, 9, 8, 2), Rect2(6, 11, 4, 1), Rect2(7, 12, 2, 2),
	]
	const SHINE := [Rect2(2, 2, 2, 2), Rect2(10, 2, 1, 2)]
	const SHADE := [Rect2(12, 6, 2, 2), Rect2(10, 8, 3, 2), Rect2(9, 10, 2, 2), Rect2(8, 12, 1, 1)]

	var lost := false
	var _time := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(28, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_lost(value: bool) -> void:
		if value == lost:
			return
		lost = value
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.35 if lost else 1.0, 0.2)
		if lost:
			tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.15)
		queue_redraw()

	func _process(delta: float) -> void:
		pivot_offset = size * 0.5
		if lost:
			return
		_time += delta
		var s := 1.0 + 0.04 * (1.0 - cos(_time * PI))
		scale = Vector2(s, s)

	func _draw() -> void:
		var k := size.x / 16.0
		var fill := Color("#4b5563") if lost else Color("#d72d2d")
		var shade := Color("#1f2937") if lost else Color("#8f171b")
		var outline := Color("#111827") if lost else Pal.INK
		for rect in OUTLINE:
			draw_rect(Rect2(rect.position * k, rect.size * k), outline)
		for rect in FILL:
			draw_rect(Rect2(rect.position * k, rect.size * k), fill)
		if not lost:
			for rect in SHINE:
				draw_rect(Rect2(rect.position * k, rect.size * k), Pal.FG)
		for rect in SHADE:
			draw_rect(Rect2(rect.position * k, rect.size * k), shade)


## Antivirüs çipindeki şimşek simgesi (web: "⚡" emojisi).
class BoltIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(16, 20)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var k := size.y / 20.0
		var offset := Vector2((size.x - 14.0 * k) * 0.5, 0)
		var points := PackedVector2Array()
		for point in [Vector2(9, 1), Vector2(2, 11), Vector2(7, 11), Vector2(5, 19), Vector2(13, 8), Vector2(8, 8), Vector2(11, 1)]:
			points.append(offset + point * k)
		draw_colored_polygon(points, Color("#fbbf24"))
		points.append(points[0])
		draw_polyline(points, Color("#b45309"), 1.2, true)


func build_game() -> void:
	_points_dot = _config_int("pointsPerDot", 1)
	_points_pellet = _config_int("pointsPerPowerPellet", 10)
	_points_virus = _config_int("pointsPerVirus", 30)
	_points_clear = _config_int("pointsPerAllDots", 50)
	_step_seconds = float(_config_int("stepMs", 180)) / 1000.0
	_antivirus_ms = _config_int("antivirusMs", 7500)
	_max_lives = clampi(_config_int("lives", 3), 1, 3)
	for y in ROWS:
		for x in COLS:
			var c: String = MAP[y][x]
			if c == "." or c == "o":
				_initial_dots.append(Vector2i(x, y))
			if c == "o":
				_pellet_cells[Vector2i(x, y)] = true

	var column := UI.vbox(12)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(column)
	_build_topbar()
	column.add_child(_topbar)
	_board_area = UI.spacer()
	column.add_child(_board_area)
	_build_board()
	_board_area.resized.connect(_layout_board)
	_layout_board.call_deferred()

	_reset_state()
	var step_timer := Timer.new()
	step_timer.wait_time = maxf(0.05, _step_seconds)
	step_timer.timeout.connect(_step)
	add_child(step_timer)
	step_timer.start()
	_last_step_ms = Time.get_ticks_msec()


## Web: Number(activeGame.x) || varsayılan — sıfır ya da geçersiz değer varsayılana döner.
func _config_int(key: String, fallback: int) -> int:
	var value := int(QuestionBank.as_number(game.get(key), float(fallback)))
	return value if value != 0 else fallback


# ---------------------------------------------------------------------------
# Arayüz
# ---------------------------------------------------------------------------

func _build_topbar() -> void:
	_topbar = UI.hbox(16)
	_topbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var reset := make_reset_button()
	reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_topbar.add_child(reset)
	_topbar.add_child(UI.spacer())

	var lives_box := PanelContainer.new()
	var lives_style := InkBox.make(Pal.FG, 4.0, 4.0, Vector2(10, 4))
	lives_style.shadow_color = Color(0.169, 0.086, 0.075, 0.2)
	lives_box.add_theme_stylebox_override("panel", lives_style)
	lives_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lives_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lives_box.tooltip_text = "Canlar"
	var hearts := UI.hbox(8, BoxContainer.ALIGNMENT_CENTER)
	lives_box.add_child(hearts)
	for i in 3:
		var heart := PixelHeart.new()
		hearts.add_child(heart)
		_hearts.append(heart)
	_topbar.add_child(lives_box)

	_chip_spacer = UI.spacer()
	_chip_spacer.visible = false
	_topbar.add_child(_chip_spacer)
	_chip = PanelContainer.new()
	_chip_style = StyleBoxFlat.new()
	_chip_style.bg_color = Color("#1e3a8a")
	_chip_style.set_border_width_all(4)
	_chip_style.border_color = CYAN
	_chip_style.content_margin_left = 20
	_chip_style.content_margin_right = 20
	_chip_style.content_margin_top = 8
	_chip_style.content_margin_bottom = 8
	_chip_style.shadow_color = Color(CYAN, 0.4)
	_chip_style.shadow_size = 6
	_chip.add_theme_stylebox_override("panel", _chip_style)
	_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UI.hbox(8, BoxContainer.ALIGNMENT_CENTER)
	row.add_child(BoltIcon.new())
	var vw := get_viewport_rect().size.x if is_inside_tree() else 1920.0
	_chip_label = UI.label("", clampf(vw * 0.012, 14.4, 17.6), CYAN)
	var bold := FontVariation.new()
	bold.base_font = UI.font()
	bold.variation_embolden = 0.7
	_chip_label.add_theme_font_override("font", bold)
	row.add_child(_chip_label)
	_chip.add_child(row)
	_chip.visible = false
	_topbar.add_child(_chip)


func _build_board() -> void:
	_board_holder = Control.new()
	_board_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_area.add_child(_board_holder)

	_glow_style = StyleBoxFlat.new()
	_glow_style.bg_color = BOARD_BG
	_glow_style.shadow_color = Color(0, 0, 0, 0.6)
	_glow_style.shadow_size = 24
	_glow_panel = Panel.new()
	_glow_panel.add_theme_stylebox_override("panel", _glow_style)
	_glow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(_glow_panel)
	_board_holder.add_child(_glow_panel)

	_frame_style = InkBox.make(BOARD_BG, 5.0, 8.0)
	_frame_style.shadow_color = Color(0.169, 0.086, 0.075, 0.25)
	_frame_panel = Panel.new()
	_frame_panel.add_theme_stylebox_override("panel", _frame_style)
	_frame_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(_frame_panel)
	_board_holder.add_child(_frame_panel)

	_board_input = BoardInput.new()
	_board_input.game = self
	_board_input.stretch = true
	_board_input.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_input.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_board_input.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board_input.offset_left = 5
	_board_input.offset_top = 5
	_board_input.offset_right = -5
	_board_input.offset_bottom = -5
	_board_holder.add_child(_board_input)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_board_input.add_child(_viewport)
	_world = Node3D.new()
	_viewport.add_child(_world)
	_build_world()


func _layout_board() -> void:
	if _board_area == null:
		return
	# Uygulama düzeni: çerçeve kalan alanın tamamını kaplar; labirent ortada durur,
	# zemin ızgarası kenarlara kadar uzanır.
	_board_holder.position = Vector2.ZERO
	_board_holder.size = Vector2(_board_area.size.x, maxf(120.0, _board_area.size.y - 10.0))
	_fit_camera()


func _projected_aspect() -> float:
	var tilt := deg_to_rad(TILT_DEG)
	var width := COLS + VIEW_MARGIN * 2.0
	var height := ROWS * sin(tilt) + WALL_HEIGHT * cos(tilt) + VIEW_MARGIN * 2.0
	return width / height


func _fit_camera() -> void:
	if _camera == null:
		return
	var tilt := deg_to_rad(TILT_DEG)
	var up := Vector3(0, cos(tilt), -sin(tilt))
	var back := Vector3(0, sin(tilt), cos(tilt))
	var center := up * (WALL_HEIGHT * cos(tilt) * 0.5)
	_camera.position = center + back * 40.0
	_camera.look_at(center, Vector3.UP)
	# Labirent görünür alana sığdırılır: alan labirentten genişse yükseklik, darsa
	# genişlik esas alınır.
	var width := COLS + VIEW_MARGIN * 2.0
	var view := _board_holder.size - Vector2(10, 10) if _board_holder != null else Vector2.ZERO
	if view.y > 0.0 and view.x / view.y > _projected_aspect():
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		_camera.size = width / _projected_aspect()
	else:
		_camera.keep_aspect = Camera3D.KEEP_WIDTH
		_camera.size = width


func _update_lives() -> void:
	for i in _hearts.size():
		_hearts[i].set_lost(i >= _lives)


# ---------------------------------------------------------------------------
# 3B sahne
# ---------------------------------------------------------------------------

func _world_pos(cell: Vector2) -> Vector3:
	return Vector3(cell.x - 9.0, 0.0, cell.y - 7.0)


func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BOARD_BG
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#9fb4ff")
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.75
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.0
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_hdr_threshold = 0.9
	for level in 7:
		environment.set_glow_level(level, [0.3, 0.8, 1.0, 0.6, 0.25, 0.0, 0.0][level])
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	_world.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#dbe4ff")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_max_distance = 80.0
	_world.add_child(sun)
	sun.rotation = Vector3(deg_to_rad(-58), deg_to_rad(-24), 0)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.near = 1.0
	_camera.far = 100.0
	_world.add_child(_camera)
	_fit_camera()

	# Zemin: koyu lacivert, çok hafif mavi hücre çizgileri
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var ground_cells := Vector2(COLS + GROUND_EXTRA * 2, ROWS + GROUND_EXTRA * 2)
	plane.size = ground_cells
	ground.mesh = plane
	var grid := ShaderMaterial.new()
	grid.shader = preload("res://shaders/board_grid.gdshader")
	grid.set_shader_parameter("cells", ground_cells)
	grid.set_shader_parameter("base_color", Color("#0b1324"))
	grid.set_shader_parameter("line_color", Color(0.145, 0.388, 0.922, 0.16))
	grid.set_shader_parameter("checker_strength", 0.0)
	grid.set_shader_parameter("inner_cells", Vector2(COLS, ROWS))
	grid.set_shader_parameter("outer_color", BOARD_BG)
	grid.set_shader_parameter("outer_line_strength", 0.75)
	grid.set_shader_parameter("outer_fade", 0.09)
	ground.material_override = grid
	_world.add_child(ground)

	_build_walls()
	_build_den()
	_build_portals()
	_build_dots()

	_bot = MazeModels.make_bot()
	_bot.pivot.scale = Vector3.ONE * BOT_SCALE
	_bot.bubble.scale = Vector3.ONE * BOT_SCALE
	_bot.bubble.position.y *= BOT_SCALE
	_world.add_child(_bot.root)
	for def in VIRUS_DEFS:
		var model := MazeModels.make_virus(def.id, def.color)
		model.flip_target = 1.0
		model.state = ""
		model.wiggle_base = []
		for node in model.wiggle:
			model.wiggle_base.append(node.position)
		model.iris_base = model.iris.position if model.iris != null else Vector3.ZERO
		_world.add_child(model.root)
		_virus_models.append(model)


func _build_walls() -> void:
	var cells: Array[Vector2i] = []
	for y in ROWS:
		for x in COLS:
			if MAP[y][x] == "1":
				cells.append(Vector2i(x, y))
	var box := BoxMesh.new()
	box.size = Vector3(0.98, WALL_HEIGHT, 0.98)
	_wall_material = ShaderMaterial.new()
	_wall_material.shader = preload("res://shaders/maze_wall.gdshader")
	_wall_material.set_shader_parameter("half_size", box.size * 0.5)
	box.material = _wall_material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	multimesh.instance_count = cells.size()
	for i in cells.size():
		var pos := _world_pos(Vector2(cells[i])) + Vector3(0, WALL_HEIGHT * 0.5, 0)
		multimesh.set_instance_transform(i, Transform3D(Basis(), pos))
	var walls := MultiMeshInstance3D.new()
	walls.multimesh = multimesh
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_world.add_child(walls)


## Virüs yuvası (web: .den ve kesik çizgili pembe kapı).
func _build_den() -> void:
	var den := MeshInstance3D.new()
	var plate := PlaneMesh.new()
	plate.size = Vector2(2.96, 0.96)
	den.mesh = plate
	den.material_override = MeshKit.unshaded(Color(0.059, 0.09, 0.165, 0.45))
	den.position = _world_pos(Vector2(9, 8)) + Vector3(0, 0.004, 0)
	_world.add_child(den)

	var door_center := _world_pos(Vector2(9, 7)) + Vector3(0, 0, -0.5)
	var dash_material := MazeModels.glow_material(Color("#ec4899"), 2.6)
	for i in 3:
		var dash := BoxMesh.new()
		dash.size = Vector3(0.2, 0.06, 0.06)
		var node := MeshKit.mesh_instance(dash, dash_material)
		node.position = door_center + Vector3(-0.34 + 0.34 * i, 0.05, 0)
		_world.add_child(node)
	var field := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.98, 0.5)
	field.mesh = quad
	var field_material := ShaderMaterial.new()
	field_material.shader = preload("res://shaders/portal.gdshader")
	field_material.set_shader_parameter("color", Color("#ec4899"))
	field_material.set_shader_parameter("strength", 0.45)
	field.material_override = field_material
	field.position = door_center + Vector3(0, 0.25, 0)
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(field)


## Tünel uçlarındaki geçit perdeleri (satır 7, sol ve sağ kenar).
func _build_portals() -> void:
	var portal_material := ShaderMaterial.new()
	portal_material.shader = preload("res://shaders/portal.gdshader")
	portal_material.set_shader_parameter("color", CYAN)
	portal_material.set_shader_parameter("strength", 0.9)
	for side in [-1.0, 1.0]:
		var portal := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.98, 0.8)
		portal.mesh = quad
		portal.material_override = portal_material
		portal.position = Vector3(side * 9.5, 0.4, 0.0)
		portal.rotation.y = PI * 0.5
		portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(portal)
		var strip := MeshInstance3D.new()
		var strip_mesh := BoxMesh.new()
		strip_mesh.size = Vector3(0.05, 0.03, 0.98)
		strip.mesh = strip_mesh
		strip.material_override = MazeModels.glow_material(CYAN, 2.4)
		strip.position = Vector3(side * 9.48, 0.015, 0.0)
		_world.add_child(strip)


func _build_dots() -> void:
	var dot_mesh := BoxMesh.new()
	dot_mesh.size = Vector3(0.15, 0.15, 0.15)
	var dot_material := ShaderMaterial.new()
	dot_material.shader = preload("res://shaders/maze_dot.gdshader")
	dot_mesh.material = dot_material
	var orb_mesh := MeshKit.sphere(0.17, 24, 12)
	var orb_material := MazeModels.glow_material(CYAN, 2.4)
	orb_material.albedo_color = CYAN
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.25
	ring_mesh.outer_radius = 0.285
	ring_mesh.rings = 40
	ring_mesh.ring_segments = 6
	var ring_material := MazeModels.glow_material(Color("#0284c7"), 2.0)
	var halo_material := _halo_material(Color("#0284c7"))
	for cell in _initial_dots:
		var origin := _world_pos(Vector2(cell))
		if _pellet_cells.has(cell):
			var pellet := Node3D.new()
			pellet.position = origin + Vector3(0, 0.34, 0)
			var orb := MeshKit.mesh_instance(orb_mesh, orb_material)
			pellet.add_child(orb)
			var ring := MeshKit.mesh_instance(ring_mesh, ring_material)
			ring.rotation.x = 0.5
			ring.name = "Ring"
			pellet.add_child(ring)
			var halo := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(1.1, 1.1)
			halo.mesh = quad
			halo.material_override = halo_material
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pellet.add_child(halo)
			var light := OmniLight3D.new()
			light.light_color = CYAN
			light.light_energy = 1.1
			light.omni_range = 1.7
			light.omni_attenuation = 1.4
			light.light_specular = 0.2
			pellet.add_child(light)
			_world.add_child(pellet)
			_pellet_nodes[cell] = pellet
			_dot_nodes[cell] = pellet
		else:
			var dot := MeshInstance3D.new()
			dot.mesh = dot_mesh
			dot.position = origin + Vector3(0, 0.24, 0)
			dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_world.add_child(dot)
			_dot_nodes[cell] = dot


func _halo_material(color: Color) -> StandardMaterial3D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.9))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = texture
	mat.albedo_color = Color(color.r * 1.4, color.g * 1.4, color.b * 1.4, 0.85)
	return mat


# ---------------------------------------------------------------------------
# Oyun durumu
# ---------------------------------------------------------------------------

func _reset_state() -> void:
	_reset_dots()
	_player = PLAYER_START
	_player_from = PLAYER_START
	_player_dir = RIGHT
	_requested = RIGHT
	_viruses = _fresh_viruses()
	_lives = _max_lives
	_antivirus_end = 0
	_paused = false
	_hit_active = false
	_step_counter = 0
	_update_lives()


func _reset_dots() -> void:
	_dots = {}
	for cell in _initial_dots:
		_dots[cell] = true
		if _dot_nodes.has(cell):
			_dot_nodes[cell].visible = true


func _fresh_viruses() -> Array:
	var list := []
	for def in VIRUS_DEFS:
		var spawn: Vector2i = def.spawn
		list.append({
			"id": def.id, "name": def.name, "personality": def.personality,
			"release_delay": int(def.releaseDelay), "pos": spawn, "prev": spawn, "dir": UP,
			"status": "normal", "ticks": 0,
			"in_den": spawn.y >= 7 and spawn.y <= 8 and spawn.x >= 8 and spawn.x <= 10,
		})
	return list


func _wrap(cell: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, COLS), cell.y)


func _tile(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= ROWS:
		return "1"
	return MAP[cell.y][posmod(cell.x, COLS)]


func _can_player_move(cell: Vector2i) -> bool:
	var c := _tile(cell)
	return c != "1" and c != "-" and c != "G"


func _can_virus_move(cell: Vector2i, door_allowed: bool) -> bool:
	var c := _tile(cell)
	if c == "1":
		return false
	if (c == "-" or c == "G") and not door_allowed:
		return false
	return true


func request_direction(next: Vector2i) -> void:
	if not is_turn_active():
		return
	_requested = next
	if _can_player_move(_player + next):
		_player_dir = next


func _input(event: InputEvent) -> void:
	if not is_turn_active() or not (event is InputEventKey) or not event.pressed:
		return
	var key: Key = event.keycode
	var mapping := {
		KEY_UP: UP, KEY_W: UP, KEY_DOWN: DOWN, KEY_S: DOWN,
		KEY_LEFT: LEFT, KEY_A: LEFT, KEY_RIGHT: RIGHT, KEY_D: RIGHT,
	}
	if mapping.has(key):
		request_direction(mapping[key])
		get_viewport().set_input_as_handled()


## Fare/dokunma: imlecin oyuncuya göre konumundan yön seçilir (tıklayınca ve gezinirken).
func board_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_direction_from_pointer(event.position)
	elif event is InputEventMouseMotion:
		_direction_from_pointer(event.position)


func _direction_from_pointer(at: Vector2) -> void:
	if not is_turn_active() or _paused or _camera == null:
		return
	var center := _world_pos(Vector2(_player)) + Vector3(0, 0.25, 0)
	var screen := _camera.unproject_position(center)
	var cell_w := (_camera.unproject_position(center + Vector3(0.5, 0, 0)) - _camera.unproject_position(center - Vector3(0.5, 0, 0))).length()
	var cell_h := (_camera.unproject_position(center + Vector3(0, 0, 0.5)) - _camera.unproject_position(center - Vector3(0, 0, 0.5))).length()
	if cell_w <= 0.0 or cell_h <= 0.0:
		return
	var dx := (at.x - screen.x) / cell_w
	var dy := (at.y - screen.y) / cell_h
	if absf(dx) > 0.45 or absf(dy) > 0.45:
		if absf(dx) > absf(dy):
			request_direction(RIGHT if dx > 0.0 else LEFT)
		else:
			request_direction(DOWN if dy > 0.0 else UP)


# ---------------------------------------------------------------------------
# Oyun döngüsü (web: setInterval(stepMs))
# ---------------------------------------------------------------------------

func _step() -> void:
	if not is_turn_active() or _paused or _lives <= 0:
		return
	var now := Time.get_ticks_msec()
	var antivirus_active := now < _antivirus_end
	_step_counter += 1
	var step := _step_counter
	_last_step_ms = now

	var current := _player
	var current_dir := _player_dir
	if _can_player_move(_wrap(current + _requested)):
		current_dir = _requested
		_player_dir = _requested
	var next_pos := current
	var target := _wrap(current + current_dir)
	if _can_player_move(target):
		next_pos = target
	_player_from = current
	_player = next_pos

	if _dots.has(next_pos):
		_dots.erase(next_pos)
		_dot_nodes[next_pos].visible = false
		if _pellet_cells.has(next_pos):
			Game.add_score(_points_pellet, false)
			Sound.play_sfx("power")
			_antivirus_end = now + _antivirus_ms
			# Web sürümünde bu adımın başındaki eski değer kullanıldığı için virüsler aynı
			# adımda yeniden "normal"e dönüyordu; disk etkisinin çalışması için güncellenir.
			antivirus_active = true
			for virus in _viruses:
				if virus.status != "returning":
					virus.status = "scared"
				virus.dir = -virus.dir
			_celebrate("+%d ANTİVİRÜS!" % _points_pellet, Vector2(0.5, 0.4))
		else:
			Game.add_score(_points_dot, false)
			Sound.play_sfx("waka_low" if step % 2 == 0 else "waka_high")
		if _dots.is_empty():
			Game.add_score(_points_clear, true)
			_celebrate("+%d BÖLÜM GEÇİLDİ!" % _points_clear, Vector2(0.5, 0.5))
			_reset_dots()

	if not antivirus_active:
		for virus in _viruses:
			if virus.status == "scared":
				virus.status = "normal"

	for virus in _viruses:
		_move_virus(virus, step, next_pos, current_dir)

	var hit := false
	for virus in _viruses:
		var overlap: bool = virus.pos == next_pos
		var swap: bool = virus.prev == next_pos and virus.pos == current
		if not (overlap or swap):
			continue
		if virus.status == "scared":
			Game.add_score(_points_virus, false)
			Sound.play_sfx("eat_virus")
			_celebrate("+%d %s TEMİZLENDİ!" % [_points_virus, UI.tr_upper(String(virus.name))], Vector2(0.5, 0.45))
			virus.status = "returning"
		elif virus.status == "normal":
			hit = true
	if hit:
		_on_hit()


func _move_virus(virus: Dictionary, step: int, player_pos: Vector2i, player_dir: Vector2i) -> void:
	var pos: Vector2i = virus.pos
	virus.prev = pos
	virus.ticks += 1

	if virus.in_den:
		if virus.ticks >= virus.release_delay:
			if pos.x != DEN_EXIT.x:
				pos.x += 1 if pos.x < DEN_EXIT.x else -1
			elif pos.y > DEN_EXIT.y:
				pos.y -= 1
			if pos.y <= DEN_EXIT.y:
				virus.in_den = false
				virus.dir = LEFT
		virus.pos = pos
		return

	if virus.status == "returning":
		if pos == DEN_HOME:
			virus.in_den = true
			virus.release_delay = 4
			virus.status = "normal"
			virus.ticks = 0
			return
		# Web sürümü açgözlü (en yakın komşu) seçimle iki hücre arasında takılabiliyordu;
		# burada yuvaya giden en kısa yol izlenir.
		var route := _route_step(pos, DEN_HOME)
		if not route.is_empty():
			virus.dir = route.dir
			virus.pos = route.cell
		return

	if virus.status == "scared" and step % 2 != 0:
		return

	var moves: Array = []
	for d in ALL_DIRS:
		var cell := _wrap(pos + d)
		if _can_virus_move(cell, false):
			moves.append({"dir": d, "cell": cell})
	if moves.is_empty():
		return
	var candidates: Array = []
	for move in moves:
		if move.dir != -virus.dir:
			candidates.append(move)
	if candidates.is_empty():
		candidates = moves

	var chosen: Dictionary = candidates[0]
	if virus.status == "scared":
		chosen = _pick(candidates, player_pos, true)
	else:
		match String(virus.personality):
			"chase":
				chosen = _pick(candidates, player_pos, false)
			"ambush":
				var ambush := Vector2i(posmod(player_pos.x + player_dir.x * 3, COLS), clampi(player_pos.y + player_dir.y * 3, 0, ROWS - 1))
				chosen = _pick(candidates, ambush, false)
			"corner":
				var distance := Vector2(pos).distance_to(Vector2(player_pos))
				chosen = _pick(candidates, player_pos if distance > 5.0 else CORNER_TARGET, false)
			_:
				var straight := {}
				for move in candidates:
					if move.dir == virus.dir:
						straight = move
						break
				if not straight.is_empty() and randf() < 0.65:
					chosen = straight
				else:
					chosen = candidates[randi() % candidates.size()]
	virus.dir = chosen.dir
	virus.pos = chosen.cell


## Hedefe en yakın (ya da en uzak) adayı seçer; eşitlikte listedeki ilk aday kalır
## (web: kararlı sıralama + ilk eleman).
func _pick(candidates: Array, target: Vector2i, farthest: bool) -> Dictionary:
	var best: Dictionary = candidates[0]
	var best_distance := _distance_sq(best.cell, target)
	for i in range(1, candidates.size()):
		var distance := _distance_sq(candidates[i].cell, target)
		if (farthest and distance > best_distance) or (not farthest and distance < best_distance):
			best = candidates[i]
			best_distance = distance
	return best


func _distance_sq(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return d.x * d.x + d.y * d.y


## Kapıdan geçebilen virüs için genişlik öncelikli arama: hedefe giden yolun ilk adımı.
func _route_step(from: Vector2i, goal: Vector2i) -> Dictionary:
	var first := {from: Vector2i.ZERO}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		if cell == goal:
			break
		for d in ALL_DIRS:
			var next := _wrap(cell + d)
			if first.has(next) or not _can_virus_move(next, true):
				continue
			first[next] = d if cell == from else first[cell]
			queue.append(next)
	if not first.has(goal) or goal == from:
		return {}
	var dir: Vector2i = first[goal]
	return {"dir": dir, "cell": _wrap(from + dir)}


func _on_hit() -> void:
	Sound.play_sfx("death")
	_lives -= 1
	_update_lives()
	_paused = true
	_hit_active = true
	if _lives <= 0:
		_toast("CANLAR BİTTİ!", HIT_RED)
		after(1.2, complete_turn)
	else:
		_toast("DİKKAT! VİRÜSE YAKALANDIN!", HIT_RED)
		after(0.9, _respawn)


func _respawn() -> void:
	_player = PLAYER_START
	_player_from = PLAYER_START
	_player_dir = RIGHT
	_requested = RIGHT
	_viruses = _fresh_viruses()
	_paused = false
	_hit_active = false
	_last_step_ms = Time.get_ticks_msec() - int(VIRUS_GLIDE_MS)


# ---------------------------------------------------------------------------
# Kutlama ve bildirimler
# ---------------------------------------------------------------------------

func _celebrate(text: String, at: Vector2) -> void:
	if _board_holder == null:
		return
	UI.burst(_board_holder, _board_holder.size * at)
	_toast(text, Pal.ACTIVE_SCORE)


func _toast(text: String, color: Color) -> void:
	if _board_holder == null:
		return
	if is_instance_valid(_toast_label):
		_toast_label.queue_free()
	var label := UI.label(text, clampf(_board_holder.size.x * 0.055, 26.0, 44.0), color)
	label.add_theme_color_override("font_outline_color", Pal.INK)
	label.add_theme_constant_override("outline_size", 12)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	label.add_theme_constant_override("shadow_offset_x", 4)
	label.add_theme_constant_override("shadow_offset_y", 4)
	label.z_index = 25
	_board_holder.add_child(label)
	label.size = Vector2(_board_holder.size.x, 64)
	label.position = Vector2(0, _board_holder.size.y * 0.42 - 32.0)
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2(0.55, 0.55)
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", label.position.y - 28.0, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.3)
	tween.tween_callback(label.queue_free)
	_toast_label = label


# ---------------------------------------------------------------------------
# Görsel güncelleme
# ---------------------------------------------------------------------------

## Adımlar arası kayma (web: left/top geçişi). Tünelden geçerken kenardan çıkıp
## karşı kenardan girer; kenarda küçülerek geçitte kaybolur.
func _glide(from: Vector2i, to: Vector2i, t: float) -> Array:
	var delta := to - from
	if absi(delta.x) > 1:
		var dir_x := -signf(float(delta.x))
		var fade := absf(t - 0.5) * 2.0
		if t < 0.5:
			return [Vector2(from.x + dir_x * t, from.y), fade]
		return [Vector2(to.x - dir_x * (1.0 - t), to.y), fade]
	return [Vector2(from).lerp(Vector2(to), t), 1.0]


func _process(delta: float) -> void:
	if _world == null or _bot.is_empty():
		return
	_time += delta
	var now := Time.get_ticks_msec()
	var ms_left := maxi(0, _antivirus_end - now)
	_update_player(now, delta, ms_left)
	_update_viruses(now, delta, ms_left)
	_update_pellets()
	_update_hud(delta, ms_left)


func _update_player(now: int, delta: float, ms_left: int) -> void:
	var t := clampf(float(now - _last_step_ms) / PLAYER_GLIDE_MS, 0.0, 1.0)
	var glide := _glide(_player_from, _player, t)
	var root: Node3D = _bot.root
	var pivot: Node3D = _bot.pivot
	var body: Node3D = _bot.body
	root.position = _world_pos(glide[0])
	var portal_scale: float = glide[1]
	if _hit_active:
		pivot.rotation.y += delta * 16.0
		var shrink := maxf(0.55, body.scale.x - delta * 0.6)
		body.scale = Vector3.ONE * shrink
		_bot.shell.emission = HIT_RED
		_bot.shell.emission_energy_multiplier = 0.9 + 0.6 * sin(_time * 30.0)
	else:
		# Hareket yönüne döner; yüzü görünür kalsın diye kameraya doğru hafifçe yönelir.
		var facing := Vector2(_player_dir) + Vector2(0, 0.9 if _player_dir.x != 0 else 0.6)
		pivot.rotation.y = lerp_angle(pivot.rotation.y, atan2(-facing.x, -facing.y), 1.0 - exp(-delta * 16.0))
		var scale_target := 1.0
		body.scale = body.scale.lerp(Vector3.ONE * scale_target, 1.0 - exp(-delta * 12.0))
		_bot.shell.emission = Color("#dbeafe")
		_bot.shell.emission_energy_multiplier = 0.12
	root.scale = Vector3.ONE * maxf(0.05, portal_scale)
	var moving := _player_from != _player and t < 1.0
	body.position.y = 0.03 * sin(_time * 5.5)
	body.rotation.x = lerpf(body.rotation.x, -0.16 if moving else 0.0, 1.0 - exp(-delta * 10.0))

	_blink_timer -= delta
	var eye_scale := 1.0
	if _blink_timer < 0.12:
		eye_scale = 0.15
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(2.2, 4.2)
	for eye in _bot.eyes:
		eye.scale.y = eye_scale

	var bubble: MeshInstance3D = _bot.bubble
	var shield_on := ms_left > 0 and not _hit_active
	bubble.visible = shield_on and (ms_left > FLASH_MS or fmod(_time, 0.26) < 0.15)
	if bubble.visible:
		_bot.bubble_material.set_shader_parameter("strength", 0.85 + 0.25 * sin(_time * 9.0))
		bubble.rotation.y += delta * 1.5


func _update_viruses(now: int, delta: float, ms_left: int) -> void:
	var t := clampf(float(now - _last_step_ms) / VIRUS_GLIDE_MS, 0.0, 1.0)
	var flashing := ms_left > 0 and ms_left < FLASH_MS
	for i in _viruses.size():
		var virus: Dictionary = _viruses[i]
		var model: Dictionary = _virus_models[i]
		var glide := _glide(virus.prev, virus.pos, t)
		var root: Node3D = model.root
		root.position = _world_pos(glide[0])
		root.scale = Vector3.ONE * maxf(0.05, float(glide[1]))

		var state := "normal"
		if virus.status == "returning":
			state = "returning"
		elif virus.status == "scared":
			state = "flash" if flashing and fmod(_time, 0.4) < 0.2 else "scared"
		if model.state != state:
			_apply_virus_state(model, state)

		var figure: Node3D = model.figure
		figure.position.y = MazeModels.FIGURE_HEIGHT + 0.045 * sin(_time * 4.2 + i * 1.3)
		var aura: Node3D = model.aura
		aura.rotation.y += delta * 0.9
		if model.flips:
			var dir: Vector2i = virus.dir
			if dir.x != 0:
				model.flip_target = signf(float(dir.x))
			var flip: Node3D = model.flip
			flip.scale.x = move_toward(flip.scale.x, model.flip_target, delta * 9.0)
		var wiggle: Array = model.wiggle
		for w in wiggle.size():
			var base: Vector3 = model.wiggle_base[w]
			wiggle[w].position = base + Vector3(0, 0.028 * sin(_time * 7.0 + w * 1.2), 0)
		if model.iris != null:
			var offset := Vector2(_player - Vector2i(virus.pos))
			var look := Vector3(clampf(offset.x / 4.0, -1.0, 1.0) * 2.4, clampf(-offset.y / 4.0, -1.0, 1.0) * 2.0, 0) * MazeModels.S
			var iris: Node3D = model.iris
			iris.position = iris.position.lerp(model.iris_base + look, 1.0 - exp(-delta * 8.0))
		if state == "returning":
			var pupils: Node3D = model.returning.get_node("Pupils")
			var heading := Vector2(virus.dir)
			pupils.position = pupils.position.lerp(Vector3(heading.x, -heading.y, 0) * 1.6 * MazeModels.S, 1.0 - exp(-delta * 10.0))


func _apply_virus_state(model: Dictionary, state: String) -> void:
	model.state = state
	var normal := state == "normal"
	var returning := state == "returning"
	var base: Color = model.base_color
	var color := base
	var glow := 0.4
	if state == "scared":
		color = MazeModels.SCARED
		glow = 0.7
	elif state == "flash":
		color = Color.WHITE
		glow = 0.6
	for mat in model.body:
		MazeModels.tint(mat, color, glow)
	for e in model.eyes.size():
		var colors: Array = model.eye_colors[e]
		MazeModels.tint(model.eyes[e], colors[0] if normal else colors[1], 0.55)
	for e in model.pupils.size():
		var pupil_colors: Array = model.pupil_colors[e]
		MazeModels.tint(model.pupils[e], pupil_colors[0] if normal else pupil_colors[1], 0.8)
	for node in model.normal_only:
		node.visible = normal
	for node in model.scared_only:
		node.visible = not normal and not returning
	model.figure.visible = not returning
	model.aura.visible = not returning
	model.returning.visible = returning
	var ring: StandardMaterial3D = model.ring_material
	ring.albedo_color = color * 0.4
	ring.emission = color
	var light: OmniLight3D = model.light
	if returning:
		light.light_color = CYAN
		light.light_energy = 0.8
	else:
		light.light_color = color if state != "scared" else SCARED_LIGHT
		light.light_energy = 1.3


func _update_pellets() -> void:
	var pulse := 0.5 - 0.5 * cos(_time * PI / 0.6)
	var s := 0.85 + 0.35 * pulse
	for cell in _pellet_nodes:
		var pellet: Node3D = _pellet_nodes[cell]
		if not pellet.visible:
			continue
		pellet.scale = Vector3(s, s, s)
		var ring: Node3D = pellet.get_node("Ring")
		ring.rotation.y = _time * 2.2


func _update_hud(delta: float, ms_left: int) -> void:
	var active := ms_left > 0
	if _chip.visible != active:
		_chip.visible = active
		_chip_spacer.visible = active
	if active:
		_chip_label.text = "ANTİVİRÜS AKTİF! (%ds)" % ceili(ms_left / 1000.0)
		var pulse := 0.5 - 0.5 * cos(_time * PI / 0.6)
		_chip_style.shadow_color = Color(CYAN, 0.4 + 0.45 * pulse)
		_chip_style.shadow_size = int(round(6.0 + 10.0 * pulse))
	_board_mix = move_toward(_board_mix, 1.0 if active else 0.0, delta / 0.3)
	if not is_equal_approx(_board_mix, _applied_board_mix):
		_applied_board_mix = _board_mix
		_frame_style.border_color = Pal.INK.lerp(CYAN, _board_mix)
		_glow_style.shadow_color = Color(0, 0, 0, 0.6).lerp(Color(CYAN, 0.5), _board_mix)
		_glow_style.shadow_size = int(round(lerpf(24.0, 28.0, _board_mix)))
		_frame_panel.queue_redraw()
		_wall_material.set_shader_parameter("alt_mix", _board_mix * 0.55)


## Ekran görüntüsü yardımcısı: kamerayı oyuncuya (ya da bir virüse) yaklaştırır.
func _debug_closeup(index: int = -1) -> void:
	var target: Vector3 = _bot.root.position if index < 0 else _virus_models[index].root.position
	var tilt := deg_to_rad(TILT_DEG)
	var back := Vector3(0, sin(tilt), cos(tilt))
	_camera.position = target + Vector3(0, 0.45, 0) + back * 40.0
	_camera.look_at(target + Vector3(0, 0.45, 0), Vector3.UP)
	_camera.size = 2.6
	_paused = true


func _debug_face(x: int, y: int) -> void:
	_player_dir = Vector2i(x, y)


## Geliştirici/ekran görüntüsü yardımcısı: antivirüs etkisini hemen başlatır.
func _debug_power() -> void:
	var now := Time.get_ticks_msec()
	_antivirus_end = now + _antivirus_ms
	for virus in _viruses:
		if virus.status != "returning":
			virus.status = "scared"
		virus.in_den = false
	_viruses[0].pos = Vector2i(9, 5)
	_viruses[1].pos = Vector2i(4, 5)
	_viruses[2].pos = Vector2i(14, 9)
	_viruses[3].status = "returning"
	_viruses[3].pos = Vector2i(12, 3)
	for virus in _viruses:
		virus.prev = virus.pos
	_celebrate("+%d ANTİVİRÜS!" % _points_pellet, Vector2(0.5, 0.4))
