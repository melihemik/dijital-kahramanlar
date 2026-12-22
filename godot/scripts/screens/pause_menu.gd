class_name PauseMenu
extends Control
## Duraklatma: arkada oyun buzlu görünür. closed sinyali seçilen eylemi taşır: resume, restart, planet.
## leaving() ile gezegendeki çıkış sorusu olur (eylem: leave ya da resume).

signal closed(action: String)

var _title := "DURAKLADI"
## Yazı, renk, simge, eylem, boy
var _choices: Array[Array] = [
	["GEZEGEN", "purple", "planet", "planet", 210.0], ["DEVAM", "green", "play", "resume", 290.0], ["BAŞTAN", "orange", "restart", "restart", 210.0],
]
var _with_sound := true
var _glass: ShaderMaterial
var _content: Control
var _leaving := false


static func leaving() -> PauseMenu:
	var menu := PauseMenu.new()
	menu._title = "ÇIKIYOR MUSUN?"
	menu._choices = [["ÇIK", "purple", "door", "leave", 240.0], ["KAL", "green", "play", "resume", 290.0]]
	menu._with_sound = false
	return menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_glass = Frost.cover(self, 0.28)
	_content = Toy.vbox(46)
	add_child(Safe.fit(_content))
	var title := PopText.create(_title, 150, Color.WHITE, Pal.INK)
	title.wave = true
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(title)
	var row := Toy.hbox(70)
	_content.add_child(row)
	var delay := 0.08
	for item in _choices:
		var side: float = item[4]
		var cell := Toy.vbox(10)
		var button := ToyButton.round_icon(String(item[2]), String(item[1]), side)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(close.bind(String(item[3])))
		cell.add_child(button)
		cell.add_child(Toy.title(String(item[0]), 60, Color.WHITE, Pal.INK, 0.22))
		row.add_child(cell)
		Toy.pop_in(cell, delay, 0.42)
		delay += 0.07
		if item[3] == "resume":
			button.pulse = true
	if _with_sound:
		_add_switches(delay)
	Sound.play_sfx("bubble")
	await get_tree().process_frame
	title.pop_in(0.05)


func _add_switches(delay: float) -> void:
	var switches := Toy.hbox(40)
	_content.add_child(switches)
	for item: Array in [["music", "blue", "music_volume", 0.8], ["speaker", "pink", "sfx_volume", 1.0]]:
		var button := ToyButton.round_icon(String(item[0]), String(item[1]), 132)
		button.pressed.connect(_toggle.bind(button, String(item[2]), float(item[3])))
		_paint(button, String(item[2]))
		switches.add_child(button)
		Toy.pop_in(button, delay, 0.4)
		delay += 0.06


## Müziği ya da efektleri (sesli anlatım açık kalır) tek dokunuşla açıp kapatır.
func _toggle(button: ToyButton, setting: String, loud: float) -> void:
	Quality.set(setting, 0.0 if float(Quality.get(setting)) > 0.0 else loud)
	Quality.save_options()
	Sound.apply_volumes()
	_paint(button, setting)
	Sound.play_sfx("click")


func _paint(button: ToyButton, setting: String) -> void:
	button.modulate = Color.WHITE if float(Quality.get(setting)) > 0.0 else Color(0.72, 0.68, 0.86, 0.62)


func close(action: String = "resume") -> void:
	if _leaving:
		return
	_leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Frost.clear(self, _glass, 0.2)
	var tween := create_tween()
	tween.tween_property(_content, "modulate:a", 0.0, 0.18)
	await tween.finished
	closed.emit(action)
	queue_free()
