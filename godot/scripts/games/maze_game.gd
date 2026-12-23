class_name MazeGame
extends Level
## Virüs Avı, oyuncak şehirde: parmağını kaydırarak koş, veri parçalarını topla. Antivirüs
## güncellemesi paraşütle iner; içindeki kalkanı alınca virüsler solup küçülür ve kaçar. Yakaladığın
## virüs balona kapanıp çatıların üstünden karantinaya uçar. Virüs değerse yalnızca başın döner;
## can ve kaybetme yoktur.

const COLS := 15
const ROWS := 11
## 1 duvar, . veri, - karantina kapısı, G karantina, 3 başlangıç, boşluk tünel ağzı
const MAP := [
	"111111111111111",
	"1......1......1",
	"1.11.1.1.1.11.1",
	"1.............1",
	"1.11.11111.11.1",
	" ....1GGG1.... ",
	"1.11.11-11.11.1",
	"1.............1",
	"1.11.1.1.1.11.1",
	"1......3......1",
	"111111111111111",
]
const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)
const LEFT := Vector2i(-1, 0)
const RIGHT := Vector2i(1, 0)
const DIRS: Array[Vector2i] = [UP, DOWN, LEFT, RIGHT]
const PLAYER_START := Vector2i(7, 9)
const DOOR := Vector2i(7, 6)
const DEN_EXIT := Vector2i(7, 7)
const CORNER_TARGET := Vector2i(13, 1)
## aside: dört virüs birlikteyken üç gözlü karantinada yan yana durabilmeleri için kayma
const VIRUSES := [
	{"mind": "patrol", "spawn": Vector2i(7, 5), "delay": 0, "color": Color("#ffab2e"), "aside": -0.39},
	{"mind": "chase", "spawn": Vector2i(6, 5), "delay": 10, "color": Color("#ff5a52"), "aside": -0.17},
	{"mind": "ambush", "spawn": Vector2i(8, 5), "delay": 20, "color": Color("#a45bff"), "aside": 0.17},
	{"mind": "corner", "spawn": Vector2i(7, 5), "delay": 30, "color": Color("#25c7b0"), "aside": 0.39},
]
## Kalkanın inebileceği kavşaklar; ilki hep ilk sıradakine iner.
const DROPS: Array[Vector2i] = [
	Vector2i(10, 7), Vector2i(4, 7), Vector2i(4, 3), Vector2i(10, 3), Vector2i(4, 5), Vector2i(10, 5),
	Vector2i(1, 3), Vector2i(13, 3), Vector2i(1, 7), Vector2i(13, 7),
]
const NOWHERE := Vector2i(-9, -9)
const FALL_TIME := 1.9
const FALL_HEIGHT := 7.5
## Balondaki virüsün karantinaya uçuş süresi
const RIDE_TIME := 1.15
const VIEW_TILT := 55.0
const VIEW_FAR := 19.4
const HERO_SIZE := 1.02
const VIRUS_SIZE := 1.16
## Yukarıdan bakışta yüzler görünsün diye karakterler geriye yatar.
const LEAN_BACK := 0.40
const TOUCH := 0.60
const WARNING := 2.4
const MINT := Color("#3df0ae")
const SWIPE := 34.0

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
	var bubble: MeshInstance3D
	## Yakalanabilir virüsün ayağındaki halka
	var mark: MeshInstance3D
	## Balonun ve halkanın açılıp kapanışı (0..1)
	var bubble_size := 0.0
	var mark_size := 0.0
	var pale: StandardMaterial3D
	var in_den := true
	var wait := 0.0
	## normal: dolaşır, scared: solar ve kaçar, caught: balonda uçar, locked: karantinada bekler
	var status := "normal"
	var look := ""
	var phase := 0.0
	var size := 1.0
	var aside := 0.0
	## Kahramana değdikten sonra uzaklaştığı süre
	var flee := 0.0
	var from := Vector3.ZERO
	var ride := 0.0

	func enter_den() -> void:
		cell = info.spawn
		next = cell
		dir = Vector2i(0, 1)
		t = 0.0
		moving = false
		in_den = true
		flee = 0.0


var _step := 0.21
var _virus_step := 0.32
var _shield_time := 8.0
var _player := Mover.new()
var _wish := RIGHT
var _viruses: Array[Virus] = []
var _shield_left := 0.0
var _frozen := 0.0
var _dizzy := 0.0
var _safe := 0.0
var _dots := {}
var _dot_spots: Array[Vector2i] = []
var _dot_field: MultiMesh
var _dot_size: Array[float] = []
var _parcel: Node3D
var _parcel_shield: Node3D
var _chute: Node3D
var _beacon: MeshInstance3D
var _target: MeshInstance3D
var _parcel_cell := NOWHERE
## Paketin göründüğü yer ve büyüklüğü: alınınca olduğu yerde küçülerek kaybolur.
var _parcel_spot := Vector2i.ZERO
var _parcel_size := 0.0
## 1: gökte, 0: yerde
var _fall := 0.0
var _next_drop := 0.4
var _drops := 0
var _gate_arm: Node3D
var _gate_open := 0.0
var _combo := 0
var _combo_left := 0.0
var _time := 0.0
var _bubble: MeshInstance3D
var _halo: OmniLight3D
var _bubble_size := 0.0
var _gauge: RingGauge
var _gauge_on := false
## Kahramanın kameraya doğru yatışı: şehre inince yavaşça yatar.
var _lean := 0.0
var _roads: Array[Dictionary] = []
var _swipe_from := Vector2.INF
var _swiped := false


func setup() -> void:
	follows_finger = true
	goal = 54.0 + 6.0 * skill
	time_limit = 80.0
	_step = 0.225 - 0.008 * skill
	_virus_step = _step * [1.55, 1.42, 1.30, 1.20, 1.10][skill - 1]
	_shield_time = 9.0 - 0.5 * skill


func build_world() -> void:
	Look.apply(world, "city", {"shadow_distance": 42.0})
	_build_city()
	_build_dots()
	_build_parcel()
	for i in int([2, 3, 3, 4, 4][skill - 1]):
		_viruses.append(_make_virus(VIRUSES[i]))
	for virus in _viruses:
		virus.aside = _aside(virus)
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.5
	hero.position = Vector3(-3.4, 0, 7.4)
	hero.rotation.y = 0.35
	_player.root = hero
	_bubble = _make_bubble(world, Color("#66e6ff"))
	_halo = OmniLight3D.new()
	_halo.light_color = Color("#7fe4ff")
	_halo.light_energy = 0.0
	_halo.omni_range = 4.0
	world.add_child(_halo)
	# Hazırlıkta virüsler kartın iki yanındaki çatılarda dizilir.
	for i in _viruses.size():
		_viruses[i].root.position = [Vector3(-1.0, 0.72, 5.0), Vector3(6.4, 0.72, 5.0), Vector3(7.4, 0.72, 2.2), Vector3(-6.6, 0.72, 2.6)][i]
		_viruses[i].root.rotation.y = [-0.22, -0.42, -0.5, 0.3][i]
		_viruses[i].root.scale = Vector3.ONE * 1.6
	cam.place(Vector3(0.6, 4.2, 16.6), Vector3(0.4, 2.0, 3.4), 34)
	cam.sway = 0.1


func _make_bubble(parent: Node, color: Color) -> MeshInstance3D:
	var globe := SphereMesh.new()
	globe.radius = 1.0
	globe.height = 2.0
	globe.radial_segments = 32
	globe.rings = 16
	var bubble := Shapes.instance(parent, globe, Decor.shader("bubble", {"color": color}))
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false
	return bubble


func _at(x: float, y: float) -> Vector3:
	return Vector3(x - (COLS - 1) * 0.5, 0.0, y - (ROWS - 1) * 0.5)


func _build_city() -> void:
	Decor.plane(world, Vector2(150, 130), Vector3(0, 0, -10), Decor.shader("city_ground", {"half_size": Vector2(7.5, 5.5)}))
	Decor.put(world, "city_blocks", Vector3.ZERO)
	# Karantina merkezi: koyu zemin, kapısında bariyer, arka çatısında tabela.
	var plate := BoxMesh.new()
	plate.size = Vector3(3.0, 0.03, 1.0)
	Shapes.instance(world, plate, Assets.tinted("satin", Color("#0d6a78")), Vector3(0, 0.015, 0.0))
	var gate := Decor.put(world, "boom_gate", _at(DOOR.x, DOOR.y) + Vector3(-0.60, 0, 0.62))
	_gate_arm = gate.find_child("Arm", true, false) as Node3D
	var sign_board := TextBoard.create("KARANTİNA", {"width": 2.9, "letter": 0.42, "min_height": 0.52, "pad": 0.12, "color": Color("#12a876"), "ink": Color.WHITE, "depth": 0.12, "radius": 0.18})
	sign_board.position = _at(7, 4) + Vector3(0, 0.96, 0.02)
	sign_board.rotation.x = -deg_to_rad(VIEW_TILT - 6.0)
	world.add_child(sign_board)
	# Tünel ağızları
	for side: float in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.62
		ring.outer_radius = 0.80
		ring.rings = 36
		ring.ring_segments = 12
		var hoop := Shapes.instance(world, ring, Assets.tinted("gloss", Pal.GOLD), Vector3(7.62 * side, 0.55, 0))
		hoop.rotation.z = PI * 0.5
		var disc := QuadMesh.new()
		disc.size = Vector2(1.36, 1.36)
		var swirl := Shapes.instance(world, disc, Decor.shader("portal"), Vector3(7.60 * side, 0.55, 0))
		swirl.rotation.y = PI * 0.5
		swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Çevredeki yüksek binalar
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var kinds := ["tower_a", "tower_b", "tower_c"]
	for side: float in [-1.0, 1.0]:
		for row in 6:
			Decor.put(world, kinds[(row + (1 if side > 0 else 0)) % 3], Vector3(side * (14.2 + rng.randf() * 0.8), 0, -10.0 + 3.7 * row), rng.randi_range(0, 3) * 90.0, rng.randf_range(1.05, 1.35))
			Decor.put(world, kinds[(row + 2) % 3], Vector3(side * (18.4 + rng.randf()), 0, -11.6 + 4.1 * row), rng.randi_range(0, 3) * 90.0, rng.randf_range(1.3, 1.8))
	for i in 10:
		Decor.put(world, kinds[i % 3], Vector3(-13.5 + 3.0 * i, 0, -12.4 - rng.randf()), rng.randi_range(0, 3) * 90.0, rng.randf_range(1.0, 1.35))
		Decor.put(world, kinds[(i + 1) % 3], Vector3(-18.0 + 4.0 * i, 0, -17.0 - rng.randf() * 2.0), rng.randi_range(0, 3) * 90.0, rng.randf_range(1.5, 2.2))
	for spot: Vector3 in [Vector3(-12.6, 0, -8), Vector3(-12.4, 0, -1.6), Vector3(-12.5, 0, 4.6), Vector3(12.6, 0, -5), Vector3(12.4, 0, 1.8), Vector3(12.6, 0, 7.2), Vector3(-7, 0, -10.8), Vector3(5.5, 0, -10.6), Vector3(0.6, 0, -10.9)]:
		Decor.put(world, ["tree_a", "tree_pink", "tree_b"][rng.randi() % 3], spot, rng.randf() * 360.0, rng.randf_range(0.8, 1.0))
	for spot: Vector3 in [Vector3(-8.2, 0, -6.2), Vector3(8.2, 0, -6.2), Vector3(-8.2, 0, 2.6), Vector3(8.2, 0, 2.6), Vector3(-8.2, 0, 6.4), Vector3(8.2, 0, 6.4), Vector3(-2.9, 0, -6.1), Vector3(2.9, 0, -6.1)]:
		Decor.put(world, "lamp_post", spot, 0, 0.72)
	# Trafik: yan yollar ve arka yol
	var paints := [Color("#ff5a6e"), Color("#ffc93a"), Color("#4aa8ff"), Color("#5fdc7a"), Color("#ff8fd0"), Color("#ffffff")]
	for i in 10:
		var car := Decor.put(world, "car", Vector3.ZERO, 0, 1.35)
		Assets.tint_model(car, paints[i % paints.size()], "gloss")
		_roads.append({"car": car, "lane": i % 6, "at": rng.randf() * 34.0 + i * 3.1, "speed": 2.6 + 0.5 * (i % 3)})
	_drive(0.0)
	Decor.clouds(world, 8, Vector3(-34, 10, -46), Vector3(34, 17, -34), 2.0, 3.4, 0.3)
	Fx.ambient(world, Vector3(0, 1.6, 0), Vector3(10, 1.2, 7), 26, 0.09, Color("#ffeaa8"))


## Arabalar şeritlerinde döner: 0-3 yan yollar, 4-5 arka yol.
func _drive(delta: float) -> void:
	for road in _roads:
		road.at = fmod(road.at + road.speed * delta, 38.0)
		var s: float = road.at - 19.0
		var car: Node3D = road.car
		match int(road.lane):
			0: car.position = Vector3(-9.5, 0, s); car.rotation.y = 0.0
			1: car.position = Vector3(-11.0, 0, -s); car.rotation.y = PI
			2: car.position = Vector3(11.0, 0, s); car.rotation.y = 0.0
			3: car.position = Vector3(9.5, 0, -s); car.rotation.y = PI
			4: car.position = Vector3(s, 0, -7.5); car.rotation.y = PI * 0.5
			5: car.position = Vector3(-s, 0, -9.0); car.rotation.y = -PI * 0.5


func _build_dots() -> void:
	for y in ROWS:
		for x in COLS:
			if MAP[y][x] == ".":
				_dot_spots.append(Vector2i(x, y))
	_dot_field = MultiMesh.new()
	_dot_field.transform_format = MultiMesh.TRANSFORM_3D
	_dot_field.mesh = Assets.mesh("bit_dot")
	_dot_field.instance_count = _dot_spots.size()
	var field := MultiMeshInstance3D.new()
	field.multimesh = _dot_field
	field.material_override = Assets.glowing("gloss", Color("#ffd93b"), 0.55)
	field.lod_bias = Assets.DETAIL
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(field)
	_dot_size.resize(_dot_spots.size())
	_dot_size.fill(0.0)
	_fill_dots()


func _fill_dots() -> void:
	_dots.clear()
	for i in _dot_spots.size():
		_dots[_dot_spots[i]] = i


## Güncelleme paketi: paraşüte asılı kalkan ve ineceği yeri uzaktan gösteren ışık sütunu.
func _build_parcel() -> void:
	_parcel = Node3D.new()
	world.add_child(_parcel)
	_parcel_shield = Decor.put(_parcel, "power_shield", Vector3.ZERO, 0, 1.25)
	_chute = Decor.put(_parcel, "parachute", Vector3.ZERO, 0, 1.15)
	var column := CylinderMesh.new()
	column.top_radius = 0.62
	column.bottom_radius = 0.46
	column.height = 4.4
	column.radial_segments = 28
	column.rings = 1
	column.cap_top = false
	column.cap_bottom = false
	_beacon = Shapes.instance(world, column, Decor.shader("beacon", {"color": MINT}))
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_target = _make_hoop(0.58, 0.72)
	_parcel.visible = false
	_beacon.visible = false


## Yerde duran ışıklı halka.
func _make_hoop(inner: float, outer: float) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 32
	torus.ring_segments = 6
	var hoop := Shapes.instance(world, torus, Assets.tinted("emit", MINT))
	hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hoop.visible = false
	return hoop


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
	virus.pale = Decor.solid((info.color as Color).lerp(Color.WHITE, 0.62), 0.3)
	virus.pale.emission_enabled = true
	virus.pale.emission = info.color
	virus.pale.emission_energy_multiplier = 0.22
	virus.bubble = _make_bubble(world, MINT)
	virus.mark = _make_hoop(0.44, 0.56)
	virus.phase = randf() * TAU
	virus.enter_den()
	virus.wait = float(info.delay) * _step + 0.8
	return virus


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

## Kamera kahramanı izler ama şehrin dışına taşmaz.
func _aim() -> Vector3:
	return Vector3(clampf(hero.position.x * 0.42, -2.2, 2.2), 0, clampf(hero.position.z * 0.62 + 0.1, -1.9, 1.7))


func _offset() -> Vector3:
	var tilt := deg_to_rad(VIEW_TILT)
	return Vector3(0, sin(tilt), cos(tilt)) * VIEW_FAR


func go_to_play_view(seconds: float) -> void:
	var start := _at(PLAYER_START.x, PLAYER_START.y)
	var aim := Vector3(0, 0, clampf(start.z * 0.62 + 0.1, -1.9, 1.7))
	cam.glide(aim + _offset(), aim, seconds + 0.6, 28)
	hero.play_once(&"jump", 0.4)
	after(0.35, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(start, 2.4, 0.7, Vector3(0.7, 0, 1))
		hero.create_tween().tween_property(hero, "scale", Vector3.ONE * HERO_SIZE, 0.7)
	)
	# Virüsler sırayla karantinaya zıplar.
	for i in _viruses.size():
		after(0.2 + 0.22 * i, _jump_home.bind(_viruses[i]))


func _jump_home(virus: Virus) -> void:
	Sound.play_sfx("boing", 0.9 + 0.1 * _viruses.find(virus), -5.0)
	var from := virus.root.position
	var turn := virus.root.rotation.y
	var to := _nest(virus)
	var tween := virus.root.create_tween()
	tween.tween_method(func(t: float) -> void:
		virus.root.position = from.lerp(to, t) + Vector3(0, 9.0 * t * (1.0 - t), 0)
		virus.root.basis = _stand(lerpf(turn, TAU, t), lerpf(1.6, VIRUS_SIZE, t), t)
	, 0.0, 1.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _aside(virus: Virus) -> float:
	return float(virus.info.aside) if _viruses.size() == VIRUSES.size() else 0.0


## Virüsün karantinadaki yeri
func _nest(virus: Virus) -> Vector3:
	return _at(virus.info.spawn.x + _aside(virus), virus.info.spawn.y)


func start_play() -> void:
	_gauge = RingGauge.create("shield", 216).in_corner(play_ui)
	_gauge.good_when_full = true
	_gauge.visible = false
	_player.cell = PLAYER_START
	_player.next = PLAYER_START
	_player.yaw = hero.rotation.y
	_wish = RIGHT
	hero.play(&"run")


func stop_play() -> void:
	_shield_left = 0.0
	_show_gauge(false)
	_parcel_cell = NOWHERE
	hero.visible = true
	hero.play(&"idle")
	frame_hero(0.0, 0.72, 1.1, 6.0, false)
	var from := hero.basis.orthonormalized()
	hero.create_tween().tween_method(func(t: float) -> void: hero.basis = from.slerp(Basis(Vector3.UP, 0.22), t).scaled(Vector3.ONE * HERO_SIZE), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	for virus in _viruses:
		Fx.puff(world, virus.root.position + Vector3(0, 0.5, 0), 8, 0.4, virus.info.color)
		for part: Node3D in [virus.root, virus.bubble, virus.mark]:
			part.create_tween().tween_property(part, "scale", Vector3.ONE * 0.001, 0.25)


# ---------------------------------------------------------------------------
# Kurallar
# ---------------------------------------------------------------------------

func _wrap(cell: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, COLS), cell.y)


func _tile(cell: Vector2i) -> String:
	return "1" if cell.y < 0 or cell.y >= ROWS else String(MAP[cell.y][posmod(cell.x, COLS)])


## Sokak mı? Duvara ve karantinaya kimse kendi isteğiyle giremez.
func _open(cell: Vector2i) -> bool:
	return not _tile(cell) in ["1", "-", "G"]


func tick(delta: float) -> void:
	_safe = maxf(0.0, _safe - delta)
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
	_move_parcel(delta)
	if not playing():
		return
	_combo_left -= delta
	if _combo_left <= 0.0:
		_combo = 0
	if _dizzy > 0.0:
		_dizzy -= delta
		if _dizzy <= 0.0:
			hero.mood("normal")
			hero.play(&"run")
	else:
		_move_player(delta)
	for virus in _viruses:
		_move_virus(virus, delta)
	if playing():
		_check_touch()


func _move_player(delta: float) -> void:
	# Tam geri dönüş için hücre sonu beklenmez.
	if _player.moving and _wish == -_player.dir:
		_player.turn_back()
	var left := delta / _step
	while left > 0.0:
		if not _player.moving:
			if _open(_player.cell + _wish):
				_player.start(_wrap(_player.cell + _wish), _wish)
			elif _open(_player.cell + _player.dir):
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
		if not playing():
			return


func _arrive() -> void:
	var cell := _player.cell
	if not _dots.has(cell):
		return
	var at := _at(cell.x, cell.y) + Vector3(0, 0.5, 0)
	_dot_size[_dots[cell]] = 0.0
	_dots.erase(cell)
	Sound.play_sfx("dot%d" % (_combo % 5), 1.0 + 0.02 * minf(_combo, 20), -5.0)
	_combo += 1
	_combo_left = 0.5
	Fx.stars(world, at, 3, 1.8, 0.12)
	gain(1.0)
	if _dots.is_empty() and playing():
		Voice.say("maze_done")
		Sound.play_sfx("tada")
		Fx.confetti(world, Vector3(0, 1, 0), 120, 9.0, 0.3)
		gain(6.0, at, 3)
		_fill_dots()


## Paket gökten iner; alınmazsa yerinde bekler, kalkanın süresi bitince yenisi yola çıkar.
func _move_parcel(delta: float) -> void:
	if _parcel_cell != NOWHERE:
		if _fall > 0.0:
			_fall = maxf(0.0, _fall - delta / FALL_TIME)
			if _fall <= 0.0:
				_land()
		else:
			var me := _player.spot()
			if Vector2(me.x - _parcel_cell.x, me.y - _parcel_cell.y).length() < 0.5:
				_take_shield(_at(_parcel_cell.x, _parcel_cell.y) + Vector3(0, 0.5, 0))
	elif _shield_left <= 0.0:
		_next_drop -= delta
		if _next_drop <= 0.0:
			_send_parcel()


func _send_parcel() -> void:
	var here := _player.nearest()
	var spots: Array[Vector2i] = DROPS.filter(func(cell: Vector2i) -> bool: return Vector2(cell).distance_to(Vector2(here)) > 3.5)
	_parcel_cell = DROPS[0] if _drops == 0 else spots.pick_random()
	_drops += 1
	_fall = 1.0
	_parcel_spot = _parcel_cell
	_parcel_size = 0.0
	_beacon.position = _at(_parcel_cell.x, _parcel_cell.y) + Vector3(0, 2.2, 0)
	_target.position = _at(_parcel_cell.x, _parcel_cell.y) + Vector3(0, 0.06, 0)
	_chute.visible = true
	_chute.scale = Vector3.ONE * 1.15
	_chute.position = Vector3.ZERO
	Sound.play_sfx("whoosh", 0.8, -4.0)
	Voice.say("maze_update")


func _land() -> void:
	var at := _at(_parcel_cell.x, _parcel_cell.y)
	Sound.play_sfx("land", 1.1, -4.0)
	Fx.ring(world, at + Vector3(0, 0.1, 0), 1.7, MINT, 0.5, true)
	Fx.puff(world, at + Vector3(0, 0.2, 0), 8, 0.3, Color.WHITE)
	var tween := _chute.create_tween()
	tween.tween_property(_chute, "scale", Vector3(1.5, 0.14, 1.5), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_chute, "scale", Vector3.ONE * 0.001, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(_chute.hide)


func _show_gauge(on: bool) -> void:
	if on == _gauge_on:
		return
	_gauge_on = on
	if on:
		_gauge.visible = true
		Toy.pop_in(_gauge)
	else:
		Toy.pop_out(_gauge)


func _take_shield(at: Vector3) -> void:
	_parcel_cell = NOWHERE
	_next_drop = 1.6 + 0.8 * skill
	Sound.play_sfx("power")
	Sound.buzz(35)
	Voice.say("maze_shield")
	_shield_left = _shield_time
	Fx.ring(world, at, 3.4, MINT, 0.6, true)
	Fx.stars(world, at, 16, 4.0, 0.24, Color("#9af0ff"))
	hero.mood("happy", 2.0)
	hero.speed_scale = 1.25
	for virus in _viruses:
		if virus.status == "normal":
			virus.status = "scared"
			if not virus.in_den:
				virus.turn_back()
	_show_gauge(true)
	gain(2.0, at)


func _move_virus(virus: Virus, delta: float) -> void:
	if virus.status == "caught":
		virus.ride += delta / RIDE_TIME
		if virus.ride >= 1.0:
			_lock_up(virus)
		return
	virus.flee = maxf(0.0, virus.flee - delta)
	if virus.wait > 0.0:
		virus.wait -= delta
		# Kalkan açıkken karantinadan kimse çıkmaz: kalkanlı çocuğa virüs değemez.
		if virus.status == "locked" and _shield_left > 0.0:
			virus.wait = maxf(virus.wait, 1.0)
		if virus.wait <= 0.0 and virus.status == "locked":
			virus.status = "normal"
			Sound.play_sfx("pop", 0.8, -8.0)
			Fx.puff(world, virus.root.position + Vector3(0, 0.5, 0), 8, 0.32, MINT)
		return
	var left := delta / (_virus_step * (1.7 if virus.status == "scared" and not virus.in_den else 1.0))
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
		if here.y >= DEN_EXIT.y:
			virus.in_den = false
			virus.dir = LEFT if randf() < 0.5 else RIGHT
		else:
			var way := Vector2i(signi(DEN_EXIT.x - here.x), 0) if here.x != DEN_EXIT.x else DOWN
			virus.start(here + way, way)
			return true
	var moves: Array[Vector2i] = []
	for way in DIRS:
		if _open(_wrap(here + way)):
			moves.append(way)
	if moves.is_empty():
		return false
	var ahead := moves.filter(func(way: Vector2i) -> bool: return way != -virus.dir)
	if ahead.is_empty():
		ahead = moves
	var target := _player.nearest()
	var chosen: Vector2i = ahead[0]
	if virus.status == "scared" or virus.flee > 0.0:
		chosen = _toward(here, ahead, target, true)
	else:
		match String(virus.info.mind):
			"chase":
				# Küçükler için kovalayan virüs de arada şaşırır.
				chosen = _toward(here, ahead, target) if randf() < 0.55 + 0.09 * skill else ahead.pick_random()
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


## Hedeflerin en yakınına giden kısa yolun ilk adımı (yol yoksa sıfır).
func _first_step(from: Vector2i, goals: Dictionary) -> Vector2i:
	var first := {from: Vector2i.ZERO}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		if goals.has(cell) and cell != from:
			return first[cell]
		for way in DIRS:
			var next := _wrap(cell + way)
			if not first.has(next) and _open(next):
				first[next] = way if cell == from else first[cell]
				queue.append(next)
	return Vector2i.ZERO


func _check_touch() -> void:
	var me := _player.spot()
	for virus in _viruses:
		if virus.status == "caught" or virus.status == "locked":
			continue
		var it := virus.spot()
		if Vector2(me.x - it.x, me.y - it.y).length() > TOUCH:
			continue
		if virus.status == "scared":
			_catch(virus)
		elif _safe <= 0.0:
			_bump_into(virus)
			return


## Yakalanan virüs balona kapanır ve karantinaya uçar.
func _catch(virus: Virus) -> void:
	virus.status = "caught"
	virus.from = virus.root.position
	virus.ride = 0.0
	var at := virus.root.position + Vector3(0, 0.6, 0)
	Sound.play_sfx("eat")
	Sound.play_sfx("coin", 1.1, -4.0)
	Sound.buzz(40)
	Fx.puff(world, at, 14, 0.45, virus.info.color, 2.6)
	Fx.stars(world, at, 16, 4.6, 0.26)
	Fx.ring(world, at, 1.7, Color.WHITE, 0.45)
	cam.shake(0.12, 0.25)
	_frozen = 0.14
	gain(4.0, at, 2)


func _lock_up(virus: Virus) -> void:
	virus.enter_den()
	virus.status = "locked"
	virus.wait = 6.4 - 0.6 * skill
	virus.aside = _aside(virus)
	Sound.play_sfx("pop", 1.2, -2.0)
	Voice.chirp("maze_caught")
	Fx.ring(world, _nest(virus) + Vector3(0, 0.5, 0), 1.3, MINT, 0.4)
	Fx.stars(world, _nest(virus) + Vector3(0, 0.6, 0), 8, 3.0, 0.2, MINT)


## Virüs değdi: kahramanın başı döner, virüs kıkırdayıp uzaklaşır.
func _bump_into(virus: Virus) -> void:
	miss()
	_dizzy = 1.1
	_safe = 3.6
	virus.flee = 3.0
	virus.turn_back()
	Sound.play_sfx("hurt")
	Sound.play_sfx("giggle", 1.25, -5.0)
	if mistakes % 2 == 1:
		Voice.say("maze_hit")
	Fx.puff(world, hero.position + Vector3(0, 0.6, 0), 14, 0.4, virus.info.color, 2.8)
	hero.mood("dizzy", 1.2)
	hero.play(&"dizzy")


# ---------------------------------------------------------------------------
# Dokunma: kaydırma yön verir, dokunma o yana koşturur
# ---------------------------------------------------------------------------

func press(_id: int, at: Vector2) -> void:
	_swipe_from = at
	_swiped = false


func drag(_id: int, at: Vector2) -> void:
	if _swipe_from == Vector2.INF:
		_swipe_from = at
	var way := at - _swipe_from
	if maxf(absf(way.x), absf(way.y)) < SWIPE:
		return
	_swipe_from = at
	_swiped = true
	_turn(way)


func release(_id: int, at: Vector2) -> void:
	var tapped := not _swiped and _swipe_from != Vector2.INF and at != Vector2.INF
	_swipe_from = Vector2.INF
	if not tapped:
		return
	var hit: Variant = cam.on_ground(at, 0.3)
	if hit != null:
		var off := Vector2(hit.x - hero.position.x, hit.z - hero.position.z)
		if off.length() > 0.5:
			_turn(off)


func _turn(way: Vector2) -> void:
	if absf(way.x) > absf(way.y):
		_wish = RIGHT if way.x > 0.0 else LEFT
	else:
		_wish = DOWN if way.y > 0.0 else UP


func key_down(key: Key) -> void:
	var keys := {KEY_UP: UP, KEY_W: UP, KEY_DOWN: DOWN, KEY_S: DOWN, KEY_LEFT: LEFT, KEY_A: LEFT, KEY_RIGHT: RIGHT, KEY_D: RIGHT}
	if keys.has(key):
		_wish = keys[key]


## El işareti, inen kalkana ya da en yakın veriye doğru kaydırma hareketi yapar.
func later_paints() -> Array[Material]:
	return [_viruses[0].pale]


func hint_spot() -> Variant:
	if _player.moving:
		return null
	var way := _first_step(_player.cell, {_parcel_cell: true} if _parcel_cell != NOWHERE else _dots)
	if way == Vector2i.ZERO:
		return null
	return cam.to_screen(hero.position) + Vector2(way) * (60.0 + 220.0 * fmod(_time * 0.8, 1.0))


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


func _stand(yaw: float, size: float, lean: float = 1.0) -> Basis:
	return Basis(Vector3.RIGHT, -LEAN_BACK * lean).scaled(Vector3.ONE * size) * Basis(Vector3.UP, yaw)


func ambient(delta: float) -> void:
	_time += delta
	_drive(delta)
	for i in _dot_spots.size():
		var cell := _dot_spots[i]
		var full := 1.0 if _dots.has(cell) else 0.0
		_dot_size[i] = move_toward(_dot_size[i], full, delta * (2.4 if full > 0.0 else 12.0))
		var wave := sin(_time * 3.2 + (cell.x + cell.y) * 0.55)
		var basis := Basis(Vector3.UP, _time * 1.4 + cell.x).scaled(Vector3.ONE * maxf(0.001, _dot_size[i]) * (1.02 + 0.10 * wave))
		_dot_field.set_instance_transform(i, Transform3D(basis, _at(cell.x, cell.y) + Vector3(0, 0.36 + 0.05 * wave, 0)))
	_swing_parcel(delta)
	_show_gate(delta)
	if state == State.PLAYING:
		_show_player(delta)
		for virus in _viruses:
			_show_virus(virus, delta)
		cam.follow(_aim() + _offset(), _aim(), delta)
		_gauge.value = _shield_left / _shield_time
		_show_gauge(_shield_left > 0.0)
	else:
		for virus in _viruses:
			virus.model.position.y = absf(sin(_time * 6.5 + virus.phase)) * 0.10
	var on := _shield_left > 0.0 and (_shield_left > WARNING or fmod(_shield_left, 0.4) > 0.14)
	_bubble_size = lerpf(_bubble_size, 1.0 if on else 0.0, 1.0 - exp(-delta * 12.0))
	_bubble.visible = _bubble_size > 0.02
	_bubble.position = hero.position + Vector3(0, 0.66, 0)
	_bubble.scale = Vector3.ONE * (0.98 * _bubble_size + 0.03 * sin(_time * 6.0))
	_halo.position = hero.position + Vector3(0, 1.3, 0.4)
	_halo.light_energy = 1.6 * _bubble_size


func _show_player(delta: float) -> void:
	var spot := _player.spot()
	hero.position = _at(spot.x, spot.y)
	# Çarpışmadan sonra kısa süre yanıp söner; bu sırada virüs değmez.
	hero.visible = _safe <= 0.0 or _dizzy > 0.0 or fmod(_safe, 0.24) > 0.08 or not playing()
	if _dizzy > 0.0:
		return
	_player.yaw = lerp_angle(_player.yaw, _yaw(_player.dir), 1.0 - exp(-delta * 16.0))
	_lean = move_toward(_lean, 1.0, delta * 3.0)
	hero.basis = _stand(_player.yaw, HERO_SIZE * maxf(0.02, spot.z), smoothstep(0.0, 1.0, _lean))
	var walking := _player.moving or _frozen > 0.0
	if walking and hero.anim != &"run":
		hero.play(&"run")
	elif not walking and hero.anim == &"run":
		hero.play(&"idle")


func _swing_parcel(delta: float) -> void:
	_parcel_size = move_toward(_parcel_size, 1.0 if _parcel_cell != NOWHERE else 0.0, delta * 5.0)
	var there := _parcel_size > 0.01
	_parcel.visible = there
	_beacon.visible = there
	_target.visible = there
	if not there:
		return
	var size := smoothstep(0.0, 1.0, _parcel_size)
	var sway := sin(_time * 2.7) * minf(1.0, _fall * 4.0)
	_parcel.position = _at(_parcel_spot.x, _parcel_spot.y) + Vector3(0.35 * sway, 0.62 + FALL_HEIGHT * _fall + 0.07 * sin(_time * 3.0), 0)
	_parcel.rotation.z = -0.16 * sway
	_parcel.scale = Vector3.ONE * size
	_beacon.scale = Vector3(size, 1.0, size)
	_parcel_shield.rotation = Vector3(-0.75, sin(_time * 2.2) * 0.5, 0)
	_parcel_shield.scale = Vector3.ONE * (1.25 + 0.10 * sin(_time * 4.0))
	_target.scale = Vector3.ONE * (1.0 + 0.16 * sin(_time * 5.0)) * size


## Bariyer, kapıdan bir virüs geçerken kalkar.
func _show_gate(delta: float) -> void:
	var passing := false
	for virus in _viruses:
		passing = passing or (state == State.PLAYING and virus.moving and virus.in_den and (virus.cell == DOOR or virus.next == DOOR))
	_gate_open = move_toward(_gate_open, 1.0 if passing else 0.0, delta * 5.0)
	_gate_arm.rotation.z = 1.25 * smoothstep(0.0, 1.0, _gate_open)


func _show_virus(virus: Virus, delta: float) -> void:
	var spot := virus.spot()
	var scared := virus.status == "scared"
	var bubbled := virus.status == "caught" or virus.status == "locked"
	# Kalkanın süresi biterken virüs şişip söner: birazdan eski hâline dönecek.
	var blink := scared and _shield_left < WARNING and fmod(_shield_left, 0.4) < 0.2
	virus.size = lerpf(virus.size, 0.62 if bubbled else (0.74 if scared and not blink else 1.0), 1.0 - exp(-delta * 14.0))
	var bounce := absf(sin(_time * (9.0 if scared else 6.5) + virus.phase))
	virus.model.position.y = 0.0 if bubbled else bounce * 0.10
	virus.model.scale = Vector3(1.0 + 0.05 * (1.0 - bounce), 0.95 + 0.08 * bounce, 1.0 + 0.05 * (1.0 - bounce))
	virus.model.rotation.z = 0.10 * sin(_time * 26.0) if scared else (0.22 if bubbled else 0.06) * sin(_time * 5.0 + virus.phase)
	if virus.status == "caught":
		var t := smoothstep(0.0, 1.0, virus.ride)
		var to := _nest(virus)
		virus.root.position = virus.from.lerp(to, t) + Vector3(0, (1.5 + 0.16 * virus.from.distance_to(to)) * 4.0 * t * (1.0 - t) + 0.12, 0)
		virus.yaw += delta * 9.0
	else:
		if virus.wait <= 0.0:
			virus.aside = move_toward(virus.aside, 0.0, delta * 1.6)
		virus.root.position = _at(spot.x + virus.aside, spot.y) + Vector3(0, 0.12 + 0.05 * sin(_time * 3.0 + virus.phase) if bubbled else 0.0, 0)
		virus.yaw = lerp_angle(virus.yaw, 0.0 if virus.wait > 0.0 else _yaw(virus.dir), 1.0 - exp(-delta * 12.0))
	virus.root.basis = _stand(virus.yaw, VIRUS_SIZE * virus.size * maxf(0.02, spot.z))
	virus.bubble_size = move_toward(virus.bubble_size, 1.0 if bubbled else 0.0, delta * 8.0)
	virus.bubble.visible = virus.bubble_size > 0.01
	virus.bubble.position = virus.root.position + Vector3(0, 0.36, 0.04)
	virus.bubble.scale = Vector3.ONE * (0.60 + 0.02 * sin(_time * 7.0 + virus.phase)) * maxf(0.001, virus.bubble_size)
	virus.mark_size = move_toward(virus.mark_size, 1.0 if scared and not virus.in_den and spot.z > 0.9 else 0.0, delta * 8.0)
	virus.mark.visible = virus.mark_size > 0.01
	virus.mark.position = _at(spot.x, spot.y) + Vector3(0, 0.05, 0)
	virus.mark.scale = Vector3.ONE * (1.0 + 0.12 * sin(_time * 9.0)) * maxf(0.001, virus.mark_size)
	var look := "pale" if bubbled or (scared and not blink) else "normal"
	if look == virus.look:
		return
	virus.look = look
	for part in virus.shell:
		part.material_override = virus.pale if look == "pale" else null
	if virus.brows != null:
		virus.brows.visible = look == "normal"
