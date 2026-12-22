class_name SwipeRow
extends Control
## Parmakla yana kaydırılan şerit. Kısa dokunuş içteki düğmelere gider, sürükleme şeridi kaydırır.

var content: Control
var _offset := 0.0
var _speed := 0.0
var _held := false
var _travel := 0.0
var _start := Vector2.ZERO


static func create(inner: Control) -> SwipeRow:
	var row := SwipeRow.new()
	row.content = inner
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(inner)
	return row


func _span() -> float:
	return maxf(0.0, content.size.x - size.x)


func glide_to(x: float, seconds: float = 0.7) -> void:
	_speed = 0.0
	create_tween().tween_property(self, "_offset", clampf(x, 0.0, _span()), seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Sürüklerken basılı düğmenin işlemesini engellemek için okunur.
func dragging() -> bool:
	return _travel > 26.0


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and get_global_rect().has_point(event.position):
				_held = true
				_travel = 0.0
				_start = event.position
				_speed = 0.0
			elif not event.pressed and _held:
				_held = false
				# Düğme, bırakma olayını aynı karede görür; sayaç bir kare sonra sıfırlanır.
				_reset.call_deferred()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			_speed = 2200.0 * (1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)
	elif event is InputEventMouseMotion and _held:
		_travel += absf(event.relative.x)
		_offset -= event.relative.x
		_speed = lerpf(_speed, -event.relative.x / maxf(0.008, get_process_delta_time()), 0.5)


func _reset() -> void:
	await get_tree().process_frame
	_travel = 0.0


func _process(delta: float) -> void:
	if not _held:
		_offset += _speed * delta
		_speed *= exp(-delta * 4.5)
		var inside := clampf(_offset, 0.0, _span())
		if inside != _offset:
			_offset = lerpf(_offset, inside, minf(1.0, delta * 12.0))
			_speed *= 0.6
	content.position.x = -_offset if _span() > 0.0 else (size.x - content.size.x) * 0.5
