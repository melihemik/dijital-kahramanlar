class_name MazeGame
extends Level
## Virüs Avı, oyuncak şehirde: veri parçalarını topla, virüslerden kaç; kalkanı alınca
## onları sen kovala. Hareket kareden kareye sabit hızla akar, köşelerde takılmaz.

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
## Eşit uzaklıkta ilk yön seçilir.
const DIRS: Array[Vector2i] = [UP, DOWN, LEFT, RIGHT]
const PLAYER_START := Vector2i(9, 13)
const DEN_EXIT := Vector2i(9, 6)
const DEN_HOME := Vector2i(9, 8)
const CORNER_TARGET := Vector2i(17, 1)
const VIRUSES := [
	{"id": "trojan", "name": "Truva Virüsü", "spawn": Vector2i(9, 8), "delay": 0, "mind": "chase", "color": Color("#ff5a52")},
	{"id": "spyware", "name": "Casus Yazılım", "spawn": Vector2i(8, 8), "delay": 8, "mind": "ambush", "color": Color("#a45bff")},
	{"id": "worm", "name": "Solucan Virüsü", "spawn": Vector2i(10, 8), "delay": 16, "mind": "patrol", "color": Color("#ffab2e")},
	{"id": "ransom", "name": "Fidye Virüsü", "spawn": Vector2i(9, 7), "delay": 24, "mind": "corner", "color": Color("#25c7b0")},
]
const VIEW_TILT := 54.0
const VIEW_FAR := 31.3
const VIEW_AIM := Vector3(0, 0, -0.38)
const HERO_SIZE := 0.94
const VIRUS_SIZE := 1.14
## Yukarıdan bakışta yüzler görünsün diye karakterler geriye yatar.
const LEAN_BACK := 0.42
const TOUCH := 0.62
const WARNING := 2.5

class Mover:
	var cell := Vector2i.ZERO
	var next := Vector2i.ZERO
	var dir := Vector2i(1, 0)
	## İki hücre arasındaki yol (0..1).
	var t := 0.0
	var moving := false
	var root: Node3D
	var yaw := 0.0

	func start(to: Vector2i, way: Vector2i) -> void:
		next = to
		dir = way
		moving = true

	func turn_back() -> void:
		dir = -dir
		if moving:
			var old := cell
			cell = next
			next = old
			t = 1.0 - t

	## Tünelden geçerken kenardan çıkıp karşı kenardan girer; z: ölçek.
	func spot() -> Vector3:
		if not moving:
			return Vector3(cell.x, cell.y, 1.0)
		if absi(next.x - cell.x) > 1:
			var out := -signf(float(next.x - cell.x))
			var size := absf(t - 0.5) * 2.0
			return Vector3(cell.x + out * t, cell.y, size) if t < 0.5 else Vector3(next.x - out * (1.0 - t), next.y, size)
		return Vector3(lerpf(cell.x, next.x, t), lerpf(cell.y, next.y, t), 1.0)

	func nearest() -> Vector2i:
		return next if moving and t > 0.5 else cell

class Virus extends Mover:
	var info: Dictionary = {}
	var model: Node3D
	var shell: Array[MeshInstance3D] = []
	var brows: Node3D
	var in_den := true
	var wait := 0.0
	## normal, scared, returning
	var status := "normal"
	var look := ""
	var phase := 0.0
	var hop := 0.0


var _step := 0.18
var _antivirus := 7.5
var _max_lives := 3
var _points := {"dot": 1, "shield": 10, "virus": 30, "clear": 50}
var _player := Mover.new()
var _wish := RIGHT
var _viruses: Array[Virus] = []
var _lives := 3
var _shield_left := 0.0
var _frozen := 0.0
var _caught := false
var _dots := {}
var _dot_spots: Array[Vector2i] = []
var _dot_field: MultiMesh
var _dot_size: Array[float] = []
var _shields := {}
var _streak := 0
var _streak_left := 0.0
var _time := 0.0
var _bubble: MeshInstance3D
var _halo: OmniLight3D
var _bubble_size := 0.0
var _hearts: Array[TextureRect] = []
var _heart_card: Control
var _meter: ShieldMeter
var _prompt: Prompt
var _roads: Array[Dictionary] = []
var _frost: StandardMaterial3D
var _frost_warning: StandardMaterial3D


func build_world() -> void:
	_step = maxf(0.06, _setting("stepMs", 180) / 1000.0)
	_antivirus = _setting("antivirusMs", 7500) / 1000.0
	_max_lives = clampi(int(_setting("lives", 3)), 1, 3)
	_points = {"dot": int(_setting("pointsPerDot", 1)), "shield": int(_setting("pointsPerPowerPellet", 10)), "virus": int(_setting("pointsPerVirus", 30)), "clear": int(_setting("pointsPerAllDots", 50))}
	_lives = _max_lives
	Look.apply(world, "city", {"shadow_distance": 48.0})
	_build_city()
	_build_dots()
	_frost = Decor.solid(Color("#8fd4ff"), 0.3)
	_frost.emission_enabled = true
	_frost.emission = Color("#3f9dff")
	_frost.emission_energy_multiplier = 0.35
	_frost_warning = Decor.solid(Color("#ffffff"), 0.3)
	_frost_warning.emission_enabled = true
	_frost_warning.emission = Color("#ffd9f0")
	_frost_warning.emission_energy_multiplier = 0.5
	for info: Dictionary in VIRUSES:
		_viruses.append(_make_virus(info))
	hero = Hero.for_group(group_key)
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.55
	hero.position = Vector3(-4.3, 0, 9.0)
	hero.rotation.y = 0.45
	_player.root = hero
	var globe := SphereMesh.new()
	globe.radius = 1.0
	globe.height = 2.0
	globe.radial_segments = 32
	globe.rings = 16
	_bubble = Shapes.instance(world, globe, Decor.shader("bubble"))
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble.visible = false
	_halo = OmniLight3D.new()
	_halo.light_color = Color("#7fe4ff")
	_halo.light_energy = 0.0
	_halo.omni_range = 4.0
	world.add_child(_halo)
	# Hazırlıkta virüsler öndeki çatılarda dizilir.
	for i in _viruses.size():
		_viruses[i].root.position = Vector3(0.9 + 1.75 * i, 0.72, 7.0)
		_viruses[i].root.rotation.y = -0.30 - 0.08 * i
		_viruses[i].root.scale = Vector3.ONE * 1.7
	cam.place(Vector3(0.4, 4.4, 18.6), Vector3(0.2, 2.0, 5.0), 34)
	cam.sway = 0.1


func _setting(key: String, fallback: float) -> float:
	var value := QuestionBank.as_number(game.get(key), fallback)
	return value if value != 0.0 else fallback


func _at(x: float, y: float) -> Vector3:
	return Vector3(x - 9.0, 0.0, y - 7.0)


func _build_city() -> void:
	Decor.plane(world, Vector2(150, 130), Vector3(0, 0, -10), Decor.shader("city_ground"))
	Decor.put(world, "city_blocks", Vector3.ZERO)
	# Virüs yuvası: ışıklı zemin ve lazer kapı.
	var plate := BoxMesh.new()
	plate.size = Vector3(3.0, 0.03, 1.0)
	Shapes.instance(world, plate, Assets.tinted("emit", Color("#ff4f9a")), Vector3(0, 0.015, 1.0))
	for i in 3:
		Shapes.rod(world, Vector3(-0.48, 0.14 + 0.18 * i, -0.42), Vector3(0.48, 0.14 + 0.18 * i, -0.42), 0.045, Assets.tinted("emit", Color("#ff7ec0")))
	# Tünel ağızları
	for side: float in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.62
		ring.outer_radius = 0.80
		ring.rings = 36
		ring.ring_segments = 12
		var hoop := Shapes.instance(world, ring, Assets.tinted("gloss", Pal.GOLD), Vector3(9.62 * side, 0.55, 0))
		hoop.rotation.z = PI * 0.5
		var disc := QuadMesh.new()
		disc.size = Vector2(1.36, 1.36)
		var swirl := Shapes.instance(world, disc, Decor.shader("portal"), Vector3(9.60 * side, 0.55, 0))
		swirl.rotation.y = PI * 0.5
		swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Çevredeki yüksek binalar
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var kinds := ["tower_a", "tower_b", "tower_c"]
	for side: float in [-1.0, 1.0]:
		for row in 7:
			Decor.put(world, kinds[(row + (1 if side > 0 else 0)) % 3], Vector3(side * (16.2 + rng.randf() * 0.8), 0, -12.0 + 3.7 * row), rng.randi_range(0, 3) * 90.0, rng.randf_range(1.05, 1.35))
			Decor.put(world, kinds[(row + 2) % 3], Vector3(side * (20.4 + rng.randf()), 0, -13.6 + 4.1 * row), rng.randi_range(0, 3) * 90.0, rng.randf_range(1.3, 1.8))
	for i in 11:
		Decor.put(world, kinds[i % 3], Vector3(-15.0 + 3.0 * i, 0, -14.4 - rng.randf()), rng.randi_range(0, 3) * 90.0, rng.randf_range(1.0, 1.35))
		Decor.put(world, kinds[(i + 1) % 3], Vector3(-20.0 + 4.0 * i, 0, -19.0 - rng.randf() * 2.0), rng.randi_range(0, 3) * 90.0, rng.randf_range(1.5, 2.2))
	for spot: Vector3 in [Vector3(-14.6, 0, -10), Vector3(-14.4, 0, -2.6), Vector3(-14.5, 0, 4.6), Vector3(14.6, 0, -7), Vector3(14.4, 0, 0.8), Vector3(14.6, 0, 7.2), Vector3(-8, 0, -12.8), Vector3(6.5, 0, -12.6), Vector3(0.6, 0, -12.9)]:
		Decor.put(world, ["tree_a", "tree_pink", "tree_b"][rng.randi() % 3], spot, rng.randf() * 360.0, rng.randf_range(0.8, 1.0))
	for spot: Vector3 in [Vector3(-10.2, 0, -8.2), Vector3(10.2, 0, -8.2), Vector3(-10.2, 0, 3.6), Vector3(10.2, 0, 3.6), Vector3(-10.2, 0, 8.4), Vector3(10.2, 0, 8.4), Vector3(-3.4, 0, -8.1), Vector3(3.4, 0, -8.1)]:
		Decor.put(world, "lamp_post", spot, 0, 0.72)
	# Trafik: yan yollar ve arka yol
	var paints := [Color("#ff5a6e"), Color("#ffc93a"), Color("#4aa8ff"), Color("#5fdc7a"), Color("#ff8fd0"), Color("#ffffff")]
	for i in 12:
		var car := Decor.put(world, "car", Vector3.ZERO, 0, 1.35)
		Assets.tint_model(car, paints[i % paints.size()], "gloss")
		_roads.append({"car": car, "lane": i % 6, "at": rng.randf() * 34.0 + i * 3.1, "speed": 2.6 + 0.5 * (i % 3)})
	_drive(0.0)
	Decor.clouds(world, 8, Vector3(-34, 10, -46), Vector3(34, 17, -34), 2.0, 3.4, 0.3)
	Fx.ambient(world, Vector3(0, 1.6, 0), Vector3(12, 1.2, 9), 30, 0.09, Color("#ffeaa8"))


## Arabalar şeritlerinde döner: 0-3 yan yollar, 4-5 arka yol.
func _drive(delta: float) -> void:
	for road in _roads:
		road.at = fmod(road.at + road.speed * delta, 38.0)
		var s: float = road.at - 19.0
		var car: Node3D = road.car
		match int(road.lane):
			0: car.position = Vector3(-11.5, 0, s); car.rotation.y = 0.0
			1: car.position = Vector3(-13.0, 0, -s); car.rotation.y = PI
			2: car.position = Vector3(13.0, 0, s); car.rotation.y = 0.0
			3: car.position = Vector3(11.5, 0, -s); car.rotation.y = PI
			4: car.position = Vector3(s, 0, -9.5); car.rotation.y = PI * 0.5
			5: car.position = Vector3(-s, 0, -11.0); car.rotation.y = -PI * 0.5


func _build_dots() -> void:
	for y in ROWS:
		for x in COLS:
			var mark: String = MAP[y][x]
			var cell := Vector2i(x, y)
			if mark == ".":
				_dot_spots.append(cell)
			elif mark == "o":
				var shield := Decor.put(world, "power_shield", _at(x, y) + Vector3(0, 0.55, 0), 0, 1.25)
				_shields[cell] = shield
	_dot_field = MultiMesh.new()
	_dot_field.transform_format = MultiMesh.TRANSFORM_3D
	_dot_field.mesh = Assets.mesh("bit_dot")
	_dot_field.instance_count = _dot_spots.size()
	var field := MultiMeshInstance3D.new()
	field.multimesh = _dot_field
	field.material_override = Assets.glowing("gloss", Color("#ffd93b"), 0.55)
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(field)
	_dot_size.resize(_dot_spots.size())
	_dot_size.fill(0.0)
	_fill_dots()


func _fill_dots() -> void:
	_dots.clear()
	for i in _dot_spots.size():
		_dots[_dot_spots[i]] = i
	for cell: Vector2i in _shields:
		_dots[cell] = -1
		(_shields[cell] as Node3D).visible = true


func _make_virus(info: Dictionary) -> Virus:
	var virus := Virus.new()
	virus.info = info
	virus.root = Node3D.new()
	world.add_child(virus.root)
	virus.model = Decor.put(virus.root, "virus_" + String(info.mind), Vector3.ZERO)
	virus.brows = virus.model.find_child("Brows", true, false) as Node3D
	for part in Assets.meshes_in(virus.model):
		if part.name == "Body":
			virus.shell.append(part)
	virus.phase = randf() * TAU
	_send_home(virus)
	return virus


func _send_home(virus: Virus) -> void:
	virus.cell = virus.info.spawn
	virus.next = virus.cell
	virus.t = 0.0
	virus.moving = false
	virus.dir = UP
	virus.in_den = true
	virus.wait = float(virus.info.delay) * _step
	virus.status = "normal"


# ---------------------------------------------------------------------------
# Tur
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	var tilt := deg_to_rad(VIEW_TILT)
	cam.glide(VIEW_AIM + Vector3(0, sin(tilt), cos(tilt)) * VIEW_FAR, VIEW_AIM, seconds + 0.6, 28)
	hero.play_once(&"jump", 0.4)
	after(0.35, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(_at(PLAYER_START.x, PLAYER_START.y), 2.4, 0.7, Vector3(0.7, 0, 1))
		hero.create_tween().tween_property(hero, "scale", Vector3.ONE * HERO_SIZE, 0.7)
	)
	# Virüsler sırayla yuvalarına zıplar.
	for i in _viruses.size():
		after(0.2 + 0.22 * i, _jump_home.bind(_viruses[i]))


func _jump_home(virus: Virus) -> void:
	Sound.play_sfx("boing", 0.9 + 0.1 * _viruses.find(virus), -5.0)
	var from := virus.root.position
	var to := _at(virus.info.spawn.x, virus.info.spawn.y)
	var tween := virus.root.create_tween()
	tween.tween_method(func(t: float) -> void:
		virus.root.position = from.lerp(to, t) + Vector3(0, 9.0 * t * (1.0 - t), 0)
		virus.root.rotation.y = t * TAU
		virus.root.scale = Vector3.ONE * lerpf(1.7, VIRUS_SIZE, t)
	, 0.0, 1.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func start_play() -> void:
	_prompt = Prompt.new()
	_prompt.top = 172.0
	play_ui.add_child(_prompt)
	var row := Toy.hbox(6)
	for i in _max_lives:
		var heart := Toy.icon("heart", 74)
		row.add_child(heart)
		_hearts.append(heart)
	_heart_card = Toy.card(row, "white", Vector2(20, -6), {"radius": 44.0, "depth": 9.0, "border": 5.0})
	play_ui.add_child(_heart_card)
	_heart_card.size = _heart_card.get_combined_minimum_size()
	_heart_card.position = Vector2(play_ui.size.x - _heart_card.size.x - 28, 158)
	Toy.pop_in(_heart_card, 0.05)
	_meter = ShieldMeter.new()
	play_ui.add_child(_meter)
	_meter.position = Vector2(34, 164)
	_meter.visible = false
	_reset_player()
	hero.play(&"run")


func stop_play() -> void:
	_prompt.say("")
	_meter.visible = false
	Toy.pop_out(_heart_card)
	_shield_left = 0.0
	hero.basis = Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * HERO_SIZE)
	hero.play(&"idle")
	var at := hero.position
	cam.glide(at + Vector3(0, 4.6, 6.6), at + Vector3(0, 0.75, -0.2), 1.1, 32)
	for virus in _viruses:
		Fx.puff(world, virus.root.position + Vector3(0, 0.5, 0), 8, 0.4, virus.info.color)
		virus.root.create_tween().tween_property(virus.root, "scale", Vector3.ONE * 0.01, 0.25)


func _reset_player() -> void:
	_player.cell = PLAYER_START
	_player.next = PLAYER_START
	_player.t = 0.0
	_player.moving = false
	_player.dir = RIGHT
	_wish = RIGHT


# ---------------------------------------------------------------------------
# Kurallar
# ---------------------------------------------------------------------------

func _wrap(cell: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, COLS), cell.y)


func _tile(cell: Vector2i) -> String:
	return "1" if cell.y < 0 or cell.y >= ROWS else String(MAP[cell.y][posmod(cell.x, COLS)])


func _player_can(cell: Vector2i) -> bool:
	return not _tile(cell) in ["1", "-", "G"]


func _virus_can(cell: Vector2i, door: bool) -> bool:
	var mark := _tile(cell)
	return mark != "1" and (door or not mark in ["-", "G"])


func tick(delta: float) -> void:
	if not playing() or _caught:
		return
	if _frozen > 0.0:
		_frozen -= delta
		return
	if _shield_left > 0.0:
		_shield_left = maxf(0.0, _shield_left - delta)
		if _shield_left <= 0.0:
			for virus in _viruses:
				if virus.status == "scared":
					virus.status = "normal"
			hero.speed_scale = 1.0
	_streak_left -= delta
	if _streak_left <= 0.0:
		_streak = 0
	_move_player(delta)
	for virus in _viruses:
		_move_virus(virus, delta)
	_check_touch()


func _move_player(delta: float) -> void:
	# Tam geri dönüş için hücre sonu beklenmez.
	if _player.moving and _wish == -_player.dir:
		_player.turn_back()
	var left := delta / _step
	while left > 0.0:
		if not _player.moving:
			if _player_can(_player.cell + _wish):
				_player.start(_wrap(_player.cell + _wish), _wish)
			elif _player_can(_player.cell + _player.dir):
				_player.start(_wrap(_player.cell + _player.dir), _player.dir)
			else:
				break
		var rest := 1.0 - _player.t
		if left < rest:
			_player.t += left
			break
		left -= rest
		_player.t = 0.0
		_player.cell = _player.next
		_player.moving = false
		_arrive()
		if state != State.PLAYING:
			return


func _arrive() -> void:
	var cell := _player.cell
	if not _dots.has(cell):
		return
	var index: int = _dots[cell]
	_dots.erase(cell)
	var at := _at(cell.x, cell.y) + Vector3(0, 0.5, 0)
	if index >= 0:
		_dot_size[index] = 0.0
		Game.add_score(_points.dot, false)
		Sound.play_sfx("dot%d" % (_streak % 5), 1.0 + 0.02 * minf(_streak, 20), -5.0)
		_streak += 1
		_streak_left = 0.5
		Fx.stars(world, at, 3, 1.8, 0.12)
	else:
		_take_shield(cell, at)
	if _dots.is_empty():
		Game.add_score(_points.clear, false)
		pop_points(_points.clear, at + Vector3(0, 1, 0))
		_prompt.say("Şehir tertemiz! Bölüm geçildi!", "green", "star")
		_hide_prompt()
		Sound.play_sfx("tada")
		Fx.confetti(world, Vector3(0, 1, 0), 120, 9.0, 0.3)
		_fill_dots()


func _take_shield(cell: Vector2i, at: Vector3) -> void:
	(_shields[cell] as Node3D).visible = false
	Game.add_score(_points.shield, false)
	pop_points(_points.shield, at + Vector3(0, 0.8, 0))
	Sound.play_sfx("power")
	_shield_left = _antivirus
	_prompt.say("Kalkan açık! Virüsleri yakala!", "teal", "shield")
	_hide_prompt()
	Fx.ring(world, at, 3.4, Color("#7fe9ff"), 0.6, true)
	Fx.stars(world, at, 16, 4.0, 0.24, Color("#9af0ff"))
	hero.mood("happy", 2.0)
	hero.speed_scale = 1.25
	for virus in _viruses:
		if virus.status != "returning":
			virus.status = "scared"
			if not virus.in_den:
				virus.turn_back()
	if not _meter.visible:
		_meter.visible = true
		Toy.pop_in(_meter)


func _hide_prompt() -> void:
	after(1.5, func() -> void:
		if state == State.PLAYING and not _caught:
			_prompt.say("")
	)


func _move_virus(virus: Virus, delta: float) -> void:
	if virus.wait > 0.0:
		virus.wait -= delta
		return
	var left := delta / (_step * (2.0 if virus.status == "scared" and not virus.in_den else 1.0))
	while left > 0.0:
		if not virus.moving and not _choose(virus):
			break
		var rest := 1.0 - virus.t
		if left < rest:
			virus.t += left
			break
		left -= rest
		virus.t = 0.0
		virus.cell = virus.next
		virus.moving = false


## Virüsün bir sonraki hücresi; kişiliğine ve durumuna göre.
func _choose(virus: Virus) -> bool:
	var here := virus.cell
	if virus.in_den:
		if here.y <= DEN_EXIT.y:
			virus.in_den = false
			virus.dir = LEFT
		else:
			var way := Vector2i(signi(DEN_EXIT.x - here.x), 0) if here.x != DEN_EXIT.x else UP
			virus.start(here + way, way)
			return true
	if virus.status == "returning":
		if here == DEN_HOME:
			virus.in_den = true
			virus.wait = 4.0 * _step
			virus.status = "normal"
			Fx.puff(world, _at(here.x, here.y) + Vector3(0, 0.5, 0), 8, 0.35, virus.info.color)
			return false
		var way := _route(here, DEN_HOME)
		if way == Vector2i.ZERO:
			return false
		virus.start(_wrap(here + way), way)
		return true
	var moves: Array[Vector2i] = []
	for way in DIRS:
		if _virus_can(_wrap(here + way), false):
			moves.append(way)
	if moves.is_empty():
		return false
	var ahead := moves.filter(func(way: Vector2i) -> bool: return way != -virus.dir)
	if ahead.is_empty():
		ahead = moves
	var target := _player.nearest()
	var chosen: Vector2i = ahead[0]
	if virus.status == "scared":
		chosen = _toward(here, ahead, target, true)
	else:
		match String(virus.info.mind):
			"chase":
				chosen = _toward(here, ahead, target)
			"ambush":
				chosen = _toward(here, ahead, Vector2i(posmod(target.x + _player.dir.x * 3, COLS), clampi(target.y + _player.dir.y * 3, 0, ROWS - 1)))
			"corner":
				chosen = _toward(here, ahead, target if Vector2(here).distance_to(Vector2(target)) > 5.0 else CORNER_TARGET)
			_:
				chosen = virus.dir if virus.dir in ahead and randf() < 0.65 else ahead[randi() % ahead.size()]
	virus.start(_wrap(here + chosen), chosen)
	return true


func _toward(here: Vector2i, ways: Array, target: Vector2i, away: bool = false) -> Vector2i:
	var best: Vector2i = ways[0]
	var best_far := (_wrap(here + best) - target).length_squared()
	for i in range(1, ways.size()):
		var far := (_wrap(here + (ways[i] as Vector2i)) - target).length_squared()
		if (far > best_far) if away else (far < best_far):
			best = ways[i]
			best_far = far
	return best


## Yuvaya giden en kısa yolun ilk adımı.
func _route(from: Vector2i, goal: Vector2i) -> Vector2i:
	var first := {from: Vector2i.ZERO}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		if cell == goal:
			break
		for way in DIRS:
			var next := _wrap(cell + way)
			if first.has(next) or not _virus_can(next, true):
				continue
			first[next] = way if cell == from else first[cell]
			queue.append(next)
	return first.get(goal, Vector2i.ZERO)


func _check_touch() -> void:
	var me := _player.spot()
	for virus in _viruses:
		if virus.status == "returning":
			continue
		var it := virus.spot()
		if Vector2(me.x - it.x, me.y - it.y).length() > TOUCH:
			continue
		if virus.status == "scared":
			_catch(virus)
		else:
			_on_hit(virus)
			return


func _catch(virus: Virus) -> void:
	virus.status = "returning"
	var before := Game.group_score(group_key)
	Game.add_score(_points.virus, false)
	var at := virus.root.position + Vector3(0, 0.6, 0)
	pop_points(Game.group_score(group_key) - before, at + Vector3(0, 0.8, 0))
	Sound.play_sfx("eat")
	Sound.play_sfx("coin", 1.1, -4.0)
	Fx.puff(world, at, 14, 0.45, virus.info.color, 2.6)
	Fx.stars(world, at, 16, 4.6, 0.26)
	Fx.ring(world, at, 1.7, Color.WHITE, 0.45)
	cam.shake(0.16, 0.25)
	_prompt.say("%s temizlendi!" % String(virus.info.name), "green", "check")
	_hide_prompt()
	_frozen = 0.16


func _on_hit(virus: Virus) -> void:
	_caught = true
	_lives -= 1
	Sound.play_sfx("hurt")
	cam.shake(0.5, 0.5)
	Fx.puff(world, hero.position + Vector3(0, 0.6, 0), 14, 0.4, virus.info.color, 2.8)
	hero.mood("dizzy", 1.4)
	hero.play(&"dizzy")
	if _lives < _hearts.size():
		var heart := _hearts[_lives]
		heart.pivot_offset = heart.size * 0.5
		heart.texture = Toy.icon_texture("heart_off")
		Toy.bump(heart, 1.5, 0.5)
	if _lives <= 0:
		_prompt.say("Canlar bitti!", "red", "heart_off")
		after(1.3, complete_turn)
	else:
		_prompt.say("Dikkat! Virüse yakalandın!", "red", "close")
		after(1.0, _respawn)


func _respawn() -> void:
	if state != State.PLAYING:
		return
	var swap := hero.create_tween()
	swap.tween_property(hero, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	swap.tween_callback(func() -> void:
		_reset_player()
		for virus in _viruses:
			Fx.puff(world, virus.root.position + Vector3(0, 0.5, 0), 6, 0.35, virus.info.color)
			_send_home(virus)
		hero.position = _at(PLAYER_START.x, PLAYER_START.y)
		Fx.stars(world, hero.position + Vector3(0, 0.8, 0), 12, 3.4, 0.2)
		Sound.play_sfx("pop")
	)
	swap.tween_property(hero, "scale", Vector3.ONE * HERO_SIZE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	swap.tween_callback(func() -> void:
		if state != State.PLAYING:
			return
		_prompt.say("")
		hero.mood("normal")
		hero.play(&"run")
		_caught = false
	)


# ---------------------------------------------------------------------------
# Giriş
# ---------------------------------------------------------------------------

func play_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		var keys := {KEY_UP: UP, KEY_W: UP, KEY_DOWN: DOWN, KEY_S: DOWN, KEY_LEFT: LEFT, KEY_A: LEFT, KEY_RIGHT: RIGHT, KEY_D: RIGHT}
		if keys.has(event.keycode):
			_wish = keys[event.keycode]
	elif event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		_steer(event.position)


## Fare ya da parmak kahramanın hangi yanındaysa o yöne gider.
func _steer(point: Vector2) -> void:
	var hit: Variant = cam.on_ground(point, 0.3)
	if hit == null:
		return
	var off := Vector2(hit.x - hero.position.x, hit.z - hero.position.z)
	if maxf(absf(off.x), absf(off.y)) < 0.45:
		return
	if absf(off.x) > absf(off.y):
		_wish = RIGHT if off.x > 0.0 else LEFT
	else:
		_wish = DOWN if off.y > 0.0 else UP


# ---------------------------------------------------------------------------
# Görüntü
# ---------------------------------------------------------------------------

## Yürüyüş yönüne dönük; yanlarda yüzü kameradan tamamen kaçmaz.
func _yaw(way: Vector2i) -> float:
	match way:
		LEFT: return -1.25
		RIGHT: return 1.25
		UP: return PI
	return 0.0


func _stand(yaw: float, size: float) -> Basis:
	return Basis(Vector3.RIGHT, -LEAN_BACK).scaled(Vector3.ONE * size) * Basis(Vector3.UP, yaw)


func ambient(delta: float) -> void:
	_time += delta
	_drive(delta)
	for i in _dot_spots.size():
		var cell := _dot_spots[i]
		var goal := 1.0 if _dots.has(cell) else 0.0
		_dot_size[i] = move_toward(_dot_size[i], goal, delta * (2.4 if goal > 0.0 else 12.0))
		var wave := sin(_time * 3.2 + (cell.x + cell.y) * 0.55)
		var basis := Basis(Vector3.UP, _time * 1.4 + cell.x).scaled(Vector3.ONE * maxf(0.001, _dot_size[i]) * (0.94 + 0.10 * wave))
		_dot_field.set_instance_transform(i, Transform3D(basis, _at(cell.x, cell.y) + Vector3(0, 0.36 + 0.05 * wave, 0)))
	for cell: Vector2i in _shields:
		var shield: Node3D = _shields[cell]
		shield.rotation = Vector3(-0.75, sin(_time * 2.2 + cell.x) * 0.5, 0)
		shield.position.y = 0.62 + 0.08 * sin(_time * 3.0 + cell.y)
		shield.scale = Vector3.ONE * (1.25 + 0.10 * sin(_time * 4.0))
	if state == State.PLAYING:
		_show_player(delta)
		for virus in _viruses:
			_show_virus(virus, delta)
		if _meter.visible:
			_meter.left = _shield_left / _antivirus
			_meter.warning = _shield_left < WARNING
			if _shield_left <= 0.0:
				_meter.visible = false
	else:
		for virus in _viruses:
			virus.model.position.y = absf(sin(_time * 4.0 + virus.phase)) * 0.12
	var on := _shield_left > 0.0 and (_shield_left > WARNING or fmod(_shield_left, 0.4) > 0.14)
	_bubble_size = lerpf(_bubble_size, 1.0 if on else 0.0, 1.0 - exp(-delta * 12.0))
	_bubble.visible = _bubble_size > 0.02
	_bubble.position = hero.position + Vector3(0, 0.62, 0)
	_bubble.scale = Vector3.ONE * (0.92 * _bubble_size + 0.03 * sin(_time * 6.0))
	_halo.position = hero.position + Vector3(0, 1.3, 0.4)
	_halo.light_energy = 1.6 * _bubble_size


func _show_player(delta: float) -> void:
	if _caught:
		return
	var spot := _player.spot()
	hero.position = _at(spot.x, spot.y)
	_player.yaw = lerp_angle(_player.yaw, _yaw(_player.dir), 1.0 - exp(-delta * 16.0))
	hero.basis = _stand(_player.yaw, HERO_SIZE * maxf(0.02, spot.z))
	var walking := _player.moving or _frozen > 0.0
	if walking and hero.anim != &"run":
		hero.play(&"run")
	elif not walking and hero.anim == &"run":
		hero.play(&"idle")


func _show_virus(virus: Virus, delta: float) -> void:
	var spot := virus.spot()
	virus.root.position = _at(spot.x, spot.y)
	var bounce := absf(sin(_time * (9.0 if virus.status == "scared" else 6.5) + virus.phase))
	virus.model.position.y = bounce * 0.10 + (0.25 if virus.status == "returning" else 0.0)
	virus.model.scale = Vector3(1.0 + 0.05 * (1.0 - bounce), 0.95 + 0.08 * bounce, 1.0 + 0.05 * (1.0 - bounce))
	virus.yaw = lerp_angle(virus.yaw, 0.0 if virus.wait > 0.0 else _yaw(virus.dir), 1.0 - exp(-delta * 12.0))
	virus.root.basis = _stand(virus.yaw, VIRUS_SIZE * maxf(0.02, spot.z))
	virus.model.rotation.z = 0.10 * sin(_time * 26.0) if virus.status == "scared" else 0.06 * sin(_time * 5.0 + virus.phase)
	var look := virus.status
	if look == "scared" and _shield_left < WARNING and fmod(_shield_left, 0.4) < 0.2:
		look = "warning"
	if look == virus.look:
		return
	virus.look = look
	for part in virus.shell:
		# Yakalanan virüsün yalnız gözleri yuvaya döner.
		part.layers = 0 if look == "returning" else 1
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if look == "returning" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		part.material_override = _frost if look == "scared" else (_frost_warning if look == "warning" else null)
	if virus.brows != null:
		virus.brows.visible = look == "normal"


## Deneme aracı: bir virüsü yakalatır ya da kahramana çarptırır.
func test_answer(good: bool) -> void:
	for virus in _viruses:
		if virus.in_den or virus.status == "returning":
			continue
		if good:
			_catch(virus)
		else:
			_on_hit(virus)
		return
