class_name WormGame
extends Level
## Solucan Oyunu, meyve bahçesinde: 20x12 tahtada meyveleri ye, gelen Doğru/Yanlış
## sorusunu 10 saniyede cevapla. Kenardaki çalıya giren tırtıl karşı kenardan çıkar.

const COLS := 20
const ROWS := 12
const QUESTION_SECONDS := 10.0
const BALL_STEP := 0.62
const FRUITS := {10: "fruit_green", 20: "fruit_blue", 30: "fruit_red"}
const FRUIT_COLORS := {10: Color("#7be04a"), 20: Color("#4f86ff"), 30: Color("#ff4b4b")}
const FRUIT_INK := {10: Color("#1f6b2c"), 20: Color("#1d3a9e"), 30: Color("#8d1226")}
const FRUIT_SIZE := {10: 1.6, 20: 1.65, 30: 1.85}
const KEYS := {
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
	KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
}
const VIEW := [Vector3(0, 19.6, 14.4), Vector3(0, 0, -0.45)]
const ASK_VIEW := [Vector3(0, 22.6, 17.6), Vector3(0, 0, 1.95)]

## Tahtanın çalı ardında kalan parçası için ikinci kopyası da çizilen gövde parçası.
class Part:
	var node: Node3D
	var twin: Node3D

	func hide_all() -> void:
		node.visible = false
		twin.visible = false


var _cells: Array[Vector2i] = []
## Başın geçtiği hücreler (kenardan taşınca sarmayan, sürekli koordinatlarla).
var _trail: Array[Vector2] = []
var _direction := Vector2i.RIGHT
var _turns: Array[Vector2i] = []
var _progress := 1.0
var _step_seconds := 0.28
var _growth := 0
var _length := 2.0
var _foods: Array[Dictionary] = []
var _biting := {}
var _pending := {}
var _question_left := 0.0
var _asked := {10: [], 20: [], 30: []}
var _buckets := {10: [], 20: [], 30: []}
var _values: Array[int] = [10, 20, 30]

var _bar: TrueFalseBar
var _head: Part
var _tail: Part
var _balls: Array[Part] = []
var _scarf: Part
var _heading := PI * 0.5
var _clock := 0.0
var _blink := 2.0
var _bulges: Array[float] = []
var _dragging := false
var _drag_from := Vector2.ZERO
var _seat := Vector3.ZERO
var _ball_mesh: Mesh
var _ball_materials: Array[Material] = []


func build_world() -> void:
	_step_seconds = maxf(0.05, QuestionBank.as_number(game.get("stepMs"), 280.0) / 1000.0)
	_read_values()
	_build_buckets()
	Look.apply(world, "garden", {"shadow_distance": 46.0, "haze_from": 34.0})
	_build_garden()
	_build_worm()
	var side := -1.0 if group_key == "A" else 1.0
	_seat = Vector3(4.7 * side, 0, -8.75)
	hero = Hero.for_group(group_key)
	world.add_child(hero)
	hero.position = Vector3(0.75, 0, 0.1)
	hero.rotation.y = -0.2
	hero.scale = Vector3.ONE * 1.18
	cam.place(Vector3(-1.5, 2.5, 8.8), Vector3(-1.35, 1.25, 0), 34)
	cam.sway = 0.08


func _read_values() -> void:
	var list: Array[int] = []
	for value in QuestionBank.as_array(game.get("foodValues")):
		var number := int(QuestionBank.as_number(value, 20))
		if not list.has(number):
			list.append(number)
	if not list.is_empty():
		_values = list


func _build_buckets() -> void:
	var questions := Game.questions_for("worm", group_key)
	for index in questions.size():
		var value := QuestionBank.worm_point_value(questions[index], index)
		(_buckets[value if _buckets.has(value) else 20] as Array).append(questions[index])


func _build_garden() -> void:
	Decor.ground(world, 170, -0.05, Color("#7ed34f"), Color("#93e05c"), Color("#69c244"))
	for hill: Array in [[-34, -52, 21, "#8fdc63"], [-8, -60, 25, "#7bd05a"], [22, -54, 22, "#97e06a"], [46, -48, 19, "#84d65f"], [-56, -44, 18, "#7ccf5b"]]:
		var mound := Decor.ball(world, Vector3(hill[0], -7.0, hill[1]), float(hill[2]), Decor.solid(Color(String(hill[3])), 0.95))
		mound.scale.y = 0.72
		mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Decor.plane(world, Vector2(20.7, 12.7), Vector3.ZERO, Decor.shader("soil_board"))
	Decor.put(world, "garden_hedge", Vector3.ZERO)
	Decor.put(world, "house", Vector3(9.6, 0, -12.4), -20, 1.5)
	Decor.put(world, "tree_apple", Vector3(-10.4, 0, -10.6), 0, 1.2)
	Decor.put(world, "tree_a", Vector3(-15.2, 0, -8.4), 50, 1.3)
	Decor.put(world, "tree_pink", Vector3(14.9, 0, -9.0), 20, 1.35)
	Decor.put(world, "tree_b", Vector3(-6.6, 0, -14.6), 0, 1.25)
	Decor.put(world, "tree_a", Vector3(2.4, 0, -16.8), 0, 1.35)
	Decor.put(world, "pine", Vector3(-12.6, 0, -16.0), 0, 1.5)
	Decor.put(world, "pine", Vector3(16.8, 0, -15.0), 0, 1.6)
	Decor.put(world, "tree_apple", Vector3(-16.0, 0, 0.6), 0, 1.25)
	Decor.put(world, "tree_b", Vector3(15.7, 0, 1.4), 0, 1.2)
	Decor.put(world, "bush_a", Vector3(13.4, 0, -4.6), 0, 1.4)
	Decor.put(world, "bush_b", Vector3(-13.3, 0, -4.2), 0, 1.4)
	Decor.put(world, "watering_can", Vector3(-8.6, 0, -9.2), 34, 1.35)
	for i in 5:
		Decor.put(world, "sunflower", Vector3(-2.2 + i * 1.25, 0, -10.8 - 0.3 * (i % 2)), -10 + i * 9, 1.0 + 0.12 * (i % 3))
	for i in 4:
		Decor.put(world, "pumpkin", Vector3(12.6 + 0.9 * (i % 2), 0, 3.4 + i * 0.95), i * 40, 1.05 + 0.15 * (i % 2))
	for i in 4:
		Decor.put(world, "carrot", Vector3(-12.8 - 0.8 * (i % 2), 0, 3.0 + i * 0.95), i * 50, 1.1)
	Decor.put(world, "sign_post", Vector3(-12.6, 0, -7.6), 24, 1.2)
	Decor.put(world, "rock_moss", Vector3(12.9, 0, 0.2), 10, 1.1)
	Decor.put(world, "mushroom", Vector3(-12.6, 0, 1.2), 0, 1.5)
	Decor.put(world, "mushroom", Vector3(-13.1, 0, 0.6), 80, 1.1)
	for i in 14:
		Decor.put(world, "fence", Vector3(-19.5 + i * 3.0, 0, -18.6), 0, 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var spots: Array[Transform3D] = []
	for at in Decor.ring_spots(rng, 420, 12.2, 24.0, 0.0, 1.0, 2.0):
		if absf(at.origin.x) > 11.9 or absf(at.origin.z) > 8.2:
			spots.append(at)
	Decor.scatter(world, "grass_tuft", spots)
	for flower: String in ["flower_a", "flower_b", "flower_c"]:
		var beds: Array[Transform3D] = []
		for at in Decor.ring_spots(rng, 40, 11.0, 19.0, 0.0, 1.1, 1.6):
			if absf(at.origin.x) > 12.0 or absf(at.origin.z) > 8.3:
				beds.append(at)
		Decor.scatter(world, flower, beds)
	for i in 5:
		# Tahtanın üstünden geçmesinler: meyve sanılıp kafa karıştırırlar.
		var flyer := Flyer.create("butterfly", [Vector3(-13.6, 1.6, -5.4), Vector3(-2.6, 2.6, -10.4), Vector3(9.0, 2.2, -10.2), Vector3(13.8, 1.7, -2.0), Vector3(-13.8, 1.6, 4.6)][i], 1.3 + 0.12 * i, 0.55 + 0.08 * i, 1.35)
		Assets.tint_model(flyer.model, [Color("#ff9ad0"), Color("#ffd84a"), Color("#9fd4ff"), Color("#ffb27a"), Color("#d2a8ff")][i])
		world.add_child(flyer)
	Decor.clouds(world, 7, Vector3(-30, 9, -46), Vector3(30, 15, -34), 2.0, 3.4, 0.3)


# ---------------------------------------------------------------------------
# Tırtıl
# ---------------------------------------------------------------------------

func _build_worm() -> void:
	_cells = [Vector2i(7, 6), Vector2i(6, 6), Vector2i(5, 6)]
	for i in 8:
		_trail.append(Vector2(7 - i, 6))
	_ball_mesh = Assets.mesh("worm_seg")
	var kind := Assets.kind_of(_ball_mesh.surface_get_material(0))
	_ball_materials = [Assets.material(kind), Assets.tinted(kind, Color(1.0, 0.86, 0.45))]
	_head = _make_part("worm_head", 1.3)
	_tail = _make_part("worm_tail", 1.0)
	_scarf = Part.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.30
	ring.outer_radius = 0.54
	ring.rings = 28
	ring.ring_segments = 12
	for i in 2:
		var pivot := Node3D.new()
		world.add_child(pivot)
		var band := Shapes.instance(pivot, ring, Assets.tinted("satin", Pal.team(group_key)), Vector3(0, 0.48, 0))
		band.rotation.x = PI * 0.5
		if i == 0:
			_scarf.node = pivot
		else:
			_scarf.twin = pivot
	_place_worm(0.0)


func _make_part(model_name: String, size: float) -> Part:
	var part := Part.new()
	for i in 2:
		var node := Decor.put(world, model_name, Vector3.ZERO, 0, size)
		if model_name == "worm_head":
			(node.find_child("Mouth", true, false) as Node3D).visible = false
		if i == 0:
			part.node = node
		else:
			part.twin = node
	return part


func _ball(index: int) -> Part:
	while _balls.size() <= index:
		var part := Part.new()
		for i in 2:
			var node := MeshInstance3D.new()
			node.mesh = _ball_mesh
			node.material_override = _ball_materials[_balls.size() % 2]
			world.add_child(node)
			if i == 0:
				part.node = node
			else:
				part.twin = node
		_balls.append(part)
	return _balls[index]


## Başın gerisindeki `distance` hücre uzaklığındaki nokta.
func _along(distance: float) -> Vector2:
	var left := distance
	var from := _trail[1].lerp(_trail[0], _progress)
	var leg := _progress
	for i in range(1, _trail.size()):
		if left <= leg or i == _trail.size() - 1:
			return from.lerp(_trail[i], clampf(left / maxf(leg, 0.0001), 0.0, 1.0)) if leg > 0.0001 else _trail[i]
		left -= leg
		from = _trail[i]
		leg = 1.0
	return from


## Köşeleri yuvarlayan yumuşatılmış yol.
func _smooth(distance: float) -> Vector2:
	var w := minf(0.34, distance)
	return (_along(distance - w) + _along(distance) * 2.0 + _along(distance + w)) * 0.25


static func _spot(cell: Vector2) -> Vector3:
	return Vector3(cell.x - (COLS - 1) * 0.5, 0, cell.y - (ROWS - 1) * 0.5)


## Parçayı tahtaya sarar; kenara yakınsa karşı kenara ikizini koyar.
func _put(part: Part, at: Vector2, height: float, yaw: float, size: Vector3) -> void:
	var p := Vector2(fposmod(at.x + 0.5, COLS) - 0.5, fposmod(at.y + 0.5, ROWS) - 0.5)
	var q := p
	if p.x < 0.45:
		q.x += COLS
	elif p.x > COLS - 1.45:
		q.x -= COLS
	elif p.y < 0.45:
		q.y += ROWS
	elif p.y > ROWS - 1.45:
		q.y -= ROWS
	part.node.visible = true
	part.node.position = _spot(p) + Vector3(0, height, 0)
	part.node.rotation.y = yaw
	part.node.scale = size
	part.twin.visible = q != p
	if part.twin.visible:
		part.twin.position = _spot(q) + Vector3(0, height, 0)
		part.twin.rotation.y = yaw
		part.twin.scale = size


func _place_worm(delta: float) -> void:
	_clock += delta
	var moving := 1.0 if state == State.PLAYING else 0.25
	var target := _smooth(0.0)
	var ahead := _trail[0] - _trail[1]
	_heading = lerp_angle(_heading, atan2(ahead.x, ahead.y), 1.0 - exp(-delta * 17.0))
	var chew := 1.0
	for bulge in _bulges:
		chew += 0.22 * exp(-pow(bulge / 0.6, 2.0))
	_put(_head, target, absf(sin(_clock * 7.0)) * 0.05 * moving, _heading, Vector3.ONE * 1.3 * chew)
	_length = move_toward(_length, float(_cells.size() - 1), delta * 3.2)
	var count := floori((_length - 0.36) / BALL_STEP)
	for i in maxi(count, _balls.size()):
		if i >= count:
			_ball(i).hide_all()
			continue
		var s := BALL_STEP * (i + 1)
		var at := _smooth(s)
		var before := _smooth(maxf(0.0, s - 0.2))
		var facing := before - at
		var wave := sin(_clock * 11.0 - i * 1.05)
		var size := lerpf(1.16, 0.92, clampf((s / _length - 0.55) / 0.45, 0.0, 1.0))
		for bulge in _bulges:
			size += 0.34 * exp(-pow((s - bulge) / 0.5, 2.0))
		_put(_ball(i), at, maxf(0.0, wave) * 0.10 * moving, atan2(facing.x, facing.y), Vector3(size, size * (1.0 + 0.05 * wave * moving), size))
		if i == 0:
			_put(_scarf, _smooth(BALL_STEP * 0.62), maxf(0.0, wave) * 0.05, _heading, Vector3.ONE)
	if count < 1:
		_scarf.hide_all()
	var end := _smooth(_length)
	var near := _smooth(maxf(0.0, _length - 0.25))
	_put(_tail, end, 0.0, atan2(near.x - end.x, near.y - end.y), Vector3.ONE)
	for i in range(_bulges.size() - 1, -1, -1):
		_bulges[i] += delta * 7.5
		if _bulges[i] > _length + 1.0:
			_bulges.remove_at(i)
	_face(delta)


func _face(delta: float) -> void:
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(1.6, 4.0)
	var hungry := false
	for food in _foods:
		var reach := _wrapped(Vector2(food.cell as Vector2i) - _along(0.0))
		if reach.length() < 2.1 and Vector2(sin(_heading), cos(_heading)).dot(reach.normalized()) > 0.8:
			hungry = true
	if not _biting.is_empty():
		hungry = true
	for head: Node3D in [_head.node, _head.twin]:
		(head.find_child("Mouth", true, false) as Node3D).visible = hungry
		(head.find_child("Smile", true, false) as Node3D).visible = not hungry
		for eye: String in ["EyeL", "EyeR"]:
			(head.find_child(eye, true, false) as Node3D).scale.y = 0.12 if _blink < 0.0 else 1.0


func _wrapped(gap: Vector2) -> Vector2:
	return Vector2(fposmod(gap.x + COLS * 0.5, COLS) - COLS * 0.5, fposmod(gap.y + ROWS * 0.5, ROWS) - ROWS * 0.5)


# ---------------------------------------------------------------------------
# Meyveler
# ---------------------------------------------------------------------------

func _spawn_food(value: int) -> void:
	var taken := {}
	for cell in _cells:
		taken[cell] = true
	for food in _foods:
		taken[food.cell] = true
	var cell := Vector2i(randi() % COLS, randi() % ROWS)
	for attempt in 160:
		if not taken.has(cell) and (cell.y != 6 or cell.x > 12 or cell.x < 3):
			break
		cell = Vector2i(randi() % COLS, randi() % ROWS)
	var root := Node3D.new()
	world.add_child(root)
	root.position = _spot(Vector2(cell))
	var fruit := Decor.put(root, String(FRUITS.get(value, "fruit_red")), Vector3.ZERO, randf() * 360.0, float(FRUIT_SIZE.get(value, 1.2)))
	var tag := Label3D.new()
	tag.text = "+%d" % value
	tag.font = Toy.BOLD
	tag.font_size = 96
	tag.pixel_size = 0.0068
	tag.outline_size = 34
	tag.outline_modulate = FRUIT_INK.get(value, Pal.INK)
	tag.modulate = Color.WHITE
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tag.position = Vector3(0.62, 1.55, 0)
	tag.render_priority = 3
	tag.outline_render_priority = 2
	root.add_child(tag)
	var food := {"cell": cell, "value": value, "root": root, "fruit": fruit, "tag": tag, "phase": randf() * TAU, "ready": false}
	_foods.append(food)
	fruit.position.y = 6.0
	tag.scale = Vector3.ONE * 0.001
	var size := fruit.scale
	var tween := root.create_tween()
	tween.tween_property(fruit, "position:y", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		Sound.play_sfx("drop", 1.0, -5.0)
		Fx.puff(world, root.position + Vector3(0, 0.15, 0), 7, 0.28, Color("#f7dcae"))
	)
	tween.tween_property(fruit, "scale", size * Vector3(1.28, 0.66, 1.28), 0.08)
	tween.tween_property(fruit, "scale", size, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(tag, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: food["ready"] = true)


func _animate_foods(delta: float) -> void:
	for food in _foods:
		var fruit: Node3D = food.fruit
		fruit.rotation.y += delta * 1.1
		if food.ready:
			fruit.position.y = 0.10 + 0.10 * sin(_clock * 3.0 + float(food.phase))


func _eat(food: Dictionary) -> void:
	_foods.erase(food)
	var value := int(food.value)
	var root: Node3D = food.root
	var fruit: Node3D = food.fruit
	(food.tag as Label3D).visible = false
	var mouth := _spot(Vector2(food.cell as Vector2i)) + Vector3(sin(_heading), 0.55, cos(_heading)) * 0.35
	var tween := root.create_tween().set_parallel(true)
	tween.tween_property(fruit, "global_position", mouth, 0.12)
	tween.tween_property(fruit, "scale", Vector3.ONE * 0.05, 0.14)
	tween.chain().tween_callback(root.queue_free)
	Sound.play_sfx("eat")
	Fx.puff(world, mouth + Vector3(0, 0.3, 0), 10, 0.24, FRUIT_COLORS.get(value, Color.WHITE), 2.6)
	_bulges.append(0.0)
	_ask(value)
	_spawn_food(value)


# ---------------------------------------------------------------------------
# Tur
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	cam.glide(VIEW[0], VIEW[1], seconds + 0.5, 36)
	# Kahraman üç zıplayışta çalının ardındaki yerine geçer.
	var from := hero.position
	var stops: Array[Vector3] = [from.lerp(_seat, 0.34), from.lerp(_seat, 0.68), _seat]
	for i in stops.size():
		after(0.15 + 0.5 * i, func() -> void:
			hero.hop_to(stops[i], 1.1 if i < 2 else 2.0, 0.44)
			Sound.play_sfx("hop", 1.0, -6.0)
		)
	for i in _values.size():
		after(1.0 + 0.3 * i, _spawn_food.bind(_values[i]))
	after(1.75, func() -> void:
		hero.face_direction(Vector3(-signf(_seat.x) * 0.3, 0, 1))
		create_tween().tween_property(hero, "scale", Vector3.ONE * 1.5, 0.3).set_trans(Tween.TRANS_BACK)
	)


func start_play() -> void:
	_bar = TrueFalseBar.new()
	_bar.chosen.connect(_answer)
	play_ui.add_child(_bar)
	_progress = 1.0


func stop_play() -> void:
	_pending = {}
	_bar.leave()
	cam.glide(_seat + Vector3(-_seat.x * 0.1, 3.0, 8.6), _seat + Vector3(-_seat.x * 0.1, 1.5, 0), 1.2, 34)


func ambient(delta: float) -> void:
	_place_worm(delta)
	_animate_foods(delta)


func tick(delta: float) -> void:
	_progress += delta / _step_seconds
	if not _biting.is_empty() and _progress >= 0.55:
		var food := _biting
		_biting = {}
		_eat(food)
	while _progress >= 1.0:
		_progress -= 1.0
		_step()
	if not _pending.is_empty():
		_question_left -= delta
		_bar.set_left(_question_left / QUESTION_SECONDS)
		if _question_left <= 0.0:
			_close_question()


func _step() -> void:
	while not _turns.is_empty():
		var next: Vector2i = _turns.pop_front()
		if next != _direction and next + _direction != Vector2i.ZERO:
			_direction = next
			break
	_trail.push_front(_trail[0] + Vector2(_direction))
	var head := Vector2i(posmod(_cells[0].x + _direction.x, COLS), posmod(_cells[0].y + _direction.y, ROWS))
	_cells.push_front(head)
	if _growth > 0:
		_growth -= 1
	else:
		_cells.pop_back()
	while _trail.size() > _cells.size() + 6:
		_trail.pop_back()
	for food in _foods:
		if food.cell == head:
			_biting = food
			break


func turn_to(direction: Vector2i) -> void:
	var last: Vector2i = _turns.back() if not _turns.is_empty() else _direction
	if direction != last and direction + last != Vector2i.ZERO and _turns.size() < 2:
		_turns.append(direction)


func play_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var direction: Variant = KEYS.get(event.keycode, KEYS.get(event.physical_keycode))
		if direction != null:
			get_viewport().set_input_as_handled()
			turn_to(direction)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_drag_from = event.position
	elif event is InputEventMouseMotion and _dragging:
		var gap: Vector2 = event.position - _drag_from
		if maxf(absf(gap.x), absf(gap.y)) < 34.0:
			return
		_drag_from = event.position
		if absf(gap.x) > absf(gap.y):
			turn_to(Vector2i(int(signf(gap.x)), 0))
		else:
			turn_to(Vector2i(0, int(signf(gap.y))))


# ---------------------------------------------------------------------------
# Soru
# ---------------------------------------------------------------------------

func _ask(value: int) -> void:
	var target := value if _buckets.has(value) else 20
	var pool: Array = _buckets[target]
	if pool.is_empty():
		pool = _buckets[10] + _buckets[20] + _buckets[30]
	var picked := QuestionBank.pick_random_without_repeat(pool, _asked[target])
	_asked[target] = picked.askedQuestionIds
	var question: Variant = picked.question
	if question == null:
		question = QuestionBank.normalize_question(QuestionBank.fallback_questions("worm", group_key)[0], 0, group_key, "worm")
	var fresh := _pending.is_empty()
	_pending = {"value": value, "growth": maxi(2, floori(value / 10.0) + 1), "question": question}
	_question_left = QUESTION_SECONDS
	_bar.ask(String((question as Dictionary).get("question", "Soru bulunamadı.")))
	if fresh:
		cam.glide(ASK_VIEW[0], ASK_VIEW[1], 0.5, 36)


func _close_question() -> void:
	_pending = {}
	_bar.leave()
	if state == State.PLAYING:
		cam.glide(VIEW[0], VIEW[1], 0.5, 36)


func _answer(text: String) -> void:
	if _pending.is_empty() or not playing():
		return
	var pending := _pending
	var good := text == "Doğru"
	for choice: Dictionary in QuestionBank.answer_choices(pending.question):
		if choice.get("text") == text:
			good = bool(choice.get("isCorrect", false))
	_close_question()
	var before := Game.group_score(group_key)
	var value := int(pending.value)
	Game.add_score(value if good else -value)
	var head := _head.node.position + Vector3(0, 1.4, 0)
	pop_points(Game.group_score(group_key) - before, head)
	if good:
		_growth += int(pending.growth)
		Fx.confetti(world, head, 40, 6.0, 0.24)
		Fx.stars(world, head, 12, 4.4, 0.34)
		hero.play_once(&"cheer", 1.6)
		hero.mood("happy", 1.8)
	else:
		cam.shake(0.35, 0.3)
		Fx.puff(world, head, 10, 0.4, Color("#c9b8ff"))
		hero.play_once(&"sad", 1.5)
		hero.mood("sad", 1.6)


## Deneme aracı: açık soruyu cevaplar.
func test_answer(right: bool) -> void:
	for choice: Dictionary in QuestionBank.answer_choices(_pending.get("question", {})):
		if bool(choice.get("isCorrect", false)) == right:
			_answer(String(choice.get("text")))
			return
