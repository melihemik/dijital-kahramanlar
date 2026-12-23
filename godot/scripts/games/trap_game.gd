class_name TrapGame
extends Level
## Tuzak Kapanı: dev klavyenin tuşlarından pencereler fırlar. Boynuzlu tuzak pencereleri
## (bedava, kazandın, tıkla!) dokunup kapat, dost pencerelere dokunma. Sonunda ekrandan dev
## reklam çıkar; hızlı hızlı dokununca konfetiye dönüşür.

const COLUMNS := 5
const ROWS := 3
const PITCH := Vector2(2.35, 2.15)
const KEY_TOP := 0.92
const LETTERS := ["Q", "W", "E", "R", "T", "A", "S", "D", "F", "G", "Z", "X", "C", "V", "B"]
const KEY_PAINTS := [Color("#8f7bff"), Color("#6ea8ff"), Color("#5cd6c4"), Color("#ffb45c"), Color("#ff8fb8")]
const TRAPS := [["gift", "BEDAVA!"], ["crown", "KAZANDIN!"], ["coin", "PARA!"], ["megaphone", "TIKLA!"], ["virus", "İNDİR!"], ["stranger", "SOHBET!"]]
const FRIENDS := [["love", "Merhaba!"], ["book", "Masal"], ["family", "Ailen"], ["drawing", "Resmin"], ["song", "Şarkın"], ["cat", "Kedin"], ["weather", "Güneşli"]]
const MONITOR := Vector3(0, 5.35, -5.6)
const BOSS_HITS := [9, 11, 13, 15, 17]
const HUNT_SECONDS := 60.0
## Tuşun üstünde duran pencerenin yarı eni ve yarı boyu.
const HALF := Vector2(1.45, 1.05)

class Key3D:
	var node: Node3D
	var home := Vector3.ZERO
	var press := 0.0
	var window: Window3D

class Window3D:
	var node: Node3D
	var key: Key3D
	var trap := true
	var disguised := false
	var age := 0.0
	var life := 3.0
	var gone := false
	var shake := 0.0
	## Yandaki pencereyi örtmemek için yana kayma: varacağı yer ve şimdiki yeri.
	var aside := 0.0
	var shift := 0.0


## "hunt", "boss_in", "boss", "over"
var _phase := ""
var _keys: Array[Key3D] = []
var _windows: Array[Window3D] = []
var _screen: ShaderMaterial
var _apps: Array[Sprite3D] = []
var _next := 0.4
var _hunt := 0.0
var _most := 2
var _life := 3.4
var _gap := 1.1
var _row := 0  # Arka arkaya gelen tuzaklar (+) ya da dostlar (-).
var _boss: Node3D
var _boss_hits := 0
var _boss_size := 3.0
var _boss_kick := 0.0
## Salınım, yerine oturunca yavaşça başlar.
var _boss_sway := 0.0
var _boss_points := 3.0
var _alarm := 0.0
var _time := 0.0
var _prompt: Prompt
var _last_words := ""


func setup() -> void:
	goal = 11.0 + 2.0 * skill + _boss_points
	_most = [2, 2, 3, 3, 4][skill - 1]
	_life = [3.8, 3.3, 2.9, 2.5, 2.2][skill - 1]
	_gap = [1.15, 1.0, 0.86, 0.76, 0.66][skill - 1]


func build_world() -> void:
	Look.apply(world, "stage", {"shadow_distance": 40.0, "sun_rot": Vector3(-54, -26, 0), "sun_energy": 1.05, "mid": "#2a2a86", "horizon": "#5b4fd0", "ground": "#2c2270", "fill": "#e9e6ff"})
	_build_desk()
	_build_keyboard()
	hero = Hero.mine()
	world.add_child(hero)
	hero.scale = Vector3.ONE * 1.75
	hero.position = Vector3(-4.6, 0, 7.0)
	hero.rotation.y = 0.38
	# Hazırlıkta biri tuzak, biri dost iki pencere tuşların üstünde sallanır.
	for i in 2:
		var window := _make_window(i == 0, false, TRAPS[0] if i == 0 else FRIENDS[0])
		window.node.position = [Vector3(-0.8, 2.3, 2.5), Vector3(7.6, 2.3, 1.8)][i]
		window.node.scale = Vector3.ONE * 1.3
		window.node.rotation.y = [-0.1, -0.35][i]
		window.life = 9999.0
		_windows.append(window)
	cam.place(Vector3(0.4, 4.6, 17.0), Vector3(0.4, 3.0, 2.0), 36)
	cam.sway = 0.08


func _build_desk() -> void:
	Decor.plane(world, Vector2(90, 60), Vector3(0, -0.02, 6), Decor.shader("stage_floor", {
		"color_a": Color("#4a3aa6"), "color_b": Color("#42339a"), "gap": Color("#332579"), "plank": Vector2(3.2, 16.0), "gloss": 0.5,
	}))
	var wall := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(110, 50)
	wall.mesh = sheet
	wall.material_override = Decor.shader("wallpaper", {
		"base": Color("#3a2f96"), "stripe": Color("#35298c"), "mark": Color("#8d7dff"), "dado": -40.0, "stripe_width": 2.9,
	})
	wall.position = Vector3(0, 12, -13.0)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wall)
	# Dev ekran
	var frame := Vector2(16.4, 9.4)
	Shapes.instance(world, Shapes.slab(Shapes.rounded(frame.x, frame.y, 0.9), 0.9, 0.18), Assets.tinted("satin", Color("#f4f1ff")), MONITOR)
	Shapes.instance(world, Shapes.slab(Shapes.rounded(frame.x - 0.9, frame.y - 0.9, 0.55), 0.2, 0.05), Assets.tinted("gloss", Color("#2a1f66")), MONITOR + Vector3(0, 0, 0.42))
	_screen = Decor.shader("desktop", {"size": Vector2(14.9, 7.9)})
	var glass := QuadMesh.new()
	glass.size = Vector2(14.9, 7.9)
	var picture := Shapes.instance(world, glass, _screen, MONITOR + Vector3(0, 0, 0.55))
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Shapes.instance(world, Shapes.slab(Shapes.rounded(3.4, 1.8, 0.3), 0.7, 0.1), Assets.tinted("satin", Color("#d9d2ff")), MONITOR + Vector3(0, -5.0, -0.6))
	var foot := Shapes.instance(world, Shapes.slab(Shapes.circle(2.6), 0.24, 0.08), Assets.tinted("satin", Color("#f4f1ff")), Vector3(0, 0.1, -6.2))
	foot.rotation.x = -PI * 0.5
	# Ekranın altındaki uygulama rafı
	var shelf := ["g_maze", "love", "camera", "song", "book", "g_puzzle", "weather"]
	for i in shelf.size():
		var app := Stickers.sprite(shelf[i], 0.95)
		world.add_child(app)
		_apps.append(app)
		app.position = MONITOR + Vector3((i - 3.0) * 1.35, -3.15, 0.62)
	# Masadakiler
	Decor.put(world, "desk_lamp", Vector3(11.2, 0, -5.2), -36, 3.6)
	Decor.put(world, "mug", Vector3(9.6, 0, 1.6), -20, 1.7)
	Decor.put(world, "plant_pot", Vector3(-11.6, 0, -4.8), 0, 3.0)
	Decor.put(world, "book_stack", Vector3(-11.4, 0, 0.2), 20, 2.6)
	Decor.put(world, "toy_rocket", Vector3(13.6, 0, -1.8), 0, 2.4)
	# Renkli ışık zinciri
	for i in 15:
		var x := -14.0 + 2.0 * i
		var bulb := Decor.ball(world, Vector3(x, 12.2 - 0.9 * sin(PI * (0.5 + 0.5 * cos(i * PI * 0.5))), -12.4), 0.28, Assets.glowing("gloss", Pal.CONFETTI[i % Pal.CONFETTI.size()], 0.9))
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Fx.ambient(world, Vector3(0, 5, 2), Vector3(12, 5, 6), 30, 0.10, Color("#bfb2ff"))


func _build_keyboard() -> void:
	var base := Shapes.instance(world, Shapes.slab(Shapes.rounded(PITCH.x * COLUMNS + 0.9, PITCH.y * ROWS + 0.9, 0.9), 0.5, 0.14), Assets.tinted("satin", Color("#efeaff")), Vector3(0, 0.24, 1.4))
	base.rotation.x = -PI * 0.5
	var cap := Shapes.slab(Shapes.rounded(2.02, 1.84, 0.42), 0.62, 0.14)
	for i in COLUMNS * ROWS:
		var key := Key3D.new()
		var column := i % COLUMNS
		var row := int(float(i) / COLUMNS)
		key.home = Vector3((column - (COLUMNS - 1) * 0.5) * PITCH.x, 0.66, 1.4 + (row - 1) * PITCH.y)
		key.node = Node3D.new()
		world.add_child(key.node)
		key.node.position = key.home
		var paint: Color = KEY_PAINTS[(column + row * 2) % KEY_PAINTS.size()]
		var body := Shapes.instance(key.node, cap, Assets.tinted("satin", paint))
		body.rotation.x = -PI * 0.5
		var letter := TextBoard.written(LETTERS[i], 0.72, Color(1, 1, 1, 0.92))
		key.node.add_child(letter)
		letter.position = Vector3(0, 0.33, 0.05)
		letter.rotation.x = -PI * 0.5
		_keys.append(key)


# ---------------------------------------------------------------------------
# Pencereler
# ---------------------------------------------------------------------------

## disguised: boynuzsuz, dost görünümlü tuzak (yazısından tanınır).
func _make_window(trap: bool, disguised: bool, content: Array) -> Window3D:
	var window := Window3D.new()
	window.trap = trap
	window.disguised = disguised
	window.node = Node3D.new()
	world.add_child(window.node)
	var model := Assets.model("popup_bad" if trap and not disguised else "popup")
	window.node.add_child(model)
	var face := model.find_child("Face", true, false) as Node3D
	if face != null:
		face.visible = false
	var icon := Stickers.sprite(content[0], 0.72)
	window.node.add_child(icon)
	icon.position = Vector3(0, 0.05, 0.16)
	var fitted := TextBoard.fit(content[1], 1.62, 0.36, 0.34)
	var words := TextBoard.written(fitted.text, fitted.letter, Color("#d3123c") if trap else Color("#2b3fae"))
	window.node.add_child(words)
	words.position = Vector3(0, -0.50, 0.16)
	return window


## Yeni pencerenin çıkacağı tuş. Pencereler tuştan geniş olduğu için dolu bir sütun hiç seçilmez,
## yanındaki sütunlar da ancak başka yer kalmayınca seçilir (yoksa pencereler birbirini örter).
func _free_key() -> Key3D:
	var open: Array[Key3D] = []
	var least := 9
	for i in _keys.size():
		var crowd := 0
		for j in _keys.size():
			if _keys[j].window == null:
				continue
			match absi(i % COLUMNS - j % COLUMNS):
				0:
					crowd = 99
				1:
					crowd += 2 if absi(i - j) == 1 else 1
		if crowd < least:
			least = crowd
			open.clear()
		if crowd == least:
			open.append(_keys[i])
	return open.pick_random() if not open.is_empty() else null


func _spawn() -> void:
	var key := _free_key()
	if key == null:
		return
	# Çocuk ayırt etmeyi ikisini de gördükçe öğrenir: hep tuzak ya da hep dost gelmez.
	var trap := (randf() < 0.70 or _row <= -2) and _row < 4
	_row = maxi(_row, 0) + 1 if trap else mini(_row, 0) - 1
	var list: Array = TRAPS if trap else FRIENDS
	var content: Array = list.pick_random()
	while content[1] == _last_words:
		content = list.pick_random()
	_last_words = content[1]
	var window := _make_window(trap, trap and skill >= 3 and randf() < 0.22 * (skill - 2), content)
	window.key = key
	window.life = _life * randf_range(0.9, 1.15)
	window.node.position = key.home + Vector3(0, KEY_TOP * 0.5, 0)
	window.node.scale = Vector3.ONE * 0.001
	key.window = window
	key.press = 1.0
	_windows.append(window)
	_make_room()
	Sound.play_sfx("boing" if trap else "pop", randf_range(0.95, 1.2), -7.0)


## Ekranda üst üste binecek pencereler birbirini yana iter. Yalnızca yeni pencere çıkarken hesaplanır;
## çocuk dokunmak üzereyken pencereler yer değiştirmesin.
func _make_room() -> void:
	var up := _windows.filter(func(window: Window3D) -> bool: return not window.gone)
	for turn in 6:
		for i in up.size():
			for j in range(i + 1, up.size()):
				var seats: Array[Vector2] = []
				var units: Array[float] = []
				for window: Window3D in [up[i], up[j]]:
					var place := window.key.home + Vector3(window.aside, KEY_TOP * 0.4 + 1.46, 0.1)
					seats.append(cam.to_screen(place))
					units.append(cam.to_screen(place + Vector3.RIGHT).x - seats[-1].x)
				var apart := seats[1] - seats[0]
				var over := HALF.x * (units[0] + units[1]) - absf(apart.x)
				if over > 0.0 and absf(apart.y) < HALF.y * (units[0] + units[1]):
					var way := signf(up[j].key.home.x - up[i].key.home.x)
					up[i].aside -= way * over * 0.5 / units[0]
					up[j].aside += way * over * 0.5 / units[1]


## Pencereye dokunuldu: tuzaksa patlar, dostsa üzülür.
func touch(window: Window3D) -> void:
	if window.gone:
		return
	var at := window.node.position
	if window.trap:
		window.gone = true
		_free(window)
		Sound.play_pop()
		Sound.buzz(25)
		Fx.puff(world, at + Vector3(0, 0, 0.3), 10, 0.45, Color("#ff7f9a"), 2.8)
		Fx.stars(world, at + Vector3(0, 0, 0.5), 10, 4.2, 0.26)
		var tween := window.node.create_tween()
		tween.tween_property(window.node, "scale", Vector3(1.5, 0.05, 1.0) * 1.1, 0.10)
		tween.tween_property(window.node, "scale", Vector3.ONE * 0.001, 0.08)
		tween.tween_callback(window.node.queue_free)
		gain(1.0, at)
		if streak > 0 and streak % 6 == 0:
			Voice.praise()
			hero.play_once(&"cheer", 1.0)
	else:
		window.shake = 1.0
		window.age = maxf(window.age, window.life - 0.9)
		miss()
		Voice.say("trap_friend")
		hero.mood("sad", 1.0)


func _free(window: Window3D) -> void:
	if window.key != null and window.key.window == window:
		window.key.window = null


func _window_at(at: Vector2) -> Window3D:
	var best: Window3D = null
	var front := -INF
	for window in _windows:
		if window.gone or window.node.scale.x < 0.4:
			continue
		var spot := cam.to_screen(window.node.position)
		var side := cam.to_screen(window.node.position + Vector3(1.4, 1.2, 0)) - spot
		if absf(at.x - spot.x) < absf(side.x) + 26.0 and absf(at.y - spot.y) < absf(side.y) + 26.0 and window.node.position.z > front:
			best = window
			front = window.node.position.z
	return best


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func go_to_play_view(seconds: float) -> void:
	for window in _windows:
		window.gone = true
		Toyland.shrink(window.node)
	cam.glide(Vector3(0, 10.2, 16.4), Vector3(0, 2.5, -0.9), seconds + 0.3, 35)
	after(0.25, func() -> void:
		Sound.play_sfx("hop")
		hero.hop_to(Vector3(-7.35, 0, 2.6), 1.6, 0.7, Vector3(0.6, 0, 1))
	)


func start_play() -> void:
	_windows.clear()
	_prompt = Prompt.new()
	play_ui.add_child(_prompt)
	_prompt.say("Tuzakları kapat!", "red", "stop")
	after(2.4, func() -> void: _prompt.say(""))
	_phase = "hunt"


func stop_play() -> void:
	_phase = "over"
	_prompt.say("")
	for window in _windows:
		if not window.gone:
			Toyland.shrink(window.node)
	_windows.clear()
	for app in _apps:
		Toyland.shrink(app, 0.2, true)
	frame_hero(20.0, 0.16, 1.1, 5.4)


func _summon_boss() -> void:
	_phase = "boss_in"
	for window in _windows:
		if not window.gone:
			window.gone = true
			_free(window)
			Toyland.shrink(window.node)
	Sound.play_sfx("alarm")
	Sound.play_sfx("drumroll", 1.0, -4.0)
	Sound.buzz(120)
	tell("trap_boss")
	_prompt.say("Hızlı hızlı dokun!", "red", "tap")
	_boss = Assets.model("popup_bad")
	world.add_child(_boss)
	_boss.position = MONITOR + Vector3(0, 0, 0.7)
	_boss.scale = Vector3.ONE * 0.01
	hero.mood("wow", 2.0)
	cam.glide(Vector3(0, 8.6, 17.4), Vector3(0, 3.7, -1.6), 1.1, 36)
	var tween := _boss.create_tween()
	tween.tween_property(_boss, "scale", Vector3.ONE * 2.2, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_boss, "position", Vector3(0, 4.3, 0.4), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_boss, "scale", Vector3.ONE * _boss_size, 0.5)
	tween.tween_callback(func() -> void:
		cam.shake(0.22, 0.45)
		Sound.play_sfx("land", 0.7)
		_phase = "boss"
	)


func _hit_boss(at: Vector2) -> void:
	_boss_hits += 1
	_boss_kick = 1.0
	var spot := cam.on_wall(at, _boss.position.z + 0.8)
	Sound.play_sfx("pop", 0.8 + 0.05 * _boss_hits, -1.0)
	Sound.buzz(20)
	Fx.stars(world, spot, 7, 4.6, 0.30)
	Fx.ring(world, spot, 1.1, Color.WHITE, 0.3)
	cam.shake(0.10, 0.15)
	if _boss_hits >= int(BOSS_HITS[skill - 1]):
		_burst()


func _burst() -> void:
	_phase = "over"
	var at := _boss.position
	Sound.play_sfx("burst")
	Sound.play_sfx("firework")
	Sound.buzz(160)
	Voice.say("trap_done")
	_prompt.say("")
	cam.shake(0.3, 0.5)
	var tween := _boss.create_tween()
	tween.tween_property(_boss, "scale", Vector3(4.4, 3.4, 3.4), 0.16)
	tween.tween_property(_boss, "scale", Vector3.ONE * 0.001, 0.12)
	tween.tween_callback(_boss.queue_free)
	after(0.18, func() -> void:
		Fx.confetti(world, at, 150, 11.0, 0.34)
		Fx.puff(world, at, 26, 1.0, Color("#ff8fa8"), 5.0)
		for color: Color in [Color("#ffd93b"), Color("#7fe9ff"), Color("#ff8fd0")]:
			Fx.firework(world, at + Vector3(randf_range(-5, 5), randf_range(1, 4), -1.0), color)
	)
	hero.play_once(&"cheer", 2.0)
	hero.mood("happy", 3.0)
	gain(_boss_points, at, 3)
	finish(1.9)


func press(_id: int, at: Vector2) -> void:
	if _phase == "boss":
		var middle := cam.to_screen(_boss.position)
		if absf(at.x - middle.x) < 520.0 and absf(at.y - middle.y) < 420.0:
			_hit_boss(at)
		return
	if _phase != "hunt":
		return
	var window := _window_at(at)
	if window != null:
		touch(window)
		return
	# Boş tuşa dokununca tuş basılır (oyuncak hissi).
	for key in _keys:
		if cam.to_screen(key.home).distance_to(at) < 85.0:
			key.press = 0.7
			Sound.play_sfx("tick", randf_range(0.9, 1.2), -8.0)


func hint_spot() -> Variant:
	if _phase == "boss":
		return cam.to_screen(_boss.position)
	for window in _windows:
		if window.trap and not window.gone:
			return cam.to_screen(window.node.position)
	return null


# ---------------------------------------------------------------------------
# Hareket
# ---------------------------------------------------------------------------

func tick(delta: float) -> void:
	if _phase != "hunt":
		return
	_hunt += delta
	_next -= delta
	var up := 0
	for window in _windows:
		if not window.gone:
			up += 1
	if _next <= 0.0 and up < _most:
		_next = _gap * randf_range(0.8, 1.2)
		_spawn()
	if points >= goal - _boss_points - 0.001 or _hunt > HUNT_SECONDS:
		_boss_points = goal - points if points >= goal - _boss_points - 0.001 else _boss_points
		_summon_boss()


func ambient(delta: float) -> void:
	_time += delta
	_alarm = move_toward(_alarm, 1.0 if _phase in ["boss_in", "boss"] else 0.0, delta * 2.2)
	_screen.set_shader_parameter("alarm", _alarm)
	for key in _keys:
		key.press = maxf(0.0, key.press - delta * 3.4)
		key.node.position = key.home - Vector3(0, 0.26 * sin(key.press * PI), 0)
	for window in _windows:
		if window.gone:
			continue
		_move_window(window, delta)
	_windows = _windows.filter(func(window: Window3D) -> bool: return not window.gone)
	if is_instance_valid(_boss) and _phase == "boss":
		_boss_kick = maxf(0.0, _boss_kick - delta * 5.0)
		var left := 1.0 - float(_boss_hits) / float(BOSS_HITS[skill - 1])
		var size := lerpf(2.1, _boss_size, left)
		_boss_sway = move_toward(_boss_sway, 1.0, delta * 1.6)
		_boss.scale = Vector3(1.0 + 0.10 * _boss_kick, 1.0 - 0.14 * _boss_kick, 1.0) * size
		_boss.position = Vector3(0, 4.3, 0.4 - 0.5 * _boss_kick) + Vector3(0.5 * sin(_time * 2.1), 0.24 * sin(_time * 3.2), 0) * _boss_sway
		_boss.rotation = Vector3(-0.12, 0.10 * sin(_time * 2.1), 0.05 * sin(_time * 5.0)) * _boss_sway + Vector3(0, 0, 0.14 * _boss_kick * sin(_time * 60.0))


func _move_window(window: Window3D, delta: float) -> void:
	window.age += delta
	window.shake = maxf(0.0, window.shake - delta * 2.0)
	var node := window.node
	var sly := 0.05 * sin(_time * 9.0 + node.position.x) if window.trap else 0.0
	node.rotation.z = sly + 0.12 * sin(_time * 46.0) * window.shake
	if window.key == null:
		node.position.y += 0.12 * cos(_time * 2.0 + node.position.x) * delta
		return
	# Tuştan fırlar, bekler, süresi dolunca geri iner.
	var rise := clampf(window.age / 0.34, 0.0, 1.0)
	var spring := 1.0 + 2.2 * pow(rise - 1.0, 3.0) + 1.2 * pow(rise - 1.0, 2.0)
	var leave := smoothstep(window.life, window.life + 0.24, window.age)
	var out := spring * (1.0 - leave)
	node.scale = Vector3.ONE * maxf(0.001, 1.42 * out)
	window.shift = lerpf(window.shift, window.aside, 1.0 - exp(-9.0 * delta))
	node.position = window.key.home + Vector3(window.shift * out, KEY_TOP * 0.4 + 1.46 * out + 0.05 * sin(_time * 3.0 + window.key.home.x), 0.1)
	node.rotation.x = -0.26
	if window.age > window.life + 0.26:
		window.gone = true
		_free(window)
		if not window.trap and window.shake <= 0.0 and window.age < window.life + 1.0:
			Fx.stars(world, node.position, 5, 2.0, 0.2, Color("#ff9ac6"))
		node.queue_free()
