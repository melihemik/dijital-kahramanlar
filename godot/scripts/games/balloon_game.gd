class_name BalloonGame
extends Level
## Balon Oyunu, gökyüzü festivalinde: doğru cevabı taşıyan balonu patlat.
## Balonlar bulutların arasından yükselir, cevap kartlarını iplerinde taşır.

const COLORS := [Color("#ff4f86"), Color("#2f9dff"), Color("#ffb81f"), Color("#35c95f"), Color("#9a5cff")]
const EYE := Vector3(0, 0.35, 15.5)
const LOOK_AT := Vector3(0, 0.35, 0)
const TOP := 5.6
const LANES := 5

class Floater:
	var root: Node3D
	var balloon: Node3D
	var sign: Node3D
	var board: TextBoard
	var color := Color.WHITE
	var choice := {}
	var lane := 0.0
	var y := 0.0
	var z := 0.0
	var pace := 0.5
	var wave_speed := 0.5
	var wave_size := 0.1
	var sway_size := 0.15
	var sway_speed := 0.5
	var phase := 0.0
	var time := 0.0
	var boost := 0.0
	var swing := 0.0
	var swing_speed := 0.0
	var last_x := 0.0
	var hover := 0.0
	var shake := 0.0
	var leaving := false
	var leave_speed := 0.0
	var gone := false


var _floaters: Array[Floater] = []
var _banner: QuestionBanner
var _question_id := ""
var _locked := false
var _side := 1.0
var _hovered: Floater
var _wheel: Node3D
var _cabins: Array[Node3D] = []
var _gust := 0.0


func build_world() -> void:
	# A takımı solda, B takımı sağda durur; balon yolları boş tarafa kayar.
	_side = -1.0 if group_key == "A" else 1.0
	Look.apply(world, "day", {"shadow_distance": 44.0, "sun_rot": Vector3(-44, -30, 0)})
	var home := Vector3(7.1 * _side, -3.75, -0.6)
	Decor.put(world, "island_m", home, 30, 0.86)
	Decor.put(world, "tent_b", home + Vector3(1.15 * _side, 0, -1.3), -18 * _side, 0.98)
	Decor.put(world, "bush_a", home + Vector3(-1.5 * _side, 0, -1.0), 20, 0.7)
	Decor.put(world, "flower_a", home + Vector3(-1.75 * _side, 0, 0.5), 0, 1.0)
	Decor.put(world, "flower_c", home + Vector3(-1.35 * _side, 0, 1.1), 0, 1.0)
	Decor.put(world, "flower_b", home + Vector3(1.6 * _side, 0, 0.9), 0, 1.0)
	hero = Hero.for_group(group_key)
	world.add_child(hero)
	hero.position = home + Vector3(-0.1 * _side, 0, 0.75)
	hero.scale = Vector3.ONE * 1.28
	hero.rotation.y = -0.38 * _side
	_build_background()
	cam.place(home + Vector3(-2.3 * _side, 2.15, 9.6), home + Vector3(-1.1 * _side, 1.25, 0), 36)
	cam.sway = 0.1


func _build_background() -> void:
	var flip := -_side
	Decor.put(world, "island_l", Vector3(9.5 * flip, -4.6, -17), 0, 0.95)
	_wheel = Decor.put(world, "ferris_wheel", Vector3(10.2 * flip, -4.6, -18.0), -16 * flip, 1.6)
	for part in Assets.meshes_in(_wheel):
		if String(part.name).begins_with("Cabin"):
			_cabins.append(part)
	Decor.put(world, "tent_b", Vector3(5.9 * flip, -4.6, -14.6), 10, 1.1)
	Decor.put(world, "tree_pink", Vector3(13.6 * flip, -4.6, -15.5), 0, 1.0)
	Decor.put(world, "island_m", Vector3(-8.5 * flip, -1.6, -23), 0, 1.25)
	Decor.put(world, "tent_a", Vector3(-8.6 * flip, -1.6, -23.2), 14, 1.3)
	Decor.put(world, "tree_b", Vector3(-5.8 * flip, -1.6, -23.0), 0, 0.9)
	Decor.put(world, "island_s", Vector3(-1.0 * flip, -4.9, -13), 40, 1.1)
	Decor.put(world, "tree_apple", Vector3(-1.2 * flip, -4.9, -13.2), 0, 0.62)
	Decor.put(world, "rainbow", Vector3(-1.5 * flip, -9.5, -40), 0, 4.0)
	Decor.bob(Decor.put(world, "hot_air_balloon", Vector3(-3.6 * flip, 2.6, -20), 0, 1.35), 0.4, 0.5, 2.0)
	Decor.bob(Decor.tinted(world, "hot_air_balloon", Vector3(3.8 * flip, 4.6, -27), Color("#ffe0f2"), 40, 1.5), 0.4, 0.42, 2.0)
	Decor.bob(Decor.tinted(world, "hot_air_balloon", Vector3(14.0 * flip, 5.8, -30), Color("#e2ffd9"), 80, 1.6), 0.4, 0.46, 2.0)
	Decor.clouds(world, 12, Vector3(-44, 1.0, -48), Vector3(44, 13, -30), 2.0, 4.6, 0.3)
	Decor.clouds(world, 14, Vector3(-40, -13.0, -40), Vector3(40, -8.0, -12), 2.4, 4.2, 0.22)
	Decor.clouds(world, 9, Vector3(-17, -7.2, -8.5), Vector3(17, -5.6, -3.0), 1.3, 2.0, 0.16)
	# Ön bulutlar: balonların doğduğu alt kenarı saklar.
	Decor.clouds(world, 7, Vector3(-9.5, -3.75, 4.6), Vector3(9.5, -3.45, 5.6), 0.72, 0.95, 0.10)
	for i in 3:
		world.add_child(Flyer.create("bird", Vector3(-2.0 + i * 2.6, 3.0 + i * 0.7, -9 - i * 2), 7.0 + i, 0.36, 0.7))


func go_to_play_view(seconds: float) -> void:
	cam.glide(EYE, LOOK_AT, seconds + 0.6)
	hero.play_once(&"cheer", 1.8)


func start_play() -> void:
	_banner = QuestionBanner.create(Pal.team_paint(group_key))
	play_ui.add_child(_banner)
	_next_wave()


func stop_play() -> void:
	_locked = true
	_banner.leave()
	_set_hovered(null)
	for f in _floaters:
		f.leaving = true
	cam.glide(hero.position + Vector3(-2.2 * _side, 1.9, 8.2), hero.position + Vector3(-1.3 * _side, 1.75, 0), 1.1)


# ---------------------------------------------------------------------------
# Balon dalgası
# ---------------------------------------------------------------------------

func _next_wave() -> void:
	if not playing():
		return
	var question := Game.current_question("balloon")
	_question_id = String(question.get("id", ""))
	_banner.ask(String(question.get("question", "")))
	for f in _floaters:
		f.leaving = true
	var choices := _build_choices(question)
	var lanes := QuestionBank.shuffled(range(LANES))
	var depths := QuestionBank.shuffled(range(LANES))
	var colors := QuestionBank.shuffled(COLORS)
	var from := -5.35 if _side < 0.0 else -8.0
	var lane_width := 13.35 / LANES
	for i in choices.size():
		var f := _make_floater(choices[i], colors[i % colors.size()])
		f.lane = from + lane_width * (float(lanes[i]) + 0.5)
		f.z = -0.5 + 0.28 * float(depths[i])
		f.y = -7.4 - randf() * 0.5 - 0.42 * float(depths[i])
		f.boost = randf_range(15.0, 17.0)
		_dress(f)
		_floaters.append(f)
	_locked = false


func _dress(f: Floater) -> void:
	f.pace = randf_range(0.46, 0.64)
	f.wave_speed = randf_range(0.45, 0.80)
	f.wave_size = randf_range(0.07, 0.13)
	f.sway_size = randf_range(0.10, 0.17)
	f.sway_speed = randf_range(0.7, 1.1)
	f.phase = randf() * TAU


func _make_floater(choice: Dictionary, color: Color) -> Floater:
	var f := Floater.new()
	f.choice = choice
	f.color = color
	f.root = Node3D.new()
	world.add_child(f.root)
	f.balloon = Decor.put(f.root, "balloon", Vector3(0, 0.62, 0), randf_range(-25, 25), 1.42)
	Assets.glow_model(f.balloon, color, 0.16)
	f.sign = Node3D.new()
	f.root.add_child(f.sign)
	f.sign.position = Vector3(0, -0.36, 0)
	f.board = TextBoard.create(String(choice.get("text", "")), {"width": 2.34, "max_height": 1.42, "letter": 0.40})
	f.sign.add_child(f.board)
	f.board.position = Vector3(0, -0.46 - f.board.height * 0.5, 0.06)
	var rope := Assets.tinted("matte", Color("#7a4a2b"))
	for side: float in [-1.0, 1.0]:
		Shapes.rod(f.sign, Vector3.ZERO, Vector3(0.78 * side, -0.42, 0.0), 0.022, rope)
	return f


func _build_choices(question: Dictionary) -> Array:
	var correct: Variant = null
	var wrongs: Array = []
	for choice: Dictionary in QuestionBank.answer_choices(question):
		if choice.get("isCorrect", false):
			if correct == null:
				correct = choice
		else:
			wrongs.append(choice)
	if correct == null:
		correct = {"text": "Doğru Seçenek", "isCorrect": true}
	if wrongs.size() < 4:
		var pool: Array = []
		for fallback: Dictionary in QuestionBank.fallback_questions("balloon", group_key):
			for option: Dictionary in QuestionBank.answer_choices(fallback):
				var text := String(option.get("text", ""))
				if option.get("isCorrect", false) or text == "" or text == correct.text:
					continue
				var exists := false
				for item: Dictionary in wrongs + pool:
					if item.get("text") == text:
						exists = true
				if not exists:
					pool.append(option)
		wrongs.append_array(QuestionBank.shuffled(pool).slice(0, 4 - wrongs.size()))
	return QuestionBank.shuffled([correct] + QuestionBank.shuffled(wrongs).slice(0, 4))


func ambient(delta: float) -> void:
	_gust += delta
	if _wheel != null:
		var wheel := _wheel.find_child("Wheel", true, false) as Node3D
		wheel.rotation.z += delta * 0.3
		for cabin in _cabins:
			cabin.rotation.z = -wheel.rotation.z
	for f in _floaters:
		_float(f, minf(delta, 0.05))
	for i in range(_floaters.size() - 1, -1, -1):
		var f := _floaters[i]
		if f.gone or (f.leaving and f.y > TOP + 2.5):
			if is_instance_valid(f.root):
				f.root.queue_free()
			_floaters.remove_at(i)


func _float(f: Floater, delta: float) -> void:
	if f.gone:
		return
	f.time += delta
	var speed := maxf(0.28, f.pace + sin(f.time * f.wave_speed * TAU * 0.5 + f.phase) * f.wave_size + sin(_gust * 0.42) * 0.05)
	if f.boost > 0.0 and f.time < 1.25:
		var k := 1.0 - f.time / 1.25
		speed += f.boost * k * k
	if f.leaving:
		f.leave_speed = minf(26.0, f.leave_speed + delta * 34.0)
		speed += f.leave_speed
	f.y += speed * delta
	if not f.leaving and f.y > TOP:
		# Ekranın üstünden çıkan balon bulutların arasından yeniden yükselir.
		f.y = -7.0 - randf()
		f.boost = 5.0
		f.time = 0.0
		_dress(f)
	var x := f.lane + sin(f.time * f.sway_speed + f.phase) * f.sway_size
	if f.shake > 0.0:
		f.shake = maxf(0.0, f.shake - delta * 2.2)
		x += sin(f.time * 48.0) * 0.16 * f.shake
	f.root.position = Vector3(x, f.y, f.z)
	f.root.rotation.z = -cos(f.time * f.sway_speed + f.phase) * 0.05
	# Kart, sarkaç gibi balonun peşinden sallanır.
	var pull := (x - f.last_x) / maxf(delta, 0.001)
	f.last_x = x
	f.swing_speed += (-f.swing * 26.0 - f.swing_speed * 2.6 - clampf(pull, -4.0, 4.0) * 1.1) * delta
	f.swing = clampf(f.swing + f.swing_speed * delta, -0.5, 0.5)
	f.sign.rotation.z = f.swing - f.root.rotation.z * 0.8
	f.hover = lerpf(f.hover, 1.0 if f == _hovered else 0.0, minf(1.0, delta * 14.0))
	f.root.scale = Vector3.ONE * (1.0 + 0.09 * f.hover)


# ---------------------------------------------------------------------------
# Seçim
# ---------------------------------------------------------------------------

func _pick(point: Vector2) -> Floater:
	var best: Floater = null
	var best_distance := 1.0
	for f in _floaters:
		if f.leaving or f.gone:
			continue
		var unit := cam.to_screen(f.root.position).distance_to(cam.to_screen(f.root.position + Vector3(0, 1, 0)))
		var ball := cam.to_screen(f.balloon.global_position + Vector3(0, -0.05, 0))
		var card := cam.to_screen(f.board.global_position)
		var a := ((point - ball) / (Vector2(0.86, 1.05) * unit)).length()
		var half := Vector2(f.board.width * 0.5 + 0.16, f.board.height * 0.5 + 0.16) * unit
		var b := maxf(absf(point.x - card.x) / half.x, absf(point.y - card.y) / half.y)
		var distance := minf(a, b)
		if distance < best_distance:
			best_distance = distance
			best = f
	return best


func _set_hovered(f: Floater) -> void:
	if f == _hovered:
		return
	_hovered = f
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if f != null else Input.CURSOR_ARROW)
	if f != null:
		Sound.play_sfx("hover")


func tick(_delta: float) -> void:
	var target: Floater = null
	if not _locked:
		target = _pick(get_viewport().get_mouse_position())
	_set_hovered(target)
	if _hovered != null and hero.anim == &"idle":
		var aim := cam.to_screen(_hovered.root.position) - cam.to_screen(hero.position + Vector3(0, 1.6, 0))
		hero.look(Vector2(aim.x, -aim.y).normalized() * 0.9)


func play_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _locked:
		var f := _pick(event.position)
		if f != null:
			get_viewport().set_input_as_handled()
			_choose(f)


func _choose(f: Floater) -> void:
	_locked = true
	_set_hovered(null)
	var good: bool = f.choice.get("isCorrect", false)
	var at := f.balloon.global_position
	var before := Game.group_score(group_key)
	Game.answer_balloon(good)
	pop_points(Game.group_score(group_key) - before, at + Vector3(0, 0.4, 0.5))
	_banner.react(good)
	if good:
		_pop(f, at)
		hero.play_once(&"cheer", 1.5)
		hero.mood("happy", 1.8)
		after(0.42, _next_wave)
	else:
		_deflate(f)
		cam.shake(0.22, 0.3)
		hero.play_once(&"sad", 1.4)
		hero.mood("sad", 1.6)
		# Doğru cevap bir an yeşil parlayarak gösterilir.
		for other in _floaters:
			if other.choice.get("isCorrect", false) and not other.leaving:
				_highlight(other)
		after(1.25, _next_wave)


func _pop(f: Floater, at: Vector3) -> void:
	Sound.play_pop()
	f.gone = true
	Fx.confetti(world, at, 46, 5.4, 0.17, [f.color, f.color.lightened(0.35), Color.WHITE])
	Fx.stars(world, at, 12, 4.4, 0.26)
	Fx.ring(world, at, 1.7, Color(1, 1, 1, 0.9), 0.34)
	cam.shake(0.10, 0.18)
	# Cevap kartı yeşile döner ve soru afişine doğru uçar.
	var card := f.board
	var from := card.global_position
	f.sign.remove_child(card)
	world.add_child(card)
	card.global_position = from
	card.set_face(Color("#7df08a"), Color("#0b5a26"))
	f.root.queue_free()
	var tween := card.create_tween()
	tween.tween_property(card, "position", from + Vector3(0, 0.5, 1.6), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card, "scale", Vector3.ONE * 1.12, 0.18)
	tween.tween_interval(0.16)
	tween.tween_property(card, "position", Vector3(0, 3.4, 1.0), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(card, "scale", Vector3.ONE * 0.05, 0.34).set_ease(Tween.EASE_IN)
	tween.tween_callback(card.queue_free)


## Yanlış balon havasını kaçırarak savrulur.
func _deflate(f: Floater) -> void:
	f.gone = true
	Sound.play_sfx("slide", 1.4, -2.0)
	Fx.ring(world, f.balloon.global_position, 1.5, Color("#ff5a6a"), 0.4)
	f.board.set_face(Color("#ff9aa4"), Color("#7a0f24"))
	var root := f.root
	var start := root.position
	var turn := -1.0 if start.x > 0.0 else 1.0
	var card := f.sign
	var fall := card.create_tween().set_parallel(true)
	fall.tween_property(card, "position:y", -9.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(card, "rotation:z", 1.6 * turn, 1.0)
	var tween := root.create_tween()
	tween.tween_method(func(t: float) -> void:
		var spin := t * TAU * 1.9
		f.balloon.position = Vector3(sin(spin) * 1.5 * t + turn * 3.6 * t, 0.62 + 6.2 * t * t + cos(spin) * 0.7 * t, 0.9 * t)
		f.balloon.rotation = Vector3(0, 0, -spin * turn - 0.6 * turn)
		f.balloon.scale = Vector3(1.0 - 0.72 * t, 1.0 - 0.45 * t, 1.0 - 0.72 * t) * 1.42
	, 0.0, 1.0, 1.05)
	tween.tween_callback(root.queue_free)


func _highlight(f: Floater) -> void:
	f.board.set_face(Color("#7df08a"), Color("#0b5a26"))
	var tween := f.board.create_tween()
	for i in 2:
		tween.tween_property(f.board, "scale", Vector3.ONE * 1.16, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(f.board, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Fx.stars(world, f.board.global_position + Vector3(0, 0, 0.4), 8, 3.0, 0.2, Color("#7df08a"))


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
