class_name ShieldMeter
extends Control
## Kalkanın kalan süresi: simge ve boşalan çubuk.

const SIDE := Vector2(330, 84)

var left := 0.0
var warning := false
var _time := 0.0
var _icon: TextureRect


func _ready() -> void:
	custom_minimum_size = SIDE
	size = SIDE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = SIDE * 0.5
	_icon = Toy.icon("shield", 88)
	_icon.position = Vector2(-6, -4)
	add_child(_icon)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _bar(from: float, to: float, y: float, thick: float, color: Color) -> void:
	draw_circle(Vector2(from, y), thick * 0.5, color, true, -1.0, true)
	draw_circle(Vector2(to, y), thick * 0.5, color, true, -1.0, true)
	draw_rect(Rect2(from, y - thick * 0.5, to - from, thick), color)


func _draw() -> void:
	var y := SIDE.y * 0.5
	_bar(48, SIDE.x - 26, y, 48, Pal.INK)
	_bar(48, SIDE.x - 26, y, 36, Color("#fff7e6"))
	var full := Color("#2fc7ff") if not warning or fmod(_time, 0.3) < 0.15 else Pal.RED
	if left > 0.01:
		var end := lerpf(60.0, SIDE.x - 26, left)
		_bar(48, end, y, 28, full)
		_bar(76, maxf(76.0, end - 4.0), y - 6, 6, Color(1, 1, 1, 0.55))
