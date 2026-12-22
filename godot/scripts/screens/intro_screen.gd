class_name IntroScreen
extends Node
## Başlık ekranı: denizin ortasındaki adada kahramanlar, dede ve 3B logo.

signal start_requested
signal continue_requested
signal settings_requested
signal quit_requested

var world: Node3D
var cam: CameraRig

var _logo: Node3D
var _letters: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _heroes: Array[Hero] = []
var _dede: Hero
var _ui: Control
var _buttons: Array[Control] = []
var _time := 0.0
var _ready_at := -1.0
var _next_act := 3.5
var _wheel: Node3D
var _cabins: Array[Node3D] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	world = Node3D.new()
	add_child(world)
	cam = CameraRig.new()
	cam.sway = 0.28
	world.add_child(cam)
	cam.place(Vector3(0, 6.2, 26), Vector3(0, 3.4, 0), 36)
	_build_world()
	_build_ui()


func _build_world() -> void:
	Look.apply(world, "day", {"shadow_distance": 46.0, "sun_rot": Vector3(-42, -28, 0)})
	Decor.sea(world, -0.9, {"center": Vector2(0, 0), "shore": 8.5, "far_edge": 46.0})
	Decor.put(world, "island_l", Vector3.ZERO)
	Decor.put(world, "house", Vector3(-4.1, 0, -1.6), 24, 1.05)
	Decor.put(world, "tree_apple", Vector3(-5.6, 0, 1.4), 0, 0.72)
	Decor.put(world, "tree_pink", Vector3(4.9, 0, -2.2), 60, 0.95)
	Decor.put(world, "tree_a", Vector3(1.6, 0, -4.8), 30, 0.95)
	Decor.put(world, "tree_b", Vector3(-1.4, 0, -4.9), 0, 0.9)
	Decor.put(world, "pine", Vector3(6.0, 0, 0.4), 0, 0.72)
	Decor.put(world, "lamp_post", Vector3(3.6, 0, 1.0), 0, 0.85)
	Decor.put(world, "sign_post", Vector3(-3.6, 0, 3.6), 18, 0.85)
	Decor.put(world, "bush_a", Vector3(3.4, 0, 4.9), 0, 0.8)
	Decor.put(world, "bush_b", Vector3(-5.0, 0, 3.6), 0, 0.9)
	Decor.put(world, "mushroom", Vector3(4.6, 0, 3.7), 0, 0.9)
	Decor.put(world, "rock_moss", Vector3(5.6, 0, 2.6), 0, 0.8)
	for i in 4:
		Decor.put(world, "fence", Vector3(-1.5 + i * 1.95, 0, -5.7), 0, 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Decor.scatter(world, "grass_tuft", Decor.ring_spots(rng, 90, 1.2, 6.5, 0.0, 0.8, 1.6))
	for flower: String in ["flower_a", "flower_b", "flower_c"]:
		Decor.scatter(world, flower, Decor.ring_spots(rng, 11, 3.6, 6.6, 0.0, 0.7, 1.0))
	# Uzaktaki adalar
	Decor.put(world, "island_m", Vector3(-17, -0.2, -13), 40, 1.15)
	Decor.put(world, "tent_a", Vector3(-17.6, -0.2, -13.4), 20, 1.1)
	Decor.put(world, "tent_b", Vector3(-15.4, -0.2, -11.8), -20, 0.9)
	Decor.put(world, "island_m", Vector3(18, -0.2, -15), 10, 1.3)
	_wheel = Decor.put(world, "ferris_wheel", Vector3(17.6, -0.25, -15.4), -24, 1.35)
	for part in Assets.meshes_in(_wheel):
		if String(part.name).begins_with("Cabin"):
			_cabins.append(part)
	Decor.put(world, "lighthouse", Vector3(10.5, -0.75, -20), 0, 1.6)
	Decor.put(world, "rainbow", Vector3(-3, -1.5, -34), 0, 3.1)
	Decor.clouds(world, 11, Vector3(-46, 7, -46), Vector3(46, 17, -26), 1.8, 4.2, 0.35)
	Decor.clouds(world, 5, Vector3(-26, 6.6, -12), Vector3(26, 9.5, -7), 0.8, 1.3, 0.5)
	Decor.bob(Decor.put(world, "boat", Vector3(8.8, -0.85, 5.4), -70, 0.95), 0.07, 1.0, 4.0)
	Decor.bob(Decor.put(world, "boat", Vector3(-13.0, -0.85, -2.0), 60, 0.9), 0.07, 0.9, 4.0)
	Decor.bob(Decor.put(world, "hot_air_balloon", Vector3(-9.0, 4.6, -7.0), 20, 1.25), 0.35, 0.5, 2.0)
	Decor.bob(Decor.tinted(world, "hot_air_balloon", Vector3(10.0, 5.6, -10.0), Color("#ffd9f0"), -30, 1.15), 0.35, 0.45, 2.0)
	for i in 3:
		var flyer := Flyer.create("butterfly", Vector3(-3.0 + i * 3.0, 1.2, 2.6), 1.6, 0.8 + 0.2 * i, 0.9)
		Assets.tint_model(flyer.model, [Color("#ff9ad0"), Color("#ffd84a"), Color("#9fd4ff")][i])
		world.add_child(flyer)
	for i in 3:
		world.add_child(Flyer.create("bird", Vector3(-2 + i * 2.5, 6.6 + i * 0.5, -6 - i), 9.0 + i, 0.35, 0.75))

	_logo = Decor.put(world, "logo3d", Vector3(0, 4.55, 0.6), 0, 1.12)
	for child in _logo.find_children("*", "Node3D", true, false):
		if child is MeshInstance3D:
			_letters.append(child)
			_homes.append(child.position)
			child.scale = Vector3.ONE * 0.001
	for key: String in ["A", "B"]:
		var hero := Hero.for_group(key)
		world.add_child(hero)
		hero.position = Vector3(-1.95 if key == "A" else 1.95, 0, 3.3)
		hero.rotation_degrees.y = 14 if key == "A" else -14
		_heroes.append(hero)
	_dede = Hero.create("dede")
	world.add_child(_dede)
	_dede.position = Vector3(0, 0, 2.7)
	_dede.scale = Vector3.ONE * 0.95


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Toy.layer_root()
	layer.add_child(_ui)
	var column := Toy.vbox(16, BoxContainer.ALIGNMENT_END)
	_ui.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	column.offset_top = -330
	column.offset_bottom = -44
	var saved := Game.has_progress()
	if saved:
		var resume := ToyButton.create("DEVAM ET", "green", "play", 64)
		resume.padding = Vector2(80, 14)
		resume.pressed.connect(func() -> void: continue_requested.emit())
		_add_button(column, resume)
		var fresh := ToyButton.create("YENİ OYUN", "blue", "restart", 40)
		fresh.pressed.connect(func() -> void: start_requested.emit())
		_add_button(column, fresh)
	else:
		var start := ToyButton.create("OYUNA BAŞLA", "green", "play", 68)
		start.padding = Vector2(84, 16)
		start.pressed.connect(func() -> void: start_requested.emit())
		_add_button(column, start)
	var corner := Toy.hbox(18, BoxContainer.ALIGNMENT_END)
	_ui.add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.offset_left = -360
	corner.offset_right = -34
	corner.offset_top = 28
	corner.offset_bottom = 134
	for item: Array in [["gear", "blue", "Ayarlar", settings_requested], ["door", "red", "Oyundan çık", quit_requested]]:
		var button := ToyButton.round_icon(item[0], item[1], 92, item[2])
		var outlet: Signal = item[3]
		button.pressed.connect(func() -> void: outlet.emit())
		corner.add_child(button)
		Toy.conceal(button)
		_buttons.append(button)


func _add_button(column: Control, button: ToyButton) -> void:
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Toy.conceal(button)
	column.add_child(button)
	_buttons.append(button)


func shown() -> void:
	Quality.restart_measuring()
	cam.glide(Vector3(0, 3.6, 16.4), Vector3(0, 2.5, 0), 2.6)
	for i in _letters.size():
		var letter := _letters[i]
		var home := _homes[i]
		letter.position = home + Vector3(0, 2.4, 0)
		var tween := letter.create_tween().set_parallel(true)
		var wait := 0.55 + 0.055 * i
		tween.tween_property(letter, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
		tween.tween_property(letter, "position", home, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).set_delay(wait)
	get_tree().create_timer(0.6, false).timeout.connect(Sound.play_sfx.bind("sparkle"))
	get_tree().create_timer(1.7, false).timeout.connect(func() -> void:
		_ready_at = _time
		Sound.play_sfx("tada", 1.0, -3.0)
		Fx.confetti(world, Vector3(-3.4, 1.0, 3.4), 36, 7.0, 0.16)
		Fx.confetti(world, Vector3(3.4, 1.0, 3.4), 36, 7.0, 0.16)
		for hero in _heroes:
			hero.play_once(&"cheer", 2.4, &"wave")
			hero.mood("happy", 3.0)
		_dede.play(&"wave")
	)
	for i in _buttons.size():
		Toy.pop_in(_buttons[i], 1.5 + 0.12 * i)
	await get_tree().create_timer(2.3, false).timeout
	if _buttons[0] is ToyButton:
		(_buttons[0] as ToyButton).pulse = true
		_buttons[0].grab_focus()


func _process(delta: float) -> void:
	_time += delta
	if _wheel != null:
		var spin := _time * 0.35
		var wheel := _wheel.find_child("Wheel", true, false) as Node3D
		wheel.rotation.z = spin
		for cabin in _cabins:
			cabin.rotation.z = -spin
	if _ready_at < 0.0:
		return
	for i in _letters.size():
		var s := sin((_time - _ready_at) * 2.4 - i * 0.32)
		_letters[i].position = _homes[i] + Vector3(0, s * 0.055, 0)
		_letters[i].rotation.z = sin((_time - _ready_at) * 1.7 - i * 0.4) * 0.025
	_next_act -= delta
	if _next_act <= 0.0:
		_next_act = randf_range(2.6, 4.2)
		var actors: Array[Hero] = [_heroes[0], _heroes[1], _dede]
		var actor: Hero = actors.pick_random()
		var act: StringName = ([&"wave", &"cheer", &"dance", &"spin", &"point"] as Array[StringName]).pick_random()
		if actor == _dede and act in [&"spin", &"cheer"]:
			act = &"wave"
		actor.play_once(act, 0.75 if act == &"spin" else 2.2)
		actor.mood("happy", 2.0)
		actor.talk(1.0)
