class_name DoorGame
extends Level
## Kapıdaki Kim?: panodaki fotoğraflar çocuğun arkadaşlarıdır. Zili çalan tanıdıksa kapı açılır,
## tanımadık biriyse açılmaz. Arkadaş kılığına giren virüsler küçük bir farkla ele verir.

const DOOR_X := 0.4
const HOUSE := Vector3(1.0, 0, -0.6)
const STEP := Vector3(0.4, 0.22, 0.95)
const PANO := Vector3(-5.35, 2.45, -0.3)
const PALETTES := {
	"Cat": [Color("#ffb25c"), Color("#9aa7c7"), Color("#f6d9b8")],
	"Bear": [Color("#c98a55"), Color("#8d6a5a"), Color("#f2c28a")],
	"Bunny": [Color("#fff2e6"), Color("#ffc4d6"), Color("#c9b8ff")],
	"Dog": [Color("#f3d3a0"), Color("#b98a64"), Color("#ffffff")],
	"Frog": [Color("#7fd46a"), Color("#4fc0a0"), Color("#b6e05a")],
	"Chick": [Color("#ffe05c"), Color("#ffb347"), Color("#fff3b0")],
}
const SHIRTS := [Color("#ff6f8f"), Color("#5b9dff"), Color("#35c98a"), Color("#a45bff"), Color("#ff9a2c"), Color("#ffd23f")]
const FRAMES := [Color("#ff8fb8"), Color("#6ec1ff"), Color("#8fdc6a"), Color("#ffc24a"), Color("#c49bff"), Color("#5fd8c8")]
const VIRUSES := ["virus_ambush", "virus_corner", "virus_patrol", "virus_chase"]

## "wait", "walk", "ask", "act", "over"
var _phase := "wait"
var _friends: Array[Dictionary] = []
var _photos: Array[Node3D] = []
var _photo_pals: Array[Friend] = []
var _count := 7
var _turn := -1
var _visitor: Friend
var _known := true
var _which := 0
## Sırası gelmeyen arkadaşlar; torba boşalmadan aynı arkadaş yeniden gelmez.
var _bag: Array[int] = []
var _plan: Array[bool] = []
var _leaf: Node3D
var _open := 0.0
var _open_goal := 0.0
var _yes: ToyButton
var _no: ToyButton
var _buttons: Control
var _prompt: Prompt
var _hall: OmniLight3D
var _time := 0.0


func setup() -> void:
	# En az beş arkadaş vardır; her biri en az bir kez kapıya gelir.
	_count = [9, 9, 11, 12, 13][skill - 1]
	goal = _count
	patience = 9.0
	for i in _count:
		_plan.append(i % 2 == 0)
	_plan.shuffle()
	# İlk ziyaretçi hep arkadaştır; oyun güzel başlar.
	_plan[_plan.find(true)] = _plan[0]
	_plan[0] = true


func build_world() -> void:
	Look.apply(world, "day", {"shadow_distance": 34.0, "sun_rot": Vector3(-46, -34, 0)})
	_build_street()
	var ears := Friend.EARS.duplicate()
	ears.shuffle()
	var shirts := SHIRTS.duplicate()
	shirts.shuffle()
	var wears := Friend.WEARS.duplicate()
	wears.shuffle()
	for i in int([5, 5, 6, 6, 6][skill - 1]):
		_friends.append({"ears": ears[i], "fur": (PALETTES[ears[i]] as Array).pick_random(), "shirt": shirts[i], "wear": wears[i] if i < wears.size() else "", "wear_color": SHIRTS[(i * 2 + 3) % SHIRTS.size()]})
	_build_pano()
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.35
	hero.position = Vector3(-4.0, 0, 4.0)
	hero.rotation.y = 0.32
	cam.place(Vector3(-0.4, 2.9, 14.6), Vector3(-0.4, 2.4, 0), 36)
	cam.sway = 0.08


func _build_street() -> void:
	Decor.ground(world, 160.0, 0.0, Color("#86dc6a"), Color("#74d060"), Color("#9ae67c"))
	var walk := Shapes.instance(world, Shapes.slab(Shapes.rounded(40.0, 3.4, 0.4), 0.10, 0.03), Assets.tinted("satin", Color("#d9c4ea")), Vector3(0, 0.0, 4.4))
	walk.rotation.x = -PI * 0.5
	var path := Shapes.instance(world, Shapes.slab(Shapes.rounded(2.9, 4.4, 0.4), 0.10, 0.03), Assets.tinted("satin", Color("#e3c79b")), Vector3(DOOR_X, 0.01, 1.8))
	path.rotation.x = -PI * 0.5
	var house := Decor.put(world, "door_house", HOUSE, 0, 1.0)
	_leaf = house.find_child("Leaf", true, false) as Node3D
	_hall = OmniLight3D.new()
	_hall.light_color = Color("#ffe2a0")
	_hall.light_energy = 0.0
	_hall.omni_range = 4.0
	_hall.position = Vector3(DOOR_X, 1.8, 0.4)
	world.add_child(_hall)
	for spot: Array in [["tree_pink", -9.6, -2.6, 1.25], ["tree_a", 7.6, -1.6, 1.2], ["tree_b", -7.4, -5.6, 1.4], ["tree_apple", 10.4, -4.8, 1.4], ["tree_a", -13.0, -6.0, 1.5], ["tree_b", 13.6, -6.6, 1.5]]:
		Decor.put(world, spot[0], Vector3(spot[1], 0, spot[2]), spot[1] * 33.0, spot[3])
	Decor.put(world, "house", Vector3(-11.0, 0, -11.5), 24, 1.3)
	Decor.put(world, "house", Vector3(12.0, 0, -12.0), -26, 1.35)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			Decor.put(world, "fence", Vector3(DOOR_X + side * (6.2 + 2.55 * i), 0, -1.9 - 0.25 * i), 0, 1.25)
	for spot: Array in [["bush_a", -2.4, 0.3, 1.0], ["bush_b", 3.4, 0.25, 0.95], ["bush_a", 5.6, 0.1, 1.15], ["flower_a", 2.2, 0.9, 1.4], ["flower_b", 4.4, 1.0, 1.4], ["flower_c", -1.7, 1.1, 1.4], ["mushroom", 5.4, 1.4, 1.2], ["flower_a", -3.2, 1.2, 1.3], ["sunflower", 6.6, 0.4, 1.1]]:
		Decor.put(world, spot[0], Vector3(spot[1], 0, spot[2]), 0, spot[3])
	Decor.put(world, "lamp_post", Vector3(8.6, 0, 2.2), 0, 1.6)
	Decor.clouds(world, 9, Vector3(-34, 9, -44), Vector3(34, 18, -30), 2.0, 3.6, 0.3)
	for i in 3:
		world.add_child(Flyer.create("butterfly", Vector3(-6.0 + 6.0 * i, 2.0, 2.4), 2.2, 0.5 + 0.1 * i, 0.8))


## Arkadaş fotoğraflarının panosu: küçük kuklalar çerçevelerin içinde durur.
func _build_pano() -> void:
	var size := Vector2(5.3, 3.9)
	Shapes.instance(world, Shapes.slab(Shapes.rounded(size.x, size.y, 0.3), 0.22, 0.07), Assets.tinted("satin", Color("#e0954e")), PANO)
	Shapes.instance(world, Shapes.slab(Shapes.rounded(size.x - 0.3, size.y - 0.3, 0.2), 0.06, 0.02), Assets.tinted("matte", Color("#f3c98a")), PANO + Vector3(0, 0, 0.12))
	for side: float in [-1.0, 1.0]:
		Shapes.rod(world, PANO + Vector3(side * size.x * 0.36, -2.0, -0.1), Vector3(PANO.x + side * size.x * 0.40, 0, PANO.z), 0.11, Assets.tinted("satin", Color("#c47732")))
	var title := TextBoard.create("ARKADAŞLARIM", {"width": 2.6, "letter": 0.34, "color": Color("#ff6fa8"), "ink": Color.WHITE})
	world.add_child(title)
	title.position = PANO + Vector3(0, size.y * 0.5 + 0.12, 0.2)
	for i in _friends.size():
		# Üstte üç, altta kalanlar ortalanır.
		var row := int(i / 3.0)
		var many := mini(3, _friends.size() - 3 * row)
		var spot := Vector3((i % 3 - (many - 1) * 0.5) * 1.68, 0.86 - 1.74 * row, 0.22)
		var frame := Node3D.new()
		world.add_child(frame)
		frame.position = PANO + spot
		Decor.tinted(frame, "photo_card", Vector3.ZERO, FRAMES[i], 0, 0.72)
		var back := Shapes.instance(frame, Shapes.slab(Shapes.rounded(1.42, 1.42, 0.09), 0.02, 0.005), Assets.glowing("satin", FRAMES[i].lightened(0.6), 0.35), Vector3(0, 0, 0.0))
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pal := Friend.create(_friends[i])
		frame.add_child(pal)
		pal.scale = Vector3(0.595, 0.595, 0.27)
		pal.position = Vector3(0, -0.70, 0.16)
		_photos.append(frame)
		_photo_pals.append(pal)


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	cam.glide(Vector3(-0.9, 3.15, 13.4), Vector3(-0.9, 2.4, 0), seconds + 0.3, 36)
	after(0.25, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(Vector3(3.55, 0, 2.3), 1.6, 0.8, Vector3(-0.35, 0, 1))
	)
	for i in _photos.size():
		after(0.5 + 0.22 * i, func() -> void:
			Toyland.bump(_photos[i], 1.18, 0.5)
			_photo_pals[i].anim = "wave"
			Sound.play_sfx("pop", 1.0 + 0.1 * i, -4.0)
		)
	after(2.6, func() -> void:
		for pal in _photo_pals:
			pal.anim = "idle"
	)


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_build_buttons()
	_next()


func stop_play() -> void:
	_phase = "over"
	_prompt.say("")
	_buttons.visible = false
	frame_hero(0.0, 0.10, 1.1, 5.6)


func _build_buttons() -> void:
	_buttons = Control.new()
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_ui.add_child(Safe.fit(_buttons))
	_no = ToyButton.create("AÇMA", "red", "stop", 84)
	_yes = ToyButton.create("AÇ", "green", "door", 84)
	for item: Array in [[_no, -1.0], [_yes, 1.0]]:
		var button: ToyButton = item[0]
		button.padding = Vector2(48, 18)
		button.focus_mode = Control.FOCUS_NONE
		_buttons.add_child(button)
		button.size = button.get_combined_minimum_size()
		button.visible = false
	_no.pressed.connect(answer.bind(false))
	_yes.pressed.connect(answer.bind(true))
	_place_buttons()


## Düğmeler kapının iki yanında, alt kenarda durur.
func _place_buttons() -> void:
	var middle := cam.to_screen(Vector3(DOOR_X, 0.2, 1.0)).x - Safe.margins(ui).x
	_no.position = Vector2(middle - 210.0 - _no.size.x, _buttons.size.y - _no.size.y - 6)
	_yes.position = Vector2(middle + 210.0, _buttons.size.y - _yes.size.y - 6)


## Arkadaşa benzeyen ama küçük bir farkı olan (ya da hiç benzemeyen) ziyaretçi.
func _stranger() -> Dictionary:
	var other := Friend.EARS.filter(func(ear: String) -> bool: return _friends.all(func(pal: Dictionary) -> bool: return pal.ears != ear))
	if skill <= 2 and randf() < 0.5:
		var kind: String = other.pick_random()
		return {"ears": kind, "fur": (PALETTES[kind] as Array).pick_random(), "shirt": SHIRTS.pick_random(), "wear": Friend.WEARS.pick_random() if randf() < 0.5 else "", "wear_color": SHIRTS.pick_random()}
	var fake: Dictionary = _friends.pick_random().duplicate()
	var changes := ["fur", "wear", "shirt"]
	changes.shuffle()
	# Kolayda her şeyi farklıdır, zorda tek bir ayrıntı ele verir.
	for i in 3 if skill <= 2 else (2 if skill == 3 else 1):
		match changes[i]:
			"fur":
				var furs := (PALETTES[fake.ears] as Array).filter(func(color: Color) -> bool: return color != fake.fur)
				fake.fur = furs.pick_random()
			"shirt":
				var shirts := SHIRTS.filter(func(color: Color) -> bool: return color != fake.shirt)
				fake.shirt = shirts.pick_random()
			"wear":
				var wears := Friend.WEARS.filter(func(wear: String) -> bool: return wear != fake.wear)
				fake.wear = wears.pick_random()
	return fake


func _next() -> void:
	_turn += 1
	if _turn >= _count or not playing():
		return
	_phase = "walk"
	_known = _plan[_turn]
	if _bag.is_empty():
		_bag.assign(range(_friends.size()))
		_bag.shuffle()
	_which = _bag.pop_back() if _known else -1
	_visitor = Friend.create(_friends[_which] if _known else _stranger())
	world.add_child(_visitor)
	_visitor.scale = Vector3.ONE * 1.28
	var side := 1.0 if _turn % 2 == 0 else -1.0
	_visitor.position = Vector3(DOOR_X + 10.5 * side, 0, 4.3)
	_visitor.rotation.y = -side * PI * 0.5
	_visitor.anim = "walk"
	var tween := _visitor.create_tween()
	tween.tween_property(_visitor, "position:x", DOOR_X, 1.25)
	tween.tween_property(_visitor, "rotation:y", -side * PI, 0.22)
	tween.tween_property(_visitor, "position", STEP, 0.45)
	tween.tween_callback(_ring)


func _ring() -> void:
	if not playing():
		return
	_visitor.anim = "idle"
	_visitor.create_tween().tween_property(_visitor, "rotation:y", 0.0, 0.34).set_trans(Tween.TRANS_SINE)
	Sound.play_sfx("doorbell" if _turn % 2 == 0 else "knock")
	last_line = "door_knock"
	if _turn < 2:
		Voice.say("door_knock")
	_prompt.say("Kapıda kim var?", "cream", "ask")
	after(0.35, func() -> void:
		_phase = "ask"
		_visitor.anim = "wave"
		for button: ToyButton in [_no, _yes]:
			button.visible = true
			button.disabled = false
			Toy.pop_in(button, 0.0 if button == _no else 0.1)
	)


## open: çocuk kapıyı açtı mı?
func answer(open: bool) -> void:
	if _phase != "ask":
		return
	_phase = "act"
	_prompt.say("")
	for button: ToyButton in [_no, _yes]:
		button.disabled = true
		Toy.pop_out(button, 0.18)
	Sound.play_sfx("click")
	if open and _known:
		_welcome(1.0)
	elif open:
		_fooled()
	elif _known:
		_missed()
	else:
		_caught()


## Arkadaş içeri girer.
func _welcome(worth: float) -> void:
	_open_goal = 1.0
	Sound.play_sfx("creak", 1.2)
	Voice.say("door_yes" if worth >= 1.0 else "door_missed")
	_visitor.anim = "cheer"
	hero.play_once(&"wave", 1.2)
	hero.mood("happy", 1.6)
	_photo_pals[_which].anim = "cheer"
	Toyland.bump(_photos[_which], 1.16, 0.5)
	var at := _visitor.position + Vector3(0, 1.8, 0.6)
	after(0.35, func() -> void:
		Sound.play_sfx("correct")
		Fx.stars(world, at, 14, 3.8, 0.22)
		gain(worth, at)
	)
	var pal := _visitor
	after(0.95, func() -> void:
		pal.anim = "walk"
		pal.create_tween().tween_property(pal, "rotation:y", PI, 0.3).set_trans(Tween.TRANS_SINE)
		var tween := pal.create_tween()
		tween.tween_property(pal, "position", Vector3(DOOR_X, 0.05, -0.75), 0.5)
		tween.parallel().tween_property(pal, "scale", Vector3(1.0, 1.0, 0.6), 0.5)
	)
	after(1.5, func() -> void: _open_goal = 0.0)
	after(1.8, pal.queue_free)
	_leave(1.9)


## Tanımadık birine kapı kapalı kaldı: kılık düşer, virüs kaçar.
func _caught() -> void:
	Voice.say("door_no")
	Sound.play_sfx("correct")
	hero.play_once(&"point", 1.0)
	hero.mood("happy", 1.6)
	var at := _visitor.position + Vector3(0, 1.6, 0.6)
	gain(1.0, at)
	after(0.45, _unmask)
	_leave(2.0)


## Tanımadık birine kapı açıldı: virüs şaşırtır, kahraman kapıyı kapatır.
func _fooled() -> void:
	miss()
	_open_goal = 1.0
	Sound.play_sfx("creak", 1.2)
	after(0.3, func() -> void:
		_unmask()
		Voice.say("door_fooled")
		hero.mood("wow", 1.6)
		_open_goal = 0.0
		Sound.play_sfx("snap", 0.8)
	)
	_leave(2.8)


## Arkadaşa kapı açılmadı: üzülür, fotoğrafı büyür; sonra içeri alınır.
func _missed() -> void:
	miss()
	_visitor.anim = "sad"
	Sound.play_sfx("aww", 1.0, -5.0)
	Voice.say("door_missed")
	Toyland.bump(_photos[_which], 1.35, 0.9)
	_photo_pals[_which].anim = "wave"
	after(1.3, func() -> void: _welcome(0.4))


func _unmask() -> void:
	var pal := _visitor
	var at := pal.position
	Sound.play_sfx("giggle")
	Sound.play_sfx("pop", 0.8)
	Fx.puff(world, at + Vector3(0, 1.2, 0.4), 22, 0.7, Color("#e8dcff"), 3.2)
	Toyland.shrink(pal, 0.14)
	var virus := Decor.put(world, VIRUSES.pick_random(), at, 0, 1.6)
	var tween := virus.create_tween()
	virus.scale = Vector3.ONE * 0.4
	tween.tween_property(virus, "scale", Vector3.ONE * 1.7, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.35)
	tween.tween_method(func(t: float) -> void:
		virus.position = at + Vector3(11.0 * t, absf(sin(t * PI * 5.0)) * 0.7, 3.0 * minf(1.0, t * 4.0))
		virus.rotation.y = 1.3 * minf(1.0, t * 6.0)
		virus.rotation.z = 0.16 * sin(t * 40.0)
	, 0.0, 1.0, 1.05)
	tween.tween_callback(virus.queue_free)


func _leave(seconds: float) -> void:
	after(seconds, func() -> void:
		if _which >= 0:
			_photo_pals[_which].anim = "idle"
		if _turn + 1 >= _count:
			finish(0.3)
		else:
			_next()
	)


# ---------------------------------------------------------------------------
# Dokunma ve hareket
# ---------------------------------------------------------------------------

func press(_id: int, at: Vector2) -> void:
	# Fotoğrafa dokununca arkadaş el sallar.
	for i in _photos.size():
		if cam.to_screen(_photos[i].position).distance_to(at) < 100.0:
			Toyland.bump(_photos[i], 1.22, 0.5)
			Sound.play_sfx("pop", 1.0 + 0.12 * i)
			_photo_pals[i].anim = "wave"
			after(1.2, func() -> void: _photo_pals[i].anim = "idle")
			return


func key_down(key: Key) -> void:
	if key in [KEY_RIGHT, KEY_D, KEY_ENTER]:
		answer(true)
	elif key in [KEY_LEFT, KEY_A]:
		answer(false)


func hint_spot() -> Variant:
	if _phase != "ask":
		return null
	var button := _yes if _known else _no
	return button.get_global_rect().get_center()


func ambient(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, _open_goal, delta * 3.6)
	_leaf.rotation.y = -1.75 * smoothstep(0.0, 1.0, _open)
	_hall.light_energy = 1.8 * _open
	if _buttons != null and _phase != "over":
		_place_buttons()
