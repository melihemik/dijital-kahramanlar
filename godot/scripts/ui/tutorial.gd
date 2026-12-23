class_name Tutorial
extends Control
## Bir oyuna ilk kez girilince açılan öğretici: her adımda küçük bir sahne ne yapılacağını gösterir,
## anlatıcı cümleyi okur. Hazırlık kartındaki soru işaretiyle yeniden açılabilir.

signal closed

var step := 0

var _game := ""
var _glass: ShaderMaterial
var _card: Control
var _holder: Control
var _stage: HowToStage
var _words: Label
var _dots: Control
var _next: ToyButton
var _done := false


static func create(game_id: String) -> Tutorial:
	var tutorial := Tutorial.new()
	tutorial._game = game_id
	tutorial.name = "Tutorial"
	return tutorial


func _ready() -> void:
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_glass = Frost.cover(self, 0.3)
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Safe.fit(area))
	var middle := Toy.vbox(18)
	area.add_child(middle)
	Toy.full(middle)
	var column := Toy.vbox(4)
	_holder = Control.new()
	_holder.custom_minimum_size = HowToStage.SIDE
	_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_holder)
	_words = Toy.label("", 52, Pal.INK)
	_words.custom_minimum_size = Vector2(1160, 168)
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.label_settings.line_spacing = -14
	column.add_child(_words)
	_dots = Dots.new()
	_dots.custom_minimum_size = Vector2(300, 40)
	_dots.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_dots)
	_card = Toy.card(column, "cream", Vector2(50, 26), {"radius": 64.0, "depth": 14.0})
	_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	middle.add_child(_card)
	_next = ToyButton.create("DEVAM", "green", "right", 84)
	_next.name = "Next"
	_next.padding = Vector2(90, 18)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_next.pressed.connect(forward)
	middle.add_child(_next)
	for item: Array in [["Close", "close", "purple", 0.0, close], ["Again", "speaker", "blue", 152.0, _speak]]:
		var button := ToyButton.round_icon(String(item[1]), String(item[2]), 124)
		button.name = item[0]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(item[4])
		area.add_child(button)
		button.size = button.get_combined_minimum_size()
		button.position = Vector2(0, item[3])
		Toy.pop_in(button, 0.25)
	Toy.pop_in(_card, 0.1)
	Toy.pop_in(_next, 0.35)
	Sound.play_sfx("bubble")
	_show()


func _show() -> void:
	var steps := HowTo.of(_game)
	if _stage != null:
		var old := _stage
		Toy.pop_out(old, 0.18).finished.connect(old.queue_free)
	_stage = HowToStage.create(steps[step])
	_stage.pivot_offset = HowToStage.SIDE * 0.5
	_holder.add_child(_stage)
	Toy.pop_in(_stage, 0.16 if step > 0 else 0.3, 0.4, 0.7)
	_words.text = Toy.balance(String(Content.file("lines").get(HowTo.line(_game, step), "")), 1150, 52)
	_dots.count = steps.size()
	_dots.at = step
	_dots.queue_redraw()
	_next.pulse = false
	if step == steps.size() - 1:
		_next.set_text("TAMAM")
		_next.set_icon("check")
	_speak()


func _speak() -> void:
	var seconds := Voice.say(HowTo.line(_game, step))
	var now := step
	get_tree().create_timer(seconds + 0.6, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and not _done and step == now:
			_next.pulse = true
	)


func forward() -> void:
	if _done:
		return
	if step + 1 < HowTo.of(_game).size():
		step += 1
		_show()
	else:
		close()


## Atlayan çocuğa da bir daha kendiliğinden gösterilmez; soru işareti hep yerindedir.
func close() -> void:
	if _done:
		return
	_done = true
	Voice.stop()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for button: ToyButton in find_children("*", "BaseButton", true, false):
		button.disabled = true
		Toy.pop_out(button, 0.2)
	Toy.pop_out(_card, 0.24)
	Frost.clear(self, _glass, 0.3)
	closed.emit()
	get_tree().create_timer(0.34, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free()
	)


class Dots extends Control:
	var count := 1
	var at := 0

	func _draw() -> void:
		for i in count:
			var spot := size * 0.5 + Vector2((i - (count - 1) * 0.5) * 48.0, 0)
			draw_circle(spot, 15.0 if i == at else 10.0, Pal.PAINT.orange[1] if i == at else Color("#d9c49a"), true, -1.0, true)
