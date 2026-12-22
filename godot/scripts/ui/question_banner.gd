class_name QuestionBanner
extends Control
## Süre kadranının altında asılı soru afişi. Soru değişince döner gibi kapanıp açılır.

const TOP := 166.0

var max_width := 1240.0
var font_size := 46.0
var bottom := 0.0

var _holder: Control
var _panel: ToyPanel
var _label: Label
var _badge: ToyPanel
var _paint := "blue"
var _tween: Tween
var _shake: Tween


static func create(paint: String, width: float = 1240.0, letters: float = 46.0) -> QuestionBanner:
	var banner := QuestionBanner.new()
	banner._paint = paint
	banner.max_width = width
	banner.font_size = letters
	return banner


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_holder = Control.new()
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_panel = ToyPanel.create("cream", {"radius": 38.0, "depth": 10.0, "border": 7.0, "shadow": 22.0, "gloss": 0.25})
	_holder.add_child(_panel)
	_badge = ToyPanel.create(_paint, {"radius": 24.0, "depth": 7.0, "border": 5.0, "shadow": 8.0})
	_holder.add_child(_badge)
	_badge.size = Vector2(76, 82)
	var mark := Toy.icon("question", 48)
	mark.position = Vector2(14, 12)
	_badge.add_child(mark)
	_label = Toy.label("", font_size, Pal.INK)
	_label.label_settings.line_spacing = -font_size * 0.42
	_holder.add_child(_label)
	_holder.scale = Vector2(1, 0.001)


func _fit(text: String) -> void:
	var broken := Toy.balance(text, max_width - 190.0, font_size)
	var lines := broken.count("\n") + 1
	var box := Vector2(maxf(420.0, Toy.widest_line(broken, font_size) + 190.0), 44.0 + lines * font_size * 1.18 + 10.0)
	_label.text = broken
	_label.size = Vector2.ZERO
	_label.size = Vector2(box.x - 180, box.y)
	_label.position = Vector2(-box.x * 0.5 + 100, (box.y - 10.0 - _label.size.y) * 0.5)
	_panel.position = Vector2(-box.x * 0.5, 0)
	_panel.size = box
	_badge.position = Vector2(-box.x * 0.5 - 16, (box.y - 92) * 0.5)
	_holder.position = Vector2(0, TOP)
	_holder.pivot_offset = Vector2(0, box.y * 0.5)
	bottom = TOP + box.y


## Yeni soruyu gösterir; önceki varsa kapanıp yenisiyle açılır.
func ask(text: String) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if _holder.scale.y > 0.05:
		_tween.tween_property(_holder, "scale", Vector2(1.03, 0.001), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void:
		_holder.visible = true
		_fit(text)
		Sound.play_sfx("swish", 1.1, -8.0)
	)
	_tween.tween_property(_holder, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func leave() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_holder, "scale", Vector2(1.03, 0.001), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_holder.hide)


## Doğru: yeşil parıltı; yanlış: kızarıp sallanma.
func react(good: bool) -> void:
	_panel.param("glow_color", Color(0.35, 1.0, 0.45, 1.0) if good else Color(1.0, 0.25, 0.3, 1.0))
	_panel.param("glow_size", 40.0)
	var tween := create_tween()
	tween.tween_interval(0.45)
	tween.tween_method(func(a: float) -> void:
		_panel.param("glow_color", Color(0.35, 1.0, 0.45, a) if good else Color(1.0, 0.25, 0.3, a))
	, 1.0, 0.0, 0.35)
	if good:
		return
	if _shake != null:
		_shake.kill()
	_shake = create_tween()
	_shake.tween_method(func(t: float) -> void:
		_holder.position.x = sin(t * 44.0) * 16.0 * (1.0 - t)
	, 0.0, 1.0, 0.45)
