class_name PauseMenu
extends Control
## Duraklatma menüsü. closed sinyali seçilen eylemi taşır: resume, restart, settings, title, quit.

signal closed(action: String)

var _on_title := false
var _box: Control
var _shade: ColorRect
var _glass: ShaderMaterial
var _leaving := false


static func create(on_title: bool) -> PauseMenu:
	var menu := PauseMenu.new()
	menu._on_title = on_title
	return menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shade = ColorRect.new()
	_glass = ShaderMaterial.new()
	_glass.shader = preload("res://shaders/frost.gdshader")
	_shade.material = _glass
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(_shade)
	add_child(_shade)
	create_tween().tween_method(_frost, 0.0, 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var center := CenterContainer.new()
	Toy.full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column := Toy.vbox(16)
	var title := PopText.create("ÇIKIYOR MUSUN?" if _on_title else "MOLA!", 92, Color.WHITE, Pal.INK)
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(title)
	column.add_child(Toy.spacer(0, 4))
	var rows: Array = [["DEVAM ET", "green", "play", "resume"], ["TURU YENİLE", "orange", "restart", "restart"], ["AYARLAR", "blue", "gear", "settings"], ["ANA MENÜ", "purple", "home", "title"], ["OYUNDAN ÇIK", "red", "door", "quit"]]
	if _on_title:
		rows = [["OYUNA DÖN", "green", "play", "resume"], ["OYUNDAN ÇIK", "red", "door", "quit"]]
	elif not Game.is_running():
		rows.remove_at(1)
	var delay := 0.08
	for row: Array in rows:
		var button := ToyButton.create(row[0], row[1], row[2], 44)
		button.min_size = Vector2(520, 0)
		button.pressed.connect(close.bind(String(row[3])))
		column.add_child(button)
		Toy.pop_in(button, delay, 0.42)
		delay += 0.055
	_box = Toy.card(column, "cream", Vector2(64, 28), {"radius": 60.0, "depth": 16.0, "border": 8.0, "shadow": 34.0, "pattern": 1, "pattern_alpha": 0.35})
	center.add_child(_box)
	Toy.pop_in(_box, 0.0, 0.42, 0.5)
	Sound.play_sfx("bubble")
	await get_tree().process_frame
	title.pop_in(0.05)
	(column.get_child(2) as Control).grab_focus()


## Arkadaki oyun ne kadar buzlu görünsün (0–1).
func _frost(value: float) -> void:
	_glass.set_shader_parameter("amount", value)


func close(action: String = "resume") -> void:
	if _leaving:
		return
	_leaving = true
	var tween := create_tween().set_parallel(true)
	tween.tween_method(_frost, 1.0, 0.0, 0.22)
	tween.tween_property(_box, "scale", Vector2(0.001, 0.001), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished
	closed.emit(action)
	queue_free()
