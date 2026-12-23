class_name NewMark
extends Control
## Bakılmamış yenilik işareti: nabız gibi atan kırmızı nokta.

var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	scale = Vector2.ONE * (1.0 + 0.14 * sin(_time * 6.0))


func _draw() -> void:
	draw_circle(Vector2(0, 3), 25.0, Color(0.1, 0.02, 0.2, 0.3), true, -1.0, true)
	draw_circle(Vector2.ZERO, 24.0, Color.WHITE, true, -1.0, true)
	draw_circle(Vector2.ZERO, 18.5, Pal.RED, true, -1.0, true)
	draw_rect(Rect2(-3, -10, 6, 12), Color.WHITE)
	draw_circle(Vector2(0, 8), 3.6, Color.WHITE, true, -1.0, true)
