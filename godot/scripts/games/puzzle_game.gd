class_name PuzzleGame
extends Level
## Yapboz, dev çalışma masasında: resim üç saniye bütün durur, parçalar iki yana saçılır,
## her parça tutulup kendi yuvasına oturtulur. Parçalar gerçek yapboz kesimidir.

const SIDE := 6.0
const DEPTH := 0.20
const FLOOR := 0.03
const HELD := 0.85
const VIEW_TILT := 61.0
const VIEW_FAR := 16.6
const VIEW_AIM := Vector3(0, 0, -0.62)
const HERO_SPOT := Vector3(-2.7, 0, -4.75)

class Piece:
	var node: Node3D
	var body: MeshInstance3D
	var outline := PackedVector2Array()
	var index := 0
	var slot := Vector3.ZERO
	var home := Vector3.ZERO
	var turn := 0.0
	var size := 1.0
	var placed := false
	var hover := 0.0


var _cols := 3
var _rows := 3
var _cell := 2.0
var _points := 10
var _preview := 3.0
var _scatter := 0.76
var _phase := "idle"
var _pieces: Array[Piece] = []
var _left := 0
var _held: Piece
var _hold_offset := Vector3.ZERO
var _hold_speed := Vector3.ZERO
var _hovered: Piece
var _slot_glow: MeshInstance3D
var _glow_paint: StandardMaterial3D
var _prompt: Prompt
var _count_card: Control
var _count_label: Label
var _time := 0.0
var _idle := 0.0
var _tray_size := 0.8


func build_world() -> void:
	_cols = clampi(int(QuestionBank.as_number(game.get("cols"), 3)), 2, 8)
	_rows = clampi(int(QuestionBank.as_number(game.get("rows"), 3)), 2, 8)
	_points = int(QuestionBank.as_number(game.get("pointsPerCorrect"), 10))
	_preview = maxf(1.0, QuestionBank.as_number(game.get("previewSeconds"), 3))
	_scatter = maxf(0.2, QuestionBank.as_number(game.get("scatterMs"), 760.0) / 1000.0)
	_cell = SIDE / _cols
	Look.apply(world, "room", {"shadow_distance": 34.0, "sun_rot": Vector3(-56, -34, 0)})
	_build_desk()
	_build_pieces()
	hero = Hero.for_group(group_key)
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.6
	hero.position = Vector3(-4.0, 0, 4.4)
	hero.rotation.y = 0.35
	cam.place(Vector3(0.5, 4.6, 14.2), Vector3(0.2, 1.9, 0), 36)
	cam.sway = 0.08


static func dress_desk(world: Node3D) -> void:
	Decor.plane(world, Vector2(64, 30), Vector3(0, 0, 3.0), Decor.shader("stage_floor", {
		"color_a": Color("#f4c184"), "color_b": Color("#ecb271"), "gap": Color("#c98a4e"), "plank": Vector2(2.6, 13.0), "gloss": 0.38,
	}))
	var rim := BoxMesh.new()
	rim.size = Vector3(64, 0.5, 0.5)
	Shapes.instance(world, rim, Decor.solid(Color("#d98f4c"), 0.4), Vector3(0, -0.13, -12.1))
	var wall := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(90, 40)
	wall.mesh = sheet
	wall.material_override = Decor.shader("wallpaper", {"dado": -30.0, "stripe_width": 2.6})
	wall.position = Vector3(0, 8, -17.0)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wall)
	Decor.put(world, "room_window", Vector3(-9.5, 6.6, -16.9), 0, 3.0)
	Decor.put(world, "wall_shelf", Vector3(10.6, 6.0, -16.9), 0, 2.7)
	Decor.put(world, "desk_lamp", Vector3(6.6, 0, -6.8), -30, 2.5)
	Decor.put(world, "plant_pot", Vector3(-8.6, 0, -7.6), 0, 2.1)
	Decor.put(world, "book_stack", Vector3(-12.0, 0, -4.6), 16, 2.6)
	Decor.put(world, "toy_rocket", Vector3(11.6, 0, -5.4), -10, 2.0)


func _build_desk() -> void:
	dress_desk(world)
	Decor.put(world, "mug", Vector3(3.2, 0, -5.0), 24, 1.15)
	Decor.put(world, "paint_set", Vector3(9.6, 0, -0.6), 74, 1.7)
	Decor.put(world, "crayons", Vector3(-9.8, 0.16, 0.6), 60, 1.6)
	Decor.put(world, "ruler", Vector3(-9.6, 0.02, 4.4), 74, 1.5)
	Decor.put(world, "puzzle_frame", Vector3.ZERO)
	# Parçaların bekleyeceği iki keçe altlık
	for side: float in [-1.0, 1.0]:
		var felt := Shapes.instance(world, Shapes.slab(Shapes.rounded(3.86, 6.9, 0.5), 0.05, 0.015), Assets.tinted("matte", Color("#ffe9c4") if side < 0 else Color("#cdeeff")), Vector3(5.62 * side, 0.02, 0))
		felt.rotation.x = -PI * 0.5
	Fx.ambient(world, Vector3(0, 3, 0), Vector3(8, 2, 5), 22, 0.07, Color("#fff6d0"))


func _build_pieces() -> void:
	var texture := Jigsaw.load_picture(group_key)
	var face := Jigsaw.picture_material(texture)
	var edge := Assets.tinted("matte", Color("#f0d6ae"))
	var shapes := Jigsaw.outlines(_cols, _rows, _cell, randi())
	var guide := Decor.solid(Color("#5fc0d6"), 0.9)
	guide.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for y in _rows:
		for x in _cols:
			var piece := Piece.new()
			piece.index = y * _cols + x
			piece.outline = shapes[piece.index]
			piece.slot = Vector3((x + 0.5) * _cell - SIDE * 0.5, FLOOR + DEPTH * 0.5, (y + 0.5) * _cell - SIDE * 0.5)
			piece.node = Node3D.new()
			world.add_child(piece.node)
			piece.body = Jigsaw.piece(piece.outline, x, y, _cols, _rows, _cell, DEPTH, face, edge)
			piece.body.rotation.x = -PI * 0.5
			piece.node.add_child(piece.body)
			piece.node.visible = false
			_pieces.append(piece)
			_add_guide(piece, guide)
	_left = _pieces.size()
	_glow_paint = StandardMaterial3D.new()
	_glow_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_paint.albedo_color = Color(1, 1, 1, 0.0)
	_slot_glow = MeshInstance3D.new()
	_slot_glow.material_override = _glow_paint
	_slot_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := PlaneMesh.new()
	quad.size = Vector2(_cell, _cell) * 0.96
	_slot_glow.mesh = quad
	world.add_child(_slot_glow)
	_plan_trays()


## Boş yuvanın ince çizgisi.
func _add_guide(piece: Piece, paint: Material) -> void:
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, paint)
	var count := piece.outline.size()
	for i in count:
		var a := piece.outline[i]
		var b := piece.outline[(i + 1) % count]
		var n := (b - a).orthogonal().normalized() * 0.018
		for p: Vector2 in [a - n, b - n, b + n, a - n, b + n, a + n]:
			lines.surface_add_vertex(Vector3(p.x, 0, -p.y))
	lines.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = lines
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	node.position = Vector3(piece.slot.x, FLOOR + 0.004, piece.slot.z)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED


## Parçaların iki yandaki yerleri: karışık sırada, hafif dönük.
func _plan_trays() -> void:
	var order := range(_pieces.size())
	order.shuffle()
	var per_side := ceili(_pieces.size() * 0.5)
	var columns := 2 if _cols <= 4 else 3
	var lines := ceili(float(per_side) / columns)
	var room := Vector2(3.7, 6.7)
	_tray_size = clampf(minf(room.x / columns, room.y / lines) / (_cell * 1.34), 0.5, 0.95)
	for i in order.size():
		var piece: Piece = _pieces[order[i]]
		var side := -1.0 if i < per_side else 1.0
		var k := i % per_side
		var column := k % columns
		var line := int(float(k) / columns)
		piece.home = Vector3(
			side * 5.62 + ((column + 0.5) / columns - 0.5) * room.x + randf_range(-0.05, 0.05),
			0.06 + DEPTH * 0.5 * _tray_size,
			((line + 0.5) / lines - 0.5) * room.y + (0.16 if column % 2 else -0.16))
		piece.turn = deg_to_rad(randf_range(-9, 9))


# ---------------------------------------------------------------------------
# Tur
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	var tilt := deg_to_rad(VIEW_TILT)
	cam.glide(VIEW_AIM + Vector3(0, sin(tilt), cos(tilt)) * VIEW_FAR, VIEW_AIM, seconds + 0.5, 30)
	after(0.3, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(HERO_SPOT, 3.0, 0.8, Vector3(0.3, 0, 1))
		hero.create_tween().tween_property(hero, "scale", Vector3.ONE * 1.15, 0.8)
	)
	# Parçalar havadan süzülüp resmi kurar.
	for piece in _pieces:
		after(0.35 + 1.35 * piece.index / _pieces.size(), _fly_in.bind(piece))


func _fly_in(piece: Piece) -> void:
	piece.node.visible = true
	var from := piece.slot * Vector3(2.2, 0, 1.4) + Vector3(randf_range(-2, 2), 7.0, 3.0)
	var spin := randf_range(-2.5, 2.5)
	var tween := piece.node.create_tween()
	tween.tween_method(func(t: float) -> void:
		piece.node.position = from.lerp(piece.slot, t)
		piece.node.rotation = Vector3((1.0 - t) * 1.6, (1.0 - t) * spin, 0)
	, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if piece.index % 2 == 0:
		Sound.play_sfx("pick", 0.9 + 0.02 * piece.index, -8.0)


func start_play() -> void:
	_prompt = Prompt.new()
	_prompt.top = 986.0
	play_ui.add_child(_prompt)
	_phase = "preview"
	hero.play_once(&"think", _preview)
	for i in ceili(_preview):
		after(float(i), func() -> void:
			if _phase == "preview":
				_prompt.say("Resme iyi bak! %d" % (ceili(_preview) - i), "yellow", "", 46)
				Sound.play_sfx("tick")
		)
	after(_preview, _scatter_pieces)


func _scatter_pieces() -> void:
	if state != State.PLAYING:
		return
	_phase = "scatter"
	_prompt.say("")
	Sound.play_sfx("whoosh")
	hero.mood("wow", 1.4)
	for piece in _pieces:
		var from := piece.slot
		var swirl := randf_range(-1.0, 1.0) * PI
		var tween := piece.node.create_tween()
		tween.tween_interval(randf() * 0.12)
		tween.tween_method(func(t: float) -> void:
			piece.node.position = from.lerp(piece.home, t) + Vector3(0, 7.0 * t * (1.0 - t), 0)
			piece.node.rotation.y = lerpf(0.0, piece.turn, t) + swirl * sin(t * PI) * 0.6
			piece.size = lerpf(1.0, _tray_size, t)
			piece.node.scale = Vector3.ONE * piece.size
		, 0.0, 1.0, _scatter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	after(_scatter + 0.14, func() -> void:
		if state != State.PLAYING:
			return
		_phase = "play"
		Sound.play_sfx("drop")
		_show_count()
	)


func _show_count() -> void:
	var row := Toy.hbox(12)
	row.add_child(Toy.icon("g_puzzle", 70))
	_count_label = Toy.title("%d parça kaldı" % _left, 42, Color.WHITE, Pal.INK, 0.22)
	row.add_child(_count_label)
	_count_card = Toy.card(row, "teal", Vector2(26, -8), {"radius": 40.0, "depth": 9.0, "border": 5.0})
	play_ui.add_child(_count_card)
	_count_card.size = _count_card.get_combined_minimum_size()
	_count_card.position = Vector2((play_ui.size.x - _count_card.size.x) * 0.5, play_ui.size.y - _count_card.size.y - 10)
	Toy.pop_in(_count_card, 0.05)


func stop_play() -> void:
	_phase = "over"
	_release_hold()
	_prompt.say("")
	_set_hover(null)
	if _count_card != null:
		Toy.pop_out(_count_card)
	if _left > 0:
		for piece in _pieces:
			if not piece.placed:
				_settle(piece, 0.5)
	cam.glide(Vector3(-0.6, 5.6, 9.6), Vector3(-0.8, 0.9, -1.6), 1.1, 34)
	hero.face_direction(Vector3(0.15, 0, 1))


## Parçayı yerine uçurup oturtur.
func _settle(piece: Piece, seconds: float) -> void:
	piece.placed = true
	var from := piece.node.position
	var turn := wrapf(piece.node.rotation.y, -PI, PI)
	var small := piece.node.scale.x
	var tween := piece.node.create_tween()
	tween.tween_method(func(t: float) -> void:
		piece.node.position = from.lerp(piece.slot, t) + Vector3(0, 1.2 * sin(t * PI) * minf(1.0, seconds * 2.0), 0)
		piece.node.rotation = Vector3(0, turn * (1.0 - t), 0)
		piece.node.scale = Vector3.ONE * lerpf(small, 1.0, t)
	, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ---------------------------------------------------------------------------
# Tutma ve bırakma
# ---------------------------------------------------------------------------

func _piece_at(point: Vector2) -> Piece:
	var hit: Variant = cam.on_ground(point, 0.16)
	if hit == null:
		return null
	var best: Piece = null
	var best_far := INF
	for piece in _pieces:
		if piece.placed:
			continue
		var local := piece.node.to_local(hit)
		var flat := Vector2(local.x, -local.z)
		var far := flat.length()
		if (Geometry2D.is_point_in_polygon(flat, piece.outline) or far < _cell * 0.5) and far < best_far:
			best = piece
			best_far = far
	return best


func play_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _held != null:
			_drag_to(event.position)
		else:
			_set_hover(_piece_at(event.position) if _phase == "play" else null)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _held == null and _phase == "play" and playing():
			var piece := _piece_at(event.position)
			if piece != null:
				_grab(piece, event.position)
		elif not event.pressed and _held != null:
			_drop(event.position)


func _grab(piece: Piece, point: Vector2) -> void:
	_held = piece
	_set_hover(null)
	Sound.play_sfx("pick")
	var hit: Variant = cam.on_ground(point, HELD)
	_hold_offset = Vector3.ZERO
	if hit != null:
		_hold_offset = (piece.node.position - (hit as Vector3)) * Vector3(1, 0, 1) * 0.5
	_drag_to(point)
	Input.set_default_cursor_shape(Input.CURSOR_DRAG)


func _drag_to(point: Vector2) -> void:
	var hit: Variant = cam.on_ground(point, HELD)
	if hit == null:
		return
	var goal := (hit as Vector3) + _hold_offset
	_held.home = Vector3(clampf(goal.x, -8.0, 8.0), HELD, clampf(goal.z, -3.9, 4.0))


func _slot_at(at: Vector3) -> int:
	if absf(at.x) > SIDE * 0.5 or absf(at.z) > SIDE * 0.5:
		return -1
	return clampi(int((at.z + SIDE * 0.5) / _cell), 0, _rows - 1) * _cols + clampi(int((at.x + SIDE * 0.5) / _cell), 0, _cols - 1)


func _drop(point: Vector2) -> void:
	var piece := _held
	_held = null
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	var under: Variant = cam.on_ground(point, FLOOR + DEPTH)
	var near := Vector2(piece.node.position.x - piece.slot.x, piece.node.position.z - piece.slot.z).length() < _cell * 0.45
	var on_slot := under != null and _slot_at(under) == piece.index
	if playing() and (near or on_slot):
		_fit(piece)
		return
	var over_board := absf(piece.node.position.x) < SIDE * 0.5 + _cell * 0.4 and absf(piece.node.position.z) < SIDE * 0.5 + 0.5
	if over_board:
		# Yanlış yuva: parça yandaki altlığa geri sıçrar.
		Sound.play_sfx("boing", 0.9, -5.0)
		piece.home = Vector3((-1.0 if piece.node.position.x < 0.0 else 1.0) * randf_range(4.9, 6.3), 0, clampf(piece.node.position.z + randf_range(-0.6, 0.6), -2.6, 2.6))
	else:
		Sound.play_sfx("drop", 1.2, -8.0)
		piece.home = piece.node.position
	piece.home.y = 0.06 + DEPTH * 0.5 * _tray_size + 0.012 * (_pieces.size() - _left + piece.index % 5)


func _release_hold() -> void:
	if _held != null:
		_held.home.y = 0.1
		_held = null
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _fit(piece: Piece) -> void:
	_settle(piece, 0.16)
	_left -= 1
	_count_label.text = "%d parça kaldı" % _left
	Toy.bump(_count_card, 1.14, 0.35)
	var before := Game.group_score(group_key)
	Game.add_score(_points)
	pop_points(Game.group_score(group_key) - before, piece.slot + Vector3(0, 0.6, 0))
	hero.play_once(&"cheer", 0.9)
	hero.mood("happy", 1.4)
	after(0.16, func() -> void:
		Sound.play_sfx("snap")
		Fx.stars(world, piece.slot + Vector3(0, 0.3, 0), 14, 4.2, 0.22)
		Fx.ring(world, piece.slot + Vector3(0, 0.25, 0), _cell * 0.95, Color("#fff3b0"), 0.5, true)
	)
	if _left <= 0:
		_phase = "complete"
		Toy.pop_out(_count_card)
		after(0.35, _celebrate)


## Bitince resim dalga dalga kabarır.
func _celebrate() -> void:
	if state != State.PLAYING:
		return
	_prompt.say("Resim tamamlandı!", "green", "check", 46)
	Sound.play_sfx("tada")
	hero.play(&"dance")
	Fx.confetti(world, Vector3(0, 0.6, 0), 130, 9.0, 0.22)
	for piece in _pieces:
		after(0.05 * (piece.index % _cols + int(float(piece.index) / _cols)), func() -> void:
			var tween := piece.node.create_tween()
			tween.tween_property(piece.node, "position:y", piece.slot.y + 0.45, 0.16).set_ease(Tween.EASE_OUT)
			tween.tween_property(piece.node, "position:y", piece.slot.y, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		)
	after(1.5, complete_turn)


func _set_hover(piece: Piece) -> void:
	if piece == _hovered:
		return
	_hovered = piece
	if piece != null:
		Sound.play_sfx("hover")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if piece != null else Input.CURSOR_ARROW)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# ---------------------------------------------------------------------------
# Hareket
# ---------------------------------------------------------------------------

func ambient(delta: float) -> void:
	_time += delta
	var glow := 0.0
	if _phase == "play" or _phase == "over":
		for piece in _pieces:
			if not piece.placed:
				_move_piece(piece, delta)
	if _held != null:
		var slot := _slot_at(_held.node.position)
		if slot >= 0 and not _pieces[slot].placed:
			glow = 0.30 + 0.08 * sin(_time * 8.0)
			_slot_glow.position = Vector3(_pieces[slot].slot.x, FLOOR + 0.012, _pieces[slot].slot.z)
	_glow_paint.albedo_color.a = lerpf(_glow_paint.albedo_color.a, glow, 1.0 - exp(-delta * 14.0))
	_slot_glow.visible = _glow_paint.albedo_color.a > 0.01


func _move_piece(piece: Piece, delta: float) -> void:
	var held := piece == _held
	var before := piece.node.position
	piece.hover = move_toward(piece.hover, 1.0 if piece == _hovered else 0.0, delta * 7.0)
	var goal := piece.home + Vector3(0, 0.22 * piece.hover, 0)
	piece.node.position = before.lerp(goal, 1.0 - exp(-delta * (22.0 if held else 11.0)))
	piece.size = lerpf(piece.size, 1.04 if held else _tray_size * (1.0 + 0.07 * piece.hover), 1.0 - exp(-delta * 13.0))
	piece.node.scale = Vector3.ONE * piece.size
	var lean := Vector3.ZERO
	if held:
		# Tutulan parça gidiş yönüne göre yatar.
		var speed := (piece.node.position - before) / maxf(delta, 0.001)
		_hold_speed = _hold_speed.lerp(speed, 1.0 - exp(-delta * 9.0))
		lean = Vector3(clampf(_hold_speed.z * 0.022, -0.3, 0.3), 0, clampf(-_hold_speed.x * 0.022, -0.3, 0.3))
	var turn := 0.0 if held else piece.turn
	piece.node.rotation = Vector3(lerpf(piece.node.rotation.x, lean.x, 0.25), lerp_angle(piece.node.rotation.y, turn, 1.0 - exp(-delta * 12.0)), lerpf(piece.node.rotation.z, lean.z, 0.25))


## Deneme aracı: sıradaki parçayı yerine oturtur (ya da yanlış yere bırakır).
func test_answer(good: bool) -> void:
	for piece in _pieces:
		if piece.placed:
			continue
		if good:
			_fit(piece)
		else:
			piece.node.position = Vector3(0, HELD, 0) if piece.slot.length() > 1.0 else Vector3(2, HELD, 2)
			_held = piece
			_drop(Vector2(-100, -100))
		return
