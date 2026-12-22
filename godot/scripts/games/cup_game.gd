class_name CupGame
extends Level
## Anahtar Nerede?: sihirbazın sahnesinde altın anahtar (şifre) bardağın altına girer, bardaklar
## karışır. Gözünü anahtardan ayırma! Boş bardakların birinden meraklı virüs çıkar.

const TABLE_Y := 1.17
const TABLE_Z := -1.2
const LIFT := 1.6
## Bardağın yukarıdan masaya inme süresi.
const FALL := 0.42
const SPACING := {3: 2.45, 4: 2.05, 5: 1.72}
## Zorluğa göre beş turdaki bardak sayısı.
const PLAN := [[3, 3, 3, 4, 4], [3, 3, 4, 4, 4], [3, 4, 4, 4, 5], [3, 4, 4, 5, 5], [4, 4, 5, 5, 5]]
const VIEW := [Vector3(0, 4.3, 8.9), Vector3(0, 2.42, -1.6)]
const STAND_X := 5.25
const STAND_Z := -3.3
const STAND_Y := 0.95
const VIRUSES := ["virus_ambush", "virus_corner", "virus_patrol", "virus_chase"]

var _phase := ""
var _round := 0
var _count := 3
var _target := 0
var _guest := -1
var _last_target := -1
var _swap_seconds := 0.6
## Yuva sırası -> bardak
var _slots: Array[int] = []
var _queue: Array = []
var _cups: Array[Node3D] = []
var _lift: Array[float] = []
var _lift_goal: Array[float] = []
var _place: Array[Vector3] = []
var _lean: Array[float] = []
var _key: Node3D
var _key_spin := 0.0
var _virus: Node3D
var _virus_out := 0.0
var _swap := {}
var _last_swap := []
var _curtain_l: Node3D
var _curtain_r: Node3D
var _hat: Node3D
var _bunny: Node3D
var _bunny_home := Vector3.ZERO
var _wand: Node3D
var _lamps: Array[Node3D] = []
var _prompt: Prompt
var _locks: Array[TextureRect] = []
var _lock_card: Control
var _time := 0.0


func setup() -> void:
	goal = 5.0
	patience = 8.0


func build_world() -> void:
	Look.apply(world, "stage", {"shadow_distance": 26.0})
	_build_stage()
	_key = Node3D.new()
	world.add_child(_key)
	var gold := Decor.put(_key, "golden_key", Vector3(0, 0.04, 0), 0, 0.98)
	Assets.glow_model(gold, Color.WHITE, 0.16)
	_key.visible = false
	hero = Hero.mine()
	world.add_child(hero)
	hero.position = Vector3(-2.3, 0, 3.3)
	hero.scale = Vector3.ONE * 1.35
	hero.rotation.y = 0.22
	_wand = Decor.put(world, "wand", Vector3.ZERO, 0, 0.62)
	_hold_wand()
	cam.place(Vector3(0, 2.5, 12.6), Vector3(0, 2.55, 0), 36)
	cam.sway = 0.08


func _build_stage() -> void:
	Decor.plane(world, Vector2(46, 30), Vector3(0, 0, 4), Decor.shader("stage_floor"))
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(26, 13)
	wall.mesh = quad
	wall.material_override = Decor.shader("show_wall", {"size": Vector2(26, 13), "focus": Vector2(0, -2.6)})
	wall.position = Vector3(0, 6.0, -6.4)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wall)
	Decor.put(world, "stage_arch", Vector3(0, 0, 2.0), 0, 0.8)
	var valance := Decor.put(world, "valance", Vector3(0, 6.55, 1.75), 0, 0.82)
	valance.scale.y = 0.72
	_curtain_l = Decor.put(world, "curtain", Vector3(-6.15, 0.02, 1.25), 0, 1.0)
	_curtain_r = Decor.put(world, "curtain", Vector3(6.15, 0.02, 1.25), 180, 1.0)
	for curtain in [_curtain_l, _curtain_r]:
		curtain.scale = Vector3(1.04, 0.84, 1.0)
	for side: float in [-1.0, 1.0]:
		var back := Decor.put(world, "curtain", Vector3(8.4 * side, 0, -4.2), 0.0 if side < 0 else 180.0, 1.0)
		back.scale = Vector3(0.42, 0.95, 1.4)
		Assets.tint_model(back, Color(0.72, 0.55, 1.0))
	Decor.put(world, "magic_table", Vector3(0, 0, TABLE_Z), 0, 1.0)
	# Masanın iki yanında kürsü: solda kahraman, sağda şapka.
	for side: float in [-1.0, 1.0]:
		var at := Vector3(STAND_X * side, 0, STAND_Z)
		var drum := CylinderMesh.new()
		drum.top_radius = 0.95
		drum.bottom_radius = 1.08
		drum.height = STAND_Y
		drum.radial_segments = 40
		Shapes.instance(world, drum, Assets.tinted("satin", Color("#ff5fa3")), at + Vector3(0, STAND_Y * 0.5, 0))
		for y: float in [0.06, STAND_Y]:
			var band := TorusMesh.new()
			band.inner_radius = 0.94 if y > 0.5 else 1.04
			band.outer_radius = 1.08 if y > 0.5 else 1.18
			band.rings = 40
			band.ring_segments = 10
			Shapes.instance(world, band, Assets.tinted("gloss", Pal.GOLD), at + Vector3(0, y, 0))
	_hat = Decor.put(world, "magic_hat", Vector3(STAND_X, STAND_Y, STAND_Z), -14, 1.15)
	_bunny = _hat.find_child("Bunny", true, false) as Node3D
	_bunny_home = _bunny.position
	_bunny.position = _bunny_home + Vector3(0, -0.75, 0)
	_bunny.scale = Vector3.ONE * 0.8
	Decor.put(world, "toy_ball", Vector3(-4.7, 0, 1.0), 30, 0.9)
	Decor.put(world, "gift", Vector3(-2.6, 0, -4.6), 24, 1.5)
	Decor.put(world, "gift", Vector3(4.9, 0, 0.5), -30, 1.25)
	Decor.put(world, "crayons", Vector3(4.6, 0.12, 1.9), 30, 1.0)
	Decor.put(world, "teddy", Vector3(-4.9, 0, -0.9), 32, 1.15)
	for x: float in [-5.0, -2.5, 2.5, 5.0]:
		var lamp := Node3D.new()
		lamp.position = Vector3(x, 6.2, 1.2)
		world.add_child(lamp)
		Decor.put(lamp, "spotlight", Vector3.ZERO, 180, 1.25)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.22
		cone.bottom_radius = 1.5
		cone.height = 7.0
		cone.cap_top = false
		cone.cap_bottom = false
		cone.radial_segments = 32
		var tint: Color = [Color("#ff9ad5"), Color("#ffe39a"), Color("#a9d8ff"), Color("#c9a5ff")][_lamps.size()]
		var ray := Shapes.instance(lamp, cone, Decor.shader("beam", {"color": tint}), Vector3(0, 0, -3.6))
		ray.rotation.x = PI * 0.5
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Işık huzmeleri perde açılınca yanar.
		lamp.visible = false
		_lamps.append(lamp)
	var pool := SpotLight3D.new()
	pool.position = Vector3(0, 7.6, 3.6)
	pool.light_color = Color("#fff0cf")
	pool.light_energy = 5.0
	pool.spot_range = 15.0
	pool.spot_angle = 30.0
	pool.spot_attenuation = 0.6
	world.add_child(pool)
	pool.look_at(Vector3(0, 1.0, -1.6))
	Fx.ambient(world, Vector3(0, 3.4, -2.6), Vector3(5.5, 2.4, 1.6), 34, 0.13, Color("#ffe69a"), "star")


func _hold_wand() -> void:
	var arm := hero.rig.find_child("ArmR", true, false) as Node3D
	var low := Vector3.ZERO
	for part in Assets.meshes_in(arm):
		var box := part.get_aabb()
		if box.position.y < low.y:
			low = Vector3(box.get_center().x, box.position.y + 0.07, box.get_center().z)
	_wand.get_parent().remove_child(_wand)
	arm.add_child(_wand)
	_wand.position = low
	_wand.rotation = Vector3(1.15, 0, -0.25)


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	# Perde açılır, kahraman kürsüye sıçrar, kamera sahneye girer.
	Sound.play_sfx("swish", 0.8)
	Sound.play_sfx("drumroll", 1.0, -6.0)
	for curtain in [_curtain_l, _curtain_r]:
		curtain.create_tween().tween_property(curtain, "scale:x", 0.2, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	cam.glide(VIEW[0], VIEW[1], seconds + 0.5, 36)
	for i in _lamps.size():
		_lamps[i].visible = true
		Toyland.grow(_lamps[i], 0.35 + 0.12 * i)
	after(0.35, func() -> void:
		hero.hop_to(Vector3(-5.0, 0, -0.9), 1.0, 0.5)
		Sound.play_sfx("hop")
	)
	after(0.95, func() -> void:
		hero.hop_to(Vector3(-STAND_X, STAND_Y, STAND_Z), 1.5, 0.55, Vector3(0.45, 0, 1))
		hero.create_tween().tween_property(hero, "scale", Vector3.ONE * 1.5, 0.5)
		Sound.play_sfx("hop", 1.15)
	)
	after(1.6, func() -> void: hero.play_once(&"magic", 60.0))
	_set_table(PLAN[skill - 1][0], 0.5)


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	# Her turda bir kilit açılır.
	var row := Toy.hbox(8)
	for i in 5:
		var lock := Toy.icon("lock", 74)
		lock.modulate = Color(1, 1, 1, 0.45)
		row.add_child(lock)
		_locks.append(lock)
	_lock_card = Toy.card(row, "purple", Vector2(26, -4), {"radius": 46.0, "depth": 9.0, "border": 5.0})
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_lock_card)
	play_ui.add_child(Safe.fit(area))
	var side := _lock_card.get_combined_minimum_size()
	_lock_card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_lock_card.offset_left = -side.x * 0.5
	_lock_card.offset_right = side.x * 0.5
	_lock_card.offset_top = -side.y
	_lock_card.offset_bottom = 0
	Toy.pop_in(_lock_card, 0.1)
	_start_round()


func stop_play() -> void:
	_prompt.say("")
	_phase = "over"
	Toy.pop_out(_lock_card)
	Toyland.shrink(_wand, 0.2, true)
	frame_hero(0.0, 0.10)


## Masadaki bardak sayısını ayarlar; eksikler yukarıdan iner. Hepsi masaya oturana dek geçecek süreyi verir.
func _set_table(count: int, wait: float = 0.15) -> float:
	_count = count
	var had := _cups.size()
	for i in count:
		var home := _slot(i)
		if i < had:
			_glide_cup(i, home)
			continue
		var cup := Decor.put(world, "magic_cup", Vector3(home.x, TABLE_Y + 6.0, home.z))
		_cups.append(cup)
		_lift.append(0.0)
		_lift_goal.append(0.0)
		_lean.append(0.0)
		_place.append(Vector3(home.x, TABLE_Y + 6.0, home.z))
		after(wait + 0.14 * (i - had), _drop_cup.bind(i))
	_slots.clear()
	for i in count:
		_slots.append(i)
	return wait + 0.14 * (count - had) + FALL if count > had else 0.0


func _slot(index: int) -> Vector3:
	return Vector3((index - (_count - 1) * 0.5) * float(SPACING[_count]), TABLE_Y, TABLE_Z)


func _cup_size() -> float:
	return 1.0 if _count < 5 else 0.92


func _drop_cup(index: int) -> void:
	var tween := create_tween()
	tween.tween_method(func(y: float) -> void: _place[index].y = y, TABLE_Y + 6.0, TABLE_Y, FALL).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	after(0.17, func() -> void:
		Sound.play_sfx("drop", 1.0 + 0.1 * index, -4.0)
		Fx.puff(world, _place[index] * Vector3(1, 0, 1) + Vector3(0, TABLE_Y + 0.1, 0), 8, 0.3, Color("#e9d8ff"))
	)


func _glide_cup(index: int, to: Vector3) -> void:
	var from := _place[index]
	if from.distance_to(to) < 0.05:
		return
	create_tween().tween_method(func(t: float) -> void: _place[index] = from.lerp(to, t), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE)


func _start_round() -> void:
	if not playing():
		return
	_phase = "peek"
	_swap = {}
	_last_swap = []
	_queue = []
	var arriving := _set_table(PLAN[skill - 1][_round])
	_swap_seconds = maxf(0.30, 0.64 - 0.035 * _round - 0.055 * (skill - 1))
	var cups := range(_count).filter(func(i: int) -> bool: return i != _last_target)
	_target = cups.pick_random()
	_last_target = _target
	_guest = range(_count).filter(func(i: int) -> bool: return i != _target).pick_random()
	after(arriving + 0.2, _show_key)


func _show_key() -> void:
	if state != State.PLAYING:
		return
	_prompt.say("Anahtara iyi bak!", "cream", "keyring")
	tell("cup_look")
	_key.visible = true
	_place_key()
	Toyland.grow(_key, 0.0, 1.0, 0.45)
	Fx.stars(world, _place[_target] + Vector3(0, 0.7, 0.3), 12, 3.2, 0.24)
	for i in _count:
		_lift_goal[i] = LIFT
	Sound.play_sfx("lift")
	hero.mood("happy", 1.6)
	after(2.1, func() -> void:
		for i in _count:
			_lift_goal[i] = 0.0
		Sound.play_sfx("drop", 0.9)
	)
	after(2.7, func() -> void:
		if state != State.PLAYING:
			return
		_key.visible = false
		_phase = "shuffle"
		_prompt.say("Takip et!", "purple", "eye")
		hero.mood("wow", 3.0)
		for i in 2 + _round + skill:
			_queue.append(true)
		_next_swap()
	)


func _next_swap() -> void:
	if _queue.is_empty():
		_swap = {}
		_phase = "guess"
		_prompt.say("Hangi bardakta?", "yellow", "tap")
		tell("cup_where")
		Sound.play_sfx("tick")
		hero.mood("normal")
		return
	_queue.pop_front()
	# Aynı ikili üst üste iki kez karışmaz.
	var pair := []
	while pair.is_empty() or pair == _last_swap:
		var i := randi() % _count
		var j := (i + 1 + randi() % (_count - 1)) % _count
		pair = [mini(i, j), maxi(i, j)]
	_last_swap = pair
	var a := _slots[pair[0]]
	var b := _slots[pair[1]]
	_slots[pair[0]] = b
	_slots[pair[1]] = a
	_swap = {"a": a, "b": b, "xa": _slot(pair[0]).x, "xb": _slot(pair[1]).x, "t": 0.0, "side": 1.0 if randf() < 0.5 else -1.0}
	Sound.play_sfx("swap", randf_range(0.92, 1.12), -3.0)


func pick(index: int) -> void:
	if _phase != "guess" or not playing():
		return
	_phase = "result"
	var good := index == _target
	var at := _place[index] + Vector3(0, 1.3, 0.4)
	_key.visible = true
	_key.scale = Vector3.ONE
	_lift_goal[index] = LIFT + 0.15
	Sound.play_sfx("lift")
	Sound.buzz(25)
	_round += 1
	if good:
		_prompt.say("Buldun!", "green", "check")
		Voice.say("cup_found")
		Fx.stars(world, at, 22, 5.2, 0.32)
		Fx.confetti(world, at, 60, 7.0, 0.17)
		_key_spin = 1.0
		hero.play_once(&"cheer", 1.7, &"magic")
		hero.mood("happy", 2.0)
		_peek_bunny()
		_open_lock(_place[index])
		gain(1.0, at, 2)
	else:
		if index == _guest:
			_show_virus(index)
			Voice.say("cup_virus")
		else:
			Voice.oops()
			Fx.puff(world, _place[index] + Vector3(0, 0.5, 0.2), 14, 0.55, Color("#cdb6ff"), 2.4)
		_prompt.say("Anahtar buradaymış!", "cream", "keyring")
		miss()
		hero.play_once(&"think", 1.6, &"magic")
		after(0.8, func() -> void:
			_lift_goal[_target] = LIFT
			_key_spin = 0.6
			Fx.stars(world, _place[_target] + Vector3(0, 0.9, 0.4), 14, 3.6, 0.26)
			_open_lock(_place[_target])
			gain(0.45, _place[_target] + Vector3(0, 1.2, 0.4))
		)
	if _round >= 5:
		after(1.6, func() -> void:
			if state == State.PLAYING:
				Voice.say("cup_done")
				Sound.play_sfx("unlock")
				finish(1.6)
		)
	else:
		after(2.9, func() -> void:
			for i in _cups.size():
				_lift_goal[i] = 0.0
			Toyland.shrink(_key, 0.2, true)
			after(0.25, _start_round)
		)


## Sıradaki kilit parlar ve açılır.
func _open_lock(from: Vector3) -> void:
	var lock := _locks[_round - 1]
	Fx.stars(world, from + Vector3(0, 0.6, 0.4), 6, 2.4, 0.2)
	after(0.5, func() -> void:
		lock.texture = Assets.picture("check")
		lock.modulate = Color.WHITE
		Toy.bump(lock, 1.6, 0.5)
		Sound.play_sfx("unlock", 1.0 + 0.05 * _round, -3.0)
	)


## Meraklı virüs: bardağın altından çıkıp el sallar, sonra kaçar.
func _show_virus(index: int) -> void:
	if is_instance_valid(_virus):
		_virus.queue_free()
	_virus = Decor.put(world, VIRUSES[_round % VIRUSES.size()], _place[index], 0, 0.9)
	_virus_out = 0.0
	Sound.play_sfx("boing", 0.8, -2.0)
	var guest := _virus
	var from := _place[index]
	var way := -1.0 if from.x < 0.0 else 1.0
	after(1.25, func() -> void:
		if not is_instance_valid(guest):
			return
		Sound.play_sfx("whoosh", 1.2, -4.0)
		var run := guest.create_tween()
		run.tween_method(func(t: float) -> void:
			guest.position = from + Vector3(way * 9.0 * t, 5.0 * t * (1.0 - t), 1.6 * t)
			guest.rotation = Vector3(0, way * PI * 0.5 * minf(1.0, t * 3.0), -way * 8.0 * t)
		, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		run.tween_callback(guest.queue_free)
	)


## Doğru bilinince şapkadan tavşan çıkar.
func _peek_bunny() -> void:
	Sound.play_sfx("boing", 1.0, -3.0)
	Fx.puff(world, _hat.position + Vector3(0, 1.0, 0), 10, 0.4, Color.WHITE)
	var tween := _bunny.create_tween()
	tween.tween_property(_bunny, "position", _bunny_home + Vector3(0, 0.12, 0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_bunny, "rotation:y", 0.5, 0.2)
	tween.tween_property(_bunny, "rotation:y", -0.5, 0.25)
	tween.tween_property(_bunny, "rotation:y", 0.0, 0.2)
	tween.tween_interval(0.25)
	tween.tween_property(_bunny, "position", _bunny_home + Vector3(0, -0.75, 0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


# ---------------------------------------------------------------------------
# Dokunma
# ---------------------------------------------------------------------------

func press(_id: int, at: Vector2) -> void:
	if _phase != "guess":
		return
	var best := -1
	var near := 1.0
	for i in _count:
		var base := cam.to_screen(_place[i])
		var top := cam.to_screen(_place[i] + Vector3(0, 1.55 * _cup_size(), 0))
		var half := absf(cam.to_screen(_place[i] + Vector3(float(SPACING[_count]) * 0.5, 0.2, 0)).x - base.x)
		if at.y < top.y - 60.0 or at.y > base.y + 90.0:
			continue
		var far := absf(at.x - base.x) / half
		if far < near:
			near = far
			best = i
	if best >= 0:
		pick(best)


func key_down(key: Key) -> void:
	var slot := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5].find(key)
	if slot >= 0 and slot < _count:
		pick(_slots[slot])


func hint_spot() -> Variant:
	if _phase != "guess":
		return null
	return cam.to_screen(_place[_target] + Vector3(0, 0.8, 0.5))


# ---------------------------------------------------------------------------
# Hareket
# ---------------------------------------------------------------------------

func ambient(delta: float) -> void:
	_time += delta
	if not _swap.is_empty():
		_move_swap(delta)
	for i in _cups.size():
		_lift[i] = lerpf(_lift[i], _lift_goal[i], 1.0 - exp(-delta * 11.0))
		var invite := 0.09 * maxf(0.0, sin(_time * 4.0 - _place[i].x * 0.8)) if _phase == "guess" else 0.0
		_lean[i] = lerpf(_lean[i], 0.0, 1.0 - exp(-delta * 10.0))
		_cups[i].position = _place[i] + Vector3(0, _lift[i] + invite, 0)
		# Kalkan bardak arkaya yatar, altı görünür.
		_cups[i].rotation = Vector3(-0.32 * clampf(_lift[i] / LIFT, 0.0, 1.0), 0, _lean[i])
		_cups[i].scale = _cups[i].scale.lerp(Vector3.ONE * _cup_size(), 1.0 - exp(-delta * 8.0))
	_key_spin = maxf(0.0, _key_spin - delta * 0.7)
	if _target < _place.size():
		_place_key()
	if is_instance_valid(_virus) and _virus_out < 1.2:
		_virus_out += delta
		_virus.position.y = TABLE_Y + absf(sin(_time * 7.0)) * 0.22
		_virus.rotation.z = sin(_time * 9.0) * 0.18
	for i in _lamps.size():
		var aim := Vector3(sin(_time * 0.6 + i * 1.7) * 3.0, 0.4, -2.0 + cos(_time * 0.45 + i) * 1.0)
		_lamps[i].look_at(aim)


## Anahtar, saklandığı bardağın yerinde durur; bulununca zıplayıp döner.
func _place_key() -> void:
	var hop := absf(sin((1.0 - _key_spin) * PI * 2.5)) * 0.34 * minf(1.0, _key_spin * 2.0)
	_key.position = _place[_target] + Vector3(0, hop, 0)
	_key.rotation.y = sin(_time * 1.8) * 0.5 + _key_spin * _key_spin * TAU * 2.0


func _move_swap(delta: float) -> void:
	_swap.t = float(_swap.t) + delta / _swap_seconds
	var t := clampf(float(_swap.t), 0.0, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	var a: int = _swap.a
	var b: int = _swap.b
	var bow := sin(eased * PI) * 0.98 * float(_swap.side)
	_place[a] = Vector3(lerpf(_swap.xa, _swap.xb, eased), TABLE_Y, TABLE_Z + bow)
	_place[b] = Vector3(lerpf(_swap.xb, _swap.xa, eased), TABLE_Y, TABLE_Z - bow)
	var pull := cos(t * PI) * 0.16 * signf(float(_swap.xb) - float(_swap.xa))
	_lean[a] = -pull * 0.6
	_lean[b] = pull * 0.6
	if t >= 1.0:
		_next_swap()
