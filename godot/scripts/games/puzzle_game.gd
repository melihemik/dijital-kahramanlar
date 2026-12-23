class_name PuzzleGame
extends Level
## Yapboz, dev çalışma masasında: çocuk resmini ve parça sayısını seçer, resim bir an bütün
## durur, parçalar iki yana saçılır. Tahtada resmin soluk izi vardır; parçalar gerçek kesimdir.

const PICTURES := "res://assets/images/puzzles/"
const SIDE := 6.0
const DEPTH := 0.20
const FLOOR := 0.03
const HELD := 0.85
const VIEW_TILT := 61.0
const VIEW_FAR := 16.6
const VIEW_AIM := Vector3(0, 0, -0.62)
const HERO_SPOT := Vector3(-4.7, 0, -4.6)
const SIZES := [2, 3, 4, 5]

class Piece:
	var node: Node3D
	var outline := PackedVector2Array()
	var index := 0
	var slot := Vector3.ZERO
	var home := Vector3.ZERO
	var turn := 0.0
	var size := 1.0
	var placed := false


## Parça sayısını okuma bilmeyene de gösteren küçük kare ızgara.
class GridMark extends Control:
	var count := 2

	func _draw() -> void:
		var gap := size.x * 0.07
		var side := (size.x - gap * (count - 1)) / count
		for y in count:
			for x in count:
				var at := Vector2(x, y) * (side + gap)
				draw_rect(Rect2(at + Vector2(0, 4), Vector2(side, side)), Color(0.05, 0.2, 0.25, 0.35))
				draw_rect(Rect2(at, Vector2(side, side)), Color.WHITE if (x + y) % 2 == 0 else Color("#ffe27a"))


static var _last_picture := ""

var _files: Array[String] = []
var _picture := ""
var _count := 3
var _cell := 2.0
var _phase := "idle"
var _pieces: Array[Piece] = []
var _left := 0
var _held: Piece
var _finger := -1
var _hold_offset := Vector3.ZERO
var _hold_speed := Vector3.ZERO
var _slips := 0
var _slot_glow: MeshInstance3D
var _glow_paint: StandardMaterial3D
var _prompt: Prompt
var _time := 0.0
var _tray_size := 0.8
## Parçaların ön yüzü, kenarı ve boş yuvanın çizgisi.
var _face: StandardMaterial3D
var _edge: Material
var _line: StandardMaterial3D
var _picture_tiles := {}
var _size_tiles := {}


static func pictures() -> Array[String]:
	var list: Array[String] = []
	for file in ResourceLoader.list_directory(PICTURES):
		if file.get_extension() in ["png", "jpg", "webp"]:
			list.append(file)
	list.sort()
	return list


func setup() -> void:
	follows_finger = true
	_files = pictures()
	_picture = _last_picture if _files.has(_last_picture) else _files[0]
	_count = SIZES[[0, 1, 1, 2, 2][skill - 1]]
	goal = 9.0


func build_world() -> void:
	Look.apply(world, "room", {"shadow_distance": 34.0, "sun_rot": Vector3(-56, -34, 0)})
	_build_desk()
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.6
	hero.position = Vector3(-4.3, 0, 4.4)
	hero.rotation.y = 0.35
	cam.place(Vector3(0.5, 4.6, 14.2), Vector3(0.2, 1.9, 0), 36)
	cam.sway = 0.08


func _build_desk() -> void:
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
	Decor.put(world, "mug", Vector3(3.2, 0, -5.0), 24, 1.15)
	Decor.put(world, "paint_set", Vector3(9.6, 0, -0.6), 74, 1.7)
	Decor.put(world, "crayons", Vector3(-9.8, 0.16, 0.6), 60, 1.6)
	Decor.put(world, "ruler", Vector3(-9.6, 0.02, 4.4), 74, 1.5)
	Decor.put(world, "puzzle_frame", Vector3.ZERO)
	# Parçaların bekleyeceği iki keçe altlık
	for side: float in [-1.0, 1.0]:
		var felt := Shapes.instance(world, Shapes.slab(Shapes.rounded(3.86, 6.9, 0.5), 0.05, 0.015), Assets.tinted("matte", Color("#f3a9bf") if side < 0 else Color("#86c9ee")), Vector3(5.62 * side, 0.02, 0))
		felt.rotation.x = -PI * 0.5
	Fx.ambient(world, Vector3(0, 3, 0), Vector3(8, 2, 5), 22, 0.07, Color("#fff6d0"))


# ---------------------------------------------------------------------------
# Resim ve parça sayısı seçimi (hazırlık kartında)
# ---------------------------------------------------------------------------

func rules_view(_rules: Array) -> Control:
	var column := Toy.vbox(26)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var strip := Toy.hbox(26, BoxContainer.ALIGNMENT_BEGIN)
	for file in _files:
		var tile := PictureTile.create("photo", "", "white", Vector2(282, 282))
		tile.picture.texture = _square(load(PICTURES + file))
		tile.picture.position = Vector2(17, 15)
		tile.picture.size = Vector2(248, 248)
		tile.pressed.connect(_choose_picture.bind(file))
		strip.add_child(tile)
		_picture_tiles[file] = tile
	var swipe := SwipeRow.create(strip)
	swipe.custom_minimum_size = Vector2(0, 300)
	swipe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(swipe)
	var row := Toy.hbox(26)
	for size_now: int in SIZES:
		var tile := PictureTile.create("g_puzzle", str(size_now * size_now), "teal", Vector2(196, 190), 46)
		tile.picture.visible = false
		var mark := GridMark.new()
		mark.count = size_now
		mark.size = Vector2(92, 92)
		mark.position = Vector2(52, 24)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(mark)
		tile.pressed.connect(_choose_size.bind(size_now))
		row.add_child(tile)
		_size_tiles[size_now] = tile
	column.add_child(row)
	_mark_choice()
	return column


static func _square(texture: Texture2D) -> Texture2D:
	var side := minf(texture.get_width(), texture.get_height())
	if texture.get_width() == texture.get_height():
		return texture
	var cut := AtlasTexture.new()
	cut.atlas = texture
	cut.region = Rect2((texture.get_width() - side) * 0.5, (texture.get_height() - side) * 0.5, side, side)
	return cut


func _choose_picture(file: String) -> void:
	_picture = file
	Toy.bump(_picture_tiles[file], 1.08, 0.3)
	_mark_choice()


func _choose_size(count: int) -> void:
	_count = count
	Toy.bump(_size_tiles[count], 1.1, 0.3)
	_mark_choice()


func _mark_choice() -> void:
	for file: String in _picture_tiles:
		(_picture_tiles[file] as PictureTile).chosen = file == _picture
	for count: int in _size_tiles:
		(_size_tiles[count] as PictureTile).chosen = count == _count


# ---------------------------------------------------------------------------
# Parçalar
# ---------------------------------------------------------------------------

func _build_pieces() -> void:
	_last_picture = _picture
	_cell = SIDE / _count
	var texture: Texture2D = load(PICTURES + _picture)
	_face = Jigsaw.picture_material(texture)
	_edge = Assets.tinted("matte", Color("#f0d6ae"))
	_line = _line_paint()
	var shapes := Jigsaw.outlines(_count, _count, _cell, randi())
	_add_ghost(texture)
	for y in _count:
		for x in _count:
			var piece := Piece.new()
			piece.index = y * _count + x
			piece.outline = shapes[piece.index]
			piece.slot = Vector3((x + 0.5) * _cell - SIDE * 0.5, FLOOR + DEPTH * 0.5, (y + 0.5) * _cell - SIDE * 0.5)
			piece.node = Node3D.new()
			world.add_child(piece.node)
			piece.node.visible = false
			_pieces.append(piece)
	_left = _pieces.size()
	goal = float(_left)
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


## Parçayı keser. Hepsi birden kesilirse oyun takılır; her parça uçmaya başlarken kesilir.
func _cut(piece: Piece) -> void:
	@warning_ignore("integer_division")
	var row := piece.index / _count
	var body := Jigsaw.piece(piece.outline, piece.index % _count, row, _count, _count, _cell, DEPTH, _face, _edge)
	body.rotation.x = -PI * 0.5
	piece.node.add_child(body)


func _line_paint() -> StandardMaterial3D:
	var paint := Decor.solid(Color("#3f9fb8"), 0.9)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


func _ghost_paint(texture: Texture2D) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var size_now := texture.get_size()
	var side := minf(size_now.x, size_now.y)
	paint.albedo_texture = texture
	paint.uv1_scale = Vector3(side / size_now.x, side / size_now.y, 1)
	paint.uv1_offset = Vector3((size_now.x - side) * 0.5 / size_now.x, (size_now.y - side) * 0.5 / size_now.y, 0)
	paint.albedo_color = Color(1, 1, 1, 0)
	return paint


func later_paints() -> Array[Material]:
	var texture: Texture2D = load(PICTURES + _picture)
	return [Jigsaw.picture_material(texture), _line_paint(), _ghost_paint(texture)]


## Tahtada resmin soluk izi: küçükler parçanın yerini renkten bulur.
func _add_ghost(texture: Texture2D) -> void:
	var paint := _ghost_paint(texture)
	var ghost := Decor.plane(world, Vector2(SIDE, SIDE), Vector3(0, FLOOR + 0.002, 0), paint)
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.create_tween().tween_property(paint, "albedo_color:a", 0.34 if _count <= 3 else 0.24, 1.2)


## Boş yuvanın ince çizgisi. Parça yerine oturunca altında çizilir, parça kalkınca ortaya çıkar.
func _add_guide(piece: Piece) -> void:
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _line)
	var count := piece.outline.size()
	for i in count:
		var a := piece.outline[i]
		var b := piece.outline[(i + 1) % count]
		var n := (b - a).orthogonal().normalized() * 0.02
		for p: Vector2 in [a - n, b - n, b + n, a - n, b + n, a + n]:
			lines.surface_add_vertex(Vector3(p.x, 0, -p.y))
	lines.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = lines
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	node.position = Vector3(piece.slot.x, FLOOR + 0.006, piece.slot.z)


## Parçaların iki yandaki yerleri: karışık sırada, hafif dönük.
func _plan_trays() -> void:
	var order := range(_pieces.size())
	order.shuffle()
	var per_side := ceili(_pieces.size() * 0.5)
	var columns := 1 if per_side <= 2 else (2 if per_side <= 8 else 3)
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
			((line + 0.5) / lines - 0.5) * room.y + (0.0 if columns == 1 else (0.16 if column % 2 else -0.16)))
		piece.turn = deg_to_rad(randf_range(-9, 9))


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	_build_pieces()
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
	_cut(piece)
	piece.node.visible = true
	var from := piece.slot * Vector3(2.2, 0, 1.4) + Vector3(randf_range(-2, 2), 7.0, 3.0)
	var spin := randf_range(-2.5, 2.5)
	var tween := piece.node.create_tween()
	tween.tween_method(func(u: float) -> void:
		var t := 1.0 - pow(1.0 - u, 3.0)
		piece.node.position = from.lerp(piece.slot, t)
		piece.node.rotation = Vector3((1.0 - t) * 1.6, (1.0 - t) * spin, 0)
		piece.node.scale = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.45, u))
	, 0.0, 1.0, 0.55)
	tween.tween_callback(_add_guide.bind(piece))
	if piece.index % 2 == 0:
		Sound.play_sfx("pick", 0.9 + 0.02 * piece.index, -8.0)


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_prompt.say("Resme iyi bak!", "yellow", "eye")
	_phase = "preview"
	hero.play_once(&"think", 2.0)
	after(2.0, _scatter)


func _scatter() -> void:
	if not playing():
		return
	_phase = "scatter"
	_prompt.say("Parçaları yerine koy!", "cream", "g_puzzle")
	after(2.6, func() -> void: _prompt.say(""))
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
		, 0.0, 1.0, 0.76).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	after(0.92, func() -> void:
		_phase = "play"
		Sound.play_sfx("drop")
	)


func stop_play() -> void:
	_phase = "over"
	_held = null
	_prompt.say("")
	frame_hero(0.0, 0.42, 1.1, 6.4)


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
		if (Geometry2D.is_point_in_polygon(flat, piece.outline) or far < _cell * 0.72) and far < best_far:
			best = piece
			best_far = far
	return best


func press(id: int, at: Vector2) -> void:
	if _phase != "play" or _held != null:
		return
	var piece := _piece_at(at)
	if piece == null:
		return
	_held = piece
	_finger = id
	Sound.play_sfx("pick")
	Sound.buzz(15)
	var hit: Variant = cam.on_ground(at, HELD)
	_hold_offset = Vector3.ZERO
	if hit != null:
		# Parça parmağın biraz üstünde durur, altında kalıp gizlenmez.
		_hold_offset = (piece.node.position - (hit as Vector3)) * Vector3(1, 0, 1) * 0.5 + Vector3(0, 0, -0.35)
	_carry(at)


func drag(id: int, at: Vector2) -> void:
	if _held != null and id == _finger:
		_carry(at)


func release(id: int, _at: Vector2) -> void:
	if _held != null and id == _finger:
		_drop()


func _carry(at: Vector2) -> void:
	var hit: Variant = cam.on_ground(at, HELD)
	if hit == null:
		return
	var spot := (hit as Vector3) + _hold_offset
	_held.home = Vector3(clampf(spot.x, -8.4, 8.4), HELD, clampf(spot.z, -3.9, 4.0))


func _slot_at(at: Vector3) -> int:
	if absf(at.x) > SIDE * 0.5 or absf(at.z) > SIDE * 0.5:
		return -1
	return clampi(int((at.z + SIDE * 0.5) / _cell), 0, _count - 1) * _count + clampi(int((at.x + SIDE * 0.5) / _cell), 0, _count - 1)


func _drop() -> void:
	var piece := _held
	_held = null
	_finger = -1
	var at := piece.home
	if Vector2(at.x - piece.slot.x, at.z - piece.slot.z).length() < _cell * 0.55 or _slot_at(at) == piece.index:
		_fit(piece)
		return
	if absf(at.x) < SIDE * 0.5 + _cell * 0.3 and absf(at.z) < SIDE * 0.5 + 0.5:
		# Yanlış yuva: parça yandaki altlığa geri sıçrar.
		_slips += 1
		mistakes += 1
		streak = 0
		Sound.play_sfx("boing", 0.9, -5.0)
		piece.home = Vector3((-1.0 if at.x < 0.0 else 1.0) * randf_range(4.9, 6.3), 0, clampf(at.z + randf_range(-0.6, 0.6), -2.6, 2.6))
	else:
		Sound.play_sfx("drop", 1.2, -8.0)
	piece.home.y = 0.06 + DEPTH * 0.5 * _tray_size + 0.012 * (_pieces.size() - _left + piece.index % 5)


func _fit(piece: Piece) -> void:
	_settle(piece, 0.16)
	_left -= 1
	hero.play_once(&"cheer", 0.9)
	hero.mood("happy", 1.4)
	Sound.buzz(25)
	after(0.16, func() -> void:
		Sound.play_sfx("snap", 1.0 + 0.4 * (1.0 - float(_left) / _pieces.size()))
		Fx.stars(world, piece.slot + Vector3(0, 0.3, 0), 14, 4.2, 0.22)
		Fx.ring(world, piece.slot + Vector3(0, 0.25, 0), _cell * 0.95, Color("#fff3b0"), 0.5, true)
	)
	var worth := clampf(1.0 - 0.25 * maxi(0, _slips - 1), 0.4, 1.0)
	_slips = 0
	if _left <= 0:
		_phase = "complete"
		after(0.35, _celebrate)
		points = minf(points, goal - worth - 0.01)
		hud.fly_star(cam.to_screen(piece.slot), 1)
	else:
		gain(worth, piece.slot + Vector3(0, 0.4, 0))
		if streak > 0 and streak % 4 == 0:
			Voice.praise()


## Bitince resim dalga dalga kabarır.
func _celebrate() -> void:
	Voice.say("puzzle_done")
	hero.play(&"dance")
	Fx.confetti(world, Vector3(0, 0.6, 0), 130, 9.0, 0.22)
	Sound.play_sfx("sparkle")
	for piece in _pieces:
		var row := int(float(piece.index) / _count)
		after(0.07 * (piece.index % _count + row), func() -> void:
			var tween := piece.node.create_tween()
			tween.tween_property(piece.node, "position:y", piece.slot.y + 0.45, 0.16).set_ease(Tween.EASE_OUT)
			tween.tween_property(piece.node, "position:y", piece.slot.y, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		)
	gain(1.0)
	finish(2.2)


# ---------------------------------------------------------------------------
# Hareket
# ---------------------------------------------------------------------------

## El, sıradaki parçayı yuvasına sürükler gibi gider.
func hint_spot() -> Variant:
	if _phase != "play" or _held != null:
		return null
	for piece in _pieces:
		if not piece.placed:
			var t := smoothstep(0.15, 0.85, fmod(_time * 0.55, 1.0))
			return cam.to_screen(piece.home.lerp(piece.slot, t) + Vector3(0, 0.3, 0))
	return null


func ambient(delta: float) -> void:
	_time += delta
	if _glow_paint == null:
		return
	if _phase == "play" or _phase == "complete" or _phase == "over":
		for piece in _pieces:
			if not piece.placed:
				_move_piece(piece, delta)
	var glow := 0.0
	if _held != null:
		var slot := _slot_at(_held.home)
		if slot >= 0 and not _pieces[slot].placed:
			glow = 0.38 + 0.10 * sin(_time * 8.0)
			_slot_glow.position = Vector3(_pieces[slot].slot.x, FLOOR + 0.012, _pieces[slot].slot.z)
	_glow_paint.albedo_color.a = lerpf(_glow_paint.albedo_color.a, glow, 1.0 - exp(-delta * 14.0))
	_slot_glow.visible = _glow_paint.albedo_color.a > 0.01


func _move_piece(piece: Piece, delta: float) -> void:
	var held := piece == _held
	var before := piece.node.position
	piece.node.position = before.lerp(piece.home, 1.0 - exp(-delta * (22.0 if held else 11.0)))
	piece.size = lerpf(piece.size, 1.04 if held else _tray_size, 1.0 - exp(-delta * 13.0))
	piece.node.scale = Vector3.ONE * piece.size
	var lean := Vector3.ZERO
	if held:
		# Tutulan parça gidiş yönüne göre yatar.
		var speed := (piece.node.position - before) / maxf(delta, 0.001)
		_hold_speed = _hold_speed.lerp(speed, 1.0 - exp(-delta * 9.0))
		lean = Vector3(clampf(_hold_speed.z * 0.022, -0.3, 0.3), 0, clampf(-_hold_speed.x * 0.022, -0.3, 0.3))
	var turn := 0.0 if held else piece.turn
	piece.node.rotation = Vector3(lerpf(piece.node.rotation.x, lean.x, 0.25), lerp_angle(piece.node.rotation.y, turn, 1.0 - exp(-delta * 12.0)), lerpf(piece.node.rotation.z, lean.z, 0.25))
