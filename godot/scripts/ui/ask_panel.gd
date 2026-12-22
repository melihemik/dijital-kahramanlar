class_name AskPanel
extends Control
## Sorunun yazılı hâli: anlatıcı okurken üstte durur, yanındaki hoparlöre dokununca yeniden okunur.

signal listen

const WIDEST := 1240.0

var _card: Control
var _text := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)


func ask(text: String, paint: String = "cream", letters: float = 56.0) -> void:
	if text == _text and is_instance_valid(_card):
		return
	leave()
	_text = text
	var row := Toy.hbox(26)
	row.add_child(Toy.icon("ask", 118))
	var size_now := letters
	if Toy.widest_line(text, letters) > WIDEST * 1.55:
		size_now = letters * 0.86
	var label := Toy.label(Toy.balance(text, WIDEST, size_now), size_now, Pal.PAINT[paint][4])
	label.label_settings.line_spacing = -size_now * 0.36
	row.add_child(label)
	_card = Toy.card(row, paint, Vector2(36, 2), {"radius": 54.0, "depth": 11.0, "border": 6.0})
	add_child(_card)
	var side := _card.get_combined_minimum_size()
	_card.size = side
	_card.pivot_offset = Vector2(side.x * 0.5, 0)
	_card.position = Vector2(-side.x * 0.5, 158.0 + Safe.margins(self).y - Safe.LEAST.y)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.gui_input.connect(_on_input)
	_card.scale = Vector2(0.7, 0.001)
	var tween := _card.create_tween()
	tween.tween_interval(0.1)
	tween.tween_property(_card, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Toy.bump(_card, 1.05, 0.3)
		listen.emit()


func leave() -> void:
	_text = ""
	if is_instance_valid(_card):
		var old := _card
		var fade := old.create_tween()
		fade.tween_property(old, "scale", Vector2(1.04, 0.001), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		fade.tween_callback(old.queue_free)
	_card = null
