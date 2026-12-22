class_name BridgeGame
extends Level
## Boşluk Doldurma, hazine koyunda: doğru kelime sudan bir taş çıkarır, kahraman
## üstüne zıplar. Beş taş sonra hazine adası; sandık açılır.

const START := Vector3(1.5, 0.62, 0.5)
const FIRST_STONE := 5.7
const STONE_GAP := 2.9
const STONE_TOP := 0.30
const SUNK := -1.5
const GOAL_X := 23.0
const BOARD_GAP := 2.72
const BOARD_Z := 3.7
const BOARD_COLORS := [Color("#ff5fa3"), Color("#ffb21f"), Color("#17b8a6")]

class Word:
	var root: Node3D
	var board: TextBoard
	var choice: Dictionary
	var home := Vector3.ZERO
	var color := Color.WHITE
	var phase := 0.0
	var depth := SUNK
	var hover := 0.0
	var alive := true


var _steps := 5
var _solved := 0
var _locked := true
var _options: Array = []
var _words: Array[Word] = []
var _stones: Array[Node3D] = []
var _banner: SentenceBanner
var _track: StepTrack
var _arrow: Sprite3D
var _chest: Node3D
var _gold_light: OmniLight3D
var _crabs: Array[Node3D] = []
var _hovered: Word
var _time := 0.0
var _next_leap := 1.5
var _focus := 0.0


func build_world() -> void:
	_steps = clampi(int(QuestionBank.as_number(game.get("targetSteps"), 5)), 1, 9)
	Look.apply(world, "sea", {"shadow_distance": 34.0, "haze_from": 26.0, "haze_to": 90.0})
	_build_lagoon()
	for i in _steps:
		var stone := Decor.put(world, "hop_stone", _stone_at(i) + Vector3(0, SUNK, 0), i * 67.0, 1.12)
		stone.visible = false
		_stones.append(stone)
	_arrow = Sprite3D.new()
	_arrow.texture = Toy.icon_texture("arrow_down")
	_arrow.pixel_size = 0.0052
	_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_arrow.shaded = false
	_arrow.visible = false
	world.add_child(_arrow)
	hero = Hero.for_group(group_key)
	world.add_child(hero)
	hero.position = START
	hero.rotation.y = 0.12
	_focus = START.x
	cam.place(Vector3(3.4, 2.5, 9.2), Vector3(3.2, 1.55, 0), 36)
	cam.sway = 0.1


func _goal_x() -> float:
	return FIRST_STONE + STONE_GAP * (_steps - 1) + (GOAL_X - FIRST_STONE - STONE_GAP * 4.0)


func _stone_at(index: int) -> Vector3:
	return Vector3(FIRST_STONE + STONE_GAP * index, 0, -0.35 if index % 2 else 0.3)


func _build_lagoon() -> void:
	var far := _goal_x()
	Decor.sea(world, 0.0, {"center": Vector2(far * 0.5, 0.0), "shore": 13.0, "far_edge": 52.0}, 300.0)
	# Başlangıç adası
	Decor.put(world, "island_sand", Vector3.ZERO, 0, 1.06)
	Decor.put(world, "palm_a", Vector3(-1.9, 0.6, -1.5), 30, 1.25)
	Decor.put(world, "palm_b", Vector3(-2.7, 0.55, 0.2), -20, 1.1)
	Decor.put(world, "bush_a", Vector3(-0.8, 0.6, -2.1), 0, 0.9)
	Decor.put(world, "sign_post", Vector3(3.0, 0.52, -1.3), -14, 1.1)
	Decor.put(world, "toy_ball", Vector3(-0.7, 0.62, 1.7), 20, 0.7)
	Decor.put(world, "starfish", Vector3(2.6, 0.55, 1.8), 40, 1.0)
	Decor.put(world, "shell", Vector3(1.6, 0.58, 2.3), 10, 1.0)
	_crabs.append(Decor.put(world, "crab", Vector3(0.3, 0.6, 2.5), 24, 0.85))
	# Hazine adası
	Decor.put(world, "island_sand", Vector3(far, 0, 0), 140, 1.1)
	_chest = Decor.put(world, "chest", Vector3(far + 0.3, 0.62, -0.1), -16, 1.5)
	Decor.put(world, "flag_goal", Vector3(far + 2.2, 0.6, -0.9), -8, 1.15)
	Decor.put(world, "palm_a", Vector3(far + 2.0, 0.55, -2.2), 200, 1.35)
	Decor.put(world, "palm_b", Vector3(far - 1.2, 0.55, -2.5), 60, 1.2)
	Decor.put(world, "bush_b", Vector3(far + 0.4, 0.6, -2.3), 0, 0.9)
	Decor.put(world, "starfish", Vector3(far - 1.6, 0.56, 2.1), 10, 1.0)
	_crabs.append(Decor.put(world, "crab", Vector3(far + 2.0, 0.6, 1.6), -30, 0.95))
	for i in 9:
		var a := TAU * i / 9.0
		Decor.put(world, "coin", Vector3(far + 0.3 + cos(a) * 1.35, 0.66, 0.1 + sin(a) * 1.0), i * 47.0, 0.6).rotation.x = -PI * 0.5
	_gold_light = OmniLight3D.new()
	_gold_light.light_color = Color("#ffd25a")
	_gold_light.light_energy = 0.0
	_gold_light.omni_range = 6.0
	_gold_light.position = Vector3(far + 0.3, 1.9, 0.6)
	world.add_child(_gold_light)
	# Uzaktaki adalar, fener, yelkenliler
	for spot: Array in [[-10.0, -17.0, 1.5, "palm_a"], [6.5, -23.0, 1.9, "palm_b"], [18.0, -19.0, 1.4, "palm_a"], [34.0, -16.0, 1.7, "palm_b"], [41.0, -27.0, 2.2, "palm_a"]]:
		var at := Vector3(spot[0], 0, spot[1])
		var size: float = spot[2]
		Decor.put(world, "island_sand", at, spot[0] * 21.0, size)
		Decor.put(world, String(spot[3]), at + Vector3(-0.9, 0.58, 0.2) * size, spot[0] * 9.0, size * 1.2)
		Decor.put(world, "palm_b", at + Vector3(1.0, 0.58, -0.4) * size, spot[0] * 14.0, size)
		Decor.put(world, "bush_a", at + Vector3(0.2, 0.58, 0.9) * size, 0, size)
	Decor.put(world, "lighthouse", Vector3(18.6, 1.0, -18.4), -10, 1.9)
	Decor.put(world, "house", Vector3(33.6, 1.0, -15.4), -16, 1.2)
	var fleet := Decor.Drift.new()
	fleet.speed = 0.55
	fleet.low = -16.0
	fleet.high = 44.0
	world.add_child(fleet)
	for i in 4:
		var boat := Decor.put(fleet, "boat", Vector3(-9.0 + 13.5 * i, 0.05, -8.2 - 3.6 * (i % 3)), 100 + 6 * i, 1.15 + 0.2 * (i % 2))
		Decor.bob(boat.get_child(0), 0.06, 0.9, 4.0)
	for spot: Vector3 in [Vector3(-5.4, -0.1, -4.6), Vector3(9.4, -0.12, -5.0), Vector3(15.8, -0.1, -6.2), Vector3(29.4, -0.1, -4.4), Vector3(12.6, -0.12, -9.6)]:
		Decor.put(world, "rock_moss", spot, spot.x * 40.0, 1.5)
	Decor.clouds(world, 10, Vector3(-26, 8.5, -48), Vector3(52, 15, -34), 2.0, 3.6, 0.3)
	for i in 5:
		world.add_child(Flyer.create("bird", Vector3(-2.0 + 7.0 * i, 6.2 + 0.7 * (i % 3), -9.0 - 2.0 * (i % 2)), 3.4 + 0.5 * i, 0.32, 1.1))


# ---------------------------------------------------------------------------
# Tur
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	hero.play_once(&"wave", 1.2)
	_glide_to(START.x, seconds + 0.5)


## Kamera kahramanla birlikte koyda ilerler.
func _glide_to(x: float, seconds: float) -> void:
	_focus = clampf(x + 1.5, 3.1, _goal_x() - 1.6)
	cam.glide(Vector3(_focus, 4.8, 10.2), Vector3(_focus, 1.06, 0), seconds, 36)


func start_play() -> void:
	_banner = SentenceBanner.make("blue", 1060.0, 48.0)
	play_ui.add_child(_banner)
	_track = StepTrack.create(_steps, "g_bridge", Pal.team(group_key))
	play_ui.add_child(_track)
	_track.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_track.position = Vector2(play_ui.size.x - _track.custom_minimum_size.x * 0.86 - 34, 150)
	_track.scale = Vector2(0.86, 0.86)
	_ask()


func stop_play() -> void:
	_banner.leave()
	_locked = true
	_arrow.visible = false
	for word in _words:
		_sink(word)
	Toy.pop_out(_track)
	if _solved >= _steps:
		var x := _goal_x()
		cam.glide(Vector3(x - 0.4, 2.7, 7.6), Vector3(x - 0.4, 1.35, 0), 1.0, 36)
	else:
		cam.glide(hero.position + Vector3(0.0, 1.9, 6.6), hero.position + Vector3(0.0, 0.95, 0), 1.1, 36)
		hero.face_direction(Vector3(0, 0, 1))


func _ask() -> void:
	if state != State.PLAYING or _solved >= _steps:
		return
	var question := Game.current_question("bridge")
	_options = QuestionBank.shuffled(QuestionBank.answer_choices(question))
	var texts: Array = _options.map(func(o: Dictionary) -> String: return String(o.get("text", "")))
	_banner.ask_blank(String(question.get("question", "")), texts)
	_float_words(0.1)
	_arrow.visible = true
	_locked = true
	after(0.45, func() -> void: _locked = false)


func _float_words(delay: float) -> void:
	for i in _options.size():
		var word := Word.new()
		word.choice = _options[i]
		word.color = BOARD_COLORS[i % BOARD_COLORS.size()]
		word.home = Vector3(_focus + (i - (_options.size() - 1) * 0.5) * BOARD_GAP, 0, BOARD_Z)
		word.phase = randf() * TAU
		word.root = Node3D.new()
		world.add_child(word.root)
		Decor.put(word.root, "buoy", Vector3.ZERO, randf() * 90.0, 1.12)
		var tilt := Node3D.new()
		tilt.position = Vector3(0, 0.95, 0.05)
		tilt.rotation.x = -0.42
		word.root.add_child(tilt)
		Shapes.rod(word.root, Vector3(0, 0.1, 0), Vector3(0, 0.9, 0), 0.07, Assets.tinted("satin", Color("#c98a4b")))
		word.board = TextBoard.create(String(word.choice.get("text", "")), {"width": 2.16, "letter": 0.50, "max_height": 1.0, "min_height": 0.92, "border": word.color, "radius": 0.24, "depth": 0.22})
		tilt.add_child(word.board)
		word.root.position = word.home + Vector3(0, SUNK, 0)
		_words.append(word)
		after(delay + 0.09 * i, func() -> void:
			if not word.alive:
				return
			Fx.splash(world, word.home + Vector3(0, 0.05, 0), 16, 3.4, 0.15)
			Sound.play_sfx("pop", 0.9 + 0.12 * i, -5.0)
			var tween := word.root.create_tween()
			tween.tween_property(word, "depth", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)


func _sink(word: Word, delay: float = 0.0) -> void:
	if not word.alive:
		return
	word.alive = false
	_words.erase(word)
	if _hovered == word:
		_hovered = null
	var tween := word.root.create_tween()
	tween.tween_interval(maxf(0.001, delay))
	tween.tween_property(word, "depth", SUNK, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(word.root, "position:y", SUNK, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(word.root.queue_free)


func _choose(word: Word) -> void:
	if _locked or not playing() or _solved >= _steps or not word.alive:
		return
	_locked = true
	if bool(word.choice.get("isCorrect", false)):
		_right(word)
	else:
		_wrong(word)


func _right(word: Word) -> void:
	var before := Game.group_score(group_key)
	var at := word.board.global_position
	Game.answer_bridge(true)
	pop_points(Game.group_score(group_key) - before, at + Vector3(0, 0.7, 0))
	word.board.set_face(Pal.GREEN, Color.WHITE)
	Fx.stars(world, at + Vector3(0, 0, 0.4), 12, 4.0, 0.26)
	Fx.confetti(world, at, 26, 5.0, 0.16)
	_fly_word(String(word.choice.get("text", "")), cam.to_screen(at))
	hero.mood("happy", 2.0)
	_arrow.visible = false
	for other: Word in _words.duplicate():
		_sink(other, 0.22 if other == word else 0.0)
	var index := _solved
	_solved += 1
	_track.set_done(_solved)
	after(0.22, _raise_stone.bind(index))
	after(0.62, _hop.bind(_stone_at(index) + Vector3(0, STONE_TOP, 0), 0.72, 0.52, index))
	if _solved < _steps:
		after(1.34, _ask)
	else:
		after(1.45, _reach_treasure)


## Seçilen kelime tabeladan afişteki boşluğa uçar.
func _fly_word(text: String, from: Vector2) -> void:
	var goal := _banner.slot_center()
	var flying := Toy.title(text, 62, Color.WHITE, Pal.GREEN_DARK, 0.26)
	play_ui.add_child(flying)
	flying.size = flying.get_combined_minimum_size()
	flying.pivot_offset = flying.size * 0.5
	flying.position = from - flying.size * 0.5
	var home := flying.position
	var end := goal - flying.size * 0.5
	var tween := flying.create_tween()
	tween.tween_method(func(t: float) -> void:
		flying.position = home.lerp(end, t) + Vector2(0, -150.0 * sin(t * PI) * (1.0 - t))
		flying.scale = Vector2.ONE * lerpf(1.15, 0.8, t)
	, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		flying.queue_free()
		_banner.fill_in(text)
		_banner.react(true)
		Sound.play_sfx("snap")
	)


func _raise_stone(index: int) -> void:
	var stone := _stones[index]
	stone.visible = true
	var at := _stone_at(index)
	Fx.splash(world, at + Vector3(0, 0.1, 0), 34, 5.2, 0.2)
	Fx.ring(world, at + Vector3(0, 0.12, 0), 2.2, Color(1, 1, 1, 0.8), 0.7, true)
	Sound.play_sfx("splash", 1.0, -3.0)
	stone.create_tween().tween_property(stone, "position:y", STONE_TOP - 0.04, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hop(to: Vector3, height: float, seconds: float, index: int) -> void:
	if state != State.PLAYING:
		return
	Sound.play_sfx("hop", 1.0 + 0.06 * index)
	_glide_to(to.x, 0.95)
	hero.hop_to(to, height, seconds, Vector3(1, 0, 0.85)).finished.connect(func() -> void:
		Sound.play_sfx("land", 1.0, -3.0)
		if index >= 0:
			_dip(_stones[index], to)
		else:
			Fx.puff(world, to, 10, 0.3, Color("#ffe9b8"))
		hero.play_once(&"cheer", 0.9)
		hero.face_direction(Vector3(0.35, 0, 1), 0.35)
	)


## İnişte taş suya gömülüp geri yükselir; kahraman da onunla birlikte.
func _dip(stone: Node3D, top: Vector3) -> void:
	Fx.splash(world, top + Vector3(0, -0.15, 0), 14, 2.8, 0.14)
	Fx.ring(world, Vector3(top.x, 0.1, top.z), 2.0, Color(1, 1, 1, 0.75), 0.7, true)
	var tween := stone.create_tween()
	tween.tween_method(func(t: float) -> void:
		var sink := -0.17 * sin(t * PI) * (1.0 - t) * 1.6
		stone.position.y = STONE_TOP - 0.04 + sink
		if Vector2(hero.position.x - top.x, hero.position.z - top.z).length() < 0.3 and state == State.PLAYING:
			hero.position.y = top.y + sink
	, 0.0, 1.0, 0.55)


func _reach_treasure() -> void:
	if state != State.PLAYING:
		return
	var x := _goal_x()
	_banner.leave()
	_hop(Vector3(x - 1.55, 0.62, 0.7), 1.5, 0.72, -1)
	cam.glide(Vector3(x - 1.0, 3.4, 8.6), Vector3(x - 0.7, 1.2, 0), 1.1, 36)
	after(0.95, func() -> void:
		Sound.play_sfx("chest")
		var lid := _chest.find_child("Lid", true, false) as Node3D
		_chest.create_tween().tween_property(lid, "rotation:x", -1.75, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_gold_light.create_tween().tween_property(_gold_light, "light_energy", 2.6, 0.5)
		var mouth := _chest.position + Vector3(0, 1.4, 0.2)
		Fx.confetti(world, mouth, 90, 8.0, 0.18, [Color("#ffcf33"), Color("#ffe98a"), Color("#ffb21f"), Color.WHITE])
		Fx.stars(world, mouth, 22, 5.6, 0.3)
		Fx.ambient(world, mouth + Vector3(0, 0.3, 0), Vector3(0.8, 0.7, 0.5), 20, 0.12, Color("#fff0a0"), "star")
		hero.face_direction(Vector3(0.25, 0, 1))
		hero.play(&"dance")
		hero.mood("happy", 6.0)
		Sound.play_sfx("sparkle")
	)
	after(2.5, complete_turn)


func _wrong(word: Word) -> void:
	var before := Game.group_score(group_key)
	var at := word.board.global_position
	Game.answer_bridge(false)
	pop_points(Game.group_score(group_key) - before, at + Vector3(0, 0.7, 0))
	word.board.set_face(Pal.RED, Color.WHITE)
	_banner.react(false)
	cam.shake(0.22, 0.3)
	Fx.puff(world, at + Vector3(0, 0, 0.3), 9, 0.34, Color("#ffd3da"))
	hero.play_once(&"dizzy", 1.1)
	hero.mood("dizzy", 1.2)
	# Seçenekler suya dalıp yeni sırayla geri çıkar.
	after(0.42, func() -> void:
		for other: Word in _words.duplicate():
			_sink(other)
	)
	after(0.84, func() -> void:
		if state == State.PLAYING:
			_options = QuestionBank.shuffled(_options)
			_float_words(0.02)
	)
	after(1.2, func() -> void: _locked = false)


# ---------------------------------------------------------------------------
# Giriş ve canlılık
# ---------------------------------------------------------------------------

func _word_at(point: Vector2) -> Word:
	for word in _words:
		var area := Rect2(cam.to_screen(word.board.global_position), Vector2.ZERO)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			area = area.expand(cam.to_screen(word.board.to_global(Vector3(corner.x * word.board.width * 0.5, corner.y * word.board.height * 0.5, 0.1))))
		if area.grow(16.0).has_point(point):
			return word
	return null


func play_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(_word_at(event.position) if not _locked else null)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var word := _word_at(event.position)
		if word != null:
			_choose(word)
	elif event is InputEventKey and event.pressed and not event.echo:
		var index := [KEY_1, KEY_2, KEY_3].find(event.keycode)
		if index >= 0 and index < _words.size():
			_choose(_words[index])


func _set_hover(word: Word) -> void:
	if word == _hovered:
		return
	if _hovered != null and _hovered.alive:
		_hovered.board.set_border(_hovered.color)
	_hovered = word
	if word != null:
		word.board.set_border(Color.WHITE)
		Sound.play_sfx("hover")
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if word != null else Input.CURSOR_ARROW)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func ambient(delta: float) -> void:
	_time += delta
	for word in _words:
		word.hover = move_toward(word.hover, 1.0 if word == _hovered else 0.0, delta * 7.0)
		var wave := sin(_time * 1.9 + word.phase)
		word.root.position = word.home + Vector3(0, word.depth + 0.06 * wave + 0.10 * word.hover, 0)
		word.root.rotation = Vector3(0.03 * cos(_time * 1.5 + word.phase), 0, 0.045 * sin(_time * 1.3 + word.phase))
		word.root.scale = Vector3.ONE * (1.0 + 0.07 * word.hover)
	if _arrow.visible and _solved < _steps:
		_arrow.position = _stone_at(_solved) + Vector3(0, 1.0 + 0.16 * sin(_time * 5.0), 0)
	for i in _crabs.size():
		var claw := 0.35 * maxf(0.0, sin(_time * 5.0 + i))
		(_crabs[i].find_child("ClawL", true, false) as Node3D).rotation.z = claw
		(_crabs[i].find_child("ClawR", true, false) as Node3D).rotation.z = -claw
	_next_leap -= delta
	if _next_leap <= 0.0:
		_next_leap = randf_range(1.8, 3.6)
		_leap()


## Arka planda sudan fırlayıp dalan balık.
func _leap() -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var from := Vector3(_focus + randf_range(-6.0, 6.0) - side * 1.4, -0.35, randf_range(-6.0, -2.6))
	var fish := Decor.put(world, "fish", from, 90.0 * side, 1.25)
	Assets.tint_model(fish, [Color("#ff9a3d"), Color("#ff6fa5"), Color("#ffd23f")][randi() % 3], "gloss")
	Fx.splash(world, from + Vector3(0, 0.4, 0), 10, 2.6, 0.12)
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


## Deneme aracı: istenen türden bir kelimeyi seçer.
func test_answer(good: bool) -> void:
	for word in _words:
		if bool(word.choice.get("isCorrect", false)) == good:
			_choose(word)
			return
