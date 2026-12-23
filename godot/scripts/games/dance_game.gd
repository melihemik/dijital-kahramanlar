class_name DanceGame
extends Level
## Mola Dansı: kahraman hareketleri gösterir, çocuk aynı sırayla renkli düğmelere basar.
## Ekran molasını hatırlatır: çocuk da ayağa kalkıp birlikte dans eder.

const MOVES := [
	{"anim": &"jump", "icon": "shoe", "color": Color("#ff5a7a")},
	{"anim": &"spin", "icon": "restart", "color": Color("#ffc22e")},
	{"anim": &"wave", "icon": "hand", "color": Color("#3fa4ff")},
	{"anim": &"cheer", "icon": "star", "color": Color("#3fd07a")},
]
const ROUNDS := [[2, 2, 3, 3, 4], [2, 3, 3, 4, 4], [3, 3, 4, 4, 5], [3, 4, 4, 5, 5], [4, 4, 5, 5, 6]]
const PADS := [Vector3(-4.35, 0, 3.0), Vector3(-1.5, 0, 3.9), Vector3(1.5, 0, 3.9), Vector3(4.35, 0, 3.0)]
const PAD_SIZE := 1.28
## Dans parçasının hızı (dakikada vuruş); art_src/build_music.py ile aynı olmalı.
const TEMPO := 112.0

class Pad:
	var node: Node3D
	var top: MeshInstance3D
	var sign_icon: Sprite3D
	var paint: StandardMaterial3D
	var press := 0.0
	var light := 0.0


## "show", "turn", "cheer", "party", "over"
var _phase := ""
var _pads: Array[Pad] = []
var _round := -1
var _steps: Array[int] = []
var _at := 0
var _best := 0
var _pace := 0.8
var _floor: ShaderMaterial
var _wall: ShaderMaterial
var _beat := 0.0
var _energy := 0.4
var _ball: Node3D
var _boombox: Node3D
var _cones: Array[Node3D] = []
var _pals: Array[Node3D] = []
var _lamps: Array[Node3D] = []
var _sticker: Sprite3D
var _prompt: Prompt
var _dots: HBoxContainer
var _dots_card: Control
var _time := 0.0


func setup() -> void:
	goal = 0.0
	for length: int in ROUNDS[skill - 1]:
		goal += length
	_pace = 0.92 - 0.07 * skill


func build_world() -> void:
	Look.apply(world, "stage", {"shadow_distance": 26.0})
	_build_disco()
	for i in MOVES.size():
		var pad := Pad.new()
		pad.node = Decor.put(world, "dance_pad", PADS[i], 0, PAD_SIZE)
		pad.top = pad.node.find_child("Top", true, false) as MeshInstance3D
		pad.paint = Assets.glowing("gloss", MOVES[i].color, 0.25).duplicate() as StandardMaterial3D
		pad.top.material_override = pad.paint
		pad.sign_icon = Stickers.sprite(MOVES[i].icon, 1.0)
		pad.top.add_child(pad.sign_icon)
		pad.sign_icon.position = Vector3(0, 0.33, 0)
		pad.sign_icon.rotation.x = -PI * 0.5
		_pads.append(pad)
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.45
	hero.position = Vector3(-3.0, 0, 5.2)
	hero.rotation.y = 0.3
	cam.place(Vector3(0.2, 3.2, 14.6), Vector3(0.2, 2.6, 0), 36)
	cam.sway = 0.08


func _build_disco() -> void:
	_floor = Decor.shader("dance_floor")
	Decor.plane(world, Vector2(60, 40), Vector3(0, 0, 4), _floor)
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(44, 18)
	wall.mesh = quad
	_wall = Decor.shader("show_wall", {"size": Vector2(44, 18), "focus": Vector2(0, -2.0), "turn": 0.4, "rays": 20.0, "center_color": Color("#ff6fc4"), "ray_a": Color("#5a2bd0"), "ray_b": Color("#4522b0"), "specks": 0.34})
	wall.material_override = _wall
	wall.position = Vector3(0, 8.0, -7.4)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wall)
	# Sahne arkası: müzik kutusu, iki yanında dev hoparlör kuleleri
	var stand := Shapes.instance(world, Shapes.slab(Shapes.rounded(6.4, 2.6, 0.5), 1.1, 0.14), Assets.tinted("satin", Color("#7a4be8")), Vector3(0, 0.55, -4.6))
	stand.rotation.x = -PI * 0.5
	_boombox = Decor.put(world, "boombox", Vector3(0, 1.1, -4.6), 0, 1.35)
	for cone: String in ["ConeL", "ConeR"]:
		_cones.append(_boombox.find_child(cone, true, false) as Node3D)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			Decor.put(world, "boombox", Vector3(side * 6.2, 2.9 * i, -5.0), -side * 14.0, 1.15)
	# Küçük podyum
	var podium := Shapes.instance(world, Shapes.slab(Shapes.circle(1.65), 0.36, 0.10), Assets.tinted("satin", Color("#ffd65c")), Vector3(0, 0.18, 0))
	podium.rotation.x = -PI * 0.5
	var top := Shapes.instance(world, Shapes.slab(Shapes.circle(1.42), 0.10, 0.03), Assets.glowing("satin", Color("#ff8fd0"), 0.3), Vector3(0, 0.38, 0))
	top.rotation.x = -PI * 0.5
	# Dans eden arkadaşlar
	var bunny := Friend.create({"ears": "Bunny", "fur": Color("#fff2e6"), "shirt": Color("#ff6f8f"), "wear": "Bow", "wear_color": Color("#ff5a7a")})
	var frog := Friend.create({"ears": "Frog", "fur": Color("#7fd46a"), "shirt": Color("#ffd23f"), "wear": "Scarf", "wear_color": Color("#5b9dff")})
	var tablet := Gadget.create("pal_tablet")
	var console := Gadget.create("pal_console")
	for item: Array in [[bunny, Vector3(-3.7, 0, -1.6), 1.05], [frog, Vector3(3.7, 0, -1.6), 1.05], [tablet, Vector3(-6.0, 0, -0.4), 1.0], [console, Vector3(6.0, 0, -0.4), 1.0]]:
		var pal: Node3D = item[0]
		world.add_child(pal)
		pal.position = item[1]
		pal.rotation.y = -0.05 * pal.position.x
		pal.scale = Vector3.ONE * float(item[2])
		_pals.append(pal)
	# Disko topu: aynaları döndükçe göz kırpar, benekleri duvarda ve pistte gezer.
	_ball = Node3D.new()
	world.add_child(_ball)
	_ball.position = Vector3(0, 7.1, -2.6)
	var globe := SphereMesh.new()
	globe.radius = 0.95
	globe.height = 1.9
	globe.radial_segments = 48
	globe.rings = 24
	var lights := PackedColorArray()
	for move: Dictionary in MOVES:
		lights.append(move.color)
	Shapes.instance(_ball, globe, Decor.shader("mirror_ball", {"lamps": lights}))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.13
	cap.bottom_radius = 0.24
	cap.height = 0.20
	Shapes.instance(_ball, cap, Assets.tinted("metal", Color("#ffd65c")), Vector3(0, 1.0, 0))
	Shapes.rod(world, Vector3(0, 8.1, -2.6), Vector3(0, 13.0, -2.6), 0.05, Assets.tinted("satin", Color("#cfc3ff")))
	for paint: ShaderMaterial in [_floor, _wall]:
		paint.set_shader_parameter("ball", _ball.position)
	for i in 4:
		var lamp := Node3D.new()
		lamp.position = Vector3([-6.5, -2.4, 2.4, 6.5][i], 8.6, -1.0)
		world.add_child(lamp)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.2
		cone.bottom_radius = 1.7
		cone.height = 9.0
		cone.cap_top = false
		cone.cap_bottom = false
		var ray := Shapes.instance(lamp, cone, Decor.shader("beam", {"color": MOVES[i].color.lightened(0.45)}), Vector3(0, -4.5, 0))
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lamps.append(lamp)
	Fx.ambient(world, Vector3(0, 4, 0), Vector3(9, 4, 5), 34, 0.10, Color("#ffd9f3"))


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	cam.glide(Vector3(0, 5.3, 13.9), Vector3(0, 1.36, 0.6), seconds + 0.3, 36)
	after(0.3, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(Vector3(0, 0.42, 0), 1.8, 0.75, Vector3(0, 0, 1))
	)
	for i in _pads.size():
		after(0.55 + 0.16 * i, _flash.bind(i))


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_sticker = Stickers.sprite("star", 1.3)
	world.add_child(_sticker)
	_sticker.visible = false
	_next_round()


func stop_play() -> void:
	_phase = "over"
	_prompt.say("")
	Toyland.shrink(_sticker, 0.2, true)
	Toy.pop_out(_dots_card)
	frame_hero(0.0, 0.10, 1.1, 5.4)


func _next_round() -> void:
	_round += 1
	_steps.clear()
	for i in int(ROUNDS[skill - 1][_round]):
		var move := randi() % MOVES.size()
		while i > 0 and move == _steps[i - 1]:
			move = randi() % MOVES.size()
		_steps.append(move)
	_best = 0
	_build_dots()
	_show()


## Alttaki noktalar: sırada kaç hareket olduğunu ve kaçının bittiğini gösterir.
func _build_dots() -> void:
	var first := _dots_card == null
	if not first:
		Toy.pop_out(_dots_card, 0.18).finished.connect(_dots_card.get_parent().queue_free)
	_dots = Toy.hbox(14)
	for i in _steps.size():
		var dot := Toy.icon("star_off", 78)
		_dots.add_child(dot)
	_dots_card = Toy.card(_dots, "purple", Vector2(34, 6), {"radius": 50.0})
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_dots_card)
	play_ui.add_child(Safe.fit(area))
	_dots_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_dots_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dots_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	Toy.pop_in(_dots_card, 0.0 if first else 0.2)


## Kahraman sırayı gösterir.
func _show() -> void:
	if not playing():
		return
	_phase = "show"
	_at = 0
	_prompt.say("Beni izle!", "purple", "eye")
	var start := 0.75
	if _round < 2 or _best > 0:
		start = maxf(start, tell("dance_watch") + 0.15)
	for i in _steps.size():
		after(start + _pace * i, _demonstrate.bind(_steps[i]))
	after(start + _pace * _steps.size() + 0.15, func() -> void:
		_phase = "turn"
		hero.play(&"idle")
		Toyland.shrink(_sticker, 0.2, true)
		_prompt.say("Sıra sende!", "green", "tap")
		if _round < 2:
			tell("dance_turn")
		last_line = "dance_turn"
		for i in _pads.size():
			_pads[i].press = 0.4
	)


func _demonstrate(move: int) -> void:
	if not playing():
		return
	_flash(move)
	_perform(move)
	_sticker.texture = Assets.picture(MOVES[move].icon)
	_sticker.pixel_size = 1.3 / _sticker.texture.get_width()
	_sticker.position = hero.position + Vector3(1.9, 2.9, 0.4)
	# Sıradaki resim eskisinin yerinde açılır; arada kaybolmaz.
	_sticker.scale = Vector3.ONE * (0.6 if _sticker.visible else 0.001)
	_sticker.visible = true
	_sticker.create_tween().tween_property(_sticker, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _perform(move: int) -> void:
	hero.play_once(MOVES[move].anim, _pace * 0.92)
	hero.mood("happy", 0.8)
	Fx.stars(world, hero.position + Vector3(0, 2.0, 0.5), 5, 2.6, 0.18, (MOVES[move].color as Color).lightened(0.3))


func _flash(index: int) -> void:
	var pad := _pads[index]
	pad.press = 1.0
	pad.light = 1.0
	Sound.play_sfx("pad%d" % index)
	Fx.ring(world, pad.node.position + Vector3(0, 0.5, 0), 1.9, (MOVES[index].color as Color).lightened(0.4), 0.4, true)


## Çocuk bir düğmeye bastı.
func hit(index: int) -> void:
	if _phase != "turn":
		return
	_flash(index)
	Sound.buzz(20)
	if index != _steps[_at]:
		_phase = "show"
		miss()
		hero.play_once(&"dizzy", 1.0)
		_prompt.say("Bir daha izle!", "yellow", "eye")
		if mistakes % 2 == 1:
			Voice.oops()
		for i in _steps.size():
			(_dots.get_child(i) as TextureRect).texture = Assets.picture("star_off")
		after(1.25, _show)
		return
	_perform(index)
	var dot := _dots.get_child(_at) as TextureRect
	dot.texture = Assets.picture("star")
	Toy.bump(dot, 1.4, 0.35)
	_at += 1
	if _at > _best:
		_best = _at
		# Son turun son adımı kutlamadan sonra sayılır.
		if _round == ROUNDS[skill - 1].size() - 1 and _at == _steps.size():
			_party()
			return
		gain(1.0, _pads[index].node.position + Vector3(0, 0.6, 0))
	if _at >= _steps.size():
		_celebrate()


func _celebrate() -> void:
	_phase = "cheer"
	_prompt.say("Harika!", "green", "check")
	Sound.play_sfx("correct")
	Voice.praise()
	Fx.confetti(world, Vector3(0, 3.2, 1.0), 60, 7.0, 0.2)
	after(0.45, func() -> void:
		hero.play(&"dance")
		_pals_dance(true)
	)
	after(1.9, func() -> void:
		hero.play(&"idle")
		_pals_dance(false)
		_next_round()
	)


## Son tur bitti: herkes birlikte dans eder, kamera dolaşır.
func _party() -> void:
	_phase = "party"
	_prompt.say("Hep birlikte!", "yellow", "g_dance")
	Toy.pop_out(_dots_card)
	_pals_dance(true)
	hero.play(&"dance")
	Sound.play_sfx("tada")
	Sound.play_sfx("cheer", 1.0, -5.0)
	for i in 4:
		after(0.4 * i, func() -> void:
			Fx.confetti(world, Vector3(-4.0 + 2.7 * i, 4.0, 0.5), 50, 7.0, 0.2)
			_flash(i)
		)
	cam.glide(Vector3(3.6, 4.4, 11.0), Vector3(0, 2.0, 0), 1.6, 36)
	after(1.7, func() -> void: cam.glide(Vector3(-3.0, 3.6, 10.6), Vector3(0, 2.0, 0), 1.6, 36))
	after(3.0, func() -> void:
		gain(goal, hero.position + Vector3(0, 2, 0), 3)
		finish(0.8)
	)


func _pals_dance(on: bool) -> void:
	for pal in _pals:
		pal.set("anim", ("cheer" if pal is Friend else "happy") if on else "idle")
		if pal is Gadget:
			(pal as Gadget).mood("happy" if on else "normal")


# ---------------------------------------------------------------------------
# Dokunma ve hareket
# ---------------------------------------------------------------------------

func press(_id: int, at: Vector2) -> void:
	var best := -1
	var near := 230.0
	for i in _pads.size():
		var far := cam.to_screen(_pads[i].node.position + Vector3(0, 0.3, 0)).distance_to(at)
		if far < near:
			near = far
			best = i
	if best >= 0:
		hit(best)


func key_down(key: Key) -> void:
	var keys := [KEY_1, KEY_2, KEY_3, KEY_4]
	if keys.has(key):
		hit(keys.find(key))


func hint_spot() -> Variant:
	if _phase != "turn":
		return null
	return cam.to_screen(_pads[_steps[_at]].node.position + Vector3(0, 0.3, 0))


func ambient(delta: float) -> void:
	_time += delta
	_energy = lerpf(_energy, 1.0 if _phase in ["party", "cheer"] else 0.45, 1.0 - exp(-delta * 3.0))
	# Pist ışıkları dans müziğinin vuruşuyla döner; ses kapalıysa kendi saatiyle ilerler.
	var heard := Sound.music_time() * TEMPO / 60.0
	_beat = heard if heard > 0.0 else _beat + delta * TEMPO / 60.0
	_floor.set_shader_parameter("beat", _beat)
	_floor.set_shader_parameter("energy", _energy)
	_ball.rotation.y += delta * 0.5
	_floor.set_shader_parameter("spin", _ball.rotation.y)
	_wall.set_shader_parameter("spin", _ball.rotation.y)
	var bump := 1.0 - fposmod(_beat, 1.0)
	for cone in _cones:
		cone.position.z = 0.42 + 0.06 * bump * bump
	_boombox.scale = Vector3(1.0 + 0.02 * bump, 1.0 - 0.02 * bump, 1.0) * 1.35
	for i in _lamps.size():
		_lamps[i].rotation = Vector3(0.22 * sin(_time * 0.9 + i), 0, 0.42 * sin(_time * 0.7 + i * 1.7))
	for i in _pads.size():
		var pad := _pads[i]
		pad.press = maxf(0.0, pad.press - delta * 3.2)
		pad.light = maxf(0.0, pad.light - delta * 2.0)
		pad.top.position.y = -0.13 * sin(pad.press * PI)
		pad.paint.emission_energy_multiplier = 0.25 + 1.3 * pad.light + (0.12 * (0.5 + 0.5 * sin(_time * 4.0)) if _phase == "turn" else 0.0)
		pad.node.scale = Vector3.ONE * PAD_SIZE * (1.0 + 0.10 * pad.light)
