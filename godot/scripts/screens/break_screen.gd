class_name BreakScreen
extends Node
## Mola bahçesi: uzun oyundan sonra kahramanla birlikte gerinme, uzağa bakma ve su içme molası.

signal back_requested

## Adım: anlatıcı cümlesi, kahramanın hareketi, simge, süre
const STEPS := [
	["break_1", &"wave", "clock", 5.0],
	["break_2", &"cheer", "activity", 9.0],
	["break_3", &"think", "eye", 12.0],
	["break_4", &"dance", "water", 7.0],
]

var world: Node3D
var cam: CameraRig
var hero: Hero

var _ui: Control
var _spots: Array[Control] = []
var _next: ToyButton
var _step := -1
var _left := 0.0


func _ready() -> void:
	world = Node3D.new()
	add_child(world)
	cam = CameraRig.new()
	cam.sway = 0.12
	world.add_child(cam)
	Look.apply(world, "garden", {"shadow_distance": 24.0})
	Decor.ground(world, 160.0, 0.0, Color("#86d95c"), Color("#74cf52"), Color("#9be56c"))
	Decor.put(world, "tree_apple", Vector3(-5.6, 0, -3.4), 0, 1.4)
	Decor.put(world, "tree_pink", Vector3(5.8, 0, -4.4), 0, 1.5)
	Decor.put(world, "tree_a", Vector3(9.0, 0, -7.0), 0, 1.5)
	Decor.put(world, "tree_b", Vector3(-9.5, 0, -7.6), 0, 1.5)
	Decor.put(world, "sunflower", Vector3(-3.1, 0, -2.0), 0, 1.0)
	Decor.put(world, "rainbow", Vector3(1.5, -1.0, -22), 0, 1.9)
	Decor.put(world, "house", Vector3(11.5, 0, -13), -24, 1.2)
	for i in 7:
		Decor.put(world, "fence", Vector3(-9 + i * 3.0, 0, -9.0), 0, 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	Decor.scatter(world, "grass_tuft", Decor.ring_spots(rng, 160, 1.2, 12, 0.0, 1.0, 2.0))
	for flower: String in ["flower_a", "flower_b", "flower_c"]:
		Decor.scatter(world, flower, Decor.ring_spots(rng, 18, 2.4, 10, 0.0, 0.8, 1.3))
	Decor.clouds(world, 8, Vector3(-26, 6, -26), Vector3(26, 12, -16), 1.4, 2.8, 0.3)
	for i in 3:
		world.add_child(Flyer.create("butterfly", Vector3(-2.4 + i * 2.4, 1.5, 0.8), 1.3, 0.9, 0.8))
	hero = Hero.mine()
	world.add_child(hero)
	hero.position = Vector3(0, 0, 0.4)
	cam.place(Vector3(0, 2.2, 8.6), Vector3(0, 1.22, 0), 38)
	_build_ui()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Toy.layer_root()
	layer.add_child(_ui)
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(Safe.fit(area))
	var title := PopText.rainbow("MOLA ZAMANI!", 150)
	title.name = "Title"
	title.wave = true
	area.add_child(title)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -title.size.x * 0.5
	title.offset_right = title.size.x * 0.5
	var row := Toy.hbox(46)
	area.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -230
	row.offset_bottom = -16
	for item: Array in STEPS:
		var medal := ToyPanel.create("white", {"radius": 99.0, "depth": 10.0, "border": 9.0, "shadow": 14.0})
		medal.custom_minimum_size = Vector2(198, 208)
		medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		medal.pivot_offset = Vector2(99, 104)
		var picture := Toy.icon(String(item[2]), 134)
		picture.position = Vector2(32, 29)
		medal.add_child(picture)
		medal.modulate = Color(1, 1, 1, 0.55)
		row.add_child(medal)
		_spots.append(medal)
	_next = ToyButton.create("DEVAM", "green", "right", 76)
	_next.padding = Vector2(64, 18)
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next.pressed.connect(func() -> void: back_requested.emit())
	row.add_child(_next)


func shown() -> void:
	(_ui.find_child("Title", true, false) as PopText).pop_in(0.1)
	_advance()


func _advance() -> void:
	if _step >= 0:
		_spots[_step].modulate = Color.WHITE
		(_spots[_step] as ToyPanel).set_paint("green")
		Sound.play_sfx("star", 1.0 + 0.1 * _step)
	_step += 1
	if _step >= STEPS.size():
		hero.play(&"cheer")
		hero.mood("happy", 6.0)
		_next.pulse = true
		Sound.play_sfx("tada")
		Confetti.burst(_ui, [[Vector2(0, _ui.size.y), Vector2(0.5, -1)], [Vector2(_ui.size.x, _ui.size.y), Vector2(-0.5, -1)]], 90, 1500)
		return
	var item: Array = STEPS[_step]
	_left = maxf(float(item[3]), Voice.say(String(item[0])) + 1.0)
	hero.talk(Voice.seconds(String(item[0])))
	hero.play(item[1])
	_spots[_step].modulate = Color.WHITE
	(_spots[_step] as ToyPanel).set_paint("yellow")
	Toy.bump(_spots[_step], 1.2, 0.5)


func _process(delta: float) -> void:
	if _step < 0 or _step >= STEPS.size():
		return
	_left -= delta
	if _left <= 0.0:
		_advance()
