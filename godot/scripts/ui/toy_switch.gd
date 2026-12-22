class_name ToySwitch
extends BaseButton
## Kayan topuzlu aç/kapa anahtarı.

const SIDE := Vector2(132, 68)

var _knob := 0.0
var _tween: Tween


static func create(on: bool) -> ToySwitch:
	var node := ToySwitch.new()
	node.set_pressed_no_signal(on)
	node._knob = 1.0 if on else 0.0
	return node


func _init() -> void:
	toggle_mode = true
	custom_minimum_size = SIDE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggled.connect(func(on: bool) -> void:
		Sound.play_sfx("click", 1.2 if on else 0.9)
		sync(on)
	)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Durumu animasyonla yansıtır (sinyal yaymaz).
func sync(on: bool) -> void:
	set_pressed_no_signal(on)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(value: float) -> void:
		_knob = value
		queue_redraw()
	, _knob, 1.0 if on else 0.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pill(rect: Rect2, color: Color) -> void:
	var r := rect.size.y * 0.5
	draw_circle(rect.position + Vector2(r, r), r, color, true, -1.0, true)
	draw_circle(rect.position + Vector2(rect.size.x - r, r), r, color, true, -1.0, true)
	draw_rect(Rect2(rect.position + Vector2(r, 0), rect.size - Vector2(r * 2.0, 0)), color)


func _draw() -> void:
	var k := clampf(_knob, 0.0, 1.0)
	if has_focus():
		_pill(Rect2(Vector2(-5, -5), SIDE + Vector2(10, 10)), Pal.with_alpha(Pal.GOLD, 0.8))
	_pill(Rect2(Vector2.ZERO, SIDE), Color.WHITE)
	_pill(Rect2(Vector2(5, 5), SIDE - Vector2(10, 10)), Color("#8d84b8").lerp(Pal.GREEN_DARK, k))
	_pill(Rect2(Vector2(5, 11), SIDE - Vector2(10, 16)), Color("#bdb6dc").lerp(Pal.GREEN, k))
	var c := Vector2(lerpf(34.0, SIDE.x - 34.0, _knob), 32)
	draw_circle(c + Vector2(0, 5), 25, Pal.with_alpha(Pal.INK, 0.35), true, -1.0, true)
	draw_circle(c, 25, Color("#d9d2f3"), true, -1.0, true)
	draw_circle(c - Vector2(0, 2), 23, Color.WHITE, true, -1.0, true)
