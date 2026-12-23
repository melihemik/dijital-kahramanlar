class_name PhotoGame
extends Level
## Foto Dedektifi: yan yana iki fotoğraftan biri değiştirilmiştir. Çocuk farklı yerleri bulup
## dokunur; bulunan yer ikisinde de kalemle halkalanır. Tur sonunda sahte fotoğraf damgalanır.

const PLAN := [[3, 3], [3, 4], [4, 4], [4, 5], [5, 5]]
const PICTURE := Vector2(5.90, 4.425)
const PAPER := Vector2(6.24, 5.08)
const HANG := [Vector3(-3.24, 3.86, 0.0), Vector3(3.24, 3.86, 0.0)]
const WALL_Z := -3.2

## "develop", "look", "stamp", "over"
var _phase := ""
var _round := -1
var _scenes: Array[String] = []
var _pictures: Array = []
var _spots: Array[Dictionary] = []
var _found: Array[bool] = []
var _fake := 1
var _cards: Array[Node3D] = []
var _papers: Array[ShaderMaterial] = []
var _cameras: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []
var _flash := 0.0
var _swing := 0.0
var _prompt: Prompt
var _dots: HBoxContainer
var _dots_card: Control
var _wrong := 0
var _time := 0.0


func setup() -> void:
	patience = 12.0
	_scenes.assign(Content.shuffled(PhotoScene.NAMES).slice(0, 2))
	goal = 0.0
	for count: int in PLAN[skill - 1]:
		goal += count


func build_world() -> void:
	Look.apply(world, "room", {"shadow_distance": 26.0, "sun_rot": Vector3(-46, -26, 0), "sun_energy": 0.92, "ambient": 0.66, "fill": Color("#f3e6ff")})
	_build_studio()
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.4
	hero.position = Vector3(-3.0, 0, 4.6)
	hero.rotation.y = 0.3
	cam.place(Vector3(0.2, 3.2, 14.0), Vector3(0.2, 2.7, 0), 36)
	cam.sway = 0.06
	_take_pictures()


func _build_studio() -> void:
	Decor.plane(world, Vector2(60, 30), Vector3(0, 0, 6), Decor.shader("stage_floor", {
		"color_a": Color("#b9764a"), "color_b": Color("#a7663d"), "gap": Color("#6d3b22"), "plank": Vector2(0.95, 5.5), "gloss": 0.45}))
	var wall := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(60, 18)
	wall.mesh = sheet
	wall.material_override = Decor.shader("wallpaper", {
		"base": Color("#2c9aa8"), "stripe": Color("#2890a0"), "mark": Color("#63c9cf"), "panel": Color("#7a4bc8"), "groove": Color("#6238ae"), "dado": 2.0})
	wall.position = Vector3(0, 9, WALL_Z)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wall)
	for strip: Array in [[2.0, 0.18, 0.16], [0.18, 0.36, 0.14]]:
		var bar := BoxMesh.new()
		bar.size = Vector3(60, strip[1], strip[2])
		Shapes.instance(world, bar, Assets.tinted("satin", Color("#ffd98a")), Vector3(0, strip[0], WALL_Z + 0.05))
	# Fotoğrafların asıldığı ip
	_hang_rope(Vector3(0, 6.52, -0.1), 6.89, 0.045, Color("#fff1c9"))
	# Dedektif panosu: küçük resimler ve kırmızı ipler
	var pano := Vector3(-9.6, 4.6, WALL_Z + 0.12)
	Shapes.instance(world, Shapes.slab(Shapes.rounded(4.6, 3.5, 0.2), 0.2, 0.06), Assets.tinted("satin", Color("#c47732")), pano)
	Shapes.instance(world, Shapes.slab(Shapes.rounded(4.3, 3.2, 0.12), 0.06, 0.02), Assets.tinted("matte", Color("#eec38c")), pano + Vector3(0, 0, 0.1))
	var pins := [Vector2(-1.35, 0.75), Vector2(0.2, 0.95), Vector2(1.45, 0.35), Vector2(-0.75, -0.8), Vector2(0.95, -0.85)]
	for i in pins.size():
		var at := pano + Vector3(pins[i].x, pins[i].y, 0.18)
		var card := PictureCard.create(["photo", "mask", "magnifier", "virus", "ask"][i], "", {"width": 1.05, "height": 1.05, "border": Pal.CONFETTI[i], "radius": 0.12, "depth": 0.06})
		world.add_child(card)
		card.position = at - Vector3(0, 0.52, 0)
		card.rotation.z = [0.06, -0.05, 0.08, -0.07, 0.05][i]
		Decor.ball(world, at + Vector3(0, 0.44, 0.1), 0.07, Assets.tinted("gloss", Color("#ff3b52")))
		if i > 0:
			var from: Vector2 = pins[i - 1]
			Shapes.rod(world, pano + Vector3(from.x, from.y + 0.44, 0.30), at + Vector3(0, 0.44, 0.12), 0.018, Assets.tinted("satin", Color("#ff3b52")))
	# Dev oyuncak fotoğraf makineleri, lambalar, dolap
	for side: float in [-1.0, 1.0]:
		var toy := Decor.put(world, "camera_toy", Vector3(side * 8.3, 0, 1.5), 180.0 - side * 34.0, 1.45)
		_cameras.append(toy)
		var flash := OmniLight3D.new()
		flash.light_color = Color("#fff6da")
		flash.light_energy = 0.0
		flash.omni_range = 9.0
		flash.position = Vector3(side * 7.6, 3.6, 1.6)
		world.add_child(flash)
		_lights.append(flash)
		Decor.put(world, "plant_pot", Vector3(side * 12.2, 0, -1.6), side * 40.0, 1.9)
	Decor.put(world, "toy_cabinet", Vector3(9.4, 0, WALL_Z + 0.75), 0, 1.25)
	Decor.put(world, "book_stack", Vector3(8.6, 2.6, WALL_Z + 0.8), 12, 1.2)
	Decor.put(world, "desk_lamp", Vector3(10.6, 2.6, WALL_Z + 0.8), -30, 1.0)
	Decor.put(world, "rug", Vector3(0, 0.01, 4.4), 0, 1.35)
	# Hazırlıkta ipte sallanan küçük kareler
	for i in 7:
		var x := -9.0 + 3.0 * i
		var small := PictureCard.create(["photo", "g_photo", "love", "star", "g_puzzle", "music", "photo"][i], "", {"width": 1.15, "height": 1.3, "border": Pal.CONFETTI[i % Pal.CONFETTI.size()], "radius": 0.10, "depth": 0.05})
		world.add_child(small)
		small.position = Vector3(x, 5.62 + 0.03 * absf(x) - 0.12, WALL_Z + 1.3)
		Decor.bob(small, 0.03, 0.8 + 0.1 * i, 4.0)
	_hang_rope(Vector3(0, 6.86, WALL_Z + 1.25), 7.4, 0.03, Color("#ffe9b0"))
	for i in 2:
		_cards.append(_make_card(i))


## Ortası sarkan ip. Gölgesi, gölge haritasının bir noktasından ince olduğundan kesik kesik çıkar; kapalıdır.
func _hang_rope(middle: Vector3, end_height: float, radius: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var half := Shapes.rod(world, Vector3(16.0 * side, end_height, middle.z), middle, radius, Assets.tinted("satin", color))
		half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Beyaz kenarlı büyük fotoğraf kâğıdı; ipe iki mandalla asılıdır.
func _make_card(index: int) -> Node3D:
	# Kart ipin altından sallanır: kök ipte, kâğıt aşağıdadır.
	var card := Node3D.new()
	world.add_child(card)
	card.position = HANG[index] + Vector3(0, PAPER.y * 0.5 + 0.12, 0)
	var middle := -(PAPER.y * 0.5 + 0.12)
	Shapes.instance(card, Shapes.slab(Shapes.rounded(PAPER.x, PAPER.y, 0.16), 0.08, 0.03), Assets.tinted("satin", Color("#fffaf0")), Vector3(0, middle, 0))
	var quad := QuadMesh.new()
	quad.size = PICTURE
	var paper := Decor.shader("photo", {"develop": 0.0})
	var face := Shapes.instance(card, quad, paper, Vector3(0, middle + 0.14, 0.055))
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_papers.append(paper)
	for side: float in [-1.0, 1.0]:
		var color: Color = [Color("#ff5a7a"), Color("#3fa4ff")][index]
		Shapes.instance(card, Shapes.slab(Shapes.rounded(0.20, 0.62, 0.07), 0.16, 0.05), Assets.tinted("satin", color), Vector3(side * 2.3, -0.02, 0.0))
		Shapes.instance(card, Shapes.slab(Shapes.rounded(0.26, 0.10, 0.04), 0.20, 0.03), Assets.tinted("metal", Color("#ffd65c")), Vector3(side * 2.3, 0.04, 0.0))
	card.visible = false
	return card


## Turların fotoğrafları baştan çekilir: her turda biri gerçek, biri değiştirilmiş.
func _take_pictures() -> void:
	for i in _scenes.size():
		var spots := PhotoScene.plan(_scenes[i], int(PLAN[skill - 1][i]))
		var changes := {}
		for spot in spots:
			changes[spot.item] = spot.way
		_pictures.append({"spots": spots, "real": null, "fake": null})
		for part: String in ["real", "fake"]:
			var shot := PhotoScene.create(_scenes[i], changes if part == "fake" else {})
			add_child(shot)
			_pictures[i][part] = await shot.shoot()


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	cam.glide(Vector3(0, 4.0, 12.35), Vector3(0, 3.93, 0), seconds + 0.3, 36)
	after(0.25, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(Vector3(0, -0.12, 3.4), 1.4, 0.75, Vector3(0, 0, 1))
		hero.create_tween().tween_property(hero, "scale", Vector3.ONE * 0.95, 0.7)
	)


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_next_round()


func stop_play() -> void:
	_phase = "over"
	_prompt.say("")
	_clear_cards()
	frame_hero_at(Vector3(0, 0, 5.4), 1.2, 0.0, 0.10, 1.1, 5.2)


func _next_round() -> void:
	_round += 1
	_phase = "develop"
	var shots: Dictionary = _pictures[_round]
	while shots.real == null or shots.fake == null:
		await get_tree().process_frame
	_spots.assign(shots.spots)
	_found.clear()
	for i in _spots.size():
		_found.append(false)
	_fake = randi() % 2
	for i in 2:
		_papers[i].set_shader_parameter("picture", shots.fake if i == _fake else shots.real)
		_papers[i].set_shader_parameter("develop", 0.0)
		_papers[i].set_shader_parameter("shine", -1.0)
	_build_dots()
	# Makineler flaş patlatır, fotoğraflar yukarıdan iner ve belirir.
	for i in 2:
		after(0.12 + 0.30 * i, func() -> void:
			_flash = 1.0
			Sound.play_sfx("shutter")
			Toyland.bump(_cameras[i], 1.12)
			var card := _cards[i]
			card.visible = true
			var rest: Vector3 = HANG[i] + Vector3(0, PAPER.y * 0.5 + 0.12, 0)
			card.position = rest + Vector3(0, 8.0, 0)
			card.create_tween().tween_property(card, "position", rest, 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			card.create_tween().tween_method(func(t: float) -> void: _papers[i].set_shader_parameter("develop", t), 0.0, 1.0, 1.5).set_delay(0.45)
			_swing = 1.0
		)
	if _round > 0:
		Voice.say("photo_next")
	after(1.75, func() -> void:
		_phase = "look"
		last_line = "photo_intro"
		_prompt.say("%d fark var!" % _spots.size(), "yellow", "magnifier")
		after(2.4, func() -> void:
			if _phase == "look":
				_prompt.say("")
		)
	)


## Alttaki büyüteçler: kaç fark kaldığını gösterir.
func _build_dots() -> void:
	if is_instance_valid(_dots_card):
		_dots_card.get_parent().queue_free()
	_dots = Toy.hbox(10)
	for i in _spots.size():
		_dots.add_child(Toy.icon("star_off", 92))
	_dots_card = Toy.card(_dots, "purple", Vector2(30, 8), {"radius": 56.0})
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_dots_card)
	play_ui.add_child(Safe.fit(area))
	_dots_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_dots_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_dots_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	Toy.pop_in(_dots_card, 0.6)


## Fotoğraftaki (0..1) noktanın dünyadaki yeri.
func _on_paper(index: int, at: Vector2, lift: float = 0.0) -> Vector3:
	var middle := -(PAPER.y * 0.5 + 0.12) + 0.14
	return _cards[index].to_global(Vector3((at.x - 0.5) * PICTURE.x, middle + (0.5 - at.y) * PICTURE.y, 0.07 + lift))


## Fark bulundu: iki fotoğrafta da halka çizilir.
func _find(index: int) -> void:
	_found[index] = true
	_wrong = 0
	var spot := _spots[index]
	for i in 2:
		var ring := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(spot.radius) * 2.45 * PICTURE.x
		ring.mesh = quad
		var ink := Decor.shader("marker", {"sweep": 0.0, "seed": randf() * 6.0})
		ring.material_override = ink
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cards[i].add_child(ring)
		ring.add_to_group("photo_marks")
		ring.global_position = _on_paper(i, spot.at, 0.015 + 0.004 * index)
		ring.create_tween().tween_method(func(t: float) -> void: ink.set_shader_parameter("sweep", t), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN_OUT)
		Fx.stars(world, _on_paper(i, spot.at, 0.3), 9, 3.0, 0.2)
	Sound.play_sfx("correct")
	Sound.buzz(25)
	hero.play_once(&"cheer", 0.9)
	hero.mood("happy", 1.4)
	var done := _found.count(true)
	var dot := _dots.get_child(done - 1) as TextureRect
	dot.texture = Assets.picture("star")
	Toy.bump(dot, 1.45, 0.4)
	if done < _spots.size():
		if points < 1.0:
			Voice.say("photo_found")
		elif done == 2:
			Voice.praise()
		gain(1.0, _on_paper(_fake, spot.at))
		return
	_stamp(_on_paper(_fake, spot.at))


## Tur bitti: sahte fotoğraf damgalanır, sonra yeni fotoğraflar gelir.
func _stamp(at: Vector3) -> void:
	_phase = "stamp"
	_prompt.say("Sahteyi buldun!", "green", "check")
	var last := _round + 1 >= _scenes.size()
	if not last:
		gain(1.0, at)
	for i in 2:
		after(0.75 + 0.35 * i, func() -> void:
			var which := (1 - _fake) if i == 0 else _fake
			var fake := which == _fake
			var stamp := TextBoard.create("SAHTE" if fake else "GERÇEK", {"width": 2.9, "letter": 0.70, "color": Color("#ff3b52") if fake else Color("#22b566"), "ink": Color.WHITE, "border": Color.WHITE, "radius": 0.24, "max_height": 1.4})
			_cards[which].add_child(stamp)
			stamp.add_to_group("photo_marks")
			stamp.global_position = _on_paper(which, Vector2(0.5, 0.80), 0.10)
			stamp.rotation.z = -0.10 if fake else 0.08
			stamp.scale = Vector3.ONE * 0.01
			var slam := stamp.create_tween()
			slam.tween_property(stamp, "scale", Vector3.ONE * 2.2, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			slam.tween_property(stamp, "scale", Vector3.ONE, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			after(0.28, func() -> void:
				Sound.play_sfx("land", 0.8)
				Sound.play_sfx("snap", 0.9, -4.0)
				cam.shake(0.08, 0.2)
				_swing = 0.7
				Fx.puff(world, stamp.global_position, 10, 0.4, Color.WHITE, 2.6)
			)
		)
	after(1.7, func() -> void:
		Sound.play_sfx("tada" if last else "sparkle")
		hero.play_once(&"dance", 1.4)
		Fx.confetti(world, Vector3(0, 5.0, 1.5), 90, 7.0, 0.2)
	)
	after(3.2, func() -> void:
		if last:
			gain(goal, hero.position + Vector3(0, 2, 0), 3)
			finish(0.4)
		else:
			_clear_cards()
			after(0.6, _next_round)
	)


func _clear_cards() -> void:
	_prompt.say("")
	Toy.pop_out(_dots_card)
	Sound.play_sfx("whoosh_out")
	for i in 2:
		var card := _cards[i]
		var tween := card.create_tween()
		tween.tween_property(card, "position:y", card.position.y + 8.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void:
			card.visible = false
			for mark in card.get_children():
				if mark.is_in_group("photo_marks"):
					mark.queue_free()
		)


# ---------------------------------------------------------------------------
# Dokunma ve hareket
# ---------------------------------------------------------------------------

## Ekrandaki noktanın düştüğü fotoğraf ve resim içindeki yeri; dışarıdaysa boş sözlük.
func _paper_under(at: Vector2) -> Dictionary:
	var point := cam.on_wall(at, 0.06)
	for i in 2:
		var local := _cards[i].to_local(point)
		var middle := -(PAPER.y * 0.5 + 0.12) + 0.14
		var place := Vector2(local.x / PICTURE.x + 0.5, 0.5 - (local.y - middle) / PICTURE.y)
		if place.x > -0.02 and place.x < 1.02 and place.y > -0.02 and place.y < 1.02:
			return {"index": i, "at": place}
	return {}


func press(_id: int, at: Vector2) -> void:
	if _phase != "look":
		return
	var under := _paper_under(at)
	if under.is_empty():
		return
	var best := -1
	var near := INF
	for i in _spots.size():
		var gap: Vector2 = (_spots[i].at - under.at) * Vector2(1.0, PICTURE.y / PICTURE.x)
		var far := gap.length() / (float(_spots[i].radius) * 1.15 + 0.012)
		if far < 1.0 and far < near:
			near = far
			best = i
	if best >= 0 and not _found[best]:
		_find(best)
	elif best < 0:
		_nothing_here(under)


func _nothing_here(under: Dictionary) -> void:
	miss()
	_wrong += 1
	Sound.play_sfx("wrong", 1.1, -5.0)
	Fx.ring(world, _on_paper(under.index, under.at, 0.1), 0.7, Color("#ffffff"), 0.35)
	hero.play_once(&"think", 1.0)
	if _wrong % 2 == 1:
		last_line = "photo_same"
		Voice.say("photo_same")


func later_paints() -> Array[Material]:
	return [Decor.shader("marker")]


func hint_spot() -> Variant:
	if _phase != "look" or not _found.has(false):
		return null
	return cam.to_screen(_on_paper(1, _spots[_found.find(false)].at))


func ambient(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta * 4.0)
	for light in _lights:
		light.light_energy = 2.4 * _flash
	_swing = maxf(0.0, _swing - delta * 0.8)
	for i in _cards.size():
		_cards[i].rotation.z = 0.006 * sin(_time * 1.1 + i * 2.0) + 0.045 * _swing * sin(_time * 9.0 + i)
		if _phase == "look":
			_papers[i].set_shader_parameter("shine", fmod(_time * 0.55 + i * 0.4, 5.0) - 0.4)
