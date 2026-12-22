class_name ToyButton
extends BaseButton
## Basınca gerçekten içeri göçen, üzerine gelince büyüyen oyuncak düğme.

var panel: ToyPanel
var label: Label
var icon: TextureRect
var box: HBoxContainer
var paint := "green"
var padding := Vector2(46, 14)
var min_size := Vector2.ZERO
## Dikkat çekmek için yavaşça nefes alır ve üzerinden parıltı geçer.
var pulse := false:
	set(value):
		pulse = value
		set_process(value)
		if not value and panel != null:
			panel.param("shine", -1.0)

var _press := 0.0
var _hover := 0.0
var _time := 0.0
var _tween: Tween


static func create(text: String, paint_name: String = "green", icon_name: String = "", font_size: float = 46.0) -> ToyButton:
	var button := ToyButton.new()
	button._build(text, paint_name, icon_name, font_size)
	return button


static func round_icon(icon_name: String, paint_name: String = "blue", diameter: float = 92.0, tip: String = "") -> ToyButton:
	var button := ToyButton.new()
	button.padding = Vector2.ZERO
	button.min_size = Vector2(diameter, diameter + 8.0)
	button._build("", paint_name, icon_name, diameter * 0.58)
	button.panel.radius = diameter * 0.5
	button.panel.depth = 8.0
	button.panel.border = 5.0
	button.panel.shadow = 14.0
	button.tooltip_text = tip
	return button


func _build(text: String, paint_name: String, icon_name: String, font_size: float) -> void:
	paint = paint_name
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel = ToyPanel.create(paint_name, {"radius": 40.0, "depth": 12.0, "border": 6.0, "gloss": 0.34, "shadow": 18.0})
	add_child(panel)
	Toy.full(panel)
	box = Toy.hbox(font_size * 0.28)
	add_child(box)
	Toy.full(box)
	if icon_name != "":
		icon = Toy.icon(icon_name, font_size * (1.12 if text != "" else 1.0))
		box.add_child(icon)
	if text != "":
		label = Toy.label(text, font_size)
		box.add_child(label)
	set_paint(paint_name)
	set_process(false)
	pressed.connect(func() -> void: Sound.play_sfx("click"))
	button_down.connect(_animate.bind(1.0, 0.05))
	button_up.connect(_animate.bind(0.0, 0.32))
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	focus_entered.connect(_set_hover.bind(true))
	focus_exited.connect(_set_hover.bind(false))


func set_paint(paint_name: String) -> void:
	paint = paint_name
	panel.set_paint(paint_name)
	if label != null:
		var colors: Array = Pal.PAINT[paint_name]
		label.label_settings.font_color = colors[4]
		label.label_settings.outline_color = colors[5]
		label.label_settings.outline_size = int(label.label_settings.font_size * 0.24)


func set_text(value: String) -> void:
	if label != null:
		label.text = value
		update_minimum_size()


func set_icon(icon_name: String) -> void:
	if icon != null:
		icon.texture = Toy.icon_texture(icon_name)


func _get_minimum_size() -> Vector2:
	if box == null:
		return min_size
	var content := box.get_combined_minimum_size()
	var depth := panel.depth
	# Baloo satırları yüksek olduğundan dikey dolgu yazı kutusundan kısılır.
	var text_trim := label.label_settings.font_size * 0.32 if label != null else 0.0
	return Vector2(maxf(min_size.x, content.x + padding.x * 2.0), maxf(min_size.y, content.y - text_trim + padding.y * 2.0 + depth))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		pivot_offset = size * 0.5
		_place()


func _set_hover(value: bool) -> void:
	if disabled:
		value = false
	if value and _hover < 0.5:
		Sound.play_sfx("hover")
	_hover = 1.0 if value else 0.0
	panel.param("bright", 1.08 if value else 1.0)
	panel.param("glow_color", Color(1.0, 0.95, 0.6, 0.85 if value and has_focus() else 0.0))
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * (1.05 if value else 1.0), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate(target: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	var step := _tween.tween_method(_set_press, _press, target, seconds)
	if target < 0.5:
		step.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_press(value: float) -> void:
	_press = value
	panel.param("press", clampf(value, 0.0, 1.0))
	_place()


func _place() -> void:
	if box == null:
		return
	var depth := panel.depth
	box.offset_top = clampf(_press, -0.4, 1.0) * depth
	box.offset_bottom = -depth + clampf(_press, -0.4, 1.0) * depth


func set_enabled(value: bool) -> void:
	disabled = not value
	set_paint(paint if value else paint)
	modulate = Color.WHITE if value else Color(0.78, 0.76, 0.86, 0.75)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value else Control.CURSOR_ARROW


func _process(delta: float) -> void:
	_time += delta
	var beat := 1.0 + 0.028 * sin(_time * 3.6)
	if _hover < 0.5 and _press < 0.05:
		scale = scale.lerp(Vector2.ONE * beat, minf(1.0, delta * 10.0))
	var cycle := fposmod(_time, 2.8) / 0.9
	panel.param("shine", cycle if cycle <= 1.0 else -1.0)
