class_name TowerGame
extends Level
## Şifre Kulesi: vinç harf, sayı ve işaret bloklarını sallar; dokununca blok düşer. Arada doğum günü,
## ad ya da telefon gibi kolay tahmin edilen bir blok gelir: ona basılmaz, vinç alıp götürür. Karışık ve
## uzun şifre sağlam kule demektir. Sonunda virüsler saldırır ama güçlü şifre yıkılmaz.

const BLOCK := 1.32
const BASE_Y := 0.62
const COUNTS := [7, 8, 9, 10, 11]
const LETTERS := "AKMRTSBDZEYL"
const DIGITS := "2345679"
const SIGNS := "!?#+&%*"
const PAINTS := {"letter": [Color("#8f63ff"), Color("#ff6fa8")], "digit": [Color("#ffa52e"), Color("#ffcf3a")], "sign": [Color("#25c2ac"), Color("#5cd35f")]}
## Şifreye konmayacak, kolay tahmin edilen şeyler
const EASY := ["birthday", "child", "cat", "phone", "address"]
const EASY_PAINT := Color("#ffe3ea")
## Kolay bloğun gelme olasılığı ve dokunulmazsa vinçte kaldığı süre
const EASY_ODDS := [0.45, 0.48, 0.5, 0.52, 0.55]
const EASY_WAIT := [3.6, 3.3, 3.0, 2.7, 2.4]
const GRAVITY := 26.0
## Kameranın baktığı yükseklik; vinç üstteki yıldız yolunun altında kalır.
const LOOK_Y := 3.15

class Brick:
	var node: Node3D
	var letter := "A"
	## letter, digit, sign ya da easy (şifreye konmaz)
	var kind := "letter"
	var x := 0.0
	var squash := 0.0


## "swing", "drop", "land", "lost", "leave", "probe", "attack", "over"
var _phase := ""
var _bricks: Array[Brick] = []
var _next_brick: Brick
var _claw: Node3D
var _grip_l: Node3D
var _grip_r: Node3D
var _grip := 0.0
## Vincin ekrana inişi: 0 yukarıda, 1 yerinde
var _claw_in := 0.0
var _rope: MeshInstance3D
var _swing := 0.0
var _swing_speed := 1.7
var _fall := 0.0
var _count := 8
var _wobble := 0.0
var _lean := 0.0
var _height := 0.0
var _strip: HBoxContainer
var _strip_card: Control
var _viruses: Array[Dictionary] = []
var _shield: MeshInstance3D
var _shield_paint: ShaderMaterial
## Kalkanın görünürlüğü (0..1) ve son çarpmadan sonra daha ne kadar açık kalacağı.
var _shield_size := 0.0
var _shield_left := 0.0
var _prompt: Prompt
var _time := 0.0
var _misses := 0
## Kolay bloğun vinçte kaldığı süre, üst üste kaç kez geldiği ve torbası
var _hang := 0.0
var _easy_run := 0
var _easy_seen := 0
var _easy_bag: Array = []
## Vinç kolay bloğu götürürken (0..1)
var _away := 0.0


func setup() -> void:
	_count = COUNTS[skill - 1]
	goal = _count
	_swing_speed = 1.65 + 0.27 * skill


func build_world() -> void:
	Look.apply(world, "sunset", {"shadow_distance": 34.0, "sun_rot": Vector3(-40, -30, 0)})
	_build_sky_island()
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.3
	hero.position = Vector3(-2.7, 0, 2.6)
	hero.rotation.y = 0.35
	_claw = Decor.put(world, "claw", Vector3(0, 9, 0), 0, 1.36)
	_grip_l = _claw.find_child("Left", true, false) as Node3D
	_grip_r = _claw.find_child("Right", true, false) as Node3D
	var rope := CylinderMesh.new()
	rope.top_radius = 0.05
	rope.bottom_radius = 0.05
	rope.height = 14.0
	_rope = Shapes.instance(world, rope, Assets.tinted("satin", Color("#fff1c9")))
	# Hazırlıkta örnek bir kule durur.
	for i in 3:
		var brick := _make_brick(["K", "7", "!"][i], ["letter", "digit", "sign"][i])
		brick.x = [0.0, 0.10, -0.06][i]
		_bricks.append(brick)
	_height = _bricks.size() * BLOCK
	var globe := SphereMesh.new()
	globe.radius = 1.0
	globe.height = 2.0
	_shield_paint = Decor.shader("bubble", {"strength": 0.0})
	_shield = Shapes.instance(world, globe, _shield_paint)
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield.visible = false
	cam.place(Vector3(0.6, 3.0, 12.6), Vector3(0.6, 2.5, 0), 36)
	cam.sway = 0.08


func _build_sky_island() -> void:
	Decor.put(world, "island_l", Vector3(0, -0.02, -0.6), 20, 0.86)
	var stone := Shapes.instance(world, Shapes.slab(Shapes.circle(1.75), 0.42, 0.12), Assets.tinted("satin", Color("#8b6df0")), Vector3(0, 0.20, 0))
	stone.rotation.x = -PI * 0.5
	var top := Shapes.instance(world, Shapes.slab(Shapes.circle(1.42), 0.24, 0.08), Assets.tinted("satin", Color("#ffd65c")), Vector3(0, 0.50, 0))
	top.rotation.x = -PI * 0.5
	Decor.put(world, "tree_pink", Vector3(-4.1, 0, -2.2), 0, 0.95)
	Decor.put(world, "tree_a", Vector3(3.9, 0, -2.4), 60, 0.9)
	Decor.put(world, "bush_a", Vector3(3.5, 0, 0.8), 0, 1.0)
	Decor.put(world, "bush_b", Vector3(-3.6, 0, 0.4), 0, 0.9)
	Decor.put(world, "lamp_post", Vector3(2.5, 0, -1.8), 0, 1.0)
	for spot: Array in [["flower_a", -2.4, 1.9], ["flower_b", 2.3, 2.2], ["flower_c", 3.1, 1.6], ["mushroom", -3.0, 1.5], ["flower_b", -1.9, -2.4]]:
		Decor.put(world, spot[0], Vector3(spot[1], 0, spot[2]), 0, 1.2)
	# Uzakta küçük adalar ve şehir
	for item: Array in [[Vector3(-15, -2.5, -16), "tower_a", 1.2], [Vector3(14, -1.0, -18), "tower_b", 1.4], [Vector3(-20, 6.0, -26), "tower_c", 1.5], [Vector3(19, 9.0, -28), "tower_a", 1.3], [Vector3(-11, 13.0, -24), "tent_a", 1.4], [Vector3(12, 16.0, -26), "house", 1.2]]:
		var island := Node3D.new()
		world.add_child(island)
		island.position = item[0]
		Decor.put(island, "island_m", Vector3.ZERO, item[0].x * 9.0, 1.1)
		Decor.put(island, item[1], Vector3.ZERO, 0, item[2])
		Decor.bob(island, 0.35, 0.5, 1.0)
	for i in 4:
		var balloon := Decor.put(world, "hot_air_balloon", Vector3([-8.5, 9.0, -7.5, 8.0][i], [5.0, 8.5, 12.5, 16.0][i], -9.0 - i), 0, 1.3)
		Decor.bob(balloon, 0.5, 0.6 + 0.1 * i, 2.0)
	Decor.clouds(world, 9, Vector3(-26, -5, -24), Vector3(26, 2, -10), 2.0, 3.4, 0.3)
	Decor.clouds(world, 10, Vector3(-26, 6, -30), Vector3(26, 22, -16), 1.6, 3.0, 0.4)
	Fx.ambient(world, Vector3(0, 8, 0), Vector3(9, 9, 5), 34, 0.10, Color("#fff0b8"))


func _make_brick(letter: String, kind: String) -> Brick:
	var brick := Brick.new()
	brick.letter = letter
	brick.kind = kind
	brick.node = Blocks.create(letter, (PAINTS[kind] as Array).pick_random())
	world.add_child(brick.node)
	brick.node.scale = Vector3.ONE * BLOCK
	return brick


## Türler sırayla karışır: harf, sayı, işaret; aynı karakter üst üste gelmez.
func _pick_brick() -> Brick:
	# İlk iki blok hep iyidir; kolay blok en çok iki kez üst üste gelir. Üçüncü sırada mutlaka bir tane görülür.
	var hard := _bricks.size() < 2 or _easy_run >= 2
	if not hard and (_easy_seen == 0 or randf() < EASY_ODDS[skill - 1]):
		return _make_easy()
	_easy_run = 0
	var kinds := ["letter", "digit", "sign"]
	var kind: String = kinds[(_bricks.size() + (1 if randf() < 0.3 else 0)) % 3]
	var pool: String = {"letter": LETTERS, "digit": DIGITS, "sign": SIGNS}[kind]
	var used := password()
	var letter := pool[randi() % pool.length()]
	for i in 12:
		if not used.contains(letter):
			break
		letter = pool[randi() % pool.length()]
	return _make_brick(letter, kind)


func _make_easy() -> Brick:
	_easy_run += 1
	_easy_seen += 1
	if _easy_bag.is_empty():
		_easy_bag = Content.shuffled(EASY)
	var brick := Brick.new()
	brick.kind = "easy"
	brick.node = Blocks.pictured(_easy_bag.pop_back(), EASY_PAINT)
	world.add_child(brick.node)
	brick.node.scale = Vector3.ONE * BLOCK
	return brick


func later_paints() -> Array[Material]:
	return [Assets.tinted("satin", EASY_PAINT), Blocks.picture_paint(EASY[0])]


func password() -> String:
	var text := ""
	for brick in _bricks:
		text += brick.letter
	return text


func play_note() -> String:
	return "Şifre kulen: " + password()


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	# Örnek kule zıplayıp dağılır.
	for i in _bricks.size():
		var node := _bricks[i].node
		after(0.10 * (2 - i), func() -> void:
			Sound.play_sfx("pop", 1.0 + 0.15 * i, -4.0)
			Fx.puff(world, node.position, 8, 0.4)
			Toyland.shrink(node)
		)
	_bricks.clear()
	_height = 0.0
	cam.glide(Vector3(0, LOOK_Y + 0.8, 13.8), Vector3(0, LOOK_Y, 0), seconds + 0.3, 36)
	after(0.3, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(Vector3(-4.0, 0, 0.9), 1.0, 0.6, Vector3(0.5, 0, 1))
	)


func start_play() -> void:
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_build_strip()
	_hang_next()


func stop_play() -> void:
	_phase = "over"
	_prompt.say("")
	frame_hero(14.0, 0.10, 1.1, 5.6)


## Alttaki şifre şeridi: bırakılan karakterler sırayla dizilir.
func _build_strip() -> void:
	_strip = Toy.hbox(10)
	_strip.add_child(Toy.icon("lock", 84))
	for i in _count:
		var box := ToyPanel.create("white", {"radius": 20.0, "depth": 6.0, "border": 4.0, "shadow": 0.0})
		box.custom_minimum_size = Vector2(80, 92)
		box.modulate.a = 0.45
		_strip.add_child(box)
	_strip_card = Toy.card(_strip, "purple", Vector2(28, 10), {"radius": 44.0})
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_strip_card)
	play_ui.add_child(Safe.fit(area))
	_strip_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_strip_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	Toy.pop_in(_strip_card)


func _write_letter(brick: Brick) -> void:
	var box := _strip.get_child(_bricks.size()) as ToyPanel
	box.modulate.a = 1.0
	box.set_paint({"letter": "purple", "digit": "orange", "sign": "teal"}[brick.kind])
	var text := Toy.title(brick.letter, 62, Color.WHITE, Pal.INK, 0.2)
	box.add_child(text)
	Toy.full(text)
	Toy.bump(box, 1.35, 0.4)


func _hang_next() -> void:
	if not playing():
		return
	_next_brick = _pick_brick()
	_grip = 0.0
	_away = 0.0
	_phase = "swing"
	_hold()
	Toyland.grow(_next_brick.node, 0.0, BLOCK)
	Sound.play_sfx("pick", 0.9, -6.0)
	_hang = 0.0
	if _next_brick.kind != "easy":
		_prompt.say("" if not _bricks.is_empty() else "Dokun, bloğu bırak!", "blue", "tap")
	elif _easy_seen <= 2:
		_prompt.say("Kolay bilinir! Dokunma.", "red", "stop")
		if _easy_seen == 1:
			# İlk seferinde anlatıcının sözü bitene kadar beklenir.
			_hang = -tell("tower_easy")
	else:
		_prompt.say("")


## Kolay blok beklendi: vinç onu alıp götürür.
func _send_away() -> void:
	_phase = "leave"
	_away = 0.0
	_prompt.say("")
	var at := _next_brick.node.position
	streak += 1
	Sound.play_sfx("correct")
	Fx.stars(world, at, 12, 3.6, 0.24)
	hero.play_once(&"cheer", 0.9)
	if _easy_seen % 2 == 1:
		Voice.chirp("tower_pass")
	var node := _next_brick.node
	after(0.75, func() -> void:
		node.queue_free()
		_hang_next()
	)


## Kolay blok şifreye bırakıldı: kuleye değince çatlayıp dağılır, kule sallanır.
func _crack(brick: Brick) -> void:
	_phase = "lost"
	miss()
	_wobble = 1.0
	Voice.say("tower_crack")
	hero.mood("wow", 1.4)
	var at := brick.node.position
	Sound.play_sfx("pop", 0.7)
	Fx.puff(world, at, 20, 0.6, EASY_PAINT, 3.4)
	Toyland.shrink(brick.node, 0.16)
	after(1.2, _hang_next)


## Sıradaki blok kıskacın altında asılı durur.
func _hold() -> void:
	_next_brick.node.position = _claw.position + Vector3(0, -0.78, 0).rotated(Vector3.BACK, _claw.rotation.z)
	_next_brick.node.rotation.z = _claw.rotation.z


func _top() -> float:
	return BASE_Y + _bricks.size() * BLOCK


## Kulenin en üst bloğunun x'i (blok yoksa taban).
func _top_x() -> float:
	return _bricks[-1].x if not _bricks.is_empty() else 0.0


func press(_id: int, _at: Vector2) -> void:
	drop()


func key_down(key: Key) -> void:
	if key in [KEY_SPACE, KEY_ENTER, KEY_DOWN]:
		drop()


func drop() -> void:
	if _phase != "swing":
		return
	_phase = "drop"
	_fall = 0.0
	_prompt.say("")
	Sound.play_sfx("whoosh", 0.9, -7.0)


func _land() -> void:
	_phase = "land"
	var brick := _next_brick
	if brick.kind == "easy":
		_crack(brick)
		return
	var off := brick.node.position.x - _top_x()
	if absf(off) > BLOCK * (0.62 if not _bricks.is_empty() else 0.9):
		_topple(brick, signf(off))
		return
	var perfect := absf(off) < 0.24
	# Küçükler için mıknatıs: blok ortaya doğru biraz kayar.
	brick.x = _top_x() if perfect else _top_x() + off * 0.45
	brick.x = clampf(brick.x, -0.9, 0.9)
	brick.squash = 1.0
	_wobble = minf(1.0, _wobble + (0.25 if perfect else 0.6))
	_lean += 0.0 if perfect else signf(off) * 0.02
	var at := Vector3(brick.x, _top() + BLOCK * 0.5, 0)
	_bricks.append(brick)
	_write_letter(brick)
	_misses = 0
	Sound.play_sfx("land", 1.0 + 0.04 * _bricks.size())
	Sound.buzz(30)
	Fx.puff(world, at - Vector3(0, BLOCK * 0.5, -0.4), 8, 0.34, Color("#fff3da"), 2.0)
	hero.look(Vector2(0.6, 0.8))
	if perfect:
		Sound.play_sfx("sparkle")
		Fx.ring(world, at, 1.7, Color("#fff3a0"), 0.45)
		Fx.stars(world, at, 16, 4.0, 0.24)
		hero.play_once(&"cheer", 0.8)
	# Son bloktan sonra virüs saldırısı gelir; yol orada dolar.
	if _bricks.size() >= _count:
		points = minf(points + (1.0 if perfect else 0.85), goal - 1.01 - _loss())
		hud.road.set_value(points / goal)
		hud.fly_star(cam.to_screen(at), 1)
		_attack()
		return
	gain(1.0 if perfect else 0.85, at)
	if _bricks.size() == 3 and skill < 4:
		_probe()
	else:
		if streak % 5 == 4:
			Voice.praise()
		after(0.32, _hang_next)


## Kenara çarpan blok yuvarlanıp düşer; can ya da puan gitmez.
func _topple(brick: Brick, side: float) -> void:
	_phase = "lost"
	_misses += 1
	miss()
	if _misses % 2 == 1:
		Voice.oops()
	_wobble = 1.0
	var from := brick.node.position
	var tween := brick.node.create_tween()
	tween.tween_method(func(t: float) -> void:
		brick.node.position = from + Vector3(side * 3.4 * t, 1.6 * t - 9.0 * t * t, 1.2 * t)
		brick.node.rotation = Vector3(1.5 * t, 0, -side * 6.0 * t)
	, 0.0, 1.35, 0.95)
	tween.tween_callback(brick.node.queue_free)
	after(0.7, _hang_next)


## Üç blokluk kısa şifreyi bir virüs sallar: "daha uzun yapalım".
func _probe() -> void:
	_phase = "probe"
	tell("tower_weak")
	var out := cam.half_view(13.8).x + 1.6
	var virus := Decor.put(world, "virus_patrol", Vector3(out, _top(), 1.0), 0, 1.3)
	Sound.play_sfx("boing", 0.8)
	hero.mood("wow", 1.6)
	var hit := Vector3(_top_x() + 1.35, _top() - 0.6, 0.6)
	var tween := virus.create_tween()
	for seconds: float in [0.7, 0.16]:
		tween.tween_property(virus, "position", hit, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void:
			_wobble = 1.0
			Sound.play_sfx("wrong", 0.8, -4.0)
			cam.shake(0.12, 0.3)
		)
		tween.tween_property(virus, "position", hit + Vector3(0.7, 0.2, 0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.1)
	tween.tween_property(virus, "position", Vector3(out + 2.0, _top() + 4.0, -2.0), 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(virus.queue_free)
	after(maxf(1.9, Voice.seconds("tower_weak") * 0.8), _hang_next)


## Son sahne: virüsler kuleye çarpar, kalkan parlar, kule ayakta kalır.
func _attack() -> void:
	_phase = "attack"
	_prompt.say("Virüsler geliyor!", "red", "virus")
	tell("tower_attack")
	Sound.play_sfx("alarm", 1.0, -6.0)
	hero.mood("wow", 2.0)
	var middle := BASE_Y + _height * 0.5 + BLOCK * 0.5
	var far := maxf(15.0, _count * BLOCK * 1.9 + 5.0)
	Toy.pop_out(_strip_card, 0.3)
	cam.glide(Vector3(0, middle + 1.0, far), Vector3(0, middle, 0), 1.3, 36)
	for i in 5:
		var side := 1.0 if i % 2 == 0 else -1.0
		var y := BASE_Y + (0.5 + i * (_count - 1.0) / 4.0) * BLOCK
		var node := Decor.put(world, ["virus_chase", "virus_patrol", "virus_corner", "virus_ambush"][i % 4], Vector3(side * maxf(13.0, cam.half_view(far).x + 2.0), y, 1.0), 0, 1.5)
		var virus := {"node": node, "side": side, "y": y, "size": 1.0}
		_viruses.append(virus)
		after(1.35 + 0.34 * i, _charge.bind(virus))
	after(3.4, func() -> void:
		_prompt.say("Kule yıkılmadı!", "green", "shield")
		Voice.say("tower_strong" if mistakes <= 2 else "tower_ok")
		Sound.play_sfx("tada")
		hero.play(&"dance")
		Fx.confetti(world, Vector3(0, middle + 1.0, 1.0), 140, 10.0, 0.28)
		for i in 3:
			Fx.firework(world, Vector3([-4.0, 4.0, 0.0][i], middle + [1.0, 2.0, 4.0][i], -2.0), Pal.CONFETTI[i * 2])
		gain(goal - points - _loss(), Vector3(0, middle, 0), 3)
		finish(2.0)
	)


## Çok yanlış basılınca yıldız yolunun sonu biraz eksik kalır; ilk yanlış bedavadır.
func _loss() -> float:
	return goal * clampf(0.09 * (mistakes - 1), 0.0, 0.5)


func _charge(virus: Dictionary) -> void:
	var node: Node3D = virus.node
	var side: float = virus.side
	var y: float = virus.y
	Sound.play_sfx("whoosh", 0.8, -6.0)
	var tween := node.create_tween()
	tween.tween_property(node, "position", Vector3(side * 1.9, y, 0.7), 0.30).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		_shield_left = 0.45
		_wobble = 1.0
		Sound.play_sfx("zap")
		Sound.buzz(40)
		cam.shake(0.18, 0.25)
		Fx.ring(world, Vector3(side * 1.3, y, 0.9), 1.8, Color("#8fe9ff"), 0.4)
		Fx.stars(world, Vector3(side * 1.3, y, 0.9), 12, 4.6, 0.26, Color("#9af0ff"))
	)
	tween.tween_method(func(t: float) -> void:
		node.position = Vector3(side * (1.9 + 11.0 * t), y + 3.0 * t - 13.0 * t * t, 0.7 + 2.0 * t)
		node.rotation.z = -side * 9.0 * t
		virus.size = 1.0 - smoothstep(0.5, 1.0, t)
	, 0.0, 1.0, 0.8)
	tween.tween_callback(node.queue_free)


# ---------------------------------------------------------------------------
# Hareket
# ---------------------------------------------------------------------------

func tick(delta: float) -> void:
	_height = lerpf(_height, _bricks.size() * BLOCK, 1.0 - exp(-delta * 5.0))
	if _phase == "swing":
		_swing += delta * _swing_speed * (1.0 + 0.045 * _bricks.size())
		if _next_brick.kind == "easy":
			_hang += delta
			if _hang >= EASY_WAIT[skill - 1]:
				_send_away()
	if _phase == "leave":
		_away = minf(1.0, _away + delta * 1.5)
	if _phase == "drop":
		_fall += delta
		_grip = minf(1.0, _grip + delta * 8.0)
		var brick := _next_brick
		brick.node.position.y -= (GRAVITY * _fall) * delta
		brick.node.rotation.z = lerpf(brick.node.rotation.z, 0.0, 1.0 - exp(-delta * 12.0))
		if brick.node.position.y <= _top() + BLOCK * 0.5:
			brick.node.position.y = _top() + BLOCK * 0.5
			_land()
	if _phase != "attack":
		var look := Vector3(0, LOOK_Y + maxf(0.0, _height - BLOCK * 1.2), 0)
		cam.follow(look + Vector3(0, 0.8, 13.8), look, delta, 7.5)


func ambient(delta: float) -> void:
	_time += delta
	_wobble = maxf(0.0, _wobble - delta * 0.9)
	# Kule esnektir: yukarı çıktıkça salınım büyür.
	for i in _bricks.size():
		var brick := _bricks[i]
		brick.squash = maxf(0.0, brick.squash - delta * 3.2)
		var up := (i + 1.0) / 10.0
		var sway := (0.10 * sin(_time * 1.5) + 0.34 * _wobble * sin(_time * 11.0)) * up * up + 0.02 * _wobble * sin(_time * 11.0)
		var press_down := sin(brick.squash * PI) * 0.16
		brick.node.position = Vector3(brick.x + sway, BASE_Y + BLOCK * (i + 0.5) - press_down * 0.4, 0)
		brick.node.rotation.z = -sway * 0.10
		brick.node.scale = Vector3(BLOCK * (1.0 + press_down * 0.7), BLOCK * (1.0 - press_down), BLOCK * (1.0 + press_down * 0.7))
	# Vinç oyun başlayınca yukarıdan iner, son sahnede yukarı çekilir.
	_claw_in = move_toward(_claw_in, 1.0 if _phase in ["swing", "drop", "land", "lost", "leave", "probe"] else 0.0, delta * 2.4)
	_claw.visible = _claw_in > 0.0
	_rope.visible = _claw.visible
	if _claw.visible:
		var x := 2.75 * sin(_swing)
		var y := _top() + 3.35 + 7.0 * pow(1.0 - _claw_in, 2.0) + 6.0 * _away * _away
		_claw.position = _claw.position.lerp(Vector3(x, y, 0), 1.0 - exp(-delta * 26.0))
		_claw.rotation.z = 0.12 * cos(_swing)
		_rope.position = _claw.position + Vector3(0.0, 8.2, 0)
		_grip_l.rotation.z = 0.55 * _grip
		_grip_r.rotation.z = -0.55 * _grip
		if _phase != "drop":
			_grip = maxf(0.0, _grip - delta * 5.0)
		if _phase in ["swing", "leave"] and is_instance_valid(_next_brick.node):
			_hold()
	for virus in _viruses:
		if is_instance_valid(virus.node) and _phase == "attack":
			var node: Node3D = virus.node
			node.scale = Vector3.ONE * 1.5 * (1.0 + 0.06 * sin(_time * 9.0 + float(virus.y))) * maxf(0.001, float(virus.size))
	_shield_left -= delta
	_shield_size = move_toward(_shield_size, 1.0, delta * 9.0) if _shield_left > 0.0 else move_toward(_shield_size, 0.0, delta * 1.6)
	_shield.visible = _shield_size > 0.0
	if _shield.visible:
		var tall := _bricks.size() * BLOCK
		_shield_paint.set_shader_parameter("strength", smoothstep(0.0, 1.0, _shield_size))
		_shield.position = Vector3(0, BASE_Y + tall * 0.5, 0)
		_shield.scale = Vector3(2.3, tall * 0.62 + 0.8, 2.3) * (0.9 + 0.1 * _shield_size)


func hint_spot() -> Variant:
	if _phase != "swing" or _next_brick.kind == "easy":
		return null
	return cam.to_screen(Vector3(_top_x(), _top() + 1.0, 0))
