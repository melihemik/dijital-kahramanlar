class_name WardrobeScreen
extends Node
## Dolap: kahraman seçimi ve yıldızlarla açılan şapkalar. Kahraman parmakla döndürülür.

signal back_requested

const TILE := Vector2(262, 236)

var world: Node3D
var cam: CameraRig
var hero: Hero

var _ui: Control
var _tiles := {}
var _faces := {}
var _turn := 0.0
var _spin := 0.0
var _held := false
var _stand: Node3D


func _ready() -> void:
	world = Node3D.new()
	add_child(world)
	cam = CameraRig.new()
	cam.sway = 0.05
	world.add_child(cam)
	Look.apply(world, "room", {"shadow_distance": 18.0})
	Playroom.build(world, -3.6)
	Decor.put(world, "room_window", Vector3(-6.6, 4.1, -3.52), 0, 1.0)
	Decor.put(world, "toy_cabinet", Vector3(-6.4, 0, -2.7), 6, 1.0)
	Decor.put(world, "teddy", Vector3(-6.9, 2.1, -2.7), 8, 0.85)
	Decor.put(world, "plant_pot", Vector3(-0.9, 0, -2.5), 0, 1.3)
	Decor.put(world, "rug", Vector3(-3.4, 0.01, 0.3), 0, 0.86)
	Decor.put(world, "wall_shelf", Vector3(-2.9, 4.4, -3.52), 0, 0.9)
	_stand = Decor.tinted(world, "dance_pad", Vector3(-3.4, 0.02, 0.3), Color("#ff9ac8"), 0, 1.0)
	_set_hero()
	cam.place(Vector3(-0.35, 1.95, 9.4), Vector3(-0.35, 1.28, 0), 34)
	Fx.ambient(world, Vector3(-3.4, 2, 0.8), Vector3(2.2, 1.8, 1.2), 14, 0.06)
	_build_ui()


func shown() -> void:
	hero.play_once(&"wave", 1.6)
	hero.talk(Voice.say("wardrobe"))
	(_ui.find_child("Title", true, false) as PopText).pop_in(0.1)
	var delay := 0.15
	for hat_id: String in _tiles:
		Toy.pop_in(_tiles[hat_id], delay, 0.36)
		delay += 0.03


func _set_hero() -> void:
	if is_instance_valid(hero):
		hero.queue_free()
	hero = Hero.mine()
	world.add_child(hero)
	hero.position = Vector3(-3.4, 0.28, 0.3)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Toy.layer_root()
	layer.add_child(_ui)
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(Safe.fit(area))
	var back := ToyButton.round_icon("left", "purple", 128)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: back_requested.emit())
	area.add_child(back)
	back.size = back.get_combined_minimum_size()

	# Kahraman seçimi: kahramanın altında iki yüz
	var pair := Toy.hbox(30)
	area.add_child(pair)
	pair.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pair.anchor_left = 0.185
	pair.anchor_right = 0.185
	pair.offset_left = -250
	pair.offset_right = 250
	pair.offset_top = -196
	pair.offset_bottom = -4
	for item: Array in [["hero_a", "avatar_a", "blue"], ["hero_b", "avatar_b", "orange"]]:
		var face := PictureTile.create(String(item[1]), "", String(item[2]), Vector2(190, 186))
		face.pressed.connect(_choose_hero.bind(String(item[0])))
		pair.add_child(face)
		_faces[item[0]] = face

	# Şapkalar: sağ üçte iki
	var side := Toy.vbox(26)
	area.add_child(side)
	side.anchor_left = 0.37
	side.anchor_right = 1.0
	side.anchor_bottom = 1.0
	var head := Toy.hbox(40)
	side.add_child(head)
	var title := PopText.create("ŞAPKALARIM", 100, Color.WHITE, Pal.INK)
	title.name = "Title"
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var purse := Toy.hbox(8)
	purse.add_child(Toy.icon("star", 74))
	purse.add_child(Toy.title(str(Progress.stars), 66, Pal.GOLD.lightened(0.3), Pal.INK, 0.24))
	head.add_child(Toy.card(purse, "night", Vector2(28, -8), {"radius": 44.0, "depth": 9.0}))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side.add_child(grid)
	var paints := ["white", "pink", "red", "green", "cream", "teal", "purple", "blue", "yellow", "orange", "green", "red"]
	var hats: Array = [{"id": "", "title": "", "stars": 0}] + Wardrobe.HATS
	for i in hats.size():
		var hat: Dictionary = hats[i]
		var hat_id := String(hat.id)
		var tile := PictureTile.create("hat_" + hat_id if hat_id != "" else "close", "", paints[i], TILE)
		if not Progress.has_hat(hat_id):
			tile.lock(int(hat.stars))
		elif Progress.fresh.has("hat_" + hat_id):
			tile.add_new_mark()
		tile.pressed.connect(_choose_hat.bind(hat_id, tile))
		grid.add_child(tile)
		Toy.conceal(tile)
		_tiles[hat_id] = tile
	_mark_chosen()


func _mark_chosen() -> void:
	for hat_id: String in _tiles:
		(_tiles[hat_id] as PictureTile).chosen = hat_id == Progress.hat
	for kind: String in _faces:
		(_faces[kind] as PictureTile).chosen = kind == Progress.hero


func _choose_hero(kind: String) -> void:
	if Progress.hero != kind:
		Progress.choose_hero(kind)
		Fx.puff(world, hero.position + Vector3(0, 0.8, 0), 14)
		_set_hero()
	_turn = 0.0
	_spin = 0.0
	hero.play_once(&"cheer", 1.5)
	hero.mood("happy", 2.0)
	hero.talk(Voice.say(kind))
	_mark_chosen()


func _choose_hat(hat_id: String, tile: PictureTile) -> void:
	if not Progress.has_hat(hat_id):
		Toy.shake(tile.picture, 10.0)
		Sound.play_sfx("wrong", 1.2, -6.0)
		Voice.say("locked")
		return
	Progress.wear(hat_id)
	Progress.mark_seen("hat_" + hat_id)
	hero.wear(hat_id)
	hero.play_once(&"spin" if hat_id != "" else &"wave", 1.0)
	hero.mood("happy", 2.0)
	Sound.play_sfx("sparkle" if hat_id != "" else "drop")
	Fx.stars(world, hero.position + Vector3(0, 2.1, 0), 12)
	_mark_chosen()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
	elif event is InputEventMouseMotion and _held:
		_spin = event.relative.x * 0.011
		_turn += _spin


func _process(delta: float) -> void:
	if not _held:
		_turn += _spin
		_spin *= exp(-delta * 5.0)
		_turn = lerp_angle(_turn, 0.0, minf(1.0, delta * 0.6))
	hero.rotation.y = _turn + 0.12
	_stand.rotation.y = _turn
