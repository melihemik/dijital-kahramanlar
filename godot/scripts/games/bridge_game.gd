class_name BridgeGame
extends Level
## Hazine Yolu: sesli soruyu dinle, doğru resimli taşa bas. Yanlış taş suya gömülür,
## doğru taşlar kahramanı hazine adasına götürür.

const ROW := 4.7
const LANE := 3.9
const FIRST := -6.6
const STONE := 1.55
const STONE_TOP := 0.40
const SUNK := -2.4
const START := Vector3(0, 0.41, -1.9)
const LETTERS := ["#ff5fa3", "#ffb21f", "#17b8a6"]

class Step:
	var option: Dictionary
	var stone: Node3D
	var card: PictureCard
	var lane := 0
	var alive := true


static var _asked: Array = []

var _steps := 5
var _row := 0
var _question := {}
var _choices: Array[Step] = []
var _locked := true
var _tries := 0
var _panel: AskPanel
var _chest: Node3D
var _gold_light: OmniLight3D
var _crabs: Array[Node3D] = []
var _time := 0.0
var _next_leap := 1.5
var _focus := Vector3.ZERO


func setup() -> void:
	_steps = 5 + (1 if skill >= 2 else 0) + (1 if skill >= 4 else 0)
	goal = float(_steps + 1)
	patience = 9.0


func build_world() -> void:
	Look.apply(world, "sea", {"shadow_distance": 34.0, "haze_from": 34.0, "haze_to": 110.0})
	_build_lagoon()
	hero = Hero.mine()
	world.add_child(hero)
	hero.position = Vector3(-1.95, 0.66, 1.1)
	hero.rotation.y = 0.18
	cam.place(Vector3(0.35, 2.9, 9.4), Vector3(0.35, 1.72, 0), 36)
	cam.sway = 0.1
	Voice.started.connect(_point_out)


func _goal_z() -> float:
	return FIRST - ROW * (_steps - 1) - 8.2


func _build_lagoon() -> void:
	var far := _goal_z()
	Decor.sea(world, 0.0, {"center": Vector2(0.0, far * 0.5), "shore": 22.0, "far_edge": 70.0}, 340.0)
	# Süslerin yüksekliği altlarındaki kumun yüksekliğidir; ada değişirse onlar da ölçülmeli
	# (tests/smoke.gd havada kalanı bulur).
	# Başlangıç kumsalı
	Decor.put(world, "island_sand", Vector3(0.2, 0, 0.9)).scale = Vector3(1.8, 1.15, 1.4)
	Decor.put(world, "palm_a", Vector3(-4.0, 0.17, 2.0), 30, 1.25)
	Decor.put(world, "palm_b", Vector3(4.3, 0.21, 1.9), -20, 1.15)
	Decor.put(world, "bush_a", Vector3(-3.7, 0.29, 0.5), 0, 0.9)
	Decor.put(world, "toy_ball", Vector3(2.4, 0.62, 1.5), 20, 0.7)
	Decor.put(world, "starfish", Vector3(-2.7, 0.32, 2.9), 40, 1.0)
	Decor.put(world, "shell", Vector3(-0.95, 0.59, 2.95), 10, 1.0)
	_crabs.append(Decor.put(world, "crab", Vector3(0.1, 0.68, 2.2), 24, 0.85))
	# Hazine adası
	Decor.put(world, "island_sand", Vector3(0, 0, far - 0.8), 180).scale = Vector3(1.9, 1.25, 1.5)
	_chest = Decor.put(world, "chest", Vector3(0.9, 0.70, far + 0.6), -14, 1.75)
	Decor.put(world, "flag_goal", Vector3(3.4, 0.55, far - 0.9), -8, 1.4)
	Decor.put(world, "palm_a", Vector3(-3.3, 0.59, far - 1.3), 200, 1.55)
	Decor.put(world, "palm_b", Vector3(1.6, 0.62, far - 2.8), 60, 1.5)
	Decor.put(world, "bush_b", Vector3(-1.6, 0.68, far - 2.4), 0, 1.0)
	Decor.put(world, "starfish", Vector3(-3.1, 0.27, far + 1.8), 10, 1.0)
	_crabs.append(Decor.put(world, "crab", Vector3(3.4, 0.22, far + 1.7), -30, 0.95))
	var sand := [0.61, 0.45, 0.42, 0.61, 0.70, 0.75, 0.76, 0.75, 0.70]
	for i in 9:
		var a := TAU * i / 9.0
		Decor.put(world, "coin", Vector3(0.9 + cos(a) * 1.6, sand[i] + 0.05, far + 0.9 + sin(a) * 1.1), i * 47.0, 0.66).rotation.x = -PI * 0.5
	_gold_light = OmniLight3D.new()
	_gold_light.light_color = Color("#ffd25a")
	_gold_light.light_energy = 0.0
	_gold_light.omni_range = 6.0
	_gold_light.position = Vector3(0.9, 2.1, far + 1.4)
	world.add_child(_gold_light)
	# Yol boyunca iki yanda adacıklar, kayalar ve uzakta fener
	var spots := [[-15.0, -9.0, 1.5, "palm_a"], [16.0, -14.0, 1.4, "palm_b"], [-17.0, -26.0, 1.8, "palm_b"], [15.5, -31.0, 1.7, "palm_a"], [-14.0, -44.0, 1.7, "palm_a"], [18.0, -50.0, 2.0, "palm_b"], [-26.0, -60.0, 2.4, "palm_a"], [8.0, -66.0, 2.1, "palm_a"]]
	for spot: Array in spots:
		var at := Vector3(spot[0], 0, spot[1])
		var size: float = spot[2]
		Decor.put(world, "island_sand", at, spot[1] * 21.0, size)
		Decor.put(world, String(spot[3]), at + Vector3(-0.9, 0.58, 0.2) * size, spot[1] * 9.0, size * 1.2)
		Decor.put(world, "palm_b", at + Vector3(1.0, 0.58, -0.4) * size, spot[1] * 14.0, size)
		Decor.put(world, "bush_a", at + Vector3(0.2, 0.58, 0.9) * size, 0, size)
	Decor.put(world, "lighthouse", Vector3(-15.8, 1.0, -26.6), 14, 1.9)
	Decor.put(world, "house", Vector3(16.0, 0.9, -31.4), -24, 1.2)
	for spot: Vector3 in [Vector3(-8.2, -0.1, -7.6), Vector3(8.8, -0.12, -12.0), Vector3(-9.2, -0.1, -17.2), Vector3(8.4, -0.1, -22.4), Vector3(-8.4, -0.12, -29.6), Vector3(9.0, -0.1, -35.0)]:
		Decor.put(world, "rock_moss", spot, spot.z * 40.0, 1.5)
	for i in 5:
		var side := -1.0 if i % 2 else 1.0
		var boat := Decor.put(world, "boat", Vector3(side * (10.5 + 1.5 * (i % 3)), 0.05, -16.0 - 9.0 * i), 60.0 * side, 1.35)
		Decor.bob(boat.get_child(0), 0.06, 0.9, 4.0)
	Decor.clouds(world, 12, Vector3(-46, 9.5, -92), Vector3(46, 20, -70), 3.2, 5.6, 0.3)
	Decor.clouds(world, 6, Vector3(-30, 9.0, -44), Vector3(30, 13, -30), 1.6, 2.6, 0.3)
	for i in 6:
		world.add_child(Flyer.create("bird", Vector3(-5.0 + 3.4 * (i % 3), 6.4 + 0.6 * (i % 3), -10.0 - 7.0 * i), 3.4 + 0.5 * (i % 4), 0.32, 1.1))


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	hero.play_once(&"wave", 0.9)
	_follow(START, seconds + 0.5)
	after(0.7, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(START, 1.2, 0.6, Vector3(0.6, 0, -1)).finished.connect(func() -> void: hero.face_direction(Vector3(0.12, 0, 1)))
	)


## Kamera kahramanın arkasından, yolu ve hazine adasını görecek biçimde ilerler.
func _follow(at: Vector3, seconds: float) -> void:
	_focus = at
	var x := at.x * 0.22
	cam.glide(Vector3(x, 5.9, at.z + 7.8), Vector3(x, 2.25, at.z - 5.0), seconds, 44)


func start_play() -> void:
	_panel = AskPanel.new()
	_panel.listen.connect(repeat_line)
	play_ui.add_child(_panel)
	_ask()


func stop_play() -> void:
	_panel.leave()
	_locked = true
	_clear_row()
	frame_hero(0.0, 0.16)


func _pick_question() -> Dictionary:
	var list := Content.questions()
	if _asked.size() >= list.size() - 1:
		_asked = _asked.slice(-7)
	var fresh := list.filter(func(q: Dictionary) -> bool: return not _asked.has(q.id))
	var question: Dictionary = fresh.pick_random()
	_asked.append(question.id)
	return question


func _ask() -> void:
	if not playing():
		return
	_question = _pick_question()
	_tries = 0
	_panel.ask(String(_question.q))
	last_line = "q_%d" % int(_question.id)
	var options := Content.shuffled(range(3))
	for lane in 3:
		var choice := Step.new()
		choice.option = _question.options[options[lane]]
		choice.lane = lane
		_choices.append(choice)
		after(0.1 + 0.16 * lane, _raise.bind(choice))
	_read_out()
	# Üç kart da görünmeden taşa basılamaz.
	after(1.05, func() -> void: _locked = false)


## Soru ve ardından soldan sağa seçenekler okunur; okunan kart zıplar.
func _read_out() -> void:
	Voice.say(last_line)
	Voice.then(_choices.map(func(c: Step) -> String: return "opt_" + Content.slug(String(c.option.text))))


func repeat_line() -> void:
	if state == State.PLAYING and not _choices.is_empty():
		_read_out()
	else:
		super.repeat_line()


func _point_out(key: String, _seconds: float) -> void:
	for choice in _choices:
		if choice.alive and is_instance_valid(choice.card) and key == "opt_" + Content.slug(String(choice.option.text)):
			choice.card.hop(0.13)


func _stone_at(lane: int) -> Vector3:
	return Vector3((lane - 1) * LANE, 0, FIRST - ROW * _row + (0.0 if lane == 1 else 0.35))


func _raise(choice: Step) -> void:
	if state != State.PLAYING:
		return
	var at := _stone_at(choice.lane)
	choice.stone = Decor.put(world, "hop_stone", at + Vector3(0, SUNK, 0), choice.lane * 67.0 + _row * 40.0, STONE)
	choice.card = PictureCard.create(String(choice.option.icon), String(choice.option.text), {"width": 3.2, "height": 3.15, "letter": 0.45, "border": Color(LETTERS[choice.lane])})
	choice.stone.get_parent().add_child(choice.card)
	choice.card.position = at + Vector3(0, STONE_TOP + 0.05, -0.55)
	choice.card.rotation = Vector3(-0.22, -0.10 * (choice.lane - 1), 0)
	choice.card.scale = Vector3.ONE * 0.01
	Fx.splash(world, at + Vector3(0, 0.1, 0), 26, 4.6, 0.2)
	Fx.ring(world, at + Vector3(0, 0.12, 0), 2.6, Color(1, 1, 1, 0.8), 0.7, true)
	Sound.play_sfx("splash", 0.94 + 0.08 * choice.lane, -7.0)
	choice.stone.create_tween().tween_property(choice.stone, "position:y", STONE_TOP - 0.05, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tween := choice.card.create_tween()
	tween.tween_interval(0.28)
	tween.tween_property(choice.card, "scale", Vector3.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _clear_row(keep: Step = null) -> void:
	for choice in _choices:
		if choice != keep and choice.alive:
			_sink(choice)
	_choices.clear()


func _sink(choice: Step) -> void:
	choice.alive = false
	if not is_instance_valid(choice.stone):
		return
	var fall := choice.stone.create_tween()
	fall.tween_property(choice.stone, "position:y", SUNK, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.tween_callback(choice.stone.queue_free)
	var card := choice.card
	var tween := card.create_tween().set_parallel(true)
	tween.tween_property(card, "position:y", SUNK - 1.2, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(card, "rotation:z", randf_range(-0.4, 0.4), 0.5)
	tween.chain().tween_callback(card.queue_free)


# ---------------------------------------------------------------------------
# Seçim
# ---------------------------------------------------------------------------

func press(_id: int, at: Vector2) -> void:
	if _locked:
		return
	var best: Step = null
	var near := 1.0
	for choice in _choices:
		if not choice.alive or not is_instance_valid(choice.card):
			continue
		var area := choice.card.screen_area(cam, 34.0)
		# Kartın altındaki taş da dokunma alanına girer.
		area.size.y += 70.0
		if area.has_point(at):
			var far := absf(at.x - area.get_center().x) / area.size.x
			if far < near:
				near = far
				best = choice
	if best != null:
		choose(best)


func key_down(key: Key) -> void:
	var lane := [KEY_1, KEY_2, KEY_3].find(key)
	if key in [KEY_LEFT, KEY_UP, KEY_RIGHT]:
		lane = [KEY_LEFT, KEY_UP, KEY_RIGHT].find(key)
	for choice in _choices:
		if choice.lane == lane and choice.alive and not _locked:
			choose(choice)


## El, kartın yazısını kapatmasın diye kartın altındaki taşı gösterir.
func hint_spot() -> Variant:
	for choice in _choices:
		if choice.option == _question.options[0] and is_instance_valid(choice.card):
			return cam.to_screen(choice.card.to_global(Vector3(0, -0.1, 0.5)))
	return null


func choose(choice: Step) -> void:
	_locked = true
	Voice.stop()
	if choice.option == _question.options[0]:
		_right(choice)
	else:
		_wrong(choice)


func _right(choice: Step) -> void:
	var top := _stone_at(choice.lane) + Vector3(0, STONE_TOP + 0.08, 0.3)
	var card := choice.card
	card.set_face(Color("#8df09a"), Color("#0b5a26"))
	card.set_border(Pal.GREEN)
	card.hop(0.2)
	var at := card.to_global(Vector3(0, card.height * 0.5, 0.2))
	Fx.stars(world, at, 16, 4.6, 0.3)
	Sound.play_sfx("correct")
	_panel.leave()
	# Kart kahramana yer açmak için arkaya devrilip parıltıya dönüşür.
	after(0.42, Toyland.shrink.bind(card, 0.3))
	_clear_row(choice)
	var worth := maxf(0.4, 1.0 - 0.3 * _tries)
	after(0.45, func() -> void:
		Sound.play_sfx("hop")
		_follow(top, 1.1)
		hero.hop_to(top, 1.5, 0.62, Vector3(top.x - hero.position.x, 0, -4)).finished.connect(func() -> void:
			Sound.play_sfx("land", 1.0, -3.0)
			Sound.buzz(25)
			_dip(choice.stone, top)
			hero.face_direction(Vector3(0.1, 0, 1), 0.3)
			hero.play_once(&"cheer", 1.1)
			hero.mood("happy", 2.0)
			gain(worth, top + Vector3(0, 1.6, 0), 2)
		)
	)
	var pause := maxf(1.5, 1.15 + Voice.seconds("why_%d" % int(_question.id)))
	var why := "why_%d" % int(_question.id)
	after(0.75, func() -> void: Voice.say(why))
	_row += 1
	if _row < _steps:
		after(pause, _ask)
	else:
		after(pause, _reach_treasure)


## Yanlış taş: kahraman üstüne zıplar, taş suya gömülür, kahraman gülerek geri sıçrar.
func _wrong(choice: Step) -> void:
	_tries += 1
	var back := hero.position
	var top := _stone_at(choice.lane) + Vector3(0, STONE_TOP + 0.08, 0.55)
	choice.card.set_face(Color("#ffb0ba"), Color("#7a0f24"))
	hero.hop_to(top, 1.4, 0.55, Vector3(top.x - back.x, 0, -4)).finished.connect(func() -> void:
		miss()
		Fx.splash(world, Vector3(top.x, 0.2, top.z), 44, 5.6, 0.22)
		Sound.play_sfx("splash", 0.9)
		hero.mood("wow", 1.0)
		_sink(choice)
		var dive := hero.create_tween()
		dive.tween_property(hero, "position:y", -0.75, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		dive.tween_callback(func() -> void:
			Sound.play_sfx("boing")
			Fx.splash(world, Vector3(top.x, 0.2, top.z), 26, 4.8, 0.2)
			hero.hop_to(back, 1.7, 0.62, Vector3(back.x - top.x, 0, 3)).finished.connect(func() -> void:
				hero.face_direction(Vector3(0.12, 0, 1), 0.2)
				hero.play_once(&"dizzy", 0.9)
				hero.mood("happy", 1.5)
				Voice.oops()
				_locked = false
			)
		)
	)


## İnişte taş suya gömülüp geri yükselir; kahraman da onunla birlikte.
func _dip(stone: Node3D, top: Vector3) -> void:
	Fx.splash(world, top + Vector3(0, -0.15, 0), 16, 3.0, 0.15)
	Fx.ring(world, Vector3(top.x, 0.1, top.z), 2.4, Color(1, 1, 1, 0.75), 0.7, true)
	var tween := stone.create_tween()
	tween.tween_method(func(t: float) -> void:
		var sink := -0.27 * sin(t * PI) * (1.0 - t)
		stone.position.y = STONE_TOP - 0.05 + sink
		if Vector2(hero.position.x - top.x, hero.position.z - top.z).length() < 0.3 and state == State.PLAYING:
			hero.position.y = top.y + sink
	, 0.0, 1.0, 0.55)


func _reach_treasure() -> void:
	if not playing():
		return
	var z := _goal_z()
	var spot := Vector3(-1.1, 0.49, z + 2.0)
	Sound.play_sfx("hop")
	cam.glide(Vector3(0.2, 3.9, z + 10.2), Vector3(0.2, 1.5, z), 1.3, 38)
	hero.hop_to(spot, 1.9, 0.8, Vector3(spot.x - hero.position.x, 0, -4)).finished.connect(func() -> void:
		Sound.play_sfx("land")
		Fx.puff(world, spot, 10, 0.34, Color("#ffe9b8"))
		hero.face_direction(Vector3(0.35, 0, 1))
		hero.play(&"dance")
		hero.mood("happy", 6.0)
	)
	after(0.9, func() -> void:
		Sound.play_sfx("chest")
		Voice.say("bridge_chest")
		var lid := _chest.find_child("Lid", true, false) as Node3D
		_chest.create_tween().tween_property(lid, "rotation:x", -1.75, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_gold_light.create_tween().tween_property(_gold_light, "light_energy", 2.6, 0.5)
		var mouth := _chest.position + Vector3(0, 1.5, 0.4)
		Fx.confetti(world, mouth, 90, 8.0, 0.2, [Color("#ffcf33"), Color("#ffe98a"), Color("#ffb21f"), Color.WHITE])
		Fx.stars(world, mouth, 22, 5.6, 0.32)
		Fx.ambient(world, mouth + Vector3(0, 0.3, 0), Vector3(0.9, 0.8, 0.5), 20, 0.13, Color("#fff0a0"), "star")
		Sound.play_sfx("sparkle")
		gain(1.0, mouth, 3)
		finish(2.2)
	)


# ---------------------------------------------------------------------------
# Canlılık
# ---------------------------------------------------------------------------

func ambient(delta: float) -> void:
	_time += delta
	for choice in _choices:
		if choice.alive and is_instance_valid(choice.card):
			choice.card.rotation.z = 0.025 * sin(_time * 1.7 + choice.lane * 1.4)
	for i in _crabs.size():
		var claw := 0.35 * maxf(0.0, sin(_time * 5.0 + i))
		(_crabs[i].find_child("ClawL", true, false) as Node3D).rotation.z = claw
		(_crabs[i].find_child("ClawR", true, false) as Node3D).rotation.z = -claw
	_next_leap -= delta
	if _next_leap <= 0.0:
		_next_leap = randf_range(1.8, 3.6)
		_leap()


## İki yanda sudan fırlayıp dalan balık.
func _leap() -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var from := Vector3(side * randf_range(7.2, 10.5), -0.35, _focus.z - randf_range(2.0, 10.0))
	var fish := Decor.put(world, "fish", from, 90.0 * side, 1.35)
	Assets.tint_model(fish, [Color("#ff9a3d"), Color("#ff6fa5"), Color("#ffd23f")][randi() % 3], "gloss")
	Fx.splash(world, from + Vector3(0, 0.4, 0), 10, 2.6, 0.13)
	var tween := fish.create_tween()
	tween.tween_method(func(t: float) -> void:
		fish.position = from + Vector3(side * 2.8 * t, 6.0 * t * (1.0 - t), 0)
		fish.rotation.x = -atan2(6.0 * (1.0 - 2.0 * t), 2.8)
		fish.rotation.z = 0.2 * sin(t * 20.0)
	, 0.0, 1.0, 0.95)
	tween.tween_callback(func() -> void:
		Fx.splash(world, fish.position + Vector3(0, 0.4, 0), 14, 3.0, 0.13)
		fish.queue_free()
	)
