extends RefCounted
## Deneme oyuncusu: her oyunu kurallarına uygun oynar (tests/smoke.gd ve görüntü alma araçları kullanır).

var game: Level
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


func _init(level: Level) -> void:
	game = level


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
		if not f.gone and f.y > -3.0 and (not f.kind or _slip(40)):
			game.call("touch", f)
			wait = 0.6
			return


func _worm(_delta: float) -> void:
	var best: Variant = null
	var near := 999.0
	for item: Variant in game.get("_items"):
		var far: float = item.at.distance_to(game.get("_pos"))
		if item.good != clumsy and far < near:
			near = far
			best = item
	if best != null:
		game.press(0, game.cam.to_screen(Vector3(best.at.x, 0.3, best.at.y)))


func _bridge(_delta: float) -> void:
	if wait > 0.0 or game.get("_locked"):
		return
	var good := not _slip(3)
	for choice: Variant in game.get("_choices"):
		if choice.alive and (choice.option == game.get("_question").options[0]) == good:
			wait = 1.0
			game.call("choose", choice)
			return


func _cup(_delta: float) -> void:
	if game.get("_phase") != "guess" or wait > 0.0:
		return
	wait = 0.5
	var target: int = game.get("_target")
	game.call("pick", (target + 1) % int(game.get("_count")) if _slip(3) else target)


func _match(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "play" or game.get("_busy"):
		return
	wait = 0.45
	var rest: Array = game.get("_tiles").filter(func(t: Variant) -> bool: return not t.matched and not t.open)
	var open: Array = game.get("_open")
	if open.is_empty():
		if not rest.is_empty():
			game.call("pick", rest[0])
		return
	var same := not _slip(4)
	for tile: Variant in rest:
		if (tile.id == open[0].id) == same:
			game.call("pick", tile)
			return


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
				game.set("_wish", -player.dir)
			return
	if player.moving and (player.t < 0.6 or dots.has(player.next)):
		return
	var here: Vector2i = player.next if player.moving else player.cell
	var seen := {here: Vector2i.ZERO}
	var queue: Array[Vector2i] = [here]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if dots.has(cell) and cell != here:
			game.set("_wish", seen[cell])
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
		var from: Vector2 = game.cam.to_screen(piece.node.position)
		var spot: Vector3 = piece.slot if not _slip(4) else piece.slot * -1.0 + Vector3(0.9, 0, 0.9)
		game.press(0, from)
		var held: Variant = game.get("_held")
		if held == null:
			return
		var offset: Vector3 = game.get("_hold_offset")
		game.drag(0, game.cam.to_screen(Vector3(spot.x, 0.85, spot.z) - offset))
		game.release(0, from)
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
				game.press(0, game.cam.to_screen(tool.home))
				game.release(0, Vector2.ZERO)
				wait = 0.7
				return
	if phase != "act" or wait > 0.0:
		return
	var middle: Vector2 = game.cam.to_screen(game.get("_patient").middle())
	spin += delta * 9.0
	match game.get("_care"):
		"dirt", "crack":
			for spot: Variant in game.get("_spots"):
				if spot.left > 0.0:
					var at: Vector2 = game.cam.to_screen(spot.node.global_position)
					if game.get("_care") == "crack":
						game.press(0, at)
						wait = 0.3
					else:
						game.drag(0, at + Vector2(45.0 * sin(spin * 2.0), 0))
					return
		"virus":
			for germ: Variant in game.get("_germs"):
				if not germ.gone:
					game.press(0, game.cam.to_screen(germ.node.position + Vector3(0, 0.2, 0)))
					wait = 0.25
					return
		"heat":
			if not game.get("_holding"):
				game.press(0, middle)
		"power":
			game.drag(0, game.cam.to_screen(game.call("_socket")))
		"update":
			game.drag(0, middle + Vector2.from_angle(spin) * 160.0)


## Tuzak Kapanı: tuzakları kapatır, dostlara dokunmaz, dev reklama hızlı hızlı basar.
func _trap(_delta: float) -> void:
	if wait > 0.0:
		return
	if game.get("_phase") == "boss":
		wait = 0.12
		game.press(0, game.cam.to_screen(game.get("_boss").position))
		return
	for window: Variant in game.get("_windows"):
		if not window.gone and window.age > 0.4 and (window.trap or _slip(6)):
			wait = 0.45
			game.press(0, game.cam.to_screen(window.node.position))
			return


## Sır Kasası: kartı doğru yere sürükler (sakar oyuncu arada yanlış yere bırakır).
func _secret(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "choose":
		return
	wait = 0.4
	var secret: bool = game.get("_cards")[game.get("_index")].secret
	var left := secret != _slip(3)
	var from: Vector2 = game.cam.to_screen(game.get("_item").position + Vector3(0, 1.0, 0))
	var to := from + Vector2(-620 if left else 620, -60)
	game.press(0, from)
	game.drag(0, from.lerp(to, 0.5))
	game.drag(0, to)
	game.release(0, to)


## Şifre Kulesi: blok kulenin üstüne gelince bırakır.
func _tower(_delta: float) -> void:
	if game.get("_phase") != "swing":
		return
	var off: float = absf(game.get("_claw").position.x - float(game.call("_top_x")))
	if (off > 1.6) if _slipping else (off < 0.16):
		_slipping = _slip(5)
		game.press(0, Vector2.ZERO)


## Kapıdaki Kim?: tanıdığa açar, tanımadığa açmaz.
func _door(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "ask":
		return
	wait = 0.7
	var known: bool = game.get("_known")
	game.call("answer", known != _slip(3))


## Mola Dansı: gösterilen sırayı tekrarlar.
func _dance(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "turn":
		return
	wait = 0.45
	var steps: Array = game.get("_steps")
	var move: int = steps[game.get("_at")]
	if _slip(7):
		move = (move + 1) % 4
	game.press(0, game.cam.to_screen(game.PADS[move] + Vector3(0, 0.3, 0)))


## Foto Dedektifi: sıradaki farka dokunur; sakar oyuncu arada boş yere basar.
func _photo(_delta: float) -> void:
	if wait > 0.0 or game.get("_phase") != "look":
		return
	wait = 0.7
	var found: Array = game.get("_found")
	if not found.has(false):
		return
	var at: Vector2 = game.get("_spots")[found.find(false)].at
	if _slip(3):
		at = Vector2(fposmod(at.x + 0.4, 0.9) + 0.05, fposmod(at.y + 0.4, 0.9) + 0.05)
	game.press(0, game.cam.to_screen(game.call("_on_paper", turn % 2, at)))
	turn += 1
