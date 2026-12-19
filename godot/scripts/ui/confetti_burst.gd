class_name ConfettiBurst
extends Control
## Web: .mini-confetti — 8 parça, 620 ms, cubic-bezier(0.16, 0.84, 0.22, 1).

const DURATION := 0.62
const PIECES := [
	[Vector2(-70, -52), "#42b8e7"], [Vector2(66, -56), "#f7e06e"],
	[Vector2(-84, 18), "#7ccf88"], [Vector2(88, 20), "#ff6b5d"],
	[Vector2(-28, 72), "#fff3df"], [Vector2(30, 76), "#42b8e7"],
	[Vector2(-12, -84), "#7ccf88"], [Vector2(18, -86), "#f7e06e"],
]

var scale_factor := 1.0
var _elapsed := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _elapsed / DURATION
	var eased := UI.cubic_bezier(t, 0.16, 0.84, 0.22, 1.0)
	var alpha := 1.0 if t < 0.7 else clampf(1.0 - (t - 0.7) / 0.3, 0.0, 1.0)
	var piece_scale := lerpf(0.9, 0.68, eased) * scale_factor
	var rotation_now := deg_to_rad(110.0) * eased
	for piece in PIECES:
		var offset: Vector2 = piece[0] * eased * scale_factor
		var color := Color(piece[1])
		draw_set_transform(offset, rotation_now, Vector2(piece_scale, piece_scale))
		draw_rect(Rect2(-6, -4, 16, 12), Color(0.169, 0.086, 0.075, 0.16 * alpha))
		draw_rect(Rect2(-8, -6, 16, 12), Pal.with_alpha(color, alpha))
		draw_rect(Rect2(5, -6, 3, 12), Color(0.169, 0.086, 0.075, 0.26 * alpha))
		draw_rect(Rect2(-8, 3, 13, 3), Color(0.169, 0.086, 0.075, 0.26 * alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
