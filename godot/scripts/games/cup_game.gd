class_name CupGame
extends Level
## Bardak Oyunu, sihirbazın sahnesinde: perde açılır, nesne bardağın altına girer,
## bardaklar karışır; nesnenin hangi bardakta olduğunu bul.

const SLOT_X := [-2.4, 0.0, 2.4]
const PAIRS := [[0, 1], [1, 2], [0, 2]]
const SWAP_SECONDS := 0.48
const TABLE_Y := 1.17
const TABLE_Z := -1.2
const LIFT := 1.5
const OBJECTS := {"wifi": "ic_wifi", "globe": "ic_internet", "computer": "ic_screen"}
const VIEW := [Vector3(0, 4.45, 8.9), Vector3(0, 2.5, -1.6)]
## Kahramanın ve şapkanın masa arkasındaki kürsüleri.
const STAND_X := 4.75
const STAND_Z := -3.3
const STAND_Y := 0.95

var _rounds := 3
var _swaps := 6
var _phase := ""
var _played := 0
var _target := 0
var _icon := {}
var _last_icon := -1
var _last_target := -1
var _slots := [0, 1, 2]
var _queue: Array = []
var _cups: Array[Node3D] = []
var _lift: Array[float] = [0.0, 0.0, 0.0]
var _lift_goal: Array[float] = [0.0, 0.0, 0.0]
var _place: Array[Vector3] = []
var _lean: Array[float] = [0.0, 0.0, 0.0]
var _glow: Array[float] = [0.0, 0.0, 0.0]
var _object: Node3D
var _object_spin := 0.0
var _swap := {}
var _hovered := -1
var _picked := -1
var _curtain_l: Node3D
var _curtain_r: Node3D
var _hat: Node3D
var _bunny: Node3D
var _bunny_home := Vector3.ZERO
var _wand: Node3D
var _lamps: Array[Node3D] = []
var _prompt: Prompt
var _track: StepTrack
var _time := 0.0


func build_world() -> void:
	_rounds = maxi(1, int(QuestionBank.as_number(game.get("roundsPerGroup"), 3)))
	_swaps = clampi(int(QuestionBank.as_number(game.get("shuffleCount"), 6)), 4, 6)
	Look.apply(world, "stage", {"shadow_distance": 26.0})
	_build_stage()
	for i in 3:
		var cup := Decor.put(world, "magic_cup", Vector3.ZERO, 0, 1.0)
		_cups.append(cup)
		_place.append(Vector3(SLOT_X[i], TABLE_Y, TABLE_Z))
	_object = Node3D.new()
	world.add_child(_object)
	hero = Hero.for_group(group_key)
	world.add_child(hero)
	hero.position = Vector3(-1.9, 0, 3.3)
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
	# Arka sahnede de kenara toplanmış perdeler: derinlik verir.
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
	var low := Vector3(0, 0, 0)
	for part in Assets.meshes_in(arm):
		var box := part.get_aabb()
		if box.position.y < low.y:
			low = Vector3(box.get_center().x, box.position.y + 0.07, box.get_center().z)
	_wand.get_parent().remove_child(_wand)
	arm.add_child(_wand)
	_wand.position = low
	_wand.rotation = Vector3(1.15, 0, -0.25)


# ---------------------------------------------------------------------------
# Tur
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	# Perde açılır, kahraman kürsüye sıçrar, kamera sahneye girer.
	Sound.play_sfx("swish", 0.8)
	Sound.play_sfx("drumroll", 1.0, -6.0)
	for curtain in [_curtain_l, _curtain_r]:
		curtain.create_tween().tween_property(curtain, "scale:x", 0.2, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	cam.glide(VIEW[0], VIEW[1], seconds + 0.5, 36)
	for lamp in _lamps:
		lamp.visible = true
	after(0.35, func() -> void:
		hero.hop_to(Vector3(-5.0, 0, -0.9), 1.0, 0.5)
		Sound.play_sfx("hop")
	)
	after(0.95, func() -> void:
		hero.hop_to(Vector3(-STAND_X, STAND_Y, STAND_Z), 1.5, 0.55)
		hero.create_tween().tween_property(hero, "scale", Vector3.ONE * 1.5, 0.5)
		Sound.play_sfx("hop", 1.15)
	)
	after(1.6, func() -> void:
		hero.face_direction(Vector3(0.45, 0, 1))
		hero.play_once(&"magic", 60.0)
	)
	for i in 3:
		_place[i].y = TABLE_Y + 5.0
		after(1.0 + 0.16 * i, _drop_cup.bind(i))


func _drop_cup(index: int) -> void:
	var tween := create_tween()
	tween.tween_method(func(y: float) -> void: _place[index].y = y, TABLE_Y + 5.0, TABLE_Y, 0.42).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	after(0.17, func() -> void:
		Sound.play_sfx("drop", 1.0 + 0.1 * index, -4.0)
		Fx.puff(world, _place[index] * Vector3(1, 0, 1) + Vector3(0, TABLE_Y + 0.1, 0), 8, 0.3, Color("#e9d8ff"))
	)


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_track = StepTrack.create(_rounds, "g_cup", Pal.team(group_key))
	play_ui.add_child(_track)
	_track.position = Vector2(play_ui.size.x - _track.custom_minimum_size.x * 0.9 - 34, 150)
	_track.scale = Vector2(0.9, 0.9)
	_start_round()


func stop_play() -> void:
	_prompt.say("")
	_phase = "over"
	_set_hover(-1)
	Toy.pop_out(_track)
	cam.glide(Vector3(-2.2, 3.5, 6.2), Vector3(-2.9, 2.5, -3.0), 1.0, 36)


func _start_round() -> void:
	if state != State.PLAYING:
		return
	var icons := range(QuestionBank.CUP_ICON_OPTIONS.size()).filter(func(i: int) -> bool: return i != _last_icon)
	_last_icon = icons[randi() % icons.size()]
	_icon = QuestionBank.CUP_ICON_OPTIONS[_last_icon]
	var cups := [0, 1, 2].filter(func(i: int) -> bool: return i != _last_target)
	_target = cups[randi() % cups.size()]
	_last_target = _target
	_picked = -1
	_swap = {}
	_queue = []
	# Bardaklar sırayla kendi yuvalarına döner.
	for i in 3:
		_slots[i] = i
		_glide_cup(i, Vector3(SLOT_X[i], TABLE_Y, TABLE_Z))
	_phase = "peek"
	_prompt.say("%s nerede? Dikkatle izle!" % String(_icon.label), "cream", "", 44)
	after(0.12, func() -> void:
		_show_object()
		for i in 3:
			_lift_goal[i] = LIFT
		Sound.play_sfx("lift")
		hero.mood("happy", 1.6)
	)
	after(2.0, func() -> void:
		if state == State.PLAYING:
			for i in 3:
				_lift_goal[i] = 0.0
			Sound.play_sfx("drop", 0.9)
	)
	after(2.6, func() -> void:
		if state != State.PLAYING:
			return
		_object.visible = false
		_phase = "shuffle"
		_prompt.say("Karıştırılıyor...", "purple")
		hero.mood("wow", 3.0)
		for i in _swaps:
			_queue.append(PAIRS[randi() % PAIRS.size()])
		_next_swap()
	)


func _glide_cup(index: int, to: Vector3) -> void:
	var from := _place[index]
	if from.distance_to(to) < 0.05:
		return
	create_tween().tween_method(func(t: float) -> void: _place[index] = from.lerp(to, t), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)


func _show_object() -> void:
	for child in _object.get_children():
		child.queue_free()
	Decor.put(_object, String(OBJECTS.get(_icon.id, "ic_wifi")), Vector3.ZERO, 0, 1.05)
	_object.visible = true
	_object.scale = Vector3.ONE * 0.01
	_object.create_tween().tween_property(_object, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.stars(world, _place[_target] + Vector3(0, 0.7, 0.3), 12, 3.2, 0.24)


func _next_swap() -> void:
	if _queue.is_empty():
		_swap = {}
		_phase = "guess"
		_prompt.say("Hangi bardakta? Bir bardak seç!", "yellow", "hand", 46)
		Sound.play_sfx("tick")
		hero.mood("normal")
		return
	var pair: Array = _queue.pop_front()
	var a: int = _slots[pair[0]]
	var b: int = _slots[pair[1]]
	_slots[pair[0]] = b
	_slots[pair[1]] = a
	_swap = {"a": a, "b": b, "xa": SLOT_X[pair[0]], "xb": SLOT_X[pair[1]], "t": 0.0, "side": 1.0 if randf() < 0.5 else -1.0}
	Sound.play_sfx("swap", randf_range(0.92, 1.12), -3.0)


func _pick(index: int) -> void:
	if _phase != "guess" or not playing():
		return
	_phase = "result"
	_picked = index
	_set_hover(-1)
	var good := index == _target
	var before := Game.group_score(group_key)
	_played = Game.answer_cup(good)
	if _played < 0:
		return
	var at := _place[index] + Vector3(0, 1.3, 0.4)
	pop_points(Game.group_score(group_key) - before, at + Vector3(0, 1.2, 0))
	_track.set_done(_played)
	_object.visible = true
	_object.scale = Vector3.ONE
	_lift_goal[index] = LIFT + 0.15
	Sound.play_sfx("lift")
	var last := _played >= _rounds
	if good:
		_prompt.say("Buldun! Harikasın!", "green", "check", 46)
		Fx.stars(world, at, 22, 5.2, 0.32)
		Fx.confetti(world, at, 60, 7.0, 0.17)
		_object_spin = 1.0
		hero.play_once(&"cheer", 1.7, &"magic")
		hero.mood("happy", 2.0)
		_peek_bunny()
	else:
		_prompt.say("Bu bardak boş!", "red", "close", 46)
		Fx.puff(world, _place[index] + Vector3(0, 0.5, 0.2), 14, 0.55, Color("#cdb6ff"), 2.4)
		cam.shake(0.2, 0.3)
		hero.play_once(&"sad", 1.6, &"magic")
		hero.mood("sad", 1.8)
		after(0.5, func() -> void: _lift_goal[_target] = LIFT)
	if last:
		after(2.5, complete_turn)
	else:
		after(1.8, _start_round)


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
# Giriş
# ---------------------------------------------------------------------------

func _cup_at(point: Vector2) -> int:
	for i in 3:
		var base := cam.to_screen(_cups[i].position)
		var top := cam.to_screen(_cups[i].position + Vector3(0, 1.55, 0))
		var half := absf(cam.to_screen(_cups[i].position + Vector3(0.68, 0.2, 0)).x - base.x)
		if Rect2(base.x - half, top.y, half * 2.0, base.y - top.y).grow(14.0).has_point(point):
			return i
	return -1


func play_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(_cup_at(event.position) if _phase == "guess" else -1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cup := _cup_at(event.position)
		if cup >= 0:
			_pick(cup)
	elif event is InputEventKey and event.pressed and not event.echo:
		var slot := [KEY_1, KEY_2, KEY_3].find(event.keycode)
		if slot >= 0:
			_pick(_slots[slot])


func _set_hover(index: int) -> void:
	if index == _hovered:
		return
	_hovered = index
	if index >= 0:
		Sound.play_sfx("hover")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if index >= 0 else Input.CURSOR_ARROW)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# ---------------------------------------------------------------------------
# Hareket
# ---------------------------------------------------------------------------

func ambient(delta: float) -> void:
	_time += delta
	if not _swap.is_empty():
		_move_swap(delta)
	for i in 3:
		_lift[i] = lerpf(_lift[i], _lift_goal[i], 1.0 - exp(-delta * 11.0))
		_glow[i] = move_toward(_glow[i], 1.0 if i == _hovered else 0.0, delta * 7.0)
		var invite := 0.05 * maxf(0.0, sin(_time * 4.0 - i * 0.8)) if _phase == "guess" else 0.0
		var wiggle := sin(_time * 22.0) * 0.05 * _glow[i]
		_lean[i] = lerpf(_lean[i], 0.0, 1.0 - exp(-delta * 10.0))
		_cups[i].position = _place[i] + Vector3(0, _lift[i] + invite + 0.12 * _glow[i], 0)
		# Kalkan bardak arkaya yatar, altı görünür.
		_cups[i].rotation = Vector3(-0.32 * clampf(_lift[i] / LIFT, 0.0, 1.0), 0, _lean[i] + wiggle)
		_cups[i].scale = Vector3.ONE * (1.0 + 0.05 * _glow[i])
	_object_spin = maxf(0.0, _object_spin - delta * 0.7)
	var hop := absf(sin(_time * 6.0)) * 0.34 * minf(1.0, _object_spin * 2.0)
	_object.position = _place[_target] + Vector3(0, hop, 0)
	_object.rotation.y = sin(_time * 1.8) * 0.5 + _object_spin * _object_spin * TAU * 2.0
	for i in _lamps.size():
		var aim := Vector3(sin(_time * 0.6 + i * 1.7) * 3.0, 0.4, -2.0 + cos(_time * 0.45 + i) * 1.0)
		_lamps[i].look_at(aim)


func _move_swap(delta: float) -> void:
	_swap.t = float(_swap.t) + delta / SWAP_SECONDS
	var t := clampf(float(_swap.t), 0.0, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	var a: int = _swap.a
	var b: int = _swap.b
	var side: float = _swap.side
	var bow := sin(eased * PI) * 0.98 * side
	_place[a] = Vector3(lerpf(_swap.xa, _swap.xb, eased), TABLE_Y, TABLE_Z + bow)
	_place[b] = Vector3(lerpf(_swap.xb, _swap.xa, eased), TABLE_Y, TABLE_Z - bow)
	var pull := cos(t * PI) * 0.16 * signf(float(_swap.xb) - float(_swap.xa))
	_lean[a] = -pull * 0.6
	_lean[b] = pull * 0.6
	if t >= 1.0:
		_next_swap()


## Deneme aracı: doğru ya da yanlış bardağı seçer.
func test_answer(good: bool) -> void:
	_pick(_target if good else (_target + 1) % 3)
