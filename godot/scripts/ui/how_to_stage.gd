class_name HowToStage
extends Control
## Öğreticinin küçük sahnesi: bir el, oyunda ne yapılacağını resimlerle gösterir ve başa döner.
## Bütün konumlar yalnızca geçen süreden hesaplanır; döngü başında ve sonunda her şey küçülerek gelir gider.

const SIDE := Vector2(1080, 400)
const HAND := 160.0
## El resminde parmak ucunun yeri
const TIP := Vector2(0.44, 0.05)
const PADS := [Color("#ff5f8f"), Color("#ffc72e"), Color("#39d36a"), Color("#3f9dff")]

var kind := ""
var _pictures: Array = []
var _period := 3.6
var _time := 0.0
var _parts := {}
var _hand: TextureRect
var _stick: Joystick
## Elin altında, resimlerin arkasında çizilen şekiller
var _marks: Array[Callable] = []


static func create(step: Array) -> HowToStage:
	var stage := HowToStage.new()
	stage.kind = String(step[0])
	stage._pictures = step[1]
	stage.custom_minimum_size = SIDE
	stage.size = SIDE
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return stage


func _ready() -> void:
	match kind:
		"press":
			_period = 3.4
			_add("a", _pictures[0], 170)
			_add("ok", "star", 110)
		"tap":
			_period = 3.0
			_add("a", _pictures[0], 210)
			_add("boom", "star", 90)
			_add("boom2", "star", 70)
			_add("boom3", "star", 80)
		"skip":
			_period = 4.2
			_add("a", _pictures[0], 200)
			_add("no", "no", 110)
			(_parts.no as Control).z_index = 2
			_add("ok", "heart", 90)
		"stick":
			_period = 5.2
			_stick = Joystick.create(true)
			add_child(_stick)
			_stick.position = Vector2(60, 25)
			_add("b", _pictures[1], 130)
			_add("c", _pictures[2], 140)
			_add("a", _pictures[0], 160)
		"chase":
			_period = 4.0
			_stick = Joystick.create(true)
			add_child(_stick)
			_stick.position = Vector2(60, 25)
			_add("b", _pictures[1], 150)
			_add("a", _pictures[0], 160)
		"choose":
			_period = 4.4
			if _pictures.size() > 2:
				_add("ask", _pictures[2], 190)
			_add("a", _pictures[0], 200)
			_add("b", _pictures[1], 200)
			_add("ok", "star", 110)
		"drag":
			_period = 4.0
			_add("b", _pictures[1], 270)
			_add("a", _pictures[0], 170)
			_add("ok", "star", 110)
		"rub":
			_period = 4.4
			_add("b", _pictures[1], 330)
			_add("a", _pictures[0], 170)
			_add("ok", "heart", 120)
		"cards":
			_period = 4.6
			for i in 4:
				_add("c%d" % i, _pictures[[0, 0, 1, 1][i]], 130)
				_add("back%d" % i, "shield", 104)
			_add("ok", "star", 110)
		"cups":
			_period = 4.6
			_add("key", "keyring", 130)
			for i in 3:
				_add("c%d" % i, "g_cup", 220)
			_add("eye", "eye", 120)
		"stack":
			_period = 3.8
		"look":
			for i in 3:
				_add("c%d" % i, _pictures[i], 170)
			_add("eye", "magnifier", 170)
		"answer":
			_period = 3.8
			_add("who", _pictures[0], 210)
			_add("no", "stop", 140)
			_add("yes", "door", 150)
			_add("ok", "star", 110)
		"pads":
			_period = 4.4
			_add("eye", "eye", 130)
		"spot":
			_period = 4.2
			_add("t1", "tree", 200)
			_add("t2", "tree", 200)
			_add("s1", "cat", 110)
			_add("s2", "cat", 110)
			_add("odd", "star", 90)
	_hand = Toy.icon("hand", HAND)
	_hand.size = Vector2(HAND, HAND)
	_hand.pivot_offset = _hand.size * TIP
	_hand.z_index = 1
	add_child(_hand)
	_process(0.0)


func _add(key: String, picture: Variant, side: float) -> void:
	var file := ("avatar_a" if Progress.hero == "hero_a" else "avatar_b") if String(picture) == "hero" else String(picture)
	var icon := Toy.icon(file, side)
	icon.size = Vector2(side, side)
	icon.pivot_offset = icon.size * 0.5
	add_child(icon)
	_parts[key] = icon


func _put(key: String, at: Vector2, grow: float = 1.0, turn: float = 0.0) -> void:
	var icon: TextureRect = _parts[key]
	icon.position = at - icon.size * 0.5
	icon.scale = Vector2.ONE * maxf(0.001, grow)
	icon.rotation = turn


## El; down: 1 iken ekrana basar.
func _point(at: Vector2, down: float, grow: float = 1.0) -> void:
	_hand.position = at - _hand.pivot_offset + Vector2(26, 46) * (1.0 - down)
	_hand.scale = Vector2.ONE * maxf(0.001, grow) * lerpf(1.0, 0.9, down)
	_hand.rotation = lerpf(-0.10, -0.2, down)


## a ile b arasında yumuşakça 0'dan 1'e çıkar.
func _to(a: float, b: float) -> float:
	return smoothstep(a, b, _time)


## start'ta zıplayarak gelir, end'de küçülerek gider.
func _life(start: float, end: float) -> float:
	var t := clampf((_time - start) / 0.35, 0.0, 1.0)
	return (1.0 + 2.2 * pow(t - 1.0, 3.0) + 1.2 * pow(t - 1.0, 2.0)) * (1.0 - _to(end - 0.3, end))


## at anında bir kez basıp kalkar.
func _tap(at: float) -> float:
	return _to(at - 0.22, at) * (1.0 - _to(at + 0.16, at + 0.4))


func _bump(at: float, amount: float = 0.2) -> float:
	var t := clampf((_time - at) / 0.4, 0.0, 1.0)
	return amount * sin(t * PI)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, _period)
	_marks.clear()
	call("_play_" + kind)
	queue_redraw()


func _draw() -> void:
	for mark in _marks:
		mark.call()


func _tile(at: Vector2, side: Vector2, color: Color, grow: float = 1.0) -> void:
	if grow < 0.02:
		return
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = Color.WHITE
	box.set_border_width_all(7)
	box.set_corner_radius_all(28)
	box.shadow_color = Color(0.1, 0.05, 0.25, 0.22)
	box.shadow_size = 7
	box.shadow_offset = Vector2(0, 6)
	_marks.append(func() -> void: draw_style_box(box, Rect2(at - side * grow * 0.5, side * grow)))


# ---------------------------------------------------------------------------
# Canlandırmalar
# ---------------------------------------------------------------------------

func _play_tap() -> void:
	var at := Vector2(540, 175 - 14.0 * sin(_time * 3.0))
	var gone := _to(1.75, 1.95)
	_put("a", at, _life(0.0, 9.0) * (1.0 + _bump(1.5, 0.25)) * (1.0 - gone), 0.05 * sin(_time * 4.0))
	for i in 3:
		var burst := _to(1.75, 2.35)
		var way := Vector2.from_angle(-PI * 0.5 + (i - 1) * 1.3)
		_put(["boom", "boom2", "boom3"][i], at + way * 170.0 * burst, sin(_to(1.75, 2.9) * PI), burst * 2.0)
	_point(Vector2(800, 380).lerp(at + Vector2(10, 20), _to(0.5, 1.3)), _tap(1.65), _life(0.3, 2.9))


## Dokunulan şey yerinde kalır (hoparlör, resim).
func _play_press() -> void:
	var at := Vector2(540, 190)
	var grow := _life(0.0, _period) * (1.0 + _bump(1.6))
	_tile(at, Vector2(250, 250), Color("#2f7dff"), grow)
	_put("a", at, grow)
	_put("ok", at + Vector2(130, -110), _life(1.8, _period))
	_point(Vector2(800, 380).lerp(at + Vector2(10, 30), _to(0.5, 1.3)), _tap(1.65), _life(0.3, _period))


func _play_skip() -> void:
	var rise := _time / _period
	var at := Vector2(420 + 26.0 * sin(_time * 2.4), 390.0 - 380.0 * rise)
	_put("a", at, _life(0.0, _period), 0.08 * sin(_time * 3.0))
	_put("ok", at + Vector2(120, -70), _life(2.4, _period) * (1.0 + 0.1 * sin(_time * 9.0)))
	# El yaklaşmaz, üstünde çarpı durur.
	var hand := Vector2(790, 120)
	_point(hand, 0.0, _life(0.3, _period - 0.1))
	_put("no", hand + Vector2(10, 92), _life(0.8, _period - 0.1) * (1.0 + 0.06 * sin(_time * 8.0)))


## Kol itilir, yandaki oyuncu o yana gidip iki şeyi toplar.
func _play_stick() -> void:
	var right := _to(0.8, 1.05) * (1.0 - _to(2.3, 2.5))
	var up := _to(2.4, 2.6) * (1.0 - _to(3.7, 3.95))
	_push_stick(Vector2(right, -up))
	var start := Vector2(540, 300)
	var at := start + Vector2(340.0 * _to(0.95, 2.35), -200.0 * _to(2.55, 3.75))
	_put("b", start + Vector2(190, 0), _life(0.1, 9.0) * (1.0 - _to(1.5, 1.7)))
	_put("c", start + Vector2(340, -190), _life(0.2, 9.0) * (1.0 - _to(3.45, 3.65)))
	_put("a", at, _life(0.0, _period) * (1.0 + _bump(1.6) + _bump(3.55)), 0.06 * sin(_time * 10.0) * maxf(right, up))


## Virüs gelir, kol öbür yana itilir ve oyuncu kaçar.
func _play_chase() -> void:
	var left := _to(1.0, 1.25) * (1.0 - _to(3.2, 3.4))
	_push_stick(Vector2(-left, 0))
	_put("b", Vector2(1010 - 150.0 * _to(0.4, 1.3) - 130.0 * _to(1.4, 3.2), 210), _life(0.1, _period), 0.12 * sin(_time * 9.0))
	_put("a", Vector2(740 - 190.0 * _to(1.15, 3.0), 210), _life(0.0, _period), 0.08 * sin(_time * 12.0) * left)


func _push_stick(way: Vector2) -> void:
	_stick.push(way)
	var center := _stick.position + _stick.size * 0.5
	_point(center + way * Joystick.REACH, 1.0)


func _play_choose() -> void:
	var three := _pictures.size() > 2
	var good := Vector2(640, 200) if three else Vector2(360, 200)
	var bad := Vector2(900, 200) if three else Vector2(720, 200)
	if three:
		_put("ask", Vector2(230, 195), _life(0.0, _period) * (1.0 + 0.06 * sin(_time * 7.0) * (1.0 - _to(1.2, 1.4))))
	_tile(good, Vector2(236, 256), Color("#fff7e6").lerp(Color("#a6f0a0"), _to(2.3, 2.5)), _life(0.3, _period) * (1.0 + _bump(2.3, 0.12)))
	_tile(bad, Vector2(236, 256), Color("#fff7e6"), _life(0.45, _period) * (1.0 - 0.15 * _to(2.3, 2.6)))
	_put("a", good, _life(0.3, _period) * (1.0 + _bump(2.3, 0.2)))
	_put("b", bad, _life(0.45, _period) * (1.0 - 0.15 * _to(2.3, 2.6)))
	_put("ok", good + Vector2(100, -110), _life(2.4, _period))
	_point(Vector2(560, 420).lerp(good + Vector2(0, 40), _to(1.2, 2.0)), _tap(2.3), _life(0.9, _period))


func _play_drag() -> void:
	var from := Vector2(270, 220)
	var to := Vector2(800, 200)
	var t := _to(1.2, 2.5)
	var at := from.lerp(to, t) - Vector2(0, 70.0 * sin(t * PI))
	_tile(from, Vector2(220, 230), Color(1, 1, 1, 0.55), _life(0.0, _period))
	_put("b", to, _life(0.0, _period) * (1.0 + _bump(2.7, 0.16)))
	_put("a", at, _life(0.1, 9.0) * (1.0 - _to(2.65, 2.85)))
	_put("ok", to + Vector2(130, -120), _life(2.8, _period))
	_point(at + Vector2(10, 30), _to(0.9, 1.1) * (1.0 - _to(2.6, 2.8)), _life(0.4, _period - 0.4))


func _play_rub() -> void:
	var rubbing := _to(1.0, 1.2) * (1.0 - _to(3.0, 3.2))
	var at := Vector2(540, 190) + Vector2(80.0 * sin(_time * 6.5), 34.0 * cos(_time * 6.5)) * rubbing + Vector2(260, 60) * (1.0 - _to(0.5, 1.1))
	_put("b", Vector2(540, 200), _life(0.0, _period) * (1.0 + _bump(3.2, 0.12)))
	_put("a", at, _life(0.2, 3.4))
	_put("ok", Vector2(700, 80), _life(3.2, _period))
	_point(at + Vector2(20, 40), rubbing, _life(0.2, 3.4))


## Dört kart; ikisi açılır. Aynıysa yıldız çıkar, değilse kapanırlar.
func _play_cards() -> void:
	var same: bool = _pictures[0] == _pictures[1]
	var picks := [1, 2]
	for i in 4:
		var at := Vector2(210 + 220 * i, 200)
		var order := picks.find(i)
		var open := 0.0
		if order >= 0:
			var when := 1.3 + 1.0 * order
			open = _to(when, when + 0.3) * (1.0 if same else 1.0 - _to(3.5, 3.8))
		var turn := absf(cos(open * PI))
		var face := open > 0.5
		var won := _to(2.8, 3.0) if same and order >= 0 else 0.0
		var life := _life(0.08 * i, _period) * (1.0 + (_bump(2.8, 0.14) if won > 0.0 else 0.0))
		_tile(at, Vector2(186 * maxf(0.06, turn), 236), (Color("#fff7e6") if face else Color("#8147f0")).lerp(Color("#a6f0a0"), won), life)
		if face:
			_put("c%d" % i, at, life)
			(_parts["c%d" % i] as TextureRect).scale.x *= turn
		else:
			_put("c%d" % i, at, 0.0)
		_put("back%d" % i, at, 0.0 if face else life)
		(_parts["back%d" % i] as TextureRect).scale.x *= turn
	_put("ok", Vector2(540, 60), _life(2.9, _period) if same else 0.0)
	var first := Vector2(430, 225)
	var second := Vector2(650, 225)
	_point(Vector2(300, 420).lerp(first, _to(0.4, 1.1)).lerp(second, _to(1.6, 2.1)), _tap(1.3) + _tap(2.3), _life(0.3, 3.4))


## watch: anahtar bardağın altına girer; find: bardaklar yer değiştirir, el doğru bardağa dokunur.
func _play_cups() -> void:
	var find: bool = _pictures[0] == "find"
	var spots := [Vector2(290, 210), Vector2(540, 210), Vector2(790, 210)]
	var where := [spots[0], spots[1], spots[2]]
	var lift := 1.0 - _to(1.2, 1.7)
	if find:
		var swap := _to(0.7, 1.9)
		var bend := Vector2(0, 46.0 * sin(swap * PI))
		where[1] = (spots[1] as Vector2).lerp(spots[2], swap) + bend
		where[2] = (spots[2] as Vector2).lerp(spots[1], swap) - bend
		lift = _to(2.9, 3.2)
	var life := _life(0.0, _period)
	_put("key", (where[1] as Vector2) + Vector2(0, 40), life * (0.0 if find and lift < 0.02 else 1.0) * (1.0 + _bump(3.2, 0.2) if find else 1.0 - _to(1.6, 1.7)))
	for i in 3:
		_put("c%d" % i, (where[i] as Vector2) - Vector2(0, 130.0 * lift if i == 1 else 0.0), life, 0.05 * sin(_time * 8.0) if not find and i == 1 and _time > 2.0 else 0.0)
	_put("eye", Vector2(960, 70), _life(0.3, _period) * (1.0 + 0.08 * sin(_time * 6.0)) * (1.0 - _to(2.1, 2.3) if find else 1.0))
	_point(Vector2(960, 420).lerp((spots[2] as Vector2) + Vector2(0, 30), _to(2.0, 2.6)), _tap(2.85), _life(2.0, _period) if find else 0.0)


## Sallanan blok, ekrana dokununca kulenin üstüne düşer.
func _play_stack() -> void:
	var count: int = _pictures[0]
	var side := Vector2(150, 92)
	var x := 540.0
	var life := _life(0.0, _period)
	var base := 350.0
	for i in count - 1:
		_block(Vector2(x, base - side.y * i), side, i, life)
	var goal := base - side.y * (count - 1)
	var swing := 210.0 * sin((_time - 1.9) * 3.0) * (1.0 - _to(1.75, 1.9))
	var fall := clampf((_time - 1.95) / 0.35, 0.0, 1.0)
	var top := 60.0
	_marks.append(func() -> void: draw_line(Vector2(x, -10), Vector2(x + swing, top - 46), Color(Pal.INK, life * (1.0 - fall)), 7.0, true))
	_block(Vector2(x + swing, lerpf(top, goal, fall * fall)), side, count - 1, life * (1.0 + _bump(2.3, 0.08)))
	_point(Vector2(850, 230), _tap(1.9), _life(0.4, _period))


func _block(at: Vector2, side: Vector2, index: int, grow: float) -> void:
	_tile(at, side, PADS[index % PADS.size()], grow)
	var sign_text: String = ["A", "7", "?"][index % 3]
	_marks.append(func() -> void: draw_string(Toy.BOLD, at + Vector2(-60, 25), sign_text, HORIZONTAL_ALIGNMENT_CENTER, 120, maxi(1, int(72 * grow)), Color.WHITE))


## Panodaki arkadaşların üstünde büyüteç gezer.
func _play_look() -> void:
	for i in 3:
		var at := Vector2(270 + 270 * i, 200)
		var seen := exp(-pow((_time - 1.0 - 0.75 * i) / 0.3, 2.0))
		var life := _life(0.08 * i, _period) * (1.0 + 0.14 * seen)
		_tile(at, Vector2(220, 246), Color("#fff7e6").lerp(Color("#ffe27a"), seen), life)
		_put("c%d" % i, at, life)
	_put("eye", Vector2(270 + 540.0 * clampf((_time - 1.0) / 1.5, 0.0, 1.0) + 50, 270), _life(0.5, _period))
	_point(Vector2.ZERO, 0.0, 0.0)


func _play_answer() -> void:
	var open: bool = _pictures[1]
	var life := _life(0.0, _period)
	_put("who", Vector2(540, 145), life * (1.0 + _bump(0.6, 0.12)), 0.06 * sin(_time * 5.0))
	var no := Vector2(300, 235)
	var yes := Vector2(780, 235)
	var picked := yes if open else no
	var glow := _bump(2.1, 0.16)
	_tile(no, Vector2(230, 190), Color("#f0344f"), life * (1.0 + (0.0 if open else glow)))
	_tile(yes, Vector2(230, 190), Color("#22b14c"), life * (1.0 + (glow if open else 0.0)))
	_put("no", no, life * (1.0 + (0.0 if open else glow)))
	_put("yes", yes, life * (1.0 + (glow if open else 0.0)))
	_put("ok", picked + Vector2(110, -100), _life(2.2, _period))
	_point(Vector2(540, 430).lerp(picked + Vector2(0, 14), _to(0.9, 1.7)), _tap(2.0), _life(0.8, _period))


## watch: kareler sırayla yanar; copy: el aynı karelere basar.
func _play_pads() -> void:
	var copy: bool = _pictures[0] == "copy"
	var order := [0, 2, 3]
	var hand := Vector2(150, 430)
	var press := 0.0
	for i in 4:
		var at := Vector2(195 + 230 * i, 220)
		var step := order.find(i)
		var lit := 0.0
		if step >= 0:
			var when := 1.2 + 0.9 * step
			lit = _to(when - 0.05, when + 0.05) * (1.0 - _to(when + 0.45, when + 0.65))
			if copy:
				hand = hand.lerp(at + Vector2(0, 30), _to(when - 0.65, when - 0.1))
				press += _tap(when)
		_tile(at, Vector2(200, 200), (PADS[i] as Color).darkened(0.12).lerp((PADS[i] as Color).lightened(0.55), lit), _life(0.06 * i, _period) * (1.0 + 0.12 * lit))
	_put("eye", Vector2(540, 52), 0.0 if copy else _life(0.3, _period) * (1.0 + 0.08 * sin(_time * 6.0)))
	_point(hand, press, _life(0.3, _period) if copy else 0.0)


## Yan yana iki resim; sağdakinde fazladan bir yıldız vardır.
func _play_spot() -> void:
	var find: bool = _pictures[0] == "find"
	var life := _life(0.0, _period)
	for i in 2:
		var at := Vector2(320 + 440 * i, 200)
		_tile(at, Vector2(390, 350), Color("#bfe8ff"), life)
		_put("t%d" % (i + 1), at + Vector2(-70, 10), life)
		_put("s%d" % (i + 1), at + Vector2(90, 90), life)
	var odd := Vector2(865, 105)
	_put("odd", odd, life * (1.0 + (_bump(2.2, 0.4) if find else 0.0)), 0.1 * sin(_time * 4.0))
	if find:
		_ring(odd, 72.0 * _to(2.2, 2.5) * life)
		_point(Vector2(560, 430).lerp(odd + Vector2(0, 14), _to(0.7, 1.9)), _tap(2.15), _life(0.4, _period))
	else:
		# Bakış bir resimden ötekine gider gelir.
		var x := 320.0 + 440.0 * (0.5 - 0.5 * cos(_time / _period * TAU * 2.0))
		_ring(Vector2(x, 200), 0.0)
		_point(Vector2.ZERO, 0.0, 0.0)
		(_parts["s1"] as TextureRect).scale *= 1.0 + 0.12 * exp(-pow((x - 320.0) / 90.0, 2.0))
		(_parts["s2"] as TextureRect).scale *= 1.0 + 0.12 * exp(-pow((x - 760.0) / 90.0, 2.0))


func _ring(at: Vector2, radius: float) -> void:
	if radius > 1.0:
		_marks.append(func() -> void: draw_arc(at, radius, 0.0, TAU, 48, Pal.RED, 11.0, true))
