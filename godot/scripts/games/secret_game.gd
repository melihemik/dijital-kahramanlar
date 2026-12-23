class_name SecretGame
extends Level
## Sır Kasası: posta robotu resimli kartlar getirir. Kişisel bilgiler (adres, telefon, şifre…)
## kasaya, herkesle paylaşılabilenler panoya. Kart parmakla sürüklenir ya da kasaya/panoya dokunulur.

const VAULT := Vector3(-4.75, 0, -0.9)
const BOARD := Vector3(4.75, 0, -0.9)
const VAULT_SIZE := 1.34
const BOARD_SIZE := 1.36
const CARD_SPOT := Vector3(0, 0.55, 3.4)
const REACH := 1.35
const BORDERS := [Color("#ff6f9f"), Color("#ffb01f"), Color("#35c4b0"), Color("#5b8dff"), Color("#a45bff")]

## "wait", "fly", "choose", "drag", "sent", "over"
var _phase := "wait"
var _cards: Array = []
var _index := -1
var _item: PictureCard
var _info: Dictionary = {}
var _tries := 0
var _spot := CARD_SPOT
var _hold := Vector3.ZERO
var _speed := Vector3.ZERO
var _finger := Vector2.ZERO
var _from := Vector2.ZERO
## Kartın yanına kısa dokunuş: -1 kasa, 1 pano, 0 yok.
var _side := 0
var _side_at := 0.0
var _vault: Node3D
var _door: Node3D
var _wheel: Node3D
var _open := 0.0
var _open_goal := 0.0
var _spin := 0.0
var _board: Node3D
var _board_bump := 0.0
var _pinned := 0
var _robot: Node3D
var _robot_goal := Vector3.ZERO
var _robot_bump := 0.0
var _friends: Array[Friend] = []
var _spy: Node3D
var _spy_out := 0.0
var _spy_goal := 0.0
var _prompt: Prompt
var _time := 0.0


func setup() -> void:
	follows_finger = true
	patience = 9.0
	var count := 7 + skill
	var secrets := Content.shuffled(Content.words("private"))
	var others := Content.shuffled(Content.words("public"))
	var hidden := ceili(count * 0.5)
	for i in hidden:
		_cards.append({"card": secrets[i % secrets.size()], "secret": true})
	for i in count - hidden:
		_cards.append({"card": others[i % others.size()], "secret": false})
	_cards.shuffle()
	goal = count


func build_world() -> void:
	Look.apply(world, "day", {"shadow_distance": 34.0, "sun_rot": Vector3(-50, -30, 0)})
	_build_square()
	# Kasa aynalanmıştır: kapısı dışa, sola açılır; kartın yolunu kapatmaz.
	_vault = Decor.put(world, "vault", VAULT, 16, VAULT_SIZE)
	_vault.scale.x = -VAULT_SIZE
	_door = _vault.find_child("Door", true, false) as Node3D
	_wheel = _vault.find_child("Wheel", true, false) as Node3D
	_board = Decor.put(world, "notice_board", BOARD, -16, BOARD_SIZE)
	for item: Array in [[VAULT, "", "lock", 4.35, Color("#7a4be8"), 16.0], [BOARD, "", "megaphone", 5.35, Color("#ff8a2c"), -16.0]]:
		var sign_board := PictureCard.create(item[2], "", {"width": 1.25, "height": 1.25, "border": item[4], "radius": 0.30})
		world.add_child(sign_board)
		sign_board.position = item[0] + Vector3(0, item[3] - 0.62, 0.3)
		sign_board.rotation.y = deg_to_rad(item[5])
		Decor.bob(sign_board, 0.06, 1.0, 2.0)
	_robot = Decor.put(world, "mail_robot", Vector3(0.6, 0, -1.6), 0, 1.25)
	_robot_goal = _robot.position
	for i in 2:
		var pal := Friend.create([
			{"ears": "Bunny", "fur": Color("#fff2e2"), "shirt": Color("#ff8fb8"), "wear": "Bow", "wear_color": Color("#ff5a7a")},
			{"ears": "Bear", "fur": Color("#c98a55"), "shirt": Color("#5bbcff"), "wear": "", "wear_color": Color.WHITE},
		][i])
		world.add_child(pal)
		pal.position = [Vector3(2.5, 0, -2.4), Vector3(7.5, 0, -0.2)][i]
		pal.rotation.y = [0.3, -0.55][i]
		pal.scale = Vector3.ONE * 0.95
		_friends.append(pal)
	_spy = Decor.put(world, "virus_corner", BOARD + Vector3(-1.6, 0.4, -1.1), -10, 1.3)
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.35
	hero.position = Vector3(-2.7, 0, 3.4)
	hero.rotation.y = 0.35
	cam.place(Vector3(0.6, 3.0, 13.4), Vector3(0.6, 2.35, 0), 36)
	cam.sway = 0.08


func _build_square() -> void:
	Decor.ground(world, 160.0, 0.0, Color("#86dc6a"), Color("#74d060"), Color("#9ae67c"))
	# Meydanın taş yolu
	var path := Shapes.instance(world, Shapes.slab(Shapes.rounded(16.5, 8.4, 3.6), 0.10, 0.04), Assets.tinted("satin", Color("#dfb883")), Vector3(0, 0.01, 0.6))
	path.rotation.x = -PI * 0.5
	var lane := Shapes.instance(world, Shapes.slab(Shapes.rounded(3.2, 16.0, 0.6), 0.08, 0.03), Assets.tinted("satin", Color("#d2a870")), Vector3(0, 0.005, -9.5))
	lane.rotation.x = -PI * 0.5
	Decor.put(world, "house", Vector3(-4.6, 0, -11.0), 18, 1.35)
	Decor.put(world, "house", Vector3(5.4, 0, -11.4), -22, 1.25)
	Decor.put(world, "house", Vector3(-12.6, 0, -8.6), 34, 1.2)
	Decor.put(world, "house", Vector3(13.2, 0, -8.6), -34, 1.3)
	for spot: Array in [["tree_a", -8.6, -5.6, 1.2], ["tree_pink", 9.3, -5.4, 1.2], ["tree_apple", -14.5, -2.0, 1.2], ["tree_b", 14.4, -1.6, 1.2], ["tree_b", -1.7, -13.6, 1.3], ["tree_a", 1.8, -14.4, 1.4], ["tree_pink", -9.4, -13.6, 1.4], ["tree_a", 9.8, -13.8, 1.5]]:
		Decor.put(world, spot[0], Vector3(spot[1], 0, spot[2]), spot[1] * 40.0, spot[3])
	for side: float in [-1.0, 1.0]:
		for i in 3:
			Decor.put(world, "fence", Vector3(side * (3.4 + 2.55 * i), 0, -5.4), 0, 1.3)
		Decor.put(world, "lamp_post", Vector3(side * 2.2, 0, -4.4), 0, 1.35)
		Decor.put(world, "bush_a", Vector3(side * 8.6, 0, 1.8), side * 40, 1.4)
		Decor.put(world, "bush_b", Vector3(side * 7.3, 0, 4.0), side * 20, 1.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for kind: String in ["flower_a", "flower_b", "flower_c"]:
		var spots: Array[Transform3D] = []
		for i in 14:
			var x := rng.randf_range(4.0, 14.0) * (1.0 if i % 2 == 0 else -1.0)
			spots.append(Decor.spot(Vector3(x * 1.1, 0, rng.randf_range(-4.6, 6.0) if absf(x) > 8.6 else rng.randf_range(5.2, 6.8)), rng.randf() * 360.0, rng.randf_range(1.0, 1.5)))
		Decor.scatter(world, kind, spots)
	Decor.clouds(world, 9, Vector3(-34, 11, -44), Vector3(34, 20, -30), 2.0, 3.6, 0.3)
	for i in 3:
		world.add_child(Flyer.create("butterfly", Vector3(-5.0 + 5.0 * i, 2.4, 1.0), 2.4, 0.5 + 0.1 * i, 0.8))


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	cam.glide(Vector3(0, 4.3, 12.6), Vector3(0, 2.25, 0), seconds + 0.3, 36)
	after(0.25, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(Vector3(-2.15, 0, -2.0), 1.2, 0.7, Vector3(0.25, 0, 1))
		_robot_goal = Vector3(0, 0, -7.0)
	)


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_prompt.say("Sır mı, değil mi?", "cream", "ask")
	after(2.6, func() -> void: _prompt.say(""))
	_next_card()


func stop_play() -> void:
	_phase = "over"
	_prompt.say("")
	_open_goal = 0.0
	_spin = 3.0
	frame_hero(-4.0, 0.12, 1.1, 5.4)


func _next_card() -> void:
	_index += 1
	if _index >= _cards.size() or not playing():
		return
	_phase = "wait"
	_info = _cards[_index].card
	_tries = 0
	_robot_goal = Vector3(0, 0, -1.5)
	Sound.play_sfx("slide", 1.2, -8.0)
	after(0.55, _deal)


## Robot kartı fırlatır, kart öne süzülür ve adı okunur.
func _deal() -> void:
	if not playing():
		return
	_phase = "fly"
	_robot_bump = 1.0
	_item = PictureCard.create(_info.id, _info.label, {"width": 2.5, "height": 2.75, "border": BORDERS[_index % BORDERS.size()], "letter": 0.42, "back": "ask"})
	world.add_child(_item)
	var from := _robot.position + Vector3(0, 1.0, 0.7)
	Sound.play_sfx("pop", 1.1)
	var card := _item
	card.create_tween().tween_method(func(t: float) -> void:
		card.position = from.lerp(CARD_SPOT, t) + Vector3(0, 4.4 * t * (1.0 - t), 0)
		card.rotation = Vector3(-0.10 * t, (1.0 - t) * 5.0, 0)
		card.scale = Vector3.ONE * lerpf(0.15, 1.0, t)
	, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	after(0.5, func() -> void:
		_phase = "choose"
		_spot = CARD_SPOT
		_robot_goal = Vector3(0, 0, -7.0)
		tell("secret_" + String(_info.id))
	)


## Kartı kasaya (secret) ya da panoya gönderir.
func send(to_vault: bool) -> void:
	if not _phase in ["choose", "drag"]:
		return
	_phase = "sent"
	if to_vault == bool(_cards[_index].secret):
		if to_vault:
			_lock_away()
		else:
			_pin_up()
	else:
		_refuse(to_vault)


func _lock_away() -> void:
	var card := _item
	_open_goal = 1.0
	var from := card.position
	var inside := _vault.to_global(Vector3(0, 1.0, 0.1))
	Sound.play_sfx("whoosh", 1.1, -5.0)
	card.create_tween().tween_method(func(t: float) -> void:
		card.position = from.lerp(inside, t) + Vector3(0, 3.0 * t * (1.0 - t), 0)
		card.rotation.y = lerpf(card.rotation.y, 0.28, t)
		card.scale = Vector3.ONE * lerpf(1.0, 0.30, t)
	, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	after(0.44, func() -> void:
		Toyland.shrink(card, 0.2)
		_open_goal = 0.0
		_spin = 1.0
		Sound.play_sfx("snap", 0.8)
		Toyland.bump(_vault, 1.08)
	)
	after(0.72, func() -> void:
		Sound.play_sfx("unlock", 0.9)
		Fx.stars(world, VAULT + Vector3(0.5, 2.6, 1.6), 14, 4.0, 0.24)
	)
	_reward(VAULT + Vector3(0, 2.4, 1.4))


func _pin_up() -> void:
	var card := _item
	Sound.play_sfx("whoosh", 1.2, -5.0)
	card.reparent(_board)
	var from := card.transform
	var column := _pinned % 4
	var row := int(_pinned / 4.0) % 2
	_pinned += 1
	var small := 0.25
	var to := Transform3D(Basis(Vector3.BACK, randf_range(-0.09, 0.09)).scaled(Vector3.ONE * small), Vector3(-0.98 + 0.655 * column, 1.82 - 0.86 * row, 0.12 + 0.004 * _pinned))
	card.create_tween().tween_method(func(t: float) -> void:
		card.transform = from.interpolate_with(to, t)
		card.position.z += 1.6 * t * (1.0 - t)
	, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	after(0.46, func() -> void:
		Sound.play_sfx("match", 1.1)
		_board_bump = 1.0
		Fx.stars(world, card.global_position + Vector3(0, 0.4, 0.4), 12, 3.4, 0.22)
		for pal in _friends:
			pal.anim = "cheer"
		after(1.2, func() -> void:
			for pal in _friends:
				pal.anim = "idle"
		)
	)
	_reward(BOARD + Vector3(0, 2.6, 1.0))


func _reward(at: Vector3) -> void:
	hero.play_once(&"cheer", 0.9)
	hero.mood("happy", 1.4)
	Sound.buzz(25)
	after(0.5, func() -> void:
		gain([1.0, 0.6, 0.4][mini(_tries, 2)], at)
		if _tries == 0 and streak % 3 == 0:
			Voice.praise()
	)
	if _index + 1 < _cards.size():
		after(1.15, _next_card)
	else:
		after(0.9, func() -> void:
			Fx.confetti(world, Vector3(0, 3, 0), 120, 9.0, 0.24)
			finish(1.3)
		)


## Yanlış yer: kart geri döner, anlatıcı nedenini söyler.
func _refuse(to_vault: bool) -> void:
	_tries += 1
	miss()
	var card := _item
	var from := card.position
	var bump := (VAULT if to_vault else BOARD) + Vector3(1.4 if to_vault else -1.4, 1.2, 1.8)
	hero.mood("wow", 1.2)
	hero.play_once(&"point", 1.1)
	if not to_vault:
		# Meraklı virüs sırrı görmek için panonun arkasından uzanır.
		_spy_goal = 1.0
		after(1.6, func() -> void: _spy_goal = 0.0)
	card.create_tween().tween_method(func(t: float) -> void:
		var out := sin(t * PI)
		card.position = from.lerp(CARD_SPOT, t).lerp(bump, out * 0.7)
		card.rotation.z = 0.16 * sin(t * 30.0) * (1.0 - t)
	, 0.0, 1.0, 0.75)
	last_line = "secret_private" if not to_vault else "secret_public"
	Voice.say(last_line)
	after(0.78, func() -> void:
		_phase = "choose"
		_spot = CARD_SPOT
	)


# ---------------------------------------------------------------------------
# Dokunma
# ---------------------------------------------------------------------------

func press(_id: int, at: Vector2) -> void:
	if _phase != "choose":
		return
	_from = at
	if _item.screen_area(cam, 40.0).has_point(at):
		_phase = "drag"
		_finger = at
		_hold = _item.position - cam.on_wall(at, CARD_SPOT.z)
		Sound.play_sfx("pick")
	else:
		var off := at.x - cam.to_screen(CARD_SPOT).x
		_side = int(signf(off)) if absf(off) > absf(cam.to_screen(CARD_SPOT + Vector3(1.6, 0, 0)).x - cam.to_screen(CARD_SPOT).x) else 0
		_side_at = _time


func drag(_id: int, at: Vector2) -> void:
	if _phase != "drag":
		return
	_finger = at
	_spot = cam.on_wall(at, CARD_SPOT.z) + _hold
	_spot.x = clampf(_spot.x, -5.4, 5.4)
	_spot.y = clampf(_spot.y, -0.1, 3.0)
	_open_goal = smoothstep(0.5, 2.4, -_spot.x)


func release(_id: int, at: Vector2) -> void:
	if _phase == "choose" and _side != 0:
		# Kartın yanına dokunmak da yollar; orada duran bir parmak (tableti tutan el) sayılmaz.
		if _time - _side_at < 0.5 and at.distance_to(_from) < 60.0:
			send(_side < 0)
		_side = 0
		return
	if _phase != "drag":
		return
	# Hızlı bir itiş de yeter.
	var x := _spot.x + _speed.x * 0.10
	if x < -REACH:
		send(true)
	elif x > REACH:
		send(false)
	else:
		_phase = "choose"
		_spot = CARD_SPOT
		_open_goal = 0.0
		if at.distance_to(_from) < 24.0:
			repeat_line()


func key_down(key: Key) -> void:
	if key in [KEY_LEFT, KEY_A]:
		send(true)
	elif key in [KEY_RIGHT, KEY_D]:
		send(false)


## El, resmi ve yazıyı kapatmasın diye kartın alt kenarından yola çıkar.
func hint_spot() -> Variant:
	if _phase != "choose":
		return null
	var t := smoothstep(0.1, 0.9, fmod(_time * 0.6, 1.0))
	var to := VAULT if _cards[_index].secret else BOARD
	return cam.to_screen((CARD_SPOT + Vector3(0, 0.15, 0)).lerp(to + Vector3(0, 2.0, 1.0), t))


# ---------------------------------------------------------------------------
# Hareket
# ---------------------------------------------------------------------------

func ambient(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, _open_goal, delta * 5.0)
	_door.rotation.y = 1.9 * smoothstep(0.0, 1.0, _open)
	_spin = maxf(0.0, _spin - delta)
	_wheel.rotation.z += delta * 9.0 * minf(1.0, _spin)
	_board_bump = maxf(0.0, _board_bump - delta * 2.4)
	_board.rotation.z = 0.05 * sin(_board_bump * 16.0) * _board_bump
	_robot_bump = maxf(0.0, _robot_bump - delta * 3.0)
	var way := _robot_goal - _robot.position
	_robot.position = _robot.position.move_toward(_robot_goal, delta * 11.0)
	_robot.rotation.x = clampf(way.z * 0.05, -0.12, 0.12)
	var squash := sin(_robot_bump * PI)
	_robot.scale = Vector3(1.0 + 0.16 * squash, 1.0 - 0.2 * squash, 1.0) * 1.25 * (1.0 + 0.012 * sin(_time * 7.0))
	_spy_out = move_toward(_spy_out, _spy_goal, delta * 4.0)
	_spy.position = BOARD + Vector3(-2.0 - 0.5 * _spy_out, 0.3 + 2.2 * _spy_out, -1.2 + 0.7 * _spy_out)
	_spy.visible = _spy_out > 0.02
	_spy.scale = Vector3.ONE * 1.3 * maxf(0.001, smoothstep(0.0, 0.4, _spy_out))
	if _item == null or not is_instance_valid(_item):
		return
	if _phase in ["choose", "drag"]:
		var before := _item.position
		var rest := _spot + (Vector3(0, 0.07 * sin(_time * 2.6), 0) if _phase == "choose" else Vector3.ZERO)
		_item.position = before.lerp(rest, 1.0 - exp(-delta * (24.0 if _phase == "drag" else 10.0)))
		var speed := (_item.position - before) / maxf(delta, 0.001)
		_speed = _speed.lerp(speed, 1.0 - exp(-delta * 14.0))
		_item.rotation = Vector3(-0.10 + clampf(_speed.y * 0.02, -0.3, 0.3), clampf(_speed.x * 0.03, -0.5, 0.5), clampf(-_speed.x * 0.016, -0.3, 0.3))
		_item.scale = _item.scale.lerp(Vector3.ONE * (1.06 if _phase == "drag" else 1.0), 1.0 - exp(-delta * 12.0))
