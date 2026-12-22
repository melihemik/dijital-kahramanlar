class_name TimerDial
extends Control
## Yuvarlak süre kadranı: halka azalır, son 15 saniyede kızarıp zıplar.

const SIDE := 138.0

var _label: Label
var _icon: TextureRect
var _last := -1
var _fraction := 1.0
var _color := Pal.GREEN


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_label = Toy.title("", 58, Color.WHITE, Pal.INK, 0.2)
	Toy.full(_label)
	_label.offset_top = 6
	add_child(_label)
	refresh()


func refresh() -> void:
	var total := maxf(1.0, QuestionBank.as_number(Game.data.timer.get("durationSeconds"), 90.0))
	show_time(Game.time_left_exact(), total)


func show_time(left: float, total: float) -> void:
	_fraction = clampf(left / total, 0.0, 1.0)
	var seconds := int(ceil(left))
	_color = Pal.GREEN.lerp(Pal.GOLD, clampf((0.6 - _fraction) / 0.25, 0.0, 1.0))
	if seconds <= Game.TENSION_THRESHOLD_SECONDS:
		_color = Pal.RED
	if seconds != _last:
		if _last >= 0 and seconds <= 10 and seconds > 0 and Game.is_running():
			Sound.play_sfx("tick")
			Toy.bump(self, 1.16, 0.4)
		_last = seconds
		_label.text = str(seconds)
		_label.label_settings.font_size = 58 if seconds < 100 else 48
	queue_redraw()


func _process(_delta: float) -> void:
	if Game.is_running():
		refresh()


func _draw() -> void:
	var c := size * 0.5
	var r := SIDE * 0.5
	draw_circle(c + Vector2(0, 7), r, Color(0.10, 0.05, 0.25, 0.32), true, -1.0, true)
	draw_circle(c, r, Color.WHITE, true, -1.0, true)
	draw_circle(c, r - 6.0, Pal.INK, true, -1.0, true)
	draw_arc(c, r - 16.0, 0, TAU, 72, Color("#4a3a8f"), 14.0, true)
	if _fraction > 0.004:
		var from := -PI * 0.5
		var to := from + TAU * _fraction
		draw_arc(c, r - 16.0, from, to, 72, _color, 14.0, true)
		draw_circle(c + Vector2.from_angle(from) * (r - 16.0), 7.0, _color, true, -1.0, true)
		draw_circle(c + Vector2.from_angle(to) * (r - 16.0), 9.5, _color.lightened(0.5), true, -1.0, true)
	draw_circle(c, r - 26.0, Color("#3a2c7d"), true, -1.0, true)
