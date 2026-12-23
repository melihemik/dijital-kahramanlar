class_name BalloonGame
extends Level
## Nazik Balonlar: kötü söz taşıyan balonları patlat, güzel sözlere dokunma, uçsunlar.
## Okuma bilmeyen çocuk balonun yüzünden anlar: kalp yüzlüler güzel, dil çıkaranlar kötü sözdür.

const COLORS := [Color("#ff5f93"), Color("#2f9dff"), Color("#ffb81f"), Color("#35c95f"), Color("#ff8a3d"), Color("#38d0c8")]
const MOODY := [Color("#7a55c9"), Color("#5a4fb8"), Color("#8b4fa8")]
const EYE := Vector3(0.55, 0.35, 14.8)
const LOOK_AT := Vector3(0.55, 0.35, 0)
const TOP := 6.2
const LANES := 4

class Floater:
	var root: Node3D
	var balloon: Node3D
	var face: Sprite3D
	var plate: Node3D
	var board: TextBoard
	var color := Color.WHITE
	var kind := false
	var lane := 0
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var pace := 1.0
	var phase := 0.0
	var time := 0.0
	var swing := 0.0
	var swing_speed := 0.0
	var last_x := 0.0
	var shake := 0.0
	## Tepeye ulaştı: artık sayılmaz, ekrandan tamamen çıkınca silinir.
	var passed := false
	var gone := false


var _floaters: Array[Floater] = []
var _kind_words: Array = []
var _mean_words: Array = []
var _spawn_in := 0.0
## Balonların doğduğu yükseklik: ekranın alt kenarının altı.
var _bottom := -7.2
var _last_lane := -1
var _mean_run := 0
var _kind_run := 0
var _wheel: Node3D
var _cabins: Array[Node3D] = []
var _rushed := false


func setup() -> void:
	goal = 13.0 + 2.0 * skill
	time_limit = 70.0


func build_world() -> void:
	Look.apply(world, "day", {"shadow_distance": 44.0, "sun_rot": Vector3(-44, -30, 0)})
	var home := Vector3(-6.6, -3.75, -0.6)
	Decor.put(world, "island_m", home, 30, 0.86)
	Decor.put(world, "tent_b", home + Vector3(-1.15, 0, -1.3), 18, 0.98)
	Decor.put(world, "bush_a", home + Vector3(1.5, 0, -1.0), 20, 0.7)
	Decor.put(world, "flower_a", home + Vector3(1.75, 0, 0.5), 0, 1.0)
	Decor.put(world, "flower_c", home + Vector3(1.35, 0, 1.1), 0, 1.0)
	Decor.put(world, "flower_b", home + Vector3(-1.6, 0, 0.9), 0, 1.0)
	hero = Hero.mine()
	world.add_child(hero)
	hero.position = home + Vector3(0.1, 0, 0.75)
	hero.scale = Vector3.ONE * 1.28
	hero.rotation.y = 0.38
	_build_background()
	cam.place(home + Vector3(3.7, 2.15, 9.6), home + Vector3(2.7, 1.25, 0), 36)
	cam.sway = 0.1


func _build_background() -> void:
	Decor.put(world, "island_l", Vector3(9.5, -4.6, -17), 0, 0.95)
	_wheel = Decor.put(world, "ferris_wheel", Vector3(10.2, -4.6, -18.0), -16, 1.6)
	for part in Assets.meshes_in(_wheel):
		if String(part.name).begins_with("Cabin"):
			_cabins.append(part)
	Decor.put(world, "tent_b", Vector3(5.9, -4.6, -14.6), 10, 1.1)
	Decor.put(world, "tree_pink", Vector3(13.6, -4.6, -15.5), 0, 1.0)
	Decor.put(world, "island_m", Vector3(-8.5, -1.6, -23), 0, 1.25)
	Decor.put(world, "tent_a", Vector3(-8.6, -1.6, -23.2), 14, 1.3)
	Decor.put(world, "tree_b", Vector3(-5.8, -1.6, -23.0), 0, 0.9)
	Decor.put(world, "rainbow", Vector3(-1.5, -9.5, -40), 0, 4.0)
	Decor.bob(Decor.put(world, "hot_air_balloon", Vector3(-3.6, 2.6, -20), 0, 1.35), 0.4, 0.5, 2.0)
	Decor.bob(Decor.tinted(world, "hot_air_balloon", Vector3(3.8, 4.6, -27), Color("#ffe0f2"), 40, 1.5), 0.4, 0.42, 2.0)
	Decor.bob(Decor.tinted(world, "hot_air_balloon", Vector3(14.0, 5.8, -30), Color("#e2ffd9"), 80, 1.6), 0.4, 0.46, 2.0)
	Decor.clouds(world, 12, Vector3(-44, 1.0, -48), Vector3(44, 13, -30), 2.0, 4.6, 0.3)
	Decor.clouds(world, 12, Vector3(-40, -13.0, -40), Vector3(40, -8.0, -12), 2.4, 4.2, 0.22)
	Decor.clouds(world, 9, Vector3(-17, -7.2, -8.5), Vector3(17, -5.6, -3.0), 1.3, 2.0, 0.16)
	# Ön bulutlar: balonların doğduğu alt kenarı saklar.
	Decor.clouds(world, 8, Vector3(-8.5, -3.95, 4.2), Vector3(12.0, -3.6, 5.2), 0.8, 1.05, 0.10)
	for i in 3:
		world.add_child(Flyer.create("bird", Vector3(-2.0 + i * 2.6, 3.0 + i * 0.7, -9 - i * 2), 7.0 + i, 0.36, 0.7))


func go_to_play_view(seconds: float) -> void:
	cam.glide(EYE, LOOK_AT, seconds + 0.6)
	hero.play_once(&"cheer", 1.8)


func start_play() -> void:
	_spawn_in = 0.0
	_bottom = LOOK_AT.y - cam.half_view(EYE.z).y - 2.2


func stop_play() -> void:
	for f in _floaters:
		f.pace = 9.0
	frame_hero(0.0, 0.10)


# ---------------------------------------------------------------------------
# Balonlar
# ---------------------------------------------------------------------------

## En boş yolu seçer: önündeki balonun kartını örtmesin.
func _free_lane() -> int:
	var room: Array[float] = []
	for lane in LANES:
		var lowest := TOP + randf()
		for f in _floaters:
			if f.lane == lane and not f.gone and not f.passed:
				lowest = minf(lowest, f.y)
		room.append(lowest - (3.0 if lane == _last_lane else 0.0))
	return room.find(room.max())


## Yeni balon, en boş yoldaki kartın altına sığıyor mu?
func _lane_open() -> bool:
	var lane := _free_lane()
	for f in _floaters:
		if f.lane == lane and not f.gone and f.y < _bottom + 4.4:
			return false
	return true


func _spawn() -> void:
	var f := Floater.new()
	# Oyun bir kötü sözle açılır; üst üste en çok üç kötü, iki güzel söz gelir.
	f.kind = _mean_run >= 3 or (_mean_run + _kind_run > 0 and _kind_run < 2 and randf() < 0.36)
	_mean_run = 0 if f.kind else _mean_run + 1
	_kind_run = _kind_run + 1 if f.kind else 0
	if f.kind:
		if _kind_words.is_empty():
			_kind_words = Content.shuffled(Content.words("kind"))
	elif _mean_words.is_empty():
		_mean_words = Content.shuffled(Content.words("mean"))
	var word: String = _kind_words.pop_back() if f.kind else _mean_words.pop_back()
	f.lane = _free_lane()
	_last_lane = f.lane
	# Üçüncü basamaktan sonra renk ipucu vermez; yalnızca yüze bakılır.
	f.color = COLORS.pick_random() if f.kind or skill >= 3 else MOODY.pick_random()
	f.x = -3.0 + 3.15 * f.lane + randf_range(-0.2, 0.2)
	f.y = _bottom
	f.z = randf_range(-0.6, 0.6)
	f.pace = (1.25 + 0.17 * skill) * randf_range(0.9, 1.15) * (1.3 if _rushed else 1.0)
	f.phase = randf() * TAU
	f.root = Node3D.new()
	world.add_child(f.root)
	f.balloon = Decor.put(f.root, "balloon", Vector3(0, 0.95, 0), randf_range(-25, 25), 2.05)
	Assets.glow_model(f.balloon, f.color, 0.16)
	f.face = Stickers.sprite("love" if f.kind else "tease", 1.32)
	f.root.add_child(f.face)
	f.face.position = Vector3(0, 1.02, 1.02)
	f.plate = Node3D.new()
	f.root.add_child(f.plate)
	f.plate.position = Vector3(0, -0.46, 0)
	f.board = TextBoard.create(word, {"width": 2.75, "max_height": 1.35, "letter": 0.46, "color": Color("#fff3d6") if f.kind else Color("#e9defc"), "border": Color.WHITE})
	f.plate.add_child(f.board)
	f.board.position = Vector3(0, -0.42 - f.board.height * 0.5, 0.06)
	var rope := Assets.tinted("matte", Color("#7a4a2b"))
	for side: float in [-1.0, 1.0]:
		Shapes.rod(f.plate, Vector3.ZERO, Vector3(0.9 * side, -0.40, 0.0), 0.026, rope)
	_floaters.append(f)
	_move(f, 0.0)


func ambient(delta: float) -> void:
	if _wheel != null:
		var wheel := _wheel.find_child("Wheel", true, false) as Node3D
		wheel.rotation.z += delta * 0.3
		for cabin in _cabins:
			cabin.rotation.z = -wheel.rotation.z
	for f in _floaters:
		if not f.gone:
			_move(f, minf(delta, 0.05))
	for i in range(_floaters.size() - 1, -1, -1):
		var f := _floaters[i]
		# Kartı da üst kenardan çıkınca silinir.
		if not f.gone and f.y - 2.4 > LOOK_AT.y + cam.half_view(EYE.z).y:
			f.gone = true
			f.root.queue_free()
		if f.gone:
			_floaters.remove_at(i)


func _move(f: Floater, delta: float) -> void:
	f.time += delta
	# Doğarken bulutların arasından hızla çıkar, sonra ağır ağır yükselir.
	var rise := f.pace * (1.0 + 2.6 * maxf(0.0, 1.0 - f.time / 0.9))
	f.y += rise * delta
	var x := f.x + sin(f.time * 0.9 + f.phase) * 0.22
	if f.shake > 0.0:
		f.shake = maxf(0.0, f.shake - delta * 2.0)
		x += sin(f.time * 48.0) * 0.18 * f.shake
	f.root.position = Vector3(x, f.y, f.z)
	f.root.rotation.z = -cos(f.time * 0.9 + f.phase) * 0.05
	# Kart, sarkaç gibi balonun peşinden sallanır.
	var pull := (x - f.last_x) / maxf(delta, 0.001)
	f.last_x = x
	f.swing_speed += (-f.swing * 26.0 - f.swing_speed * 2.6 - clampf(pull, -4.0, 4.0) * 1.1) * delta
	f.swing = clampf(f.swing + f.swing_speed * delta, -0.5, 0.5)
	f.plate.rotation.z = f.swing - f.root.rotation.z * 0.8


func tick(delta: float) -> void:
	_spawn_in -= delta
	var wanted := 4 + (1 if skill >= 2 else 0) + (1 if skill >= 4 else 0) + (1 if _rushed else 0)
	var flying := _floaters.filter(func(f: Floater) -> bool: return not f.passed).size()
	if _spawn_in <= 0.0 and flying < wanted and _lane_open():
		_spawn()
		_spawn_in = maxf(0.45, 1.15 - 0.09 * skill) * (0.7 if _rushed else 1.0)
	if not _rushed and time_left < 18.0:
		_rushed = true
		Voice.chirp("balloon_fast")
		for f in _floaters:
			f.pace *= 1.2
	for f in _floaters:
		if not f.gone and not f.passed and f.y > TOP:
			f.passed = true
			if f.kind:
				# Güzel söz gideceği yere ulaştı.
				Fx.stars(world, Vector3(f.root.position.x, 4.3, 0.5), 10, 3.4, 0.22, Color("#ff9ac8"))
				Sound.play_sfx("sparkle", 1.0, -4.0)
				gain(0.6, Vector3(f.root.position.x, 4.6, 0))


# ---------------------------------------------------------------------------
# Dokunma
# ---------------------------------------------------------------------------

func _pick(point: Vector2) -> Floater:
	var best: Floater = null
	var best_distance := 1.0
	for f in _floaters:
		if f.gone or f.passed:
			continue
		var unit := cam.to_screen(f.root.position).distance_to(cam.to_screen(f.root.position + Vector3(0, 1, 0)))
		var ball := cam.to_screen(f.balloon.global_position)
		var card := cam.to_screen(f.board.global_position)
		var a := ((point - ball) / (Vector2(1.3, 1.5) * unit)).length()
		var half := Vector2(f.board.width * 0.5 + 0.2, f.board.height * 0.5 + 0.2) * unit
		var b := maxf(absf(point.x - card.x) / half.x, absf(point.y - card.y) / half.y)
		var distance := minf(a, b)
		if distance < best_distance:
			best_distance = distance
			best = f
	return best


func press(_id: int, at: Vector2) -> void:
	var f := _pick(at)
	if f != null:
		touch(f)


func hint_spot() -> Variant:
	for f in _floaters:
		if not f.gone and not f.kind and f.y > -2.5 and f.y < 2.0:
			return cam.to_screen(f.balloon.global_position)
	return null


func touch(f: Floater) -> void:
	var at := f.balloon.global_position
	var aim := cam.to_screen(at) - cam.to_screen(hero.position + Vector3(0, 1.6, 0))
	hero.look(Vector2(aim.x, -aim.y).normalized() * 0.9)
	if f.kind:
		# Güzel söz patlamaz; yalnızca titreyip üzülür.
		f.shake = 1.0
		f.face.texture = Assets.picture("love")
		Sound.play_sfx("boing", 1.2, -2.0)
		miss()
		Fx.puff(world, at + Vector3(0, 0, 1.0), 8, 0.3, Color("#ffd3e4"))
		hero.mood("sad", 1.0)
		if mistakes % 2 == 1:
			Voice.chirp("balloon_kind")
		return
	f.gone = true
	Sound.play_pop()
	Sound.buzz(20)
	Fx.confetti(world, at, 40, 5.6, 0.19, [f.color, f.color.lightened(0.35), Color.WHITE])
	Fx.ring(world, at, 2.1, Color(1, 1, 1, 0.9), 0.34)
	cam.shake(0.07, 0.15)
	_melt(f)
	gain(1.0, at)
	if streak % 4 == 0:
		Voice.praise()
		hero.play_once(&"cheer", 1.3)
		hero.mood("happy", 1.6)


## Kötü sözün kartı yok olur, yerinden bir kalp yükselir.
func _melt(f: Floater) -> void:
	var card := f.plate
	var from := card.global_position
	f.root.remove_child(card)
	world.add_child(card)
	card.global_position = from
	f.root.queue_free()
	var fall := card.create_tween().set_parallel(true)
	fall.tween_property(card, "position:y", minf(from.y - 7.0, _bottom + 0.8), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.tween_property(card, "rotation:z", randf_range(-1.6, 1.6), 0.8)
	fall.chain().tween_callback(card.queue_free)
	var heart := Decor.put(world, "heart", from + Vector3(0, 1.4, 0.4), 0, 0.01)
	var rise := heart.create_tween().set_parallel(true)
	rise.tween_property(heart, "scale", Vector3.ONE * 0.9, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(heart, "position:y", from.y + 3.6, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	rise.tween_property(heart, "scale", Vector3.ONE * 0.01, 0.25).set_delay(0.65)
	rise.chain().tween_callback(heart.queue_free)
