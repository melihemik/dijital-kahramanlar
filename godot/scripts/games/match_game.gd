class_name MatchGame
extends Level
## Eşleştirme, oyun odasında: kartlar panoya uçar, iki saniye açılır, sonra kapanır.
## Aynı iki kartı bulunca çift panoda parlar ve çerçevede bir yıldız yanar.

const COLUMNS := 5
const PITCH := Vector2(1.66, 1.31)
const LEAN := 12.0
const BOARD_AT := Vector3(0, 3.55, 0)
const PASTELS := [Color("#ffa9c9"), Color("#8fcbff"), Color("#9be58c"), Color("#ffd24d"), Color("#c3a2ff"), Color("#ffb27d"), Color("#7fe3d6")]
const FLIP := 0.34

class Tile:
	var root: Node3D
	var spin: Node3D
	var model: Node3D
	var panel: MeshInstance3D
	var body: Array[MeshInstance3D] = []
	var data: Dictionary = {}
	var home := Vector3.ZERO
	var index := 0
	## 180: arkası görünür, 0: yüzü görünür.
	var angle := 180.0
	var raised := 0.0
	var tilt := 0.0
	var hover := 0.0
	var landed := false
	var open := false
	var matched := false


var _pairs := 10
var _preview := 2.0
var _points := 5
var _phase := "idle"
var _board: Node3D
var _tiles: Array[Tile] = []
var _open: Array[Tile] = []
var _found := 0
var _busy := false
var _hovered: Tile
var _stars: Array[Node3D] = []
var _prompt: Prompt
var _counter: Label
var _counter_card: Control
var _time := 0.0
var _stand := Vector3(-5.35, 0.92, 1.0)

static var _face_mesh: ArrayMesh
static var _picture_mesh: QuadMesh


func build_world() -> void:
	_pairs = clampi(int(QuestionBank.as_number(game.get("pairCount"), 10)), 1, 10)
	_preview = maxf(1.0, QuestionBank.as_number(game.get("previewSeconds"), 2.0))
	_points = int(QuestionBank.as_number(game.get("pointsPerCorrect"), 5))
	Look.apply(world, "room", {"shadow_distance": 26.0})
	Playroom.build(world)
	Playroom.furnish(world)
	Decor.put(world, "book_stack", Vector3(_stand.x, 0, _stand.z), 12, 1.45)
	Decor.put(world, "book_stack", Vector3(5.4, 0, 1.0), -14, 1.35)
	Decor.bob(Decor.put(world, "toy_ball", Vector3(5.4, 0.86, 1.0), 20, 1.05), 0.0, 0.0, 0.0)
	Decor.put(world, "toy_train", Vector3(-7.6, 0, 2.4), 52, 1.3)
	Decor.put(world, "crayons", Vector3(4.3, 0.12, 4.0), 20, 1.1)
	Fx.ambient(world, Vector3(0, 4, 2.4), Vector3(8, 3.4, 1.4), 26, 0.07, Color("#fff6d0"))
	_board = Node3D.new()
	_board.position = BOARD_AT
	_board.rotation_degrees.x = -LEAN
	world.add_child(_board)
	Decor.put(_board, "match_board", Vector3.ZERO)
	for i in 10:
		var side := -1.0 if i % 2 == 0 else 1.0
		var star := Decor.put(_board, "star", Vector3(4.565 * side, -1.96 + 0.98 * floorf(i / 2.0), 0.34), 0, 0.30)
		Assets.tint_model(star, Color("#8a76d8"))
		star.visible = i < _pairs
		_stars.append(star)
	_deal_cards()
	hero = Hero.for_group(group_key)
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.5
	hero.position = Vector3(-3.7, 0.06, 4.2)
	hero.rotation.y = 0.24
	cam.place(Vector3(0.3, 3.0, 15.0), Vector3(0.1, 2.9, 0), 34)
	cam.sway = 0.08


func _deal_cards() -> void:
	var cards := QuestionBank.create_matching_cards(group_key, _pairs)
	var rows := ceili(float(cards.size()) / COLUMNS)
	var kinds := {}
	for i in cards.size():
		var tile := Tile.new()
		tile.data = cards[i]
		tile.index = i
		if not kinds.has(tile.data.iconId):
			kinds[tile.data.iconId] = kinds.size()
		var column := i % COLUMNS
		var row := int(float(i) / COLUMNS)
		var in_row := mini(COLUMNS, cards.size() - row * COLUMNS)
		tile.home = Vector3((column - (in_row - 1) * 0.5) * PITCH.x, ((rows - 1) * 0.5 - row) * PITCH.y, 0.09)
		_build_tile(tile, PASTELS[int(kinds[tile.data.iconId]) % PASTELS.size()])
		_tiles.append(tile)


func _build_tile(tile: Tile, tint: Color) -> void:
	tile.root = Node3D.new()
	_board.add_child(tile.root)
	tile.root.visible = false
	tile.spin = Node3D.new()
	tile.root.add_child(tile.spin)
	tile.model = Decor.put(tile.spin, "card", Vector3.ZERO)
	for part in Assets.meshes_in(tile.model):
		if part.name != "Back" and part.get_parent().name != "Back":
			tile.body.append(part)
	if _face_mesh == null:
		_face_mesh = Shapes.slab(Shapes.rounded(1.36, 0.74, 0.12), 0.02, 0.008)
		_picture_mesh = QuadMesh.new()
		_picture_mesh.size = Vector2(0.72, 0.72)
	tile.panel = Shapes.instance(tile.spin, _face_mesh, Assets.glowing("satin", tint, 0.12), Vector3(0, 0.13, 0.052))
	tile.panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var picture := StandardMaterial3D.new()
	picture.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	picture.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	picture.albedo_texture = load(String(tile.data.iconPath))
	picture.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	picture.render_priority = 1
	Shapes.instance(tile.spin, _picture_mesh, picture, Vector3(0, 0.13, 0.070)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var words := String(tile.data.label)
	var label := Label3D.new()
	label.text = words
	label.font = Toy.BOLD
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = minf(0.235, 1.36 / maxf(1.0, Toy.widest_line(words, 64) / 64.0)) / 64.0
	label.modulate = Pal.INK
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.position = Vector3(0, -0.402, 0.058)
	label.render_priority = 2
	label.double_sided = false
	tile.spin.add_child(label)


# ---------------------------------------------------------------------------
# Tur
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	var lean := deg_to_rad(LEAN)
	var normal := Vector3(0, sin(lean), cos(lean))
	var up := Vector3(0, cos(lean), -sin(lean))
	var middle := BOARD_AT + up * 0.46
	cam.glide(middle + normal * 13.75, middle, seconds + 0.5, 30)
	after(0.25, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(_stand, 1.6, 0.7, Vector3(0.3, 0, 1))
		hero.create_tween().tween_property(hero, "scale", Vector3.ONE * 1.32, 0.7)
	)
	after(1.0, func() -> void:
		Sound.play_sfx("land", 1.0, -4.0)
		hero.face_direction(Vector3(0.45, 0, 1))
	)
	for tile in _tiles:
		after(0.35 + 0.07 * tile.index, _deal.bind(tile))


## Kart, kahramanın yanındaki desteden kavis çizerek yerine uçar.
func _deal(tile: Tile) -> void:
	tile.root.visible = true
	var from := Vector3(5.6, -4.2, 3.4)
	var bend := Vector3(tile.home.x * 0.5 + 2.4, tile.home.y + 1.6, 2.8)
	if tile.index % 2 == 0:
		Sound.play_sfx("deal", 0.94 + 0.012 * tile.index, -5.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var a := from.lerp(bend, t)
		var b := bend.lerp(tile.home, t)
		tile.root.position = a.lerp(b, t)
		tile.root.rotation.z = (1.0 - t) * 3.2
		tile.root.scale = Vector3.ONE * lerpf(0.7, 1.0, t)
	, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		tile.landed = true
		tile.root.rotation.z = 0.0
		tile.tilt = 0.09 if tile.index % 2 else -0.09
	)


func start_play() -> void:
	# Yönlendirme altta durur; üst sıradaki kartları kapatmaz.
	_prompt = Prompt.new()
	_prompt.top = 986.0
	play_ui.add_child(_prompt)
	var row := Toy.hbox(10)
	row.add_child(Toy.icon("g_match", 74))
	_counter = Toy.title("0/%d" % _pairs, 46, Color.WHITE, Pal.INK, 0.22)
	row.add_child(_counter)
	_counter_card = Toy.card(row, "purple", Vector2(20, -8), {"radius": 40.0, "depth": 9.0, "border": 5.0})
	play_ui.add_child(_counter_card)
	_counter_card.size = _counter_card.get_combined_minimum_size()
	_counter_card.position = Vector2(play_ui.size.x - _counter_card.size.x - 26, 158)
	Toy.pop_in(_counter_card, 0.1)
	_phase = "preview"
	_prompt.say("Kartları ezberle!", "yellow", "", 46)
	for tile in _tiles:
		var wave := 0.035 * (tile.index % COLUMNS + int(float(tile.index) / COLUMNS))
		after(wave, _flip.bind(tile, true, true))
		after(_preview + 0.25 + wave, func() -> void:
			if not tile.matched:
				_flip(tile, false, true)
		)
	Sound.play_sfx("flip")
	after(_preview + 0.25, func() -> void: Sound.play_sfx("flip", 0.85))
	after(_preview + 0.75, func() -> void:
		if state != State.PLAYING:
			return
		_phase = "play"
		_prompt.say("Aynı iki kartı bul!", "cream", "", 46)
		after(1.9, func() -> void:
			if _phase != "over":
				_prompt.say("")
		)
	)


func stop_play() -> void:
	_phase = "over"
	_set_hover(null)
	_prompt.say("")
	Toy.pop_out(_counter_card)
	for tile in _tiles:
		if not tile.open:
			after(0.03 * tile.index, _flip.bind(tile, true, true))
	cam.glide(Vector3(-3.2, 2.9, 10.4), Vector3(-2.7, 2.5, 0.6), 1.0, 34)
	hero.face_direction(Vector3(0.25, 0, 1))


## Kart kalkar, döner ve yerine oturur.
func _flip(tile: Tile, open: bool, silent: bool = false) -> void:
	if tile.open == open:
		return
	tile.open = open
	if not silent:
		Sound.play_sfx("flip", randf_range(0.96, 1.08))
	var goal := 0.0 if open else 180.0
	var from := tile.angle
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		tile.angle = lerpf(from, goal, t)
	, 0.0, 1.0, FLIP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var lift := create_tween()
	lift.tween_method(func(t: float) -> void: tile.raised = sin(t * PI) * 0.95, 0.0, 1.0, FLIP)


func _pick(tile: Tile) -> void:
	if tile == null or not playing() or _phase != "play" or _busy or tile.open or tile.matched:
		return
	_flip(tile, true)
	_open.append(tile)
	if _open.size() < 2:
		return
	_busy = true
	_set_hover(null)
	var first := _open[0]
	var second := _open[1]
	if first.data.iconId == second.data.iconId:
		after(FLIP, _celebrate.bind(first, second))
	else:
		after(FLIP + 0.05, _mismatch.bind(first, second))


func _celebrate(first: Tile, second: Tile) -> void:
	if state != State.PLAYING:
		return
	var before := Game.group_score(group_key)
	Game.add_score(_points)
	_found += 1
	_counter.text = "%d/%d" % [_found, _pairs]
	Toy.bump(_counter_card, 1.2, 0.45)
	Sound.play_sfx("match", 1.0 + 0.03 * _found)
	pop_points(Game.group_score(group_key) - before, second.root.global_position + Vector3(0, 0.3, 0.6))
	hero.play_once(&"cheer", 1.0)
	hero.mood("happy", 1.6)
	for tile: Tile in [first, second]:
		tile.matched = true
		tile.panel.material_override = Assets.glowing("satin", Color("#8ee87f"), 0.35)
		for part in tile.body:
			part.material_override = Assets.glowing("gloss", Color("#ffd23f"), 0.25)
		var at := tile.root.global_position + Vector3(0, 0, 0.6)
		Fx.stars(world, at, 12, 4.4, 0.26)
		Fx.ring(world, at, 1.5, Color("#fff0a0"), 0.5)
		var spin := create_tween()
		spin.tween_method(func(t: float) -> void:
			tile.angle = 360.0 * t
			tile.raised = sin(t * PI) * 1.5
		, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		spin.tween_callback(func() -> void: tile.angle = 0.0)
	_light_star(_found - 1, first.root.global_position.lerp(second.root.global_position, 0.5))
	_open.clear()
	if _found >= _pairs:
		_phase = "complete"
		after(0.75, _finish)
	else:
		after(0.2, func() -> void: _busy = false)


## Çiftin arasından bir yıldız çerçevedeki yuvasına uçar ve orada yanar.
func _light_star(index: int, from: Vector3) -> void:
	if index >= _stars.size():
		return
	var lamp := _stars[index]
	var flying := Decor.put(world, "star", from + Vector3(0, 0, 0.8), 0, 0.5)
	Assets.glow_model(flying, Color("#ffd93b"), 0.7)
	var start := flying.position
	var goal := lamp.global_position
	var tween := flying.create_tween()
	tween.tween_method(func(t: float) -> void:
		flying.position = start.lerp(goal, t) + Vector3(0, 0.9 * sin(t * PI), 1.2 * sin(t * PI))
		flying.rotation.y = t * TAU * 2.0
		flying.scale = Vector3.ONE * lerpf(0.55, 0.32, t)
	, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		flying.queue_free()
		Assets.glow_model(lamp, Color("#ffd93b"), 0.8)
		Fx.stars(world, goal + Vector3(0, 0, 0.3), 8, 2.6, 0.18)
		Sound.play_sfx("star", 1.0 + 0.04 * index, -3.0)
		var pop := lamp.create_tween()
		pop.tween_property(lamp, "scale", Vector3.ONE * 0.46, 0.12)
		pop.tween_property(lamp, "scale", Vector3.ONE * 0.34, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


func _mismatch(first: Tile, second: Tile) -> void:
	if state != State.PLAYING:
		return
	Sound.play_feedback(false)
	hero.mood("sad", 0.9)
	hero.play_once(&"think", 0.8)
	for tile: Tile in [first, second]:
		var shake := create_tween()
		shake.tween_method(func(t: float) -> void: tile.tilt = 0.14 * sin(t * 26.0) * (1.0 - t), 0.0, 1.0, 0.42)
	after(0.52, func() -> void:
		_flip(first, false)
		_flip(second, false, true)
		_open.clear()
	)
	after(0.68, func() -> void: _busy = false)


func _finish() -> void:
	if state != State.PLAYING:
		return
	_prompt.say("Tüm çiftler bulundu!", "green", "check", 46)
	Sound.play_sfx("tada")
	hero.play(&"dance")
	Fx.confetti(world, _board.to_global(Vector3(-2.5, 0.5, 1.6)), 70, 8.0, 0.2)
	Fx.confetti(world, _board.to_global(Vector3(2.5, 0.5, 1.6)), 70, 8.0, 0.2)
	for tile in _tiles:
		after(0.045 * (tile.index % COLUMNS + int(float(tile.index) / COLUMNS)), func() -> void:
			create_tween().tween_method(func(t: float) -> void: tile.raised = sin(t * PI) * 0.9, 0.0, 1.0, 0.45)
		)
	after(1.5, complete_turn)


# ---------------------------------------------------------------------------
# Giriş ve canlılık
# ---------------------------------------------------------------------------

func _tile_at(point: Vector2) -> Tile:
	var from := cam.project_ray_origin(point)
	var hit: Variant = Plane(_board.global_basis.z, _board.to_global(Vector3(0, 0, 0.12))).intersects_ray(from, cam.project_ray_normal(point))
	if hit == null:
		return null
	var local := _board.to_local(hit)
	for tile in _tiles:
		if absf(local.x - tile.home.x) < PITCH.x * 0.49 and absf(local.y - tile.home.y) < PITCH.y * 0.49:
			return tile
	return null


func play_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var tile := _tile_at(event.position) if _phase == "play" and not _busy else null
		_set_hover(tile if tile != null and not tile.open else null)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pick(_tile_at(event.position))


func _set_hover(tile: Tile) -> void:
	if tile == _hovered:
		return
	_hovered = tile
	if tile != null:
		Sound.play_sfx("hover")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if tile != null else Input.CURSOR_ARROW)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func ambient(delta: float) -> void:
	_time += delta
	for tile in _tiles:
		if not tile.landed:
			tile.spin.rotation_degrees.y = tile.angle
			continue
		tile.hover = move_toward(tile.hover, 1.0 if tile == _hovered else 0.0, delta * 8.0)
		if not tile.matched and tile.raised < 0.02:
			tile.tilt = lerpf(tile.tilt, 0.0, 1.0 - exp(-delta * 7.0))
		var glow := 0.02 * sin(_time * 2.4 + tile.index * 0.7) if tile.matched else 0.0
		tile.root.position = tile.home + Vector3(0, 0, tile.raised + 0.28 * tile.hover + glow)
		tile.root.rotation = Vector3(-0.10 * tile.hover, 0, tile.tilt)
		tile.root.scale = Vector3.ONE * (1.0 + 0.05 * tile.hover)
		tile.spin.rotation_degrees.y = tile.angle
	for i in _stars.size():
		_stars[i].rotation.z = 0.12 * sin(_time * 2.0 + i)


## Deneme aracı: eş ya da eş olmayan iki kart açar.
func test_answer(good: bool) -> void:
	var rest := _tiles.filter(func(t: Tile) -> bool: return not t.matched and not t.open)
	if rest.size() < 2:
		return
	var first: Tile = rest[0]
	for tile: Tile in rest.slice(1):
		if (tile.data.iconId == first.data.iconId) == good:
			_pick(first)
			_pick(tile)
			return
