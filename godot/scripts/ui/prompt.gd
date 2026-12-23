class_name Prompt
extends Control
## Oyun sırasında tek satırlık yönlendirme: "Beni izle!", "Hangi bardakta?" gibi.
## Yazı değişince hap biçimli panel zıplayarak yenilenir.

var top := 158.0
var _card: Control
var _text := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)


func say(text: String, paint: String = "cream", icon_name: String = "", letters: float = 56.0) -> void:
	if text == _text:
		return
	_text = text
	if is_instance_valid(_card):
		var old := _card
		var fade := old.create_tween()
		fade.tween_property(old, "scale", Vector2(1.05, 0.001), 0.12)
		fade.tween_callback(old.queue_free)
	_card = null
	if text == "":
		return
	var row := Toy.hbox(20)
	if icon_name != "":
		row.add_child(Toy.icon(icon_name, letters * 1.5))
	var colors: Array = Pal.PAINT[paint]
	var label := Toy.label(text, letters, colors[4])
	if paint != "cream" and paint != "white":
		label.label_settings.outline_color = colors[5]
		label.label_settings.outline_size = int(letters * 0.24)
	row.add_child(label)
	_card = Toy.card(row, paint, Vector2(46, 0), {"radius": 50.0, "depth": 10.0, "border": 6.0})
	add_child(_card)
	var side := _card.get_combined_minimum_size()
	_card.size = side
	_card.pivot_offset = side * 0.5
	_card.position = Vector2(-side.x * 0.5, top + Safe.margins(self).y - Safe.LEAST.y)
	_card.scale = Vector2(0.6, 0.001)
	var tween := _card.create_tween()
	tween.tween_interval(0.1)
	tween.tween_property(_card, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
