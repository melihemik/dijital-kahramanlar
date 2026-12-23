class_name PlanetScreen
extends Node
## Dijital Gezegen: oyun seçme dünyası. Parmakla döndürülür; her oyunun gezegende küçük bir yeri vardır.
## Uygulama açılırken uzaydan görünür (başlık), OYNA ile yüzeye inilir.

signal game_chosen(game_id: String, focus: Vector2)
signal wardrobe_requested
signal album_requested
signal parents_requested

enum View { SPACE, FLYING, SURFACE }

const R := 10.0
const COUNT := 14
const STEP := TAU / COUNT
const SURFACE_EYE := Vector3(0, 2.75, 11.4)
const SURFACE_LOOK := Vector3(0, 0.95, 0)
const SPACE_EYE := Vector3(-8.3, -5.2, 40.0)
const SPACE_LOOK := Vector3(-8.3, -6.9, 0)
## Kahramanın yüzeyde durduğu yer: yer işaretinin sol önü.
const HERO_X := -2.15
const HERO_Z := 1.75
## Oyunun rengine göre gökyüzü: üst, orta, ufuk.
const SKIES := {
	"pink": [Color("#5a2cc0"), Color("#c96ae6"), Color("#ffd3ea")],
	"teal": [Color("#1f49b8"), Color("#36b3de"), Color("#d2fff4")],
	"red": [Color("#4b229f"), Color("#e2659a"), Color("#ffdcbf")],
	"yellow": [Color("#2b6be2"), Color("#6cc4ff"), Color("#fff4bf")],
	"green": [Color("#1f78d6"), Color("#5bcfe6"), Color("#dcffd2")],
	"orange": [Color("#5735c9"), Color("#ff8d86"), Color("#ffecb8")],
	"blue": [Color("#2040c4"), Color("#519fff"), Color("#d4f2ff")],
	"purple": [Color("#2e1c92"), Color("#9063f2"), Color("#f8d6ff")],
}

## Açılışta uzaydan başlar.
var from_space := false
var view := View.SURFACE
## Öndeki oyunun sırası (GameInfo.ORDER).
var current := 0

var world: Node3D
var cam: CameraRig
var hero: Hero

var _planet: Node3D
var _marks: Array[Node3D] = []
var _sky: ShaderMaterial
var _halo: ShaderMaterial
var _backdrop: MeshInstance3D
var _angle := 0.0
var _speed := 0.0
var _goal := 0.0
var _held := false
var _press_at := Vector2.ZERO
var _press_time := 0
var _moved := 0.0
var _time := 0.0
var _wave_in := 4.0

var _ui: Control
var _title_ui: Control
var _hub_ui: Control
var _name: Label
var _stars: Array[TextureRect] = []
var _play: ToyButton
var _logo: Node3D
var _buddy: Hero
var _picker: GamePicker
var _hint: TextureRect
var _hint_move: Tween
var _leaving := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	current = maxi(0, GameInfo.ORDER.find(Progress.last_game))
	_angle = float(current)
	_goal = _angle
	view = View.SPACE if from_space else View.SURFACE
	world = Node3D.new()
	add_child(world)
	cam = CameraRig.new()
	world.add_child(cam)
	_build_world()
	_build_ui()
	if view == View.SPACE:
		cam.sway = 0.5
		cam.place(SPACE_EYE, SPACE_LOOK, 40)
		_build_title()
	else:
		cam.sway = 0.06
		cam.place(SURFACE_EYE + Vector3(0, 1.4, 5.0), SURFACE_LOOK, 40)
	_update_planet(0.0)
	_fit_backdrop()


## Perde açılırken Main çağırır.
func shown() -> void:
	Quality.restart_measuring()
	if view == View.SPACE:
		_show_title()
	else:
		cam.glide(SURFACE_EYE, SURFACE_LOOK, 1.3)
		_show_hub(0.35)
		hero.play_once(&"wave", 1.8)
		hero.mood("happy", 2.4)


## Telefonun geri tuşu. Dönüş false ise uygulama kapanır.
func back() -> bool:
	if is_instance_valid(_picker):
		_picker.close()
		return true
	return view == View.FLYING


# ---------------------------------------------------------------------------
# Dünya
# ---------------------------------------------------------------------------

func _build_world() -> void:
	Look.apply(world, "day", {"haze": 0.0, "shadow_distance": 24.0, "sun_rot": Vector3(-46, -32, 0), "ambient": 0.68, "fill": "#f6efff"})
	_sky = Decor.shader("hub_sky")
	_backdrop = MeshInstance3D.new()
	_backdrop.mesh = QuadMesh.new()
	_backdrop.material_override = _sky
	_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(_backdrop)
	_backdrop.position = Vector3(0, 0, -150)
	get_viewport().size_changed.connect(_fit_backdrop)
	_paint_sky(1.0)

	_halo = Decor.shader("halo")
	var glow := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * R * 2.0 / 0.70
	glow.mesh = sheet
	glow.material_override = _halo
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(glow)
	glow.position = Vector3(0, -R, -0.6)

	_planet = Node3D.new()
	world.add_child(_planet)
	_planet.position = Vector3(0, -R, 0)
	Decor.put(_planet, "planet", Vector3.ZERO)
	for i in COUNT:
		var sector := Node3D.new()
		_planet.add_child(sector)
		sector.rotation.z = -i * STEP
		var mark := Landmark.create(GameInfo.ORDER[i])
		sector.add_child(mark)
		mark.position = Vector3(0, R, 0)
		_plant(sector, i)
		_marks.append(sector)

	var puffs := ["cloud_a", "cloud_b", "cloud_c"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 11:
		var orbit := Orbit.new()
		orbit.speed = rng.randf_range(0.012, 0.03) * (1.0 if i % 3 else -1.0)
		_planet.add_child(orbit)
		orbit.rotation.z = TAU * i / 11.0
		var cloud := Decor.put(orbit, puffs[i % 3], Vector3(0, R + rng.randf_range(4.3, 5.6), rng.randf_range(-6.5, -3.4)), rng.randf_range(-20, 20), rng.randf_range(0.8, 1.35))
		for part in Assets.meshes_in(cloud):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for item: Array in [["toy_rocket", 5.0, 0.11, -3.0, -90.0, 0.8], ["hot_air_balloon", 4.2, -0.02, -5.4, 0.0, 0.8], ["hot_air_balloon", 4.6, 0.016, -6.2, 0.0, 0.7]]:
		var orbit := Orbit.new()
		orbit.speed = float(item[2])
		world.add_child(orbit)
		orbit.position = _planet.position
		orbit.rotation.z = rng.randf() * TAU
		var toy := Decor.put(orbit, String(item[0]), Vector3(0, R + float(item[1]), float(item[3])), 0, float(item[5]))
		toy.rotation_degrees.z = float(item[4])

	hero = Hero.mine()
	world.add_child(hero)
	hero.position = Vector3(HERO_X, _height(HERO_X), HERO_Z)
	hero.rotation.z = -HERO_X / R * 0.6
	Fx.ambient(world, Vector3(0, 2.0, 2.0), Vector3(7, 2.2, 3), 18, 0.07)


## Kahramanın yürüdüğü çizgide yüzeyin yüksekliği.
func _height(x: float) -> float:
	return sqrt(R * R - x * x - HERO_Z * HERO_Z) - R - 0.02


## Yer işaretlerinin arkasına ve önüne ağaç, çiçek, ot serpiştirir.
func _plant(sector: Node3D, index: int) -> void:
	const FLORA := [
		["tree_pink", "bush_a", "flower_a"], ["tree_b", "bush_b", "flower_b"], ["pine", "rock_a", "flower_c"], ["tree_a", "bush_b", "flower_a"], ["tree_a", "bush_a", "flower_c"],
		["tree_pink", "bush_b", "flower_b"], ["pine", "bush_a", "flower_a"], ["tree_b", "bush_a", "flower_a"], ["pine", "rock_b", "flower_c"], ["palm_b", "rock_a", "flower_b"],
		["tree_a", "bush_b", "flower_a"], ["tree_pink", "bush_a", "flower_c"], ["tree_b", "bush_a", "flower_b"], ["tree_a", "bush_b", "flower_a"],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + index
	var kinds: Array = FLORA[index]
	var tall: Array[Transform3D] = []
	for i in 4:
		tall.append(_on_globe(rng.randf_range(-0.21, 0.21), deg_to_rad(rng.randf_range(-19.0, -15.5)) - 0.01 * i, rng.randf() * TAU, rng.randf_range(0.42, 0.62)))
	Decor.scatter(sector, kinds[0], tall)
	var low: Array[Transform3D] = []
	for i in 3:
		low.append(_on_globe(rng.randf_range(-0.215, 0.215), deg_to_rad(rng.randf_range(-15.5, -12.5)), rng.randf() * TAU, rng.randf_range(0.7, 1.0)))
	Decor.scatter(sector, kinds[1], low)
	var bloom: Array[Transform3D] = []
	for i in 9:
		bloom.append(_on_globe(rng.randf_range(-0.22, 0.22), deg_to_rad(rng.randf_range(14.0, 20.0)), rng.randf() * TAU, rng.randf_range(0.7, 1.05)))
	Decor.scatter(sector, kinds[2], bloom)
	var grass: Array[Transform3D] = []
	for i in int(22 * Quality.density()):
		var lat := rng.randf_range(3.5, 6.0) if i % 2 == 0 else rng.randf_range(13.5, 21.0)
		grass.append(_on_globe(rng.randf_range(-0.22, 0.22), deg_to_rad(lat), rng.randf() * TAU, rng.randf_range(1.0, 1.7)))
	Decor.scatter(sector, "grass_tuft", grass)


## Boylam (sektör ortasından sapma) ve enlemle küre üstünde dik duran yerleşim.
func _on_globe(along: float, latitude: float, turn: float, size: float) -> Transform3D:
	var up := Vector3(sin(along) * cos(latitude), cos(along) * cos(latitude), sin(latitude))
	var side := Vector3(up.y, -up.x, 0).normalized()
	var frame := Basis(side, up, side.cross(up)).rotated(up, turn).scaled_local(Vector3.ONE * size)
	return Transform3D(frame, up * (R - 0.05))


func _fit_backdrop() -> void:
	var size := cam.get_viewport().get_visible_rect().size
	var height := 2.0 * 150.0 * tan(deg_to_rad(21.5)) * maxf(1.0, (16.0 / 9.0) / (size.x / size.y))
	(_backdrop.mesh as QuadMesh).size = Vector2(height * maxf(size.x / size.y, 16.0 / 9.0) * 1.04, height * 1.04)


## Gökyüzü, öndeki oyunun rengine bürünür.
func _paint_sky(weight: float) -> void:
	var tone: Array = SKIES[String(GameInfo.of(GameInfo.ORDER[current]).paint)]
	for i in 3:
		var key: String = ["top_color", "mid_color", "low_color"][i]
		var now: Variant = _sky.get_shader_parameter(key)
		_sky.set_shader_parameter(key, tone[i] if now == null else (now as Color).lerp(tone[i], weight))


# ---------------------------------------------------------------------------
# Başlık (uzaydan görünüm)
# ---------------------------------------------------------------------------

func _build_title() -> void:
	_logo = Decor.put(world, "logo3d", SPACE_EYE + Vector3(-4.0, 1.05, -14.5), 7, 1.05)
	_logo.visible = false
	hero.scale = Vector3.ONE * 2.3
	hero.position = Vector3(-1.75, _height(1.75), HERO_Z)
	hero.rotation.z = 0.0
	_buddy = Hero.create("hero_b" if Progress.hero == "hero_a" else "hero_a")
	world.add_child(_buddy)
	_buddy.scale = Vector3.ONE * 2.3
	_buddy.position = Vector3(1.75, _height(1.75), HERO_Z)
	_title_ui = Control.new()
	_title_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(Safe.fit(_title_ui))
	var start := ToyButton.create("OYNA", "green", "play", 118)
	start.name = "Start"
	start.padding = Vector2(130, 26)
	_title_ui.add_child(start)
	var side := start.get_combined_minimum_size()
	start.size = side
	start.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	start.anchor_left = 0.255
	start.anchor_right = 0.255
	start.offset_left = -side.x * 0.5
	start.offset_right = side.x * 0.5
	start.offset_top = -side.y - 150
	start.offset_bottom = -150
	start.pressed.connect(land)
	Toy.conceal(start)
	var sign_row := Toy.hbox(16)
	sign_row.name = "Sign"
	sign_row.add_child(NoirlangMark.create(78))
	sign_row.add_child(Toy.title("noirlang", 50, Color.WHITE, Color("#3a1f8a"), 0.24))
	_title_ui.add_child(sign_row)
	sign_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sign_row.anchor_left = 0.255
	sign_row.anchor_right = 0.255
	sign_row.offset_left = -300
	sign_row.offset_right = 300
	sign_row.offset_top = -92
	sign_row.offset_bottom = -10
	Toy.conceal(sign_row)


func _show_title() -> void:
	_logo.visible = true
	var letters: Array[Node3D] = []
	for part in Assets.meshes_in(_logo):
		letters.append(part)
	# Harfler okunuş sırasıyla düşer: önce üst satır, soldan sağa.
	var place := func(letter: Node3D) -> float:
		var middle := (letter as MeshInstance3D).get_aabb().get_center() + letter.position
		return middle.x - roundf(middle.y / 1.4) * 100.0
	letters.sort_custom(func(a: Node3D, b: Node3D) -> bool: return place.call(a) < place.call(b))
	for i in letters.size():
		var letter := letters[i]
		var home := letter.position
		letter.scale = Vector3.ONE * 0.001
		letter.position = home + Vector3(0, 1.6, 0)
		var drop := letter.create_tween().set_parallel(true)
		drop.tween_property(letter, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.25 + 0.035 * i)
		drop.tween_property(letter, "position", home, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).set_delay(0.25 + 0.035 * i)
	Decor.bob(_logo, 0.10, 0.8, 2.2)
	hero.play(&"wave")
	_buddy.play(&"cheer")
	hero.mood("happy", 5.0)
	_buddy.mood("happy", 5.0)
	var start := _title_ui.get_node("Start") as ToyButton
	Toy.pop_in(start, 1.1, 0.6)
	var sign_row := _title_ui.get_node("Sign") as Control
	var tween := sign_row.create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(sign_row, "modulate:a", 1.0, 0.4)
	tween.tween_callback(func() -> void:
		start.pulse = true
		if view == View.SPACE:
			hero.talk(Voice.say("hello"))
	)


## Uzaydan yüzeye iniş.
func land() -> void:
	if view != View.SPACE:
		return
	view = View.FLYING
	Voice.stop()
	Sound.play_sfx("whoosh", 0.8)
	var out := _title_ui.create_tween()
	out.tween_property(_title_ui, "modulate:a", 0.0, 0.25)
	out.tween_callback(_title_ui.queue_free)
	var fly := create_tween().set_parallel(true)
	fly.tween_property(_logo, "position", _logo.position + Vector3(-9, 5, 6), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fly.tween_property(_buddy, "scale", Vector3.ONE * 0.01, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).set_delay(0.35)
	fly.tween_property(hero, "scale", Vector3.ONE, 1.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).set_delay(0.3)
	fly.tween_property(hero, "position", Vector3(HERO_X, _height(HERO_X), HERO_Z), 1.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).set_delay(0.3)
	fly.tween_property(hero, "rotation:z", -HERO_X / R * 0.6, 1.9).set_delay(0.3)
	hero.play(&"idle")
	_goal = roundf(_angle)
	_goal += wrapf(current - _goal, -COUNT * 0.5, COUNT * 0.5)
	cam.sway = 0.06
	await cam.glide(SURFACE_EYE, SURFACE_LOOK, 2.3, -1.0, Tween.TRANS_CUBIC).finished
	_logo.queue_free()
	_buddy.queue_free()
	view = View.SURFACE
	hero.play_once(&"cheer", 1.4)
	Sound.play_sfx("land")
	_show_hub(0.0)
	Voice.say("hub")


# ---------------------------------------------------------------------------
# Arayüz
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Toy.layer_root()
	layer.add_child(_ui)
	_hub_ui = Control.new()
	_hub_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub_ui.visible = false
	_ui.add_child(Safe.fit(_hub_ui))

	# Sol üst: toplanan yıldızlar (dolaba götürür)
	var purse := ToyButton.create(str(Progress.stars), "night", "star", 66)
	purse.name = "Purse"
	purse.focus_mode = Control.FOCUS_NONE
	purse.padding = Vector2(34, 14)
	purse.pressed.connect(func() -> void: _leave(wardrobe_requested))
	_hub_ui.add_child(purse)
	purse.size = purse.get_combined_minimum_size()

	# Sağ üst: bütün oyunlar, dolap, albüm, ebeveyn köşesi
	var tools := Toy.hbox(22, BoxContainer.ALIGNMENT_END)
	tools.name = "Tools"
	_hub_ui.add_child(tools)
	tools.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tools.offset_left = -640
	tools.offset_right = 0
	tools.offset_bottom = 140
	var has_new_hat := Progress.fresh.any(func(key: String) -> bool: return key.begins_with("hat_"))
	var has_new_sticker := Progress.fresh.any(func(key: String) -> bool: return not key.begins_with("hat_"))
	for item: Array in [["grid", "blue", _open_picker, false], ["hat_party", "pink", func() -> void: _leave(wardrobe_requested), has_new_hat], ["album", "orange", func() -> void: _leave(album_requested), has_new_sticker], ["gear", "purple", func() -> void: parents_requested.emit(), false]]:
		var button := ToyButton.round_icon(String(item[0]), String(item[1]), 128)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(item[2] as Callable)
		if bool(item[3]):
			var dot := NewMark.new()
			dot.position = Vector2(110, 18)
			button.add_child(dot)
		tools.add_child(button)

	# Yanlarda ok düğmeleri
	for way: int in [-1, 1]:
		var arrow := ToyButton.round_icon("left" if way < 0 else "right", "purple", 150)
		arrow.name = "Left" if way < 0 else "Right"
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.pressed.connect(step.bind(way))
		_hub_ui.add_child(arrow)
		arrow.anchor_left = 0.0 if way < 0 else 1.0
		arrow.anchor_right = arrow.anchor_left
		arrow.anchor_top = 0.55
		arrow.anchor_bottom = 0.55
		arrow.offset_left = 0.0 if way < 0 else -150.0
		arrow.offset_right = 150.0 if way < 0 else 0.0
		arrow.offset_top = -79
		arrow.offset_bottom = 79

	# Alt orta: oyunun adı, yıldızları ve OYNA
	var foot := Toy.vbox(-4, BoxContainer.ALIGNMENT_END)
	foot.name = "Foot"
	_hub_ui.add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -312
	foot.offset_bottom = -12
	_name = Toy.title("", 104, Color.WHITE, Pal.INK, 0.24)
	foot.add_child(_name)
	var row := Toy.hbox(30)
	foot.add_child(row)
	var medals := Toy.hbox(-4)
	row.add_child(medals)
	for i in 3:
		var star := Toy.icon("star_off", 92)
		star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		medals.add_child(star)
		_stars.append(star)
	_play = ToyButton.create("OYNA", "green", "play", 84)
	_play.padding = Vector2(84, 18)
	_play.pressed.connect(_enter)
	row.add_child(_play)
	_write_name()


func _show_hub(delay: float) -> void:
	_hub_ui.visible = true
	for node: Control in [_hub_ui.get_node("Purse"), _hub_ui.get_node("Left"), _hub_ui.get_node("Right")] + _hub_ui.get_node("Tools").get_children():
		Toy.pop_in(node, delay, 0.42)
		delay += 0.05
	var foot := _hub_ui.get_node("Foot") as Control
	foot.pivot_offset = foot.size * Vector2(0.5, 0.8)
	Toy.pop_in(foot, delay, 0.45, 0.4).tween_callback(func() -> void: _play.pulse = true)
	if Progress.plays.values().all(func(count: Variant) -> bool: return int(count) == 0):
		get_tree().create_timer(delay + 2.2, false).timeout.connect(_show_hint)


## İlk gelişte parmak, gezegenin nasıl döndürüleceğini gösterir.
func _show_hint() -> void:
	if _moved > 0.0 or view != View.SURFACE or _hint != null or _leaving or is_instance_valid(_picker):
		return
	_hint = Toy.icon("tap", 190)
	_ui.add_child(_hint)
	var middle := _ui.size * Vector2(0.5, 0.47)
	_hint.modulate.a = 0.0
	_hint_move = _hint.create_tween().set_loops(4)
	_hint_move.tween_property(_hint, "position", middle + Vector2(230, 0), 0.01)
	_hint_move.tween_property(_hint, "modulate:a", 1.0, 0.2)
	_hint_move.tween_property(_hint, "position", middle + Vector2(-400, 0), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hint_move.tween_property(_hint, "modulate:a", 0.0, 0.2)
	_hint_move.tween_interval(0.6)


func _drop_hint() -> void:
	if not is_instance_valid(_hint):
		return
	_hint_move.kill()
	var fade := _hint.create_tween()
	fade.tween_property(_hint, "modulate:a", 0.0, 0.14)
	fade.tween_callback(_hint.queue_free)
	_hint = null


func _write_name() -> void:
	var game_id := GameInfo.ORDER[current]
	_name.text = GameInfo.title(game_id)
	var edge := Pal.outline(String(GameInfo.of(game_id).paint))
	_name.label_settings.outline_color = edge
	_name.label_settings.shadow_color = Pal.with_alpha(edge.darkened(0.25), 0.55)
	for i in 3:
		_stars[i].texture = Assets.picture("star" if i < Progress.best_of(game_id) else "star_off")


func _open_picker() -> void:
	if is_instance_valid(_picker) or view != View.SURFACE or _leaving:
		return
	_drop_hint()
	_picker = GamePicker.new()
	_ui.add_child(_picker)
	_picker.chosen.connect(_go_to)


func _leave(target: Signal) -> void:
	if _leaving:
		return
	_leaving = true
	target.emit()


func _enter() -> void:
	_go_to(GameInfo.ORDER[current], Vector2(0.5, 0.46))


func _go_to(game_id: String, focus: Vector2) -> void:
	if _leaving or view != View.SURFACE:
		return
	_leaving = true
	Voice.stop()
	hero.play(&"jump")
	hero.mood("happy", 3.0)
	Sound.play_sfx("lift")
	game_chosen.emit(game_id, focus)


# ---------------------------------------------------------------------------
# Döndürme
# ---------------------------------------------------------------------------

func step(way: int) -> void:
	if view != View.SURFACE or _leaving:
		return
	_drop_hint()
	_moved += 1.0
	_goal = roundf(_goal) + way
	_speed = 0.0
	Sound.play_sfx("swish")


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or is_instance_valid(_picker):
		return
	if event is InputEventKey and event.pressed:
		if view == View.SPACE and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			land()
		elif view == View.SURFACE:
			match event.keycode:
				KEY_LEFT:
					step(-1)
				KEY_RIGHT:
					step(1)
				KEY_ENTER, KEY_SPACE, KEY_KP_ENTER:
					_enter()
		return
	if view != View.SURFACE:
		return
	var scale_x := _ui.get_viewport().get_visible_rect().size.x
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_held = true
			_press_at = event.position
			_press_time = Time.get_ticks_msec()
			_speed = 0.0
		elif _held:
			_held = false
			_drop(event.position)
	elif event is InputEventMouseMotion and _held:
		var way: float = -event.relative.x / scale_x * 3.1
		_angle += way
		_moved += absf(way)
		var seconds := maxf(0.008, get_process_delta_time())
		_speed = lerpf(_speed, clampf(way / seconds, -9.0, 9.0), 0.4)
		_goal = _angle
		_drop_hint()


func _drop(at: Vector2) -> void:
	if Fingers.is_gone(at):
		_goal = roundf(_angle)
		return
	var slide := at - _press_at
	if slide.length() < 34.0 and Time.get_ticks_msec() - _press_time < 600:
		# Dokunuş: ortadaki oyuna girer, yandakine döner.
		var side := (at.x / _ui.size.x - 0.5) * 2.0
		_goal = roundf(_angle)
		if at.y > _ui.size.y * 0.80:
			return
		if absf(side) < 0.36:
			_enter()
		else:
			step(1 if side > 0.0 else -1)
		return
	# Fırlatma: hıza göre bir ya da birkaç oyun ileri gider.
	var target := roundf(_angle + clampf(_speed * 0.22, -3.0, 3.0))
	if target == roundf(_angle) and absf(slide.x) > 90.0:
		target = roundf(_angle + 0.35 * signf(-slide.x))
	_goal = target


func _process(delta: float) -> void:
	_time += delta
	match view:
		View.SPACE:
			_angle += delta * 0.16
			_goal = _angle
		_:
			if not _held:
				# Yay gibi yumuşakça hedefe oturur.
				var stiff := 46.0 if view == View.SURFACE else 16.0
				_speed += ((_goal - _angle) * stiff - _speed * 2.0 * sqrt(stiff)) * minf(delta, 0.033)
				_angle += _speed * minf(delta, 0.033)
	_update_planet(delta)


func _update_planet(delta: float) -> void:
	_planet.rotation.z = _angle * STEP
	# Uzaktan gezegenin altı da görünür; yaklaşınca ufkun altında, ekranın dışında kalan dilimler çizilmez.
	var limit := 1.7 if cam.eye.z < 12.5 else (1.95 if cam.eye.z < 15.0 else TAU)
	for i in COUNT:
		_marks[i].visible = absf(wrapf(_angle - i, -COUNT * 0.5, COUNT * 0.5)) * STEP < limit
	if view == View.SPACE:
		return
	var ahead := posmod(roundi(_angle), COUNT)
	if ahead != current and view == View.SURFACE:
		current = ahead
		Sound.play_sfx("tick", 1.1, -4.0)
		_write_name()
		_name.pivot_offset = _name.size * 0.5
		Toy.bump(_name, 1.12, 0.35)
	_paint_sky(minf(1.0, delta * 3.0))
	# Kahraman, gezegen döndükçe yerinde yürür.
	var rush := absf(_speed) if not _held else absf(_speed) * 0.8
	if rush > 0.25 and not _leaving:
		var way := signf(_speed)
		hero.play(&"run" if rush > 3.0 else &"walk")
		hero.speed_scale = clampf(rush * 0.55, 0.8, 1.6)
		hero.rotation.y = lerp_angle(hero.rotation.y, way * 1.15, minf(1.0, delta * 12.0))
		_wave_in = 5.0
	elif not _leaving:
		if hero.anim in [&"walk", &"run"]:
			hero.play(&"idle")
			hero.speed_scale = 1.0
			if view == View.SURFACE and _moved > 0.0:
				_arrive()
		hero.rotation.y = lerp_angle(hero.rotation.y, 0.0, minf(1.0, delta * 9.0))
		_wave_in -= delta
		if _wave_in <= 0.0 and view == View.SURFACE:
			_wave_in = randf_range(6.0, 10.0)
			hero.play_once([&"wave", &"dance", &"think", &"cheer"].pick_random(), 1.9)


## Gezegen durunca öndeki oyunun adı söylenir.
func _arrive() -> void:
	if _held:
		return
	Voice.say("name_" + GameInfo.ORDER[current])
	hero.mood("happy", 1.6)
	hero.play_once(&"point", 1.3)


## Gezegenin çevresinde dolanan boş düğüm.
class Orbit extends Node3D:
	var speed := 0.02

	func _process(delta: float) -> void:
		rotation.z += speed * delta
