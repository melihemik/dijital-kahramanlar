class_name TimerDial
extends Control
## Yuvarlak süre kadranı: halka azalır, son saniyelerde kızarıp zıplar.

const SIDE := 118.0
const LAST_SECONDS := 10

var _label: Label
var _last := -1
var _fraction := 1.0
var _color := Pal.GREEN


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_label = Toy.title("", 50, Color.WHITE, Pal.INK, 0.2)
	Toy.full(_label)
	_label.offset_top = 6
	add_child(_label)


func show_time(left: float, total: float, ticking: bool = false) -> void:
	_fraction = clampf(left / maxf(1.0, total), 0.0, 1.0)
	var seconds := int(ceil(left))
	_color = Pal.GREEN.lerp(Pal.GOLD, clampf((0.6 - _fraction) / 0.25, 0.0, 1.0))
	if seconds <= LAST_SECONDS:
		_color = Pal.RED
	if seconds != _last:
		if ticking and _last >= 0 and seconds <= 5 and seconds > 0:
			Sound.play_sfx("tick")
			Toy.bump(self, 1.16, 0.4)
		_last = seconds
		_label.text = str(seconds)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := SIDE * 0.5
	draw_circle(c + Vector2(0, 7), r, Color(0.10, 0.05, 0.25, 0.32), true, -1.0, true)
	draw_circle(c, r, Color.WHITE, true, -1.0, true)
	draw_circle(c, r - 6.0, Pal.INK, true, -1.0, true)
	draw_arc(c, r - 14.0, 0, TAU, 64, Color("#4a3a8f"), 12.0, true)
	if _fraction > 0.004:
		var from := -PI * 0.5
		var to := from + TAU * _fraction
		draw_arc(c, r - 14.0, from, to, 64, _color, 12.0, true)
		draw_circle(c + Vector2.from_angle(to) * (r - 14.0), 8.0, _color.lightened(0.5), true, -1.0, true)
	draw_circle(c, r - 22.0, Color("#3a2c7d"), true, -1.0, true)
