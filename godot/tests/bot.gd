extends RefCounted
## Deneme oyuncusu: her oyunu kurallarına uygun oynar (tests/smoke.gd ve görüntü alma araçları kullanır).

var game: Level
## Arada bir bilerek yanlış yapar (yanlış cevap yollarını da denemek için).
var clumsy := false
var wait := 0.0
var turn := 0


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


## Labirentte en yakın veriye (kalkan varken virüse) giden yolu izler.
func _maze(_delta: float) -> void:
	var player: Variant = game.get("_player")
	var dots: Dictionary = game.get("_dots")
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
			if not seen.has(next) and game.call("_player_can", next):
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
