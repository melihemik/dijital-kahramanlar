class_name ToySlider
extends Range
## Yıldız topuzlu kalın sürgü (ses düzeyi).

const HEIGHT := 64.0

var paint := "blue"

var _dragging := false


static func create(start: float, paint_name: String = "blue") -> ToySlider:
	var node := ToySlider.new()
	node.paint = paint_name
	node.min_value = 0.0
	node.max_value = 1.0
	node.step = 0.05
	node.set_value_no_signal(start)
	return node


func _init() -> void:
	custom_minimum_size = Vector2(320, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	value_changed.connect(func(_value: float) -> void: queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_move(event.position.x)
		else:
			Sound.play_sfx("click")
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		if not Fingers.is_gone(event.position):
			_move(event.position.x)
		accept_event()
	elif event.is_action_pressed("ui_left", true):
		value -= step * 2.0
		accept_event()
	elif event.is_action_pressed("ui_right", true):
		value += step * 2.0
		accept_event()


func _move(x: float) -> void:
	value = clampf((x - 34.0) / maxf(1.0, size.x - 68.0), 0.0, 1.0)


func _bar(from: float, to: float, y: float, thickness: float, color: Color) -> void:
	var r := thickness * 0.5
	draw_circle(Vector2(from + r, y), r, color, true, -1.0, true)
	draw_circle(Vector2(to - r, y), r, color, true, -1.0, true)
	draw_rect(Rect2(from + r, y - r, maxf(0.0, to - from - thickness), thickness), color)


func _draw() -> void:
	var y := HEIGHT * 0.5
	var colors: Array = Pal.PAINT[paint]
	var x := lerpf(34.0, size.x - 34.0, value)
	_bar(8, size.x - 8, y, 34, Color.WHITE)
	_bar(13, size.x - 13, y, 24, Color("#cfc7ea"))
	if value > 0.01:
		_bar(13, x + 12, y, 24, colors[1])
		_bar(15, x + 8, y - 5, 8, Pal.with_alpha(Color.WHITE, 0.4))
	if has_focus():
		draw_circle(Vector2(x, y), 33, Pal.with_alpha(Pal.GOLD, 0.85), true, -1.0, true)
	draw_circle(Vector2(x, y + 4), 28, Pal.with_alpha(Pal.INK, 0.3), true, -1.0, true)
	draw_circle(Vector2(x, y), 28, Color.WHITE, true, -1.0, true)
	draw_circle(Vector2(x, y), 21, colors[1], true, -1.0, true)
	draw_circle(Vector2(x, y - 3), 17, colors[0], true, -1.0, true)
