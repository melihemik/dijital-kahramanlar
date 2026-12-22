class_name GiftBox
extends Control
## Yeni şapka kutlaması: hediye kutusu sallanır, açılır, içinden şapka çıkar.

signal closed(wear_now: bool)

var _hat := ""


static func create(hat: String) -> GiftBox:
	var box := GiftBox.new()
	box._hat = hat
	return box


func _ready() -> void:
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var glass := ColorRect.new()
	Toy.full(glass)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frost := ShaderMaterial.new()
	frost.shader = load("res://shaders/frost.gdshader")
	frost.set_shader_parameter("amount", 0.0)
	glass.material = frost
	add_child(glass)
	create_tween().tween_method(func(t: float) -> void: frost.set_shader_parameter("amount", t), 0.0, 1.0, 0.35)
	var middle := get_viewport().get_visible_rect().size * 0.5
	var gift := Toy.icon("gift", 420)
	gift.position = middle - Vector2(210, 260)
	add_child(gift)
	Toy.pop_in(gift, 0.1, 0.6)
	Sound.play_sfx("lift")
	var shake := gift.create_tween()
	shake.tween_interval(0.75)
	for i in 7:
		shake.tween_property(gift, "rotation", 0.12 * (1 if i % 2 == 0 else -1), 0.07)
	shake.tween_property(gift, "rotation", 0.0, 0.05)
	shake.tween_callback(_open.bind(gift, middle))


func _open(gift: Control, middle: Vector2) -> void:
	Sound.play_sfx("unlock")
	Sound.play_sfx("tada", 1.1, -2.0)
	Sound.buzz(60)
	Toy.pop_out(gift, 0.2)
	Confetti.burst(self, [[middle, Vector2(-0.5, -1)], [middle, Vector2(0.5, -1)]], 110, 1300)
	var info := Wardrobe.info(_hat)
	var word := PopText.rainbow("YENİ ŞAPKA!", 150)
	word.wave = true
	word.center_at(middle + Vector2(0, -350))
	add_child(word)
	word.pop_in(0.1)
	var picture := Toy.icon("hat_" + _hat, 400)
	picture.position = middle - Vector2(200, 240)
	add_child(picture)
	Toy.pop_in(picture, 0.05, 0.7)
	var title := Toy.title(String(info.get("title", "")), 76, Color.WHITE, Pal.INK, 0.22)
	title.size = Vector2(1200, 110)
	title.pivot_offset = title.size * 0.5
	title.position = middle + Vector2(-600, 170)
	add_child(title)
	Toy.pop_in(title, 0.35)
	var row := Toy.hbox(34)
	row.size = Vector2(1200, 170)
	row.position = middle + Vector2(-600, 300)
	add_child(row)
	var later := ToyButton.create("SONRA", "purple", "", 60)
	var wear := ToyButton.create("ŞİMDİ TAK", "green", "check", 60)
	for button: ToyButton in [later, wear]:
		button.padding = Vector2(50, 20)
		row.add_child(button)
	Toy.pop_in(later, 0.7)
	Toy.pop_in(wear, 0.8)
	later.pressed.connect(_close.bind(false))
	wear.pressed.connect(_close.bind(true))
	Voice.say("hat")


func _close(wear_now: bool) -> void:
	closed.emit(wear_now)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
