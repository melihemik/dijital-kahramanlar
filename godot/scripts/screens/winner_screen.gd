class_name WinnerScreen
extends Node
## Ödül töreni: gün batımında ada; kahramanlar kürsüye zıplar, kupa gökten iner,
## puanlar sayılır ve havai fişekler patlar.

signal pause_requested

const TOP := 1.15
const STEP_TOP := 0.80
const STEP_X := 1.62
const GUESTS := [
	["worm_head", Vector3(-4.5, 0, 0.2), 30.0, 1.05], ["crab", Vector3(-2.35, 0, 2.7), 14.0, 1.0],
	["teddy", Vector3(4.2, 0, 0.3), -28.0, 0.95], ["magic_hat", Vector3(5.5, 0, -0.5), -24.0, 0.95],
	["virus_ambush", Vector3(-5.7, 0, -0.5), 36.0, 1.05], ["virus_corner", Vector3(2.35, 0, 2.7), -14.0, 0.8],
]

var world: Node3D
var cam: CameraRig

var _heroes := {}
var _winner := ""
var _dede: Hero
var _trophy: Node3D
var _trophy_drop := -1.0
var _burst: Sunburst
var _guests: Array[Node3D] = []
var _fireworks: Fireworks
var _wheel: Node3D
var _cabins: Array[Node3D] = []
var _ui: Control
var _title: PopText
var _cards := {}
var _numbers := {}
var _again: ToyButton
var _pause: ToyButton
var _time := 0.0
var _party := false
var _next_act := 2.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var a := Game.group_score("A")
	var b := Game.group_score("B")
	_winner = "" if a == b else ("A" if a > b else "B")
	world = Node3D.new()
	add_child(world)
	cam = CameraRig.new()
	cam.sway = 0.18
	world.add_child(cam)
	cam.place(Vector3(0, 8.5, 26), Vector3(0, 3.0, 0), 34)
	_build_world()
	_build_ui()


func _build_world() -> void:
	Look.apply(world, "sunset", {"shadow_distance": 40.0, "sun_rot": Vector3(-40, -32, 0), "stars": 1.0})
	Decor.sea(world, -0.9, {"center": Vector2.ZERO, "shore": 8.5, "far_edge": 46.0})
	Decor.put(world, "island_l", Vector3.ZERO)
	Decor.put(world, "podium", Vector3(0, 0, 0))
	Decor.put(world, "tent_a", Vector3(-4.6, 0, -3.0), 24, 1.05)
	Decor.put(world, "tent_b", Vector3(4.6, 0, -3.0), -20, 1.2)
	Decor.put(world, "tree_pink", Vector3(-2.3, 0, -5.0), 0, 0.95)
	Decor.put(world, "tree_a", Vector3(2.4, 0, -5.1), 40, 0.95)
	for side: float in [-1.0, 1.0]:
		Decor.put(world, "lamp_post", Vector3(3.2 * side, 0, -1.6), 0, 1.5)
		Decor.put(world, "lamp_post", Vector3(6.3 * side, 0, -0.9), 0, 1.35)
		Decor.put(world, "bunting", Vector3(4.75 * side, 3.35, -1.25), 9.0 * side, 0.82)
		Decor.put(world, "gift", Vector3(3.05 * side, 0, 0.95), 20 * side, 0.85)
		Decor.put(world, "bush_a", Vector3(6.1 * side, -0.05, 2.0), 40 * side, 0.7)
		Decor.put(world, "flower_b", Vector3(2.1 * side, 0, 2.5), 0, 1.0)
		Decor.put(world, "flower_a", Vector3(2.7 * side, 0, 2.7), 0, 1.0)
		for k in 3:
			var balloon := Decor.tinted(world, "balloon", Vector3((3.4 + 0.42 * k) * side, 3.4 + 0.45 * (k % 2), -2.1 - 0.2 * k), Pal.CONFETTI[(k * 3 + (0 if side < 0 else 1)) % Pal.CONFETTI.size()], 0, 0.8, "gloss")
			Decor.bob(balloon, 0.14, 0.9 + 0.2 * k, 6.0)
	Decor.put(world, "bunting", Vector3(0, 4.05, -1.7), 0, 1.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Decor.scatter(world, "grass_tuft", Decor.ring_spots(rng, 70, 2.8, 6.5, 0.0, 0.8, 1.5))
	Decor.put(world, "island_m", Vector3(17, -0.2, -16), 10, 1.3)
	_wheel = Decor.put(world, "ferris_wheel", Vector3(16.6, -0.25, -16.4), -24, 1.5)
	for part in Assets.meshes_in(_wheel):
		if String(part.name).begins_with("Cabin"):
			_cabins.append(part)
	Decor.put(world, "lighthouse", Vector3(-15, -0.75, -19), 0, 1.9)
	Decor.clouds(world, 10, Vector3(-46, 6, -46), Vector3(46, 15, -28), 1.8, 4.0, 0.3)
	Decor.bob(Decor.put(world, "hot_air_balloon", Vector3(-8.0, 3.5, -12.0), 20, 1.2), 0.35, 0.5, 2.0)
	Decor.bob(Decor.put(world, "boat", Vector3(9.6, -0.85, 4.4), -70, 0.95), 0.07, 1.0, 4.0)
	_fireworks = Fireworks.new()
	world.add_child(_fireworks)

	_burst = Sunburst.create(13.0, Color("#ffe58a"), 14, 0.5)
	_burst.position = Vector3(0, 3.0, -8.5)
	_burst.scale = Vector3.ONE * 0.01
	world.add_child(_burst)
	for key: String in ["A", "B"]:
		var hero := Hero.for_group(key)
		world.add_child(hero)
		var side := -1.0 if key == "A" else 1.0
		hero.position = Vector3(3.3 * side, 0, 2.6)
		hero.rotation.y = -0.5 * side
		_heroes[key] = hero
	_dede = Hero.create("dede")
	world.add_child(_dede)
	_dede.position = Vector3(-3.3, 0, -0.1)
	_dede.rotation.y = 0.5
	_dede.scale = Vector3.ONE * 0.95
	for guest: Array in GUESTS:
		var node := Decor.put(world, guest[0], guest[1], guest[2], guest[3])
		_guests.append(node)
		if guest[0] == "worm_head":
			(node.find_child("Mouth", true, false) as Node3D).visible = false
	_trophy = Decor.put(world, "trophy", Vector3(0, 12, 0), 0, 0.85 if _winner != "" else 1.15)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Toy.layer_root()
	layer.add_child(_ui)
	var top := Toy.vbox(0)
	_ui.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 26
	_title = PopText.rainbow(GameInfo.upper(Game.winner_text()) + "!", 146)
	_title.wave = true
	_title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title.modulate.a = 0.0
	top.add_child(_title)
	for key: String in ["A", "B"]:
		_build_score_card(key)
	var bottom := Toy.vbox(0, BoxContainer.ALIGNMENT_END)
	_ui.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -200
	bottom.offset_bottom = -36
	_again = ToyButton.create("YENİDEN BAŞLA", "green", "restart", 54)
	_again.padding = Vector2(64, 14)
	_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Toy.conceal(_again)
	_again.pressed.connect(func() -> void:
		_again.disabled = true
		Game.reset_progress()
	)
	bottom.add_child(_again)
	_pause = ToyButton.round_icon("pause", "purple", 88, "Duraklat (Esc)")
	_pause.focus_mode = Control.FOCUS_NONE
	_ui.add_child(_pause)
	_pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause.offset_left = -122
	_pause.offset_right = -34
	_pause.offset_top = 26
	_pause.offset_bottom = 122
	Toy.conceal(_pause)
	_pause.pressed.connect(func() -> void: pause_requested.emit())


func _build_score_card(key: String) -> void:
	var column := Toy.vbox(-10)
	var name_label := Toy.title(GameInfo.upper(Game.group_name(key)), 44, Color.WHITE, Pal.team(key, "deep"), 0.2)
	column.add_child(name_label)
	var number := Toy.title("0", 116, Color("#fff27a"), Pal.team(key, "deep"), 0.18)
	number.custom_minimum_size = Vector2(230, 0)
	column.add_child(number)
	_numbers[key] = number
	var row := Toy.hbox(10)
	var face := Toy.icon("avatar_%s_happy" % key.to_lower(), 170)
	if key == "A":
		row.add_child(face)
		row.add_child(column)
	else:
		row.add_child(column)
		row.add_child(face)
	var card := Toy.card(row, Pal.team_paint(key), Vector2(34, -4), {"radius": 58.0, "depth": 14.0, "border": 8.0})
	_ui.add_child(card)
	card.size = card.get_combined_minimum_size()
	card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if key == "A" else Control.PRESET_BOTTOM_RIGHT)
	card.offset_top = -card.size.y - 44
	card.offset_bottom = -44
	card.offset_left = 44.0 if key == "A" else -card.size.x - 44.0
	card.offset_right = card.size.x + 44.0 if key == "A" else -44.0
	card.pivot_offset = card.size * 0.5
	Toy.conceal(card)
	_cards[key] = card


# ---------------------------------------------------------------------------
# Tören
# ---------------------------------------------------------------------------

func shown() -> void:
	Quality.restart_measuring()
	cam.glide(Vector3(0, 3.7, 14.4), Vector3(0, 2.05, 0), 2.6)
	Sound.play_sfx("drumroll")
	await _pause_for(1.5)
	var second := "B" if _winner == "A" else "A"
	if _winner == "":
		_climb("A", Vector3(-STEP_X, STEP_TOP, 0.05), 1.5)
		await _pause_for(0.22)
		await _climb("B", Vector3(STEP_X, STEP_TOP, 0.05), 1.5)
	else:
		await _climb(second, Vector3(STEP_X * (-1.0 if second == "A" else 1.0), STEP_TOP, 0.05), 1.5)
		await _pause_for(0.18)
		await _climb(_winner, Vector3(0, TOP, 0.05), 2.1)
	_trophy_drop = 0.0
	await _pause_for(0.42)
	_celebrate()


func _climb(key: String, to: Vector3, height: float) -> void:
	var hero: Hero = _heroes[key]
	Sound.play_sfx("hop")
	await hero.hop_to(to, height, 0.62, Vector3(0, 0, 1)).finished
	Sound.play_sfx("land")
	Fx.puff(world, to + Vector3(0, 0.1, 0.2), 8, 0.3)
	hero.play_once(&"cheer", 1.0)
	hero.mood("happy")


func _celebrate() -> void:
	_party = true
	cam.shake(0.22, 0.4)
	Sound.play_sfx("tada")
	Sound.play_sfx("cheer", 1.0, -2.0)
	_title.modulate.a = 1.0
	_title.pop_in(0.0, 0.04)
	var middle := Vector3(0, TOP + 1.4, 0.3)
	Fx.ring(world, middle, 3.2, Color("#fff3b0"), 0.6)
	Fx.stars(world, middle, 28, 6.5, 0.3)
	for side: float in [-1.0, 1.0]:
		Fx.confetti(world, Vector3(3.2 * side, 0.4, 1.6), 70, 9.5, 0.2)
	var w := _ui.size
	Confetti.burst(_ui, [[Vector2(0, w.y), Vector2(0.55, -1)], [Vector2(w.x, w.y), Vector2(-0.55, -1)]], 150, 1800)
	create_tween().tween_property(_burst, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for key: String in _heroes:
		var hero: Hero = _heroes[key]
		hero.play(&"cheer")
		hero.mood("happy")
	_dede.play(&"wave")
	_dede.mood("happy")
	_fireworks.active = true
	for i in 3:
		create_tween().tween_callback(_fireworks.launch.bind(Vector3(-6.0 + 6.0 * i, 7.4 + (0.9 if i == 1 else 0.0), -7.0))).set_delay(0.16 * i)
	for key: String in ["A", "B"]:
		Toy.pop_in(_cards[key], 0.55 if key == "A" else 0.7)
		var tween := create_tween()
		tween.tween_interval(0.95)
		tween.tween_method(_show_score.bind(key), 0.0, float(Game.group_score(key)), 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_callback(Toy.bump.bind(_cards[key], 1.08))
	Toy.pop_in(_pause, 1.0)
	await _pause_for(2.3)
	Sound.play_sfx("star")
	Toy.pop_in(_again, 0.0)
	Confetti.rain(_ui, _ui.size.x, 90)
	await _pause_for(0.7)
	_again.pulse = true
	_again.grab_focus()


func _show_score(value: float, key: String) -> void:
	var text := str(int(roundf(value)))
	var number: Label = _numbers[key]
	if number.text != text:
		number.text = text
		if key == "A" and randf() < 0.4:
			Sound.play_sfx("tick", 1.0 + value * 0.002, -10.0)


func _pause_for(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _exit_tree() -> void:
	_fireworks.active = false


func _process(delta: float) -> void:
	_time += delta
	var spin := _time * 0.35
	(_wheel.find_child("Wheel", true, false) as Node3D).rotation.z = spin
	for cabin in _cabins:
		cabin.rotation.z = -spin
	_move_trophy(delta)
	var lively := 1.0 if _party else 0.35
	for i in _guests.size():
		var guest := _guests[i]
		var beat := absf(sin(_time * 3.2 + i * 1.15))
		guest.position.y = beat * 0.42 * lively
		var press := (1.0 - minf(1.0, beat * 3.0)) * 0.10 * lively
		var size: float = GUESTS[i][3]
		guest.scale = Vector3(size * (1.0 + press), size * (1.0 - press), size * (1.0 + press))
	if not _party:
		return
	_next_act -= delta
	if _next_act <= 0.0:
		_next_act = randf_range(1.8, 2.8)
		var actor: Hero = ([_heroes.A, _heroes.B, _dede] as Array[Hero]).pick_random()
		var act: StringName = &"wave" if actor == _dede else ([&"cheer", &"dance", &"dance", &"wave", &"spin"] as Array[StringName]).pick_random()
		actor.play_once(act, 0.75 if act == &"spin" else 2.6, &"cheer" if actor != _dede else &"idle")


## Kupa gökten iner; kazananın başının üstünde (beraberlikte orta basamakta) döner.
func _move_trophy(delta: float) -> void:
	if _trophy_drop < 0.0:
		return
	_trophy_drop = minf(1.0, _trophy_drop + delta * 1.7)
	var rest := TOP + 0.02
	if _winner != "":
		rest = TOP + 2.02 + 0.07 * sin(_time * 2.4)
	var t := _trophy_drop
	var fall := 1.0 - (1.0 - t) * (1.0 - t)
	_trophy.position = Vector3(0, lerpf(11.0, rest, fall), 0.05)
	_trophy.rotation.y = sin(_time * 1.3) * 0.7 + (1.0 - fall) * 9.0


## Deneme aracı: tören atlanır, kutlama hemen başlar.
func test_answer(_good: bool) -> void:
	if not _party:
		_celebrate()
