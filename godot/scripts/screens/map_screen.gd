class_name MapScreen
extends Node
## Oyunlar arası yolculuk: iki kahraman taşlardan zıplayarak sıradaki oyunun adasına gider.
## Yalnızca görseldir; tıklayınca hızlanır.

const STEP := 7.4

var start := 0
var goal := 1
var world: Node3D
var cam: CameraRig

var _heroes: Array[Hero] = []
var _ui: Control
var _skip := false
var _focus := Vector3.ZERO
var _follow := true
var _wheel: Node3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	world = Node3D.new()
	add_child(world)
	cam = CameraRig.new()
	cam.sway = 0.12
	world.add_child(cam)
	Look.apply(world, "sea", {"shadow_distance": 40.0})
	Decor.sea(world, -0.75, {"center": Vector2(_spot(goal).x, 0), "shore": 9.0, "far_edge": 44.0})
	var games: Array = Game.data.games
	for i in games.size() + 1:
		_build_island(i, String(games[i].id) if i < games.size() else "trophy")
	for i in games.size():
		_build_path(i)
	Decor.clouds(world, 12, Vector3(_spot(goal).x - 46, 6, -44), Vector3(_spot(goal).x + 46, 15, -24), 1.6, 3.8, 0.35)
	var from := _spot(start) if start >= 0 else _spot(goal) + Vector3(-STEP * 0.95, -0.6, 3.0)
	if start < 0:
		Decor.put(world, "pier", from + Vector3(0, -0.06, 0), 0, 0.95)
	for i in 2:
		var hero := Hero.for_group("A" if i == 0 else "B")
		world.add_child(hero)
		hero.scale = Vector3.ONE * 0.8
		hero.position = from + _side(i)
		hero.rotation.y = 0.7
		_heroes.append(hero)
	_focus = _heroes[0].position
	_place_camera(true)
	_build_ui()


func _spot(index: int) -> Vector3:
	return Vector3(index * STEP, 0, sin(index * 1.25 + 0.4) * 2.3)


func _side(index: int) -> Vector3:
	return Vector3(-0.45 + 0.9 * index, 0, 0.75 - 0.3 * index)


func _build_island(index: int, id: String) -> void:
	var at := _spot(index)
	var done := index < goal
	Decor.put(world, "island_sand" if id == "bridge" else "island_m", at + (Vector3(0, -0.6, 0) if id == "bridge" else Vector3.ZERO), index * 40.0, 0.78 if id == "bridge" else 0.8)
	var back := at + Vector3(0, 0, -1.1)
	match id:
		"balloon":
			Decor.put(world, "tent_a", back + Vector3(-1.1, 0, -0.3), 20, 0.72)
			for k in 3:
				var balloon := Decor.tinted(world, "balloon", back + Vector3(0.6 + k * 0.6, 1.8 + 0.5 * (k % 2), -0.2), Pal.CONFETTI[k], 0, 0.95, "gloss")
				Decor.bob(balloon, 0.12, 1.0 + 0.2 * k, 5.0)
		"worm":
			Decor.put(world, "tree_apple", back + Vector3(-1.0, 0, -0.2), 0, 0.72)
			Decor.put(world, "worm_seg", back + Vector3(1.75, 0, -0.2), 0, 0.7)
			Decor.put(world, "worm_seg", back + Vector3(1.35, 0, 0.1), 0, 0.75)
			var head := Decor.put(world, "worm_head", back + Vector3(0.9, 0, 0.5), 10, 0.9)
			(head.find_child("Mouth", true, false) as Node3D).visible = false
			Decor.put(world, "fruit_red", at + Vector3(1.8, 0, 0.9), 0, 0.8)
		"bridge":
			Decor.put(world, "palm_a", back + Vector3(-1.0, -0.15, -0.4), 0, 0.8)
			Decor.put(world, "chest", back + Vector3(0.8, -0.02, 0.1), -16, 0.9)
		"cup":
			Decor.put(world, "tent_b", back + Vector3(-1.2, 0, -0.4), 0, 0.8)
			Decor.put(world, "magic_cup", back + Vector3(0.65, 0, 0.1), 0, 0.85)
			Decor.put(world, "magic_hat", at + Vector3(1.75, 0, -0.2), -20, 0.7)
		"match":
			for k in 3:
				var tile := Decor.put(world, "card", back + Vector3(-1.1 + k * 1.05, 0.82, 0.1 * k), 180.0 + 12.0 * (k - 1), 1.15)
				tile.rotation_degrees.z = 6.0 * (1 - k)
			Decor.put(world, "toy_blocks", at + Vector3(1.8, 0, 0.7), -20, 0.8)
		"maze":
			Decor.put(world, "tower_a", back + Vector3(-1.1, 0, -0.5), 10, 0.55)
			Decor.put(world, "tower_b", back + Vector3(0.1, 0, -0.7), 0, 0.55)
			Decor.put(world, "tower_c", back + Vector3(1.3, 0, -0.3), -10, 0.55)
			Decor.put(world, "virus_chase", at + Vector3(1.6, 0, 0.8), 0, 0.85)
		"puzzle":
			Decor.put(world, "book_stack", back + Vector3(-0.9, 0, 0.0), 20, 1.3)
			Decor.put(world, "toy_rocket", back + Vector3(0.7, 0, -0.3), 0, 1.0)
			Decor.put(world, "mug", at + Vector3(1.75, 0, 0.5), 0, 0.9)
		_:
			Decor.put(world, "podium", back + Vector3(0, 0, -0.1), 0, 0.62)
			var cup := Decor.put(world, "trophy", back + Vector3(0, 0.76, -0.1), 0, 0.9)
			Decor.bob(cup, 0.04, 1.4, 0.0)
			Fx.ambient(world, back + Vector3(0, 1.8, 0), Vector3(1.6, 0.9, 0.8), 18, 0.13, Color("#ffe27a"), "star")
	Decor.put(world, "bush_a", at + Vector3(-1.9, -0.05, 0.7), 40, 0.55)
	Decor.put(world, "flower_b", at + Vector3(-1.4, 0, 1.4), 0, 0.9)
	Decor.put(world, "flower_a", at + Vector3(-1.1, 0, 1.75), 0, 0.9)
	if done and id != "trophy":
		var star := Decor.put(world, "star", at + Vector3(0, 3.1, -1.0), 0, 1.0)
		Decor.bob(star, 0.12, 1.2, 0.0)


func _path_points(index: int) -> Array[Vector3]:
	var a := _spot(index)
	var b := _spot(index + 1)
	var points: Array[Vector3] = []
	for t: float in [0.41, 0.59]:
		points.append(a.lerp(b, t) + Vector3(0, -0.62, 0.8 * sin(t * PI)))
	return points


func _build_path(index: int) -> void:
	for point in _path_points(index):
		Decor.put(world, "hop_stone", point, randf() * 360.0, 0.72)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Toy.layer_root()
	layer.add_child(_ui)
	var games: Array = Game.data.games
	var final := goal >= games.size()
	var game: Dictionary = {} if final else games[goal]
	var info := GameInfo.of(String(game.get("id", "")))
	var column := Toy.vbox(0)
	_ui.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	column.offset_top = 40
	column.name = "Banner"
	var small := Toy.title("ŞAMPİYONLUK ADASI" if final else "%d. OYUN" % (goal + 1), 50, Color("#fff3b8"), Pal.INK, 0.24)
	column.add_child(small)
	var row := Toy.hbox(24)
	column.add_child(row)
	row.add_child(Toy.icon("trophy" if final else String(info.icon), 130))
	var title := PopText.create("KİM KAZANDI?" if final else GameInfo.upper(GameInfo.title(game)), 104, Color.WHITE, Pal.INK)
	title.wave = true
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	var dots := Toy.hbox(10)
	column.add_child(dots)
	for i in games.size() + 1:
		var dot := Toy.icon("trophy" if i == games.size() else ("star" if i <= goal else "star_off"), 54 if i == goal else 40)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dots.add_child(dot)


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventKey) and event.pressed and not event.is_action("ui_cancel"):
		_skip = true


func _pace() -> float:
	return 0.35 if _skip else 1.0


func _place_camera(instant: bool = false) -> void:
	var look_at_point := _focus + Vector3(1.1, 1.75, 0)
	var from := _focus + Vector3(0.1, 3.7, 9.8)
	if instant:
		cam.place(from, look_at_point, 37)
	else:
		cam.eye = from
		cam.target = look_at_point


func _process(delta: float) -> void:
	if _follow and not _heroes.is_empty():
		var middle := (_heroes[0].position + _heroes[1].position) * 0.5
		middle.y = 0.0
		_focus = _focus.lerp(middle, 1.0 - exp(-delta * 3.4))
		_place_camera()


## Yolculuğu oynatır; bitince döner.
func travel() -> void:
	(_ui.find_child("Banner", true, false).get_child(1).get_child(1) as PopText).pop_in(0.0)
	var stops: Array[Vector3] = []
	if start >= 0:
		stops = _path_points(start)
	else:
		var from := _heroes[0].position - _side(0)
		var stone := from.lerp(_spot(goal), 0.45) + Vector3(0, -0.1, 0.4)
		Decor.put(world, "hop_stone", stone, 30, 0.72)
		stops = [stone]
	stops.append(_spot(goal))
	await _wait(0.45)
	for i in stops.size():
		var last := i == stops.size() - 1
		var seconds := 0.46 * _pace()
		for k in 2:
			_hop(_heroes[k], stops[i] + (_side(k) if last else Vector3(-0.22 + 0.44 * k, 0.02, 0.12 - 0.24 * k)), seconds, 0.09 * k)
		await _wait(seconds + 0.16)
	for hero in _heroes:
		hero.face_direction(Vector3(0.15, 0, 1))
		hero.play(&"cheer")
		hero.mood("happy", 3.0)
	Sound.play_sfx("unlock")
	Fx.stars(world, _spot(goal) + Vector3(0, 1.4, 0.6), 18, 4.0, 0.2)
	await _wait(1.25)


func _hop(hero: Hero, target: Vector3, seconds: float, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	Sound.play_sfx("hop", randf_range(0.95, 1.15), -4.0)
	await hero.hop_to(target, 1.15, seconds).finished
	Sound.play_sfx("land", 1.0, -6.0)
	Fx.puff(world, target + Vector3(0, 0.1, 0), 5, 0.2)


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time() * (2.6 if _skip else 1.0)
