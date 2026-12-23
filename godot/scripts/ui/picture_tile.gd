class_name PictureTile
extends BaseButton
## Resimli seçim karosu: simge, ad, isteğe bağlı yıldızlar, kilit ve "yeni" işareti.
## Oyun listesi, dolap ve yapboz resimleri bunu kullanır.

var panel: ToyPanel
var picture: TextureRect
var caption: Label
var paint := "white"
## Seçili karo altın çerçeveyle durur.
var chosen := false:
	set(value):
		chosen = value
		_refresh()

var _side := Vector2(300, 260)
var _tween: Tween


static func create(icon_name: String, text: String, paint_name: String, side: Vector2, font_size: float = 40.0) -> PictureTile:
	var tile := PictureTile.new()
	tile.paint = paint_name
	tile._side = side
	tile._build(icon_name, text, font_size)
	return tile


func _build(icon_name: String, text: String, font_size: float) -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = _side
	size = _side
	pivot_offset = _side * 0.5
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel = ToyPanel.create(paint, {"radius": 46.0, "depth": 11.0, "border": 7.0, "gloss": 0.25, "shadow": 14.0})
	add_child(panel)
	Toy.full(panel)
	var room := _side.y - (font_size * 1.15 if text != "" else 0.0) - 40.0
	picture = Toy.icon(icon_name, room)
	picture.position = Vector2((_side.x - room) * 0.5, 12)
	add_child(picture)
	if text != "":
		caption = Toy.title(text, font_size, Color.WHITE, Pal.outline(paint), 0.22)
		caption.size = Vector2(_side.x, font_size * 1.6)
		caption.position = Vector2(0, _side.y - font_size * 1.6 - 13.0)
		add_child(caption)
	button_down.connect(_squeeze.bind(0.93, 0.06))
	button_up.connect(_squeeze.bind(1.0, 0.35))
	pressed.connect(func() -> void: Sound.play_sfx("click"))


func _squeeze(target: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * target, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Üst kenara dizilen küçük yıldızlar (kazanılan / 3).
func add_stars(earned: int) -> void:
	var row := Toy.hbox(-6)
	row.size = Vector2(_side.x, 54)
	row.position = Vector2(0, -20)
	for i in 3:
		row.add_child(Toy.icon("star" if i < earned else "star_off", 54))
	add_child(row)


## Kilitli: resim karanlık siluete döner, altta gereken yıldız yazar.
func lock(price: int) -> void:
	picture.modulate = Color(0.16, 0.09, 0.34, 0.42)
	if caption != null:
		caption.visible = false
	var row := Toy.hbox(6)
	row.size = Vector2(_side.x, 64)
	row.position = Vector2(0, _side.y - 82)
	row.add_child(Toy.icon("star", 52))
	row.add_child(Toy.title(str(price), 46, Color.WHITE, Pal.INK, 0.24))
	add_child(row)
	var pad := Toy.icon("lock", 70)
	pad.position = Vector2(_side.x - 78, 4)
	add_child(pad)


func add_new_mark() -> void:
	var dot := NewMark.new()
	dot.position = Vector2(_side.x - 26, 22)
	add_child(dot)


func _refresh() -> void:
	if panel == null:
		return
	panel.border = 13.0 if chosen else 7.0
	panel.set_paint(paint)
	panel.refresh()
	if chosen:
		var colors: Array = Pal.PAINT[paint]
		panel.set_colors(colors[0], colors[1], colors[2], Pal.GOLD)
