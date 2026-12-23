class_name Confetti
extends Control
## Ekranın üstünden yağan (ya da köşelerden fışkıran) kâğıt konfeti.

class Piece:
	var pos: Vector2
	var vel: Vector2
	var spin: float
	var angle: float
	var flip: float
	var flip_speed: float
	var size: Vector2
	var color: Color
	var life: float


var _pieces: Array[Piece] = []


static func burst(parent: Control, points: Array, amount: int = 90, power: float = 1100.0) -> Confetti:
	var node := Confetti.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(node)
	parent.add_child(node)
	var count := int(amount * Quality.density())
	for i in count:
		var from: Vector2 = points[i % points.size()][0]
		var aim: Vector2 = points[i % points.size()][1]
		var piece := Piece.new()
		piece.pos = from
		piece.vel = aim.normalized().rotated(randf_range(-0.42, 0.42)) * power * randf_range(0.45, 1.15)
		node._dress(piece)
		node._pieces.append(piece)
	return node


static func rain(parent: Control, width: float, amount: int = 80) -> Confetti:
	var node := Confetti.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(node)
	parent.add_child(node)
	for i in int(amount * Quality.density()):
		var piece := Piece.new()
		piece.pos = Vector2(randf() * width, randf_range(-700.0, -20.0))
		piece.vel = Vector2(randf_range(-60, 60), randf_range(120, 320))
		node._dress(piece)
		piece.life = 6.0
		node._pieces.append(piece)
	return node


func _dress(piece: Piece) -> void:
	piece.angle = randf() * TAU
	piece.spin = randf_range(-5.0, 5.0)
	piece.flip = randf() * TAU
	piece.flip_speed = randf_range(5.0, 12.0)
	piece.size = Vector2(randf_range(14, 26), randf_range(10, 16))
	piece.color = Pal.CONFETTI.pick_random()
	piece.life = randf_range(2.2, 3.4)


func _process(delta: float) -> void:
	var alive := false
	for piece in _pieces:
		if piece.life <= 0.0:
			continue
		alive = true
		piece.life -= delta
		piece.vel.y += 900.0 * delta
		piece.vel *= 1.0 - minf(1.0, 1.9 * delta)
		piece.vel.x += sin(piece.flip) * 40.0 * delta
		piece.pos += piece.vel * delta
		piece.angle += piece.spin * delta
		piece.flip += piece.flip_speed * delta
	if not alive:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for piece in _pieces:
		if piece.life <= 0.0:
			continue
		var squash := cos(piece.flip)
		draw_set_transform(piece.pos, piece.angle, Vector2(1.0, maxf(0.12, absf(squash))))
		var tone := piece.color.lightened(0.18) if squash > 0.0 else piece.color.darkened(0.14)
		tone.a = clampf(piece.life * 2.0, 0.0, 1.0)
		draw_rect(Rect2(-piece.size * 0.5, piece.size), tone)
	draw_set_transform(Vector2.ZERO)
