extends RefCounted
## Deneme oyuncusu: her oyunu kurallarına uygun oynar (tests/smoke.gd ve görüntü alma araçları kullanır).

var game: Level
## Doluysa dokunuşlar oyunun işlevlerine değil, gerçek parmak olayları olarak bu pencereye gider.
var window: Window
## Oynayan parmağın numarası.
var finger := 0
## Doluysa tableti tutan elin baş parmağı (0 numara) burada durur ve oyun boyunca titrer.
var thumb := Vector2.INF
## Arada bir bilerek yanlış yapar (yanlış cevap yollarını da denemek için).
var clumsy := false
var wait := 0.0
var turn := 0
var spin := 0.0
var _slipping := false
## Labirentte bir virüs karantinaya girdi mi?
var jailed := false
## Labirentte kalkan açıkken virüs değdi mi? (Olmamalı.)
var shield_failed := false
var _mistakes := 0
## Şifre Kulesi'nde sakar oyuncu kolay bloğu kuleye bıraktı mı?
var cracked := false
var _down := false
var _last := Vector2.ZERO


func _init(level: Level) -> void:
	game = level


# ---------------------------------------------------------------------------
# Parmak
# ---------------------------------------------------------------------------

func _press(at: Vector2) -> void:
	if window == null:
		game.press(0, at)
		return
	let_go()
	_down = true
	_touch(at, true)


func _drag(at: Vector2) -> void:
	if window == null:
		game.drag(0, at)
		return
	if not _down:
		_press(at)
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.relative = at - _last
	event.position = window.get_final_transform() * at
	_last = at
	_send(event)


func _release(at: Vector2) -> void:
	if window == null:
		game.release(0, at)
		return
	_down = false
	_touch(at, false)


func _tap(at: Vector2) -> void:
	_press(at)
	_release(at)


func _swipe(way: Vector2) -> void:
	var from := _middle()
	_press(from)
	_drag(from + way * 90.0)
	_release(from + way * 90.0)


## Yönlendirme kolunu verilen yöne iter; parmak kolda kalır.
func _steer(way: Vector2) -> void:
	var stick: Joystick = game.get("_stick")
	if window == null:
		stick.push(way)
		return
	if not _down:
		_press(stick.middle())
	_drag(stick.middle() + way.normalized() * Joystick.REACH * 1.2)


## Ekranda kalan parmağı kaldırır.
func let_go() -> void:
	if _down:
		_release(_last)


func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = window.get_final_transform() * at
	event.pressed = pressed
	_last = at
	_send(event)


func _send(event: InputEvent) -> void:
	tremble()
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tremble() -> void:
	if thumb == Vector2.INF:
		return
	var event := InputEventScreenDrag.new()
	event.relative = Vector2(randf_range(-6, 6), randf_range(-6, 6))
	event.position = window.get_final_transform() * (thumb + event.relative)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _middle() -> Vector2:
	return game.get_viewport().get_visible_rect().get_center()


func _on_screen(at: Vector3) -> Vector2:
	return game.cam.to_screen(at)


# ---------------------------------------------------------------------------
# Oyunlar
# ---------------------------------------------------------------------------


## Oyun sürerken her karede çağrılır.
func step(delta: float) -> void:
	if not game.playing():
		return
	wait -= delta
	var method := "_" + game.game_id
	if has_method(method):
		call(method, delta)


func _slip(every: int) -> bool:
	turn += 1
	return clumsy and turn % every == 1


func _balloon(_delta: float) -> void:
	if wait > 0.0:
		return
	for f: Variant in game.get("_floaters"):
		if not f.gone and not f.passed and f.y > -3.0 and (not f.kind or _slip(40)):
			_tap(_on_screen(f.balloon.global_position))
			wait = 0.6
			return


func _worm(_delta: float) -> void:
	var best: Variant = null
	var near := 999.0
	var from: Vector2 = game.get("_pos")
	for item: Variant in game.get("_items"):
		var far: float = item.at.distance_to(from)
		if not clumsy:
			# Yolu bir ekranın üstünden geçen yiyecek sona kalır.
			for other: Variant in game.get("_items"):
				if not other.good and Geometry2D.get_closest_point_to_segment(other.at, from, item.at).distance_to(other.at) < 1.1:
					far += 8.0
		if item.good != clumsy and far < near:
			near = far
			best = item
	if best != null:
		var to: Vector2 = best.at
		if not clumsy:
			to = _around_screens(from, to)
		_steer(to - from)


## Solucanın yolundaki en yakın ekranın çevresinden dolaşan ara nokta; yol açıksa yiyeceğin kendisi.
func _around_screens(from: Vector2, to: Vector2) -> Vector2:
	var way := to
	var near := 4.0
	for other: Variant in game.get("_items"):
		if other.good or from.distance_to(other.at) > near:
			continue
		var pass_by := Geometry2D.get_closest_point_to_segment(other.at, from, to)
		if pass_by.distance_to(other.at) > 1.35:
			continue
		near = from.distance_to(other.at)
		var aside: Vector2 = pass_by - other.at
		if aside.length() < 0.05:
			aside = (to - from).orthogonal()
		way = other.at + aside.normalized() * 2.3
		# Ekran çitin dibindeyse öteki yanından geçilir.
		if absf(way.x) > WormGame.HALF.x or absf(way.y) > WormGame.HALF.y:
			way = other.at - aside.normalized() * 2.3
	return way


func _bridge(_delta: float) -> void:
	if wait > 0.0 or game.get("_locked"):
		return
	var good := not _slip(3)
	for choice: Variant in game.get("_choices"):
		if choice.alive and (choice.option == game.get("_question").options[0]) == good:
			wait = 1.0
			_tap(choice.card.screen_area(game.cam).get_center())
			return


func _cup(_delta: float) -> void:
	if game.get("_phase") != "guess" or wait > 0.0:
		return
	wait = 0.5
	var target: int = game.get("_target")
	var choice := (target + 1) % int(game.get("_count")) if _slip(3) else target
	_tap(_on_screen(game.get("_place")[choice] + Vector3(0, 0.6, 0)))


func _match(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "play" or game.get("_busy"):
		return
	wait = 0.45
	var rest: Array = game.get("_tiles").filter(func(t: Variant) -> bool: return not t.matched and not t.open)
	var open: Array = game.get("_open")
	if open.is_empty():
		if not rest.is_empty():
			_flip(rest[0])
		return
	var same := not _slip(4)
	for tile: Variant in rest:
		if (tile.id == open[0].id) == same:
			_flip(tile)
			return


func _flip(tile: Variant) -> void:
	_tap(_on_screen((game.get("_board") as Node3D).to_global(tile.home)))


## Labirentte en yakın veriye giden yolu izler; inen kalkanı alır, solan virüsleri kovalar.
## Sakar oyuncu önce virüsün üstüne yürür.
func _maze(_delta: float) -> void:
	var player: Variant = game.get("_player")
	var dots: Dictionary = game.get("_dots")
	var viruses: Array = game.get("_viruses")
	var weak := {}
	shield_failed = shield_failed or (game.mistakes > _mistakes and float(game.get("_shield_left")) > 0.0)
	_mistakes = game.mistakes
	for virus: Variant in viruses:
		jailed = jailed or virus.status == "locked"
		if virus.status == "scared" and not virus.in_den:
			weak[virus.nearest()] = true
	if not weak.is_empty():
		dots = weak
	elif game.get("_parcel_cell") != game.get("NOWHERE") and game.get("_fall") <= 0.0:
		dots = {game.get("_parcel_cell"): true}
	if clumsy and game.mistakes < 2:
		dots = {}
		for virus: Variant in viruses:
			if not virus.in_den and virus.status == "normal":
				dots[virus.nearest()] = true
		if dots.is_empty():
			# Virüs karantinadan çıkana kadar iki kare arasında gidip gelir.
			if wait <= 0.0:
				wait = 0.4
				_steer(Vector2(-player.dir))
			return
	if player.moving and (player.t < 0.6 or dots.has(player.next)):
		return
	var here: Vector2i = player.next if player.moving else player.cell
	var seen := {here: Vector2i.ZERO}
	var queue: Array[Vector2i] = [here]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if dots.has(cell) and cell != here:
			if game.get("_wish") != seen[cell]:
				_steer(Vector2(seen[cell]))
			return
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = game.call("_wrap", cell + way)
			if not seen.has(next) and game.call("_open", next):
				seen[next] = way if cell == here else seen[cell]
				queue.append(next)


## Yapbozda parçayı gerçekten parmakla sürükler gibi taşır.
func _puzzle(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "play":
		return
	wait = 0.35
	for piece: Variant in game.get("_pieces"):
		if piece.placed:
			continue
		var from := _on_screen(piece.node.position)
		var spot: Vector3 = piece.slot if not _slip(4) else piece.slot * -1.0 + Vector3(0.9, 0, 0.9)
		_press(from)
		var held: Variant = game.get("_held")
		if held == null:
			return
		var offset: Vector3 = game.get("_hold_offset")
		_drag(_on_screen(Vector3(spot.x, 0.85, spot.z) - offset))
		_release(_last if window != null else from)
		return


## Tablet Doktoru: doğru aleti seçer, sonra o aletin hareketini yapar.
func _doctor(delta: float) -> void:
	var phase: String = game.get("_phase")
	if phase == "choose":
		if wait > 0.0:
			return
		wait = 0.9
		var good := not _slip(3)
		for tool: Variant in game.get("_tools"):
			if (tool.id == game.CARES[game.get("_care")].tool) == good:
				_tap(_on_screen(tool.home))
				wait = 0.7
				return
	if phase != "act" or wait > 0.0:
		return
	var middle := _on_screen(game.get("_patient").middle())
	spin += delta * 9.0
	match game.get("_care"):
		"dirt", "crack":
			for spot: Variant in game.get("_spots"):
				if spot.left > 0.0:
					var at := _on_screen(spot.node.global_position)
					if game.get("_care") == "crack":
						_tap(at)
						wait = 0.3
					else:
						_drag(at + Vector2(45.0 * sin(spin * 2.0), 0))
					return
		"virus":
			for germ: Variant in game.get("_germs"):
				if not germ.gone:
					_tap(_on_screen(germ.node.position + Vector3(0, 0.2, 0)))
					wait = 0.25
					return
		"heat":
			if not game.get("_holding"):
				_press(middle)
		"power":
			_drag(_on_screen(game.call("_socket")))
		"update":
			_drag(middle + Vector2.from_angle(spin) * 160.0)


## Tuzak Kapanı: tuzakları kapatır, dostlara dokunmaz, dev reklama hızlı hızlı basar.
func _trap(_delta: float) -> void:
	if wait > 0.0:
		return
	if game.get("_phase") == "boss":
		wait = 0.12
		_tap(_on_screen(game.get("_boss").position))
		return
	for popup: Variant in game.get("_windows"):
		if not popup.gone and popup.age > 0.4 and (popup.trap or _slip(6)):
			wait = 0.45
			_tap(_on_screen(popup.node.position))
			return


## Sır Kasası: kartı doğru yere sürükler (sakar oyuncu arada yanlış yere bırakır).
func _secret(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "choose":
		return
	wait = 0.4
	var secret: bool = game.get("_cards")[game.get("_index")].secret
	var left := secret != _slip(3)
	var from := _on_screen(game.get("_item").position + Vector3(0, 1.0, 0))
	var to := from + Vector2(-620 if left else 620, -60)
	_press(from)
	_drag(from.lerp(to, 0.5))
	_drag(to)
	_release(to)


## Şifre Kulesi: blok kulenin üstüne gelince bırakır.
func _tower(_delta: float) -> void:
	if game.get("_phase") != "swing":
		return
	if game.get("_next_brick").kind == "easy":
		# Kolay bloğa dokunulmaz; sakar oyuncu ilkine basar.
		if clumsy and not cracked:
			cracked = true
			_tap(_middle())
		return
	var off: float = absf(game.get("_claw").position.x - float(game.call("_top_x")))
	if (off > 1.6) if _slipping else (off < 0.16):
		_slipping = _slip(5)
		_tap(_middle())


## Kapıdaki Kim?: tanıdığa açar, tanımadığa açmaz.
func _door(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "ask":
		return
	wait = 0.7
	var known: bool = game.get("_known")
	var open := known != _slip(3)
	if window == null:
		game.call("answer", open)
	else:
		_tap((game.get("_yes" if open else "_no") as Control).get_global_rect().get_center())


## Mola Dansı: gösterilen sırayı tekrarlar.
func _dance(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "turn":
		return
	wait = 0.45
	var steps: Array = game.get("_steps")
	var move: int = steps[game.get("_at")]
	if _slip(7):
		move = (move + 1) % 4
	_tap(_on_screen(game.PADS[move] + Vector3(0, 0.3, 0)))


## Foto Dedektifi: sıradaki farka dokunur; sakar oyuncu arada boş yere basar.
## Resmin bütün farklardan en uzak yeri.
func _plain_spot(spots: Array) -> Vector2:
	var best := Vector2(0.5, 0.5)
	var widest := 0.0
	for i in 81:
		@warning_ignore("integer_division")
		var at := Vector2(i % 9 + 1, i / 9 + 1) * 0.1
		var near := INF
		for spot: Dictionary in spots:
			near = minf(near, at.distance_to(spot.at))
		if near > widest:
			widest = near
			best = at
	return best


func _photo(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "look":
		return
	wait = 0.7
	var found: Array = game.get("_found")
	if not found.has(false):
		return
	var at: Vector2 = game.get("_spots")[found.find(false)].at
	if _slip(3):
		at = _plain_spot(game.get("_spots"))
	_tap(_on_screen(game.call("_on_paper", turn % 2, at)))
	turn += 1
