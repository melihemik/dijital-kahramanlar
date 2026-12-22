class_name TipCard
extends Control
## Dijital öğüt kartı: çıkartma resmi, başlık ve kısa cümle. Dokununca sesli okunur.

var tip: Dictionary
var _face: Control
var _picture: TextureRect


static func create(info: Dictionary, width: float, is_new: bool = false) -> TipCard:
	var card := TipCard.new()
	card.tip = info
	card._build(width, is_new)
	return card


func _build(width: float, is_new: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Toy.hbox(30, BoxContainer.ALIGNMENT_BEGIN)
	var medal := ToyPanel.create("yellow" if is_new else "white", {"radius": 46.0, "depth": 10.0, "border": 7.0, "shadow": 10.0, "gloss": 0.15})
	medal.custom_minimum_size = Vector2(196, 206)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_picture = Toy.icon(String(tip.icon), 150)
	_picture.position = Vector2(23, 20)
	medal.add_child(_picture)
	row.add_child(medal)
	var words := Toy.vbox(-6)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var room := width - 196.0 - 30.0 - 88.0
	var head := Toy.label(String(tip.title), 54, Color("#7a3df0"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(head)
	var body := Toy.wrapped(String(tip.text), 42, Pal.INK, room)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.label_settings.line_spacing = -16
	words.add_child(body)
	row.add_child(words)
	_face = Toy.card(row, "cream", Vector2(44, 18), {"radius": 52.0})
	add_child(_face)
	_fit(width)
	# Satırlara bölünen yazının boyu ancak yerleşince bilinir; kart ona göre uzar.
	_face.minimum_size_changed.connect(_fit.bind(width))
	Toy.full(_face)
	if is_new:
		var flag := Toy.card(Toy.title("YENİ!", 40, Color.WHITE, Color("#850c2b"), 0.24), "red", Vector2(26, -8), {"radius": 30.0, "depth": 6.0, "border": 5.0, "shadow": 8.0})
		add_child(flag)
		var flag_side := flag.get_combined_minimum_size()
		flag.size = flag_side
		flag.pivot_offset = flag_side * 0.5
		flag.position = Vector2(-18, -26)
		flag.rotation = -0.12
	var touch := Button.new()
	touch.flat = true
	touch.focus_mode = Control.FOCUS_NONE
	Toy.full(touch)
	touch.pressed.connect(read)
	add_child(touch)


func _fit(width: float) -> void:
	var side := _face.get_combined_minimum_size()
	side.x = maxf(side.x, width)
	if side.is_equal_approx(custom_minimum_size):
		return
	custom_minimum_size = side
	size = side
	pivot_offset = side * 0.5


func read() -> void:
	Toy.bump(_picture, 1.25, 0.5)
	Voice.say("tip_" + String(tip.id))
