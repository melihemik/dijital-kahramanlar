class_name TrueFalseBar
extends Control
## Ekranın altından yükselen Doğru/Yanlış soru çubuğu: geri sayan halka, soru ve iki büyük düğme.

signal chosen(answer: String)

const HEIGHT := 184.0

var seconds := 10.0

var _panel: ToyPanel
var _label: Label
var _ring: Ring
var _buttons: Array[ToyButton] = []
var _open := false
var _tween: Tween


class Ring extends Control:
	var fraction := 1.0
	var text := "10"

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		var color := Pal.GREEN.lerp(Pal.RED, clampf(1.25 - fraction * 1.5, 0.0, 1.0))
		draw_circle(c, r, Pal.INK, true, -1.0, true)
		draw_arc(c, r - 11.0, 0, TAU, 60, Color("#4a3a8f"), 12.0, true)
		if fraction > 0.004:
			draw_arc(c, r - 11.0, -PI * 0.5, -PI * 0.5 + TAU * fraction, 60, color, 12.0, true)
		var font := Toy.BOLD
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
		draw_string(font, c + Vector2(-wide * 0.5, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color.WHITE)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -HEIGHT - 26
	offset_bottom = -26
	offset_left = 40
	offset_right = -40
	_panel = ToyPanel.create("cream", {"radius": 46.0, "depth": 13.0, "border": 7.0, "shadow": 26.0})
	add_child(_panel)
	Toy.full(_panel)
	_ring = Ring.new()
	_ring.position = Vector2(30, 24)
	_ring.size = Vector2(120, 120)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_ring)
	for item: Array in [["DOĞRU", "green", "check", -606], ["YANLIŞ", "red", "close", -318]]:
		var button := ToyButton.create(item[0], item[1], item[2], 42)
		button.focus_mode = Control.FOCUS_NONE
		_panel.add_child(button)
		button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		button.offset_left = item[3]
		button.offset_right = float(item[3]) + 276
		button.offset_top = 26
		button.offset_bottom = 146
		var answer := "Doğru" if item[0] == "DOĞRU" else "Yanlış"
		button.pressed.connect(func() -> void:
			if _open:
				chosen.emit(answer)
		)
		_buttons.append(button)
	_label = Toy.label("", 42, Pal.INK)
	_label.label_settings.line_spacing = -18
	_panel.add_child(_label)
	visible = false


func ask(text: String) -> void:
	var room := size.x - 170.0 - 640.0
	var letters := 44.0
	var broken := text
	while letters > 26.0:
		_label.label_settings.font_size = int(letters)
		broken = Toy.balance(text, room, letters)
		if broken.count("\n") < 2 or letters < 34.0 and broken.count("\n") < 3:
			break
		letters -= 2.0
	_label.label_settings.line_spacing = -letters * 0.42
	_label.text = broken
	_label.size = Vector2.ZERO
	_label.size = Vector2(room, 0)
	_label.position = Vector2(170, (HEIGHT - 13.0 - _label.size.y) * 0.5)
	set_left(1.0)
	_open = true
	visible = true
	if _tween != null:
		_tween.kill()
	_panel.position.y = HEIGHT + 80.0
	_tween = create_tween()
	_tween.tween_property(_panel, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.play_sfx("rise", 1.0, -4.0)


## Kalan süre oranı (1 -> 0).
func set_left(fraction: float) -> void:
	_ring.fraction = clampf(fraction, 0.0, 1.0)
	_ring.text = str(ceili(_ring.fraction * seconds))
	_ring.queue_redraw()


func leave() -> void:
	if not _open:
		return
	_open = false
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel, "position:y", HEIGHT + 80.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)
