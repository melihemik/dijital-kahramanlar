class_name MatchGame
extends Level
## Hafıza Kartları: önce 12 kart, sonra daha büyük bir pano (en çok 24 kart). Bulunan her çiftte kartın adı ve
## kısa öğüdü okunur ("Şifre! Kimseye söyleme.").

const LEAN := 12.0
const BOARD_AT := Vector3(0, 3.55, 0)
const ROOM := Vector2(8.35, 5.28)
const PASTELS := [Color("#ffa9c9"), Color("#8fcbff"), Color("#9be58c"), Color("#ffd24d"), Color("#c3a2ff"), Color("#ffb27d"), Color("#7fe3d6")]
const FLIP := 0.34
## Zorluğa göre iki panonun çift sayısı ve çift sayısına göre sütunlar.
const PLAN := [[6, 8], [8, 10], [10, 10], [10, 12], [12, 12]]
const COLUMNS := {6: 4, 8: 4, 10: 5, 12: 6}

class Tile:
	var root: Node3D
	var spin: Node3D
	var panel: MeshInstance3D
	var body: Array[MeshInstance3D] = []
	var id := ""
	var home := Vector3.ZERO
	var index := 0
	## 180: arkası görünür, 0: yüzü görünür.
	var angle := 180.0
	var raised := 0.0
	var tilt := 0.0
	var landed := false
	var open := false
	var matched := false


static var _seen: Array = []

var _board_no := 0
var _pairs := 3
var _size := 1.0
var _phase := "idle"
var _board: Node3D
var _tiles: Array[Tile] = []
var _open: Array[Tile] = []
var _found := 0
var _total := 0
var _misses := 0
var _busy := false
var _stars: Array[Node3D] = []
var _prompt: Prompt
var _time := 0.0
var _stand := Vector3(-5.35, 0.92, 1.0)

static var _face_mesh: ArrayMesh
static var _picture_mesh: QuadMesh


func setup() -> void:
	var plan: Array = PLAN[skill - 1]
	goal = float(plan[0] + plan[1])
	patience = 9.0
	finale = 2.6


func build_world() -> void:
	Look.apply(world, "room", {"shadow_distance": 26.0})
	Playroom.build(world)
	Playroom.furnish(world)
	Decor.put(world, "book_stack", Vector3(_stand.x, 0, _stand.z), 12, 1.45)
	Decor.put(world, "book_stack", Vector3(5.4, 0, 1.0), -14, 1.35)
	Decor.put(world, "toy_ball", Vector3(5.4, 0.86, 1.0), 20, 1.05)
	Decor.put(world, "toy_train", Vector3(-7.6, 0, 2.4), 52, 1.3)
	Decor.put(world, "crayons", Vector3(4.3, 0.12, 4.0), 20, 1.1)
	Fx.ambient(world, Vector3(0, 4, 2.4), Vector3(8, 3.4, 1.4), 26, 0.07, Color("#fff6d0"))
	_board = Node3D.new()
	_board.position = BOARD_AT
	_board.rotation_degrees.x = -LEAN
	world.add_child(_board)
	Decor.put(_board, "match_board", Vector3.ZERO)
	for i in 12:
		var side := -1.0 if i % 2 == 0 else 1.0
		var star := Decor.put(_board, "star", Vector3(4.565 * side, -1.96 + 0.784 * floorf(i / 2.0), 0.34), 0, 0.30)
		Assets.tint_model(star, Color("#8a76d8"))
		_stars.append(star)
	_lay_out()
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.5
	hero.position = Vector3(-3.7, 0.06, 4.2)
	hero.rotation.y = 0.24
	cam.place(Vector3(0.3, 3.0, 15.0), Vector3(0.1, 2.9, 0), 34)
	cam.sway = 0.08


## Sıradaki panonun kartlarını seçer; son oyunlarda çıkan kartlar en sona kalır.
func _lay_out() -> void:
	_pairs = PLAN[skill - 1][_board_no]
	_tiles.clear()
	_found = 0
	var cards := Content.shuffled(Content.words("cards"))
	cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _seen.find(a.id) < _seen.find(b.id))
	var chosen := cards.slice(0, _pairs)
	for card: Dictionary in chosen:
		_seen.erase(card.id)
		_seen.append(card.id)
	var deck := Content.shuffled(chosen + chosen)
	var columns: int = COLUMNS[_pairs]
	var rows := ceili(float(deck.size()) / columns)
	_size = minf(ROOM.x / (columns * 1.66), ROOM.y / (rows * 1.31))
	for i in deck.size():
		var tile := Tile.new()
		tile.index = i
		tile.id = deck[i].id
		var row := int(float(i) / columns)
		tile.home = Vector3((i % columns - (columns - 1) * 0.5) * ROOM.x / columns, ((rows - 1) * 0.5 - row) * 1.31 * _size, 0.09)
		_build_tile(tile, deck[i], PASTELS[chosen.find(deck[i]) % PASTELS.size()])
		_tiles.append(tile)
	# Çerçevedeki yıldız yuvaları: ikinci panoda eklenenler yerinde büyür.
	for i in _stars.size():
		var star := _stars[i]
		Assets.tint_model(star, Color("#8a76d8"))
		if _board_no > 0 and i < _pairs and not star.visible:
			Toyland.grow(star, 0.06 * i, 0.30)
		elif star.visible:
			star.create_tween().tween_property(star, "scale", Vector3.ONE * 0.30, 0.2)
		star.visible = i < _pairs


func _build_tile(tile: Tile, card: Dictionary, tint: Color) -> void:
	tile.root = Node3D.new()
	_board.add_child(tile.root)
	tile.root.visible = false
	tile.spin = Node3D.new()
	tile.root.add_child(tile.spin)
	for part in Assets.meshes_in(Decor.put(tile.spin, "card", Vector3.ZERO)):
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
	picture.albedo_texture = Assets.picture(tile.id)
	picture.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	picture.render_priority = 1
	Shapes.instance(tile.spin, _picture_mesh, picture, Vector3(0, 0.13, 0.070)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var words := String(card.label)
	var label := TextBoard.written(words, minf(0.235, 1.36 / maxf(1.0, Toy.widest_line(words, 72) / 72.0)), Pal.INK)
	label.position = Vector3(0, -0.402, 0.058)
	tile.spin.add_child(label)


# ---------------------------------------------------------------------------
# Akış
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
	_deal_all(0.35)


func _deal_all(delay: float) -> void:
	for tile in _tiles:
		after(delay + 0.07 * tile.index, _deal.bind(tile))


## Kart, kavis çizerek panodaki yerine uçar.
func _deal(tile: Tile) -> void:
	tile.root.visible = true
	var from := Vector3(5.6, -4.2, 3.4)
	var bend := Vector3(tile.home.x * 0.5 + 2.4, tile.home.y + 1.6, 2.8)
	if tile.index % 2 == 0:
		Sound.play_sfx("deal", 0.94 + 0.012 * tile.index, -5.0)
	var size := _size
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var a := from.lerp(bend, t)
		var b := bend.lerp(tile.home, t)
		tile.root.position = a.lerp(b, t)
		tile.root.rotation.z = (1.0 - t) * 3.2
		tile.root.scale = Vector3.ONE * lerpf(0.7, 1.0, t) * size * maxf(0.001, smoothstep(0.0, 0.35, t))
	, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		tile.landed = true
		tile.root.rotation.z = 0.0
		tile.tilt = 0.09 if tile.index % 2 else -0.09
	)


func start_play() -> void:
	_prompt = Prompt.new()
	_prompt.top = 952.0
	play_ui.add_child(_prompt)
	_preview()


## Kartlar kısa süre açılır, sonra kapanır.
func _preview() -> void:
	var look := 1.6 + 0.16 * _pairs
	_phase = "preview"
	_busy = false
	_open.clear()
	_prompt.say("Kartlara iyi bak!", "yellow", "eye")
	Sound.play_sfx("flip")
	for tile in _tiles:
		var wave := 0.05 * tile.index
		after(wave, _flip.bind(tile, true, true))
		after(look + wave, _flip.bind(tile, false, true))
	after(look, func() -> void: Sound.play_sfx("flip", 0.85))
	after(look + 0.05 * _tiles.size() + 0.3, func() -> void:
		if state != State.PLAYING:
			return
		_phase = "play"
		_prompt.say("Aynı olanları bul!", "cream", "tap")
		after(2.2, func() -> void:
			if _phase == "play":
				_prompt.say("")
		)
	)


func stop_play() -> void:
	_phase = "over"
	_prompt.say("")
	_sweep_tiles()
	frame_hero(0.0, 0.10)


## Kart kalkar, döner ve yerine oturur.
func _flip(tile: Tile, open: bool, silent: bool = false) -> void:
	if tile.open == open or tile.matched:
		return
	tile.open = open
	if not silent:
		Sound.play_sfx("flip", randf_range(0.96, 1.08))
	var target := 0.0 if open else 180.0
	var from := tile.angle
	create_tween().tween_method(func(t: float) -> void: tile.angle = lerpf(from, target, t), 0.0, 1.0, FLIP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(func(t: float) -> void: tile.raised = sin(t * PI) * 0.95, 0.0, 1.0, FLIP)


func pick(tile: Tile) -> void:
	if tile == null or not playing() or _phase != "play" or _busy or tile.open or tile.matched:
		return
	_flip(tile, true)
	Sound.buzz(15)
	_open.append(tile)
	if _open.size() < 2:
		return
	_busy = true
	var first := _open[0]
	var second := _open[1]
	if first.id == second.id:
		after(FLIP, _celebrate.bind(first, second))
	else:
		after(FLIP + 0.25, _mismatch.bind(first, second))


func _celebrate(first: Tile, second: Tile) -> void:
	if not playing():
		return
	_found += 1
	_total += 1
	last_line = "card_" + first.id
	Voice.say(last_line)
	Sound.play_sfx("match", 1.0 + 0.03 * _found)
	hero.play_once(&"cheer", 1.0)
	hero.mood("happy", 1.6)
	for tile: Tile in [first, second]:
		tile.matched = true
		tile.panel.material_override = Assets.glowing("satin", Color("#8ee87f"), 0.35)
		for part in tile.body:
			part.material_override = Assets.glowing("gloss", Color("#ffd23f"), 0.25)
		var at := tile.root.global_position + Vector3(0, 0, 0.6)
		Fx.stars(world, at, 12, 4.4, 0.26)
		Fx.ring(world, at, 1.5 * _size, Color("#fff0a0"), 0.5)
		var spin := create_tween()
		spin.tween_method(func(t: float) -> void:
			tile.angle = 360.0 * t
			tile.raised = sin(t * PI) * 1.5
		, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		spin.tween_callback(func() -> void: tile.angle = 0.0)
	var middle := first.root.global_position.lerp(second.root.global_position, 0.5)
	_light_star(_found - 1, middle)
	_open.clear()
	# İlk yanlışlar bedavadır; çok deneme yıldız yolunu biraz yavaşlatır.
	var worth := clampf(1.0 - 0.10 * maxi(0, _misses - 1), 0.5, 1.0)
	_misses = 0
	gain(worth, middle + Vector3(0, 0.3, 0.6))
	if _found >= _pairs:
		_phase = "complete"
		_board_done()
	else:
		_busy = false


func _board_done() -> void:
	var again := _board_no == 0
	after(0.9, func() -> void:
		Sound.play_sfx("tada" if not again else "sparkle")
		hero.play_once(&"dance", 2.4)
		Fx.confetti(world, _board.to_global(Vector3(-2.5, 0.5, 1.6)), 60, 8.0, 0.2)
		Fx.confetti(world, _board.to_global(Vector3(2.5, 0.5, 1.6)), 60, 8.0, 0.2)
		for tile in _tiles:
			after(0.05 * tile.index, func() -> void:
				create_tween().tween_method(func(t: float) -> void: tile.raised = sin(t * PI) * 0.9, 0.0, 1.0, 0.45)
			)
	)
	if not again:
		finish(finale)
		return
	after(maxf(2.2, Voice.seconds(last_line) + 0.4), _next_board)


## Biten panonun kartları uçar, daha büyük pano dağıtılır.
func _next_board() -> void:
	if not playing():
		return
	_sweep_tiles()
	after(0.95, func() -> void:
		_board_no = 1
		_lay_out()
		_deal_all(0.05)
		after(0.75 + 0.07 * _tiles.size(), _preview)
	)


## Bütün kartlar panodan uçup gider.
func _sweep_tiles() -> void:
	Sound.play_sfx("whoosh")
	for tile in _tiles:
		var root := tile.root
		tile.landed = false
		var from := root.position
		var fly := root.create_tween()
		fly.tween_interval(0.04 * tile.index)
		fly.tween_method(func(t: float) -> void:
			root.position = from.lerp(Vector3(-7.5, 5.5, 4.0), t) + Vector3(0, 0, 2.4 * sin(t * PI))
			root.rotation.z = t * 4.0
			root.scale = Vector3.ONE * _size * (1.0 - 0.7 * t)
		, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		fly.tween_callback(root.queue_free)


## Çiftin arasından bir yıldız çerçevedeki yuvasına uçar ve orada yanar.
func _light_star(index: int, from: Vector3) -> void:
	if index >= _stars.size():
		return
	var lamp := _stars[index]
	var flying := Decor.put(world, "star", from + Vector3(0, 0, 0.8), 0, 0.5)
	Assets.glow_model(flying, Color("#ffd93b"), 0.7)
	var start := flying.position
	var end := lamp.global_position
	var tween := flying.create_tween()
	tween.tween_method(func(t: float) -> void:
		flying.position = start.lerp(end, t) + Vector3(0, 0.9 * sin(t * PI), 1.2 * sin(t * PI))
		flying.rotation.y = t * TAU * 2.0
		flying.scale = Vector3.ONE * lerpf(0.55, 0.32, t) * maxf(0.001, smoothstep(0.0, 0.2, t))
	, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		flying.queue_free()
		Assets.glow_model(lamp, Color("#ffd93b"), 0.8)
		Fx.stars(world, end + Vector3(0, 0, 0.3), 8, 2.6, 0.18)
		Sound.play_sfx("star", 1.0 + 0.04 * index, -3.0)
		var pop := lamp.create_tween()
		pop.tween_property(lamp, "scale", Vector3.ONE * 0.46, 0.12)
		pop.tween_property(lamp, "scale", Vector3.ONE * 0.34, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


func _mismatch(first: Tile, second: Tile) -> void:
	if state != State.PLAYING:
		return
	_misses += 1
	mistakes += 1
	streak = 0
	Sound.play_sfx("aww", 1.2, -8.0)
	hero.play_once(&"think", 0.8)
	for tile: Tile in [first, second]:
		create_tween().tween_method(func(t: float) -> void: tile.tilt = 0.14 * sin(t * 26.0) * (1.0 - t), 0.0, 1.0, 0.42)
	after(0.75, func() -> void:
		_flip(first, false)
		_flip(second, false, true)
		_open.clear()
		_busy = false
	)


# ---------------------------------------------------------------------------
# Dokunma ve canlılık
# ---------------------------------------------------------------------------

func press(_id: int, at: Vector2) -> void:
	var hit: Variant = Plane(_board.global_basis.z, _board.to_global(Vector3(0, 0, 0.12))).intersects_ray(cam.project_ray_origin(at), cam.project_ray_normal(at))
	if hit == null:
		return
	var local := _board.to_local(hit)
	for tile in _tiles:
		if absf(local.x - tile.home.x) < 0.83 * _size and absf(local.y - tile.home.y) < 0.655 * _size:
			pick(tile)
			return


## Takılan çocuğa, açık karta eş olan (yoksa kapalı bir) kart gösterilir.
func hint_spot() -> Variant:
	if _phase != "play" or _busy:
		return null
	for tile in _tiles:
		if not tile.open and not tile.matched and (_open.is_empty() or tile.id == _open[0].id):
			return cam.to_screen(tile.root.global_position)
	return null


func ambient(delta: float) -> void:
	_time += delta
	for tile in _tiles:
		if not is_instance_valid(tile.root):
			continue
		tile.spin.rotation_degrees.y = tile.angle
		if not tile.landed:
			continue
		if not tile.matched and tile.raised < 0.02:
			tile.tilt = lerpf(tile.tilt, 0.0, 1.0 - exp(-delta * 7.0))
		var glow := 0.02 * sin(_time * 2.4 + tile.index * 0.7) if tile.matched else 0.0
		tile.root.position = tile.home + Vector3(0, 0, tile.raised + glow)
		tile.root.rotation = Vector3(0, 0, tile.tilt)
		tile.root.scale = Vector3.ONE * _size
	for i in _stars.size():
		_stars[i].rotation.z = 0.12 * sin(_time * 2.0 + i)
