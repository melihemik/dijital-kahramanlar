class_name WormGame
extends Level
## Dengeli Solucan: parmağı izleyen solucan top, kitap ve meyve toplar. Ekranlar da yenir ama
## gözleri yorar; gösterge dolarsa solucan mola verir. Az ekran, çok oyun!

const HALF := Vector2(8.1, 4.75)
const SHRINK := 0.86
const BALL_STEP := 0.62
const GOOD := {
	"toy_ball": [1.45, Color("#ff9a3d")], "book_stack": [1.25, Color("#4f9dff")], "fruit_red": [1.7, Color("#ff5a5a")],
	"fruit_blue": [1.6, Color("#5f7dff")], "fruit_green": [1.55, Color("#7be04a")], "toy_rocket": [0.95, Color("#ff7ab8")],
}
const SCREENS := {"pal_tablet": 0.86, "pal_phone": 0.78, "pal_console": 0.80}
const VIEW := [Vector3(-0.7, 18.3, 13.0), Vector3(-0.7, 0, -0.55)]

class Part:
	var node: Node3D


class Item:
	var root: Node3D
	var model: Node3D
	var good := true
	var at := Vector2.ZERO
	var color := Color.WHITE
	var phase := 0.0
	var ready := false
	var eaten := false


var _pos := Vector2(-3.0, 1.2)
var _heading := PI * 0.5
var _trail: Array[Vector2] = []
var _speed := 4.2
var _length := 1.9
var _target_length := 2.2
var _stick: Joystick
var _items: Array[Item] = []
var _tired := 0.0
var _dizzy := 0.0
var _warned := -20.0
var _was_tired := false
var _clock := 0.0
var _blink := 2.0
var _bulges: Array[float] = []

var _head: Node3D
var _tail: Node3D
var _scarf: Node3D
var _balls: Array[MeshInstance3D] = []
## Gövdeye yeni katılan boğum yerinde büyür (0..1).
var _grown: Array[float] = []
## Baş dönmesinin şiddeti: yavaşça başlar ve biter.
var _reel := 0.0
var _ball_mesh: Mesh
var _ball_materials: Array[Material] = []
var _gauge: RingGauge
var _seat := Vector3(-7.7, 0, -7.0)
var _bag: Array = []


func setup() -> void:
	goal = 12.0 + 2.0 * skill
	time_limit = 75.0
	_speed = 3.9 + 0.35 * skill


func build_world() -> void:
	Look.apply(world, "garden", {"shadow_distance": 42.0, "haze_from": 34.0})
	_build_garden()
	_build_worm()
	hero = Hero.mine()
	world.add_child(hero)
	hero.position = Vector3(-1.0, 0, 2.4)
	hero.rotation.y = 0.2
	hero.scale = Vector3.ONE * 1.18
	cam.place(Vector3(1.35, 2.7, 10.6), Vector3(1.35, 1.3, 1.6), 34)
	cam.sway = 0.08


func _build_garden() -> void:
	Decor.ground(world, 170, -0.05, Color("#7ed34f"), Color("#93e05c"), Color("#69c244"))
	for hill: Array in [[-34, -52, 21, "#8fdc63"], [-8, -60, 25, "#7bd05a"], [22, -54, 22, "#97e06a"], [46, -48, 19, "#84d65f"], [-56, -44, 18, "#7ccf5b"]]:
		var mound := Decor.ball(world, Vector3(hill[0], -7.0, hill[1]), float(hill[2]), Decor.solid(Color(String(hill[3])), 0.95))
		mound.scale.y = 0.72
		mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Decor.plane(world, Vector2(20.7, 12.7) * SHRINK, Vector3.ZERO, Decor.shader("soil_board"))
	Decor.put(world, "garden_hedge", Vector3.ZERO).scale = Vector3(SHRINK, 0.9, SHRINK)
	Decor.put(world, "house", Vector3(9.0, 0, -11.2), -20, 1.4)
	Decor.put(world, "tree_apple", Vector3(-9.6, 0, -9.4), 0, 1.15)
	Decor.put(world, "tree_a", Vector3(-14.0, 0, -7.2), 50, 1.3)
	Decor.put(world, "tree_pink", Vector3(13.6, 0, -7.8), 20, 1.3)
	Decor.put(world, "tree_b", Vector3(-6.2, 0, -13.4), 0, 1.2)
	Decor.put(world, "tree_a", Vector3(2.4, 0, -15.4), 0, 1.3)
	Decor.put(world, "tree_apple", Vector3(-14.6, 0, 0.8), 0, 1.2)
	Decor.put(world, "tree_b", Vector3(14.4, 0, 1.6), 0, 1.15)
	Decor.put(world, "bush_a", Vector3(12.0, 0, -3.8), 0, 1.4)
	Decor.put(world, "bush_b", Vector3(-12.0, 0, -3.6), 0, 1.4)
	Decor.put(world, "watering_can", Vector3(6.4, 0, -7.9), 34, 1.3)
	for i in 5:
		Decor.put(world, "sunflower", Vector3(-1.6 + i * 1.25, 0, -9.4 - 0.3 * (i % 2)), -10 + i * 9, 1.0 + 0.12 * (i % 3))
	for i in 4:
		Decor.put(world, "pumpkin", Vector3(11.2 + 0.9 * (i % 2), 0, 3.2 + i * 0.95), i * 40, 1.05 + 0.15 * (i % 2))
	for i in 4:
		Decor.put(world, "carrot", Vector3(-11.4 - 0.8 * (i % 2), 0, 2.8 + i * 0.95), i * 50, 1.1)
	Decor.put(world, "rock_moss", Vector3(11.6, 0, 0.4), 10, 1.1)
	Decor.put(world, "mushroom", Vector3(-11.3, 0, 1.2), 0, 1.5)
	for i in 14:
		Decor.put(world, "fence", Vector3(-19.5 + i * 3.0, 0, -16.8), 0, 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var spots: Array[Transform3D] = []
	for at in Decor.ring_spots(rng, 340, 10.6, 22.0, 0.0, 1.0, 2.0):
		if absf(at.origin.x) > 10.5 or absf(at.origin.z) > 7.0:
			spots.append(at)
	Decor.scatter(world, "grass_tuft", spots)
	for flower: String in ["flower_a", "flower_b", "flower_c"]:
		var beds: Array[Transform3D] = []
		for at in Decor.ring_spots(rng, 32, 9.6, 17.0, 0.0, 1.1, 1.6):
			if absf(at.origin.x) > 10.6 or absf(at.origin.z) > 7.1:
				beds.append(at)
		Decor.scatter(world, flower, beds)
	for i in 4:
		var flyer := Flyer.create("butterfly", [Vector3(-12.2, 1.6, -4.6), Vector3(-2.6, 2.6, -9.2), Vector3(8.0, 2.2, -9.0), Vector3(12.4, 1.7, -2.0)][i], 1.3 + 0.12 * i, 0.55 + 0.08 * i, 1.3)
		Assets.tint_model(flyer.model, [Color("#ff9ad0"), Color("#ffd84a"), Color("#9fd4ff"), Color("#ffb27a")][i])
		world.add_child(flyer)
	Decor.clouds(world, 7, Vector3(-30, 9, -46), Vector3(30, 15, -34), 2.0, 3.4, 0.3)


# ---------------------------------------------------------------------------
# Solucan
# ---------------------------------------------------------------------------

func _build_worm() -> void:
	for i in 80:
		_trail.append(_pos - Vector2(sin(_heading), cos(_heading)) * 0.1 * i)
	_ball_mesh = Assets.mesh("worm_seg")
	var kind := Assets.kind_of(_ball_mesh.surface_get_material(0))
	_ball_materials = [Assets.material(kind), Assets.tinted(kind, Color(1.0, 0.86, 0.45))]
	_head = Decor.put(world, "worm_head", Vector3.ZERO, 0, 1.3)
	_tail = Decor.put(world, "worm_tail", Vector3.ZERO)
	_scarf = Node3D.new()
	world.add_child(_scarf)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.30
	ring.outer_radius = 0.54
	ring.rings = 28
	ring.ring_segments = 12
	var band := Shapes.instance(_scarf, ring, Assets.tinted("satin", Color("#ff5f8f")), Vector3(0, 0.48, 0))
	band.rotation.x = PI * 0.5
	_draw_worm(0.0)


func _ball(index: int) -> MeshInstance3D:
	while _balls.size() <= index:
		var node := MeshInstance3D.new()
		node.mesh = _ball_mesh
		node.material_override = _ball_materials[_balls.size() % 2]
		world.add_child(node)
		_balls.append(node)
		_grown.append(1.0 if _clock <= 0.0 else 0.3)
	return _balls[index]


## Başın gerisindeki uzaklıktaki nokta.
func _along(distance: float) -> Vector2:
	var left := distance
	var from := _pos
	for i in _trail.size():
		var leg := from.distance_to(_trail[i])
		if left <= leg:
			return from.lerp(_trail[i], left / maxf(leg, 0.0001))
		left -= leg
		from = _trail[i]
	return from


func _spot(at: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(at.x, height, at.y)


func _draw_worm(delta: float) -> void:
	_clock += delta
	var moving := 1.0 if playing() and _dizzy <= 0.0 else 0.25
	_head.position = _spot(_pos, absf(sin(_clock * 7.0)) * 0.05 * moving)
	_reel = move_toward(_reel, 1.0 if _dizzy > 0.0 else 0.0, delta * 4.0)
	_head.rotation.y = _heading + sin(_clock * 9.0) * 0.35 * _reel
	var chew := 1.0
	for bulge in _bulges:
		chew += 0.22 * exp(-pow(bulge / 0.6, 2.0))
	_head.scale = Vector3.ONE * 1.3 * chew
	_length = move_toward(_length, _target_length, delta * 2.6)
	var count := floori((_length - 0.36) / BALL_STEP)
	for i in maxi(count, _balls.size()):
		var node := _ball(i)
		node.visible = i < count
		if i >= count:
			_grown[i] = 0.3
			continue
		_grown[i] = move_toward(_grown[i], 1.0, delta * 3.5)
		var s := BALL_STEP * (i + 1)
		var at := _along(s)
		var facing := _along(maxf(0.0, s - 0.2)) - at
		var wave := sin(_clock * 11.0 - i * 1.05)
		var size := lerpf(1.16, 0.92, clampf((s / _length - 0.55) / 0.45, 0.0, 1.0))
		for bulge in _bulges:
			size += 0.34 * exp(-pow((s - bulge) / 0.5, 2.0))
		size *= _grown[i]
		node.position = _spot(at, maxf(0.0, wave) * 0.10 * moving)
		node.rotation.y = atan2(facing.x, facing.y)
		node.scale = Vector3(size, size * (1.0 + 0.05 * wave * moving), size)
	_scarf.position = _spot(_along(BALL_STEP * 0.62))
	_scarf.rotation.y = _heading
	var end := _along(_length)
	var near := _along(maxf(0.0, _length - 0.25))
	_tail.position = _spot(end)
	_tail.rotation.y = atan2(near.x - end.x, near.y - end.y)
	for i in range(_bulges.size() - 1, -1, -1):
		_bulges[i] += delta * 7.5
		if _bulges[i] > _length + 1.0:
			_bulges.remove_at(i)
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(1.6, 4.0)
	var hungry := false
	for item in _items:
		var reach := item.at - _pos
		if reach.length() < 2.0 and Vector2(sin(_heading), cos(_heading)).dot(reach.normalized()) > 0.75:
			hungry = true
	(_head.find_child("Mouth", true, false) as Node3D).visible = hungry
	(_head.find_child("Smile", true, false) as Node3D).visible = not hungry
	# Yoruldukça göz kapakları düşer.
	var lid := lerpf(1.0, 0.42, smoothstep(0.35, 1.0, _tired))
	for eye: String in ["EyeL", "EyeR"]:
		(_head.find_child(eye, true, false) as Node3D).scale.y = 0.12 if _blink < 0.0 or _dizzy > 0.0 else lid


# ---------------------------------------------------------------------------
# Toplanacaklar
# ---------------------------------------------------------------------------

func _spawn(good: bool) -> void:
	var item := Item.new()
	item.good = good
	item.phase = randf() * TAU
	for attempt in 60:
		item.at = Vector2(randf_range(-HALF.x + 0.7, HALF.x - 0.7), randf_range(-HALF.y + 0.6, HALF.y - 0.6))
		var free := item.at.distance_to(_pos) > 2.6 and not _covered(item.at)
		for other in _items:
			free = free and other.at.distance_to(item.at) > 2.4
		if free:
			break
	item.root = Node3D.new()
	world.add_child(item.root)
	item.root.position = _spot(item.at)
	if good:
		if _bag.is_empty():
			_bag = Content.shuffled(GOOD.keys())
		var kind: String = _bag.pop_back()
		item.color = GOOD[kind][1]
		item.model = Decor.put(item.root, kind, Vector3.ZERO, randf() * 360.0, float(GOOD[kind][0]))
	else:
		var kind: String = SCREENS.keys().pick_random()
		item.color = Color("#5fc8ff")
		item.model = Decor.put(item.root, kind, Vector3.ZERO, 0, float(SCREENS[kind]) * 1.12)
		item.model.rotation_degrees.x = -42
		for limb: String in ["ArmL", "ArmR", "LegL", "LegR"]:
			(item.model.find_child(limb, true, false) as Node3D).visible = false
		var screen := item.model.find_child("Face", true, false) as MeshInstance3D
		screen.set_surface_override_material(0, Decor.shader("apps_screen", {"grid": Vector2(3, 4) if kind == "pal_phone" else Vector2(4, 3)}))
	# Altındaki ışık: ekranlar mavi, ötekiler sıcak renkli parlar.
	var disc := CylinderMesh.new()
	disc.top_radius = 0.92
	disc.bottom_radius = 1.0
	disc.height = 0.06
	disc.radial_segments = 32
	Shapes.instance(item.root, disc, Assets.glowing("satin", item.color.lerp(Color.WHITE, 0.25), 0.7), Vector3(0, 0.04, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_items.append(item)
	item.root.scale = Vector3.ONE * 0.01
	var tween := item.root.create_tween()
	tween.tween_property(item.root, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: item.ready = true)
	Sound.play_sfx("pop", randf_range(1.1, 1.3), -9.0)


## Kolun ya da göz göstergesinin altında kalan yere bir şey konmaz.
func _covered(at: Vector2) -> bool:
	var seen := cam.to_screen(_spot(at, 0.4))
	return seen.distance_to(_stick.middle()) < 265.0 or seen.distance_to(_gauge.get_global_transform_with_canvas() * (_gauge.size * 0.5)) < 190.0


func _fill_board() -> void:
	var good := 0
	var screens := 0
	for item in _items:
		if item.good:
			good += 1
		else:
			screens += 1
	while good < 3:
		_spawn(true)
		good += 1
	while screens < 2 + (1 if skill >= 3 else 0):
		_spawn(false)
		screens += 1


func _animate_items(delta: float) -> void:
	for item in _items:
		item.model.position.y = 0.16 + 0.12 * sin(_clock * 3.0 + item.phase)
		if item.good:
			item.model.rotation.y += delta * 1.1
		else:
			item.model.rotation.y = sin(_clock * 1.4 + item.phase) * 0.35
			if playing() and skill >= 3 and item.ready and _dizzy <= 0.0:
				# Bildirimler peşini bırakmaz: ekranlar yavaşça solucana yaklaşır.
				item.at = item.at.move_toward(_pos, delta * (0.25 + 0.16 * skill))
				item.root.position = _spot(item.at)


func _eat(item: Item) -> void:
	item.eaten = true
	_items.erase(item)
	var mouth := _head.position + Vector3(sin(_heading), 0.5, cos(_heading)) * 0.5
	var tween := item.root.create_tween().set_parallel(true)
	tween.tween_property(item.root, "position", mouth, 0.12)
	tween.tween_property(item.root, "scale", Vector3.ONE * 0.05, 0.14)
	tween.chain().tween_callback(item.root.queue_free)
	Sound.play_sfx("eat")
	Sound.buzz(20)
	Fx.puff(world, mouth + Vector3(0, 0.3, 0), 10, 0.24, item.color, 2.6)
	_bulges.append(0.0)
	_target_length = minf(9.5, _target_length + 0.42)
	if item.good:
		_tired = maxf(0.0, _tired - 0.24)
		Fx.stars(world, mouth + Vector3(0, 0.8, 0), 8, 3.6, 0.26)
		if _was_tired and _tired < 0.3:
			_was_tired = false
			Voice.chirp("worm_fresh")
			hero.play_once(&"cheer", 1.4)
		elif streak % 5 == 4:
			Voice.praise()
			hero.play_once(&"cheer", 1.4)
		gain(1.0, mouth + Vector3(0, 1.0, 0))
	else:
		_tired += 0.30 + 0.02 * skill
		Sound.play_sfx("zap", 1.2, -9.0)
		if _tired >= 1.0:
			_get_dizzy()
		else:
			gain(0.5, mouth + Vector3(0, 1.0, 0))
			if _tired > 0.58:
				_was_tired = true
				if _clock - _warned > 11.0:
					_warned = _clock
					Voice.say("worm_warn")
	_gauge.value = _tired
	_fill_board()


## Gözler çok yoruldu: solucan kısa bir mola verir.
func _get_dizzy() -> void:
	_tired = 1.0
	_dizzy = 2.8
	miss()
	Voice.say("worm_tired")
	Sound.play_sfx("aww", 1.0, -3.0)
	hero.play_once(&"sad", 1.8)
	hero.mood("sad", 1.8)
	for i in 4:
		after(0.5 * i, func() -> void: Fx.stars(world, _head.position + Vector3(0, 1.7, 0), 6, 1.8, 0.22, Color("#b9a4ff")))


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	cam.glide(VIEW[0], VIEW[1], seconds + 0.5, 36)
	var from := hero.position
	var stops: Array[Vector3] = [from.lerp(_seat, 0.34), from.lerp(_seat, 0.68), _seat]
	for i in stops.size():
		after(0.15 + 0.5 * i, func() -> void:
			hero.hop_to(stops[i], 1.4 if i < 2 else 2.2, 0.44)
			Sound.play_sfx("hop", 1.0, -6.0)
		)
	after(1.75, func() -> void:
		hero.face_direction(Vector3(0.3, 0, 1))
		create_tween().tween_property(hero, "scale", Vector3.ONE * 1.45, 0.3).set_trans(Tween.TRANS_BACK)
	)
	_gauge = RingGauge.create("eye", 216).in_corner(play_ui)
	Toy.pop_in(_gauge, seconds)
	_stick = Joystick.create().in_corner(play_ui)
	Toy.pop_in(_stick, seconds)


func start_play() -> void:
	_fill_board()


func stop_play() -> void:
	Toy.pop_out(_gauge)
	Toy.pop_out(_stick)
	frame_hero(0.0, 0.26, 1.2)


func ambient(delta: float) -> void:
	_draw_worm(delta)
	_animate_items(delta)


func tick(delta: float) -> void:
	_tired = maxf(0.0, _tired - delta * 0.012)
	if _dizzy > 0.0:
		_dizzy -= delta
		_tired = move_toward(_tired, 0.35, delta * 0.24)
		_gauge.value = _tired
		return
	_gauge.value = _tired
	var keys := Vector2(float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP)))
	var want := keys if keys != Vector2.ZERO else _stick.value
	# Kol bırakılınca solucan son yönünde gider.
	if want == Vector2.ZERO:
		want = Vector2(sin(_heading), cos(_heading))
	# Çite yaklaşınca kendiliğinden içeri döner.
	var edge := HALF - Vector2(0.35, 0.35)
	if absf(_pos.x) > edge.x and signf(want.x) == signf(_pos.x):
		want.x = -signf(_pos.x) * maxf(0.2, absf(want.x))
	if absf(_pos.y) > edge.y and signf(want.y) == signf(_pos.y):
		want.y = -signf(_pos.y) * maxf(0.2, absf(want.y))
	if want.length() > 0.12:
		var turn := wrapf(atan2(want.x, want.y) - _heading, -PI, PI)
		_heading += clampf(turn, -6.2 * delta, 6.2 * delta)
	var pace := _speed * (0.86 if _tired > 0.6 else 1.0)
	_pos += Vector2(sin(_heading), cos(_heading)) * pace * delta
	_pos = _pos.clamp(-HALF, HALF)
	if _trail[0].distance_to(_pos) > 0.09:
		_trail.push_front(_pos)
		if _trail.size() > 130:
			_trail.pop_back()
	for item in _items.duplicate():
		if item.ready and not item.eaten and item.at.distance_to(_pos + Vector2(sin(_heading), cos(_heading)) * 0.25) < 1.02:
			_eat(item)
			if not playing():
				return


func later_paints() -> Array[Material]:
	return [Decor.shader("apps_screen")]


## El, kolu en yakın iyi şeye doğru iter.
func hint_spot() -> Variant:
	if _stick == null or _stick.held:
		return null
	var way := Vector2.ZERO
	for item in _items:
		if item.good and (way == Vector2.ZERO or item.at.distance_to(_pos) < way.length()):
			way = item.at - _pos
	return _stick.hint(way) if way != Vector2.ZERO else null
