class_name RingGauge
extends Control
## Yuvarlak gösterge: ortada simge, çevresinde yeşilden kırmızıya dolan halka.
## Solucanın göz yorgunluğu ve doktorun ısı ölçümü bunu kullanır.

var value := 0.0
var alarm := 0.72
## true: dolu olması iyidir (kalan kalkan süresi gibi); azaldıkça kızarır.
var good_when_full := false

var _shown := 0.0
var _time := 0.0
var _picture: TextureRect
var _side := 210.0


static func create(icon_name: String, side: float = 210.0) -> RingGauge:
	var gauge := RingGauge.new()
	gauge._side = side
	gauge.custom_minimum_size = Vector2(side, side)
	gauge.size = gauge.custom_minimum_size
	gauge.pivot_offset = gauge.size * 0.5
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge._picture = Toy.icon(icon_name, side * 0.58)
	gauge._picture.position = Vector2.ONE * side * 0.21
	gauge.add_child(gauge._picture)
	return gauge


## Güvenli alanın sağ alt köşesine yerleştirir; sol alt köşe yönlendirme kolunundur.
func in_corner(parent: Control) -> RingGauge:
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(self)
	parent.add_child(Safe.fit(area))
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -_side - 6
	offset_top = -_side - 6
	offset_right = -6
	offset_bottom = -6
	return self


func set_icon(icon_name: String) -> void:
	_picture.texture = Assets.picture(icon_name)


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, clampf(value, 0.0, 1.0), delta * 1.4)
	var hot := smoothstep(alarm - 0.1, 1.0, 1.0 - _shown if good_when_full else _shown)
	rotation = sin(_time * 26.0) * 0.06 * hot
	scale = Vector2.ONE * (1.0 + 0.05 * hot * sin(_time * 9.0))
	queue_redraw()


func _draw() -> void:
	var middle := size * 0.5
	var r := _side * 0.5
	draw_circle(middle + Vector2(0, 8), r, Color(0.1, 0.05, 0.25, 0.28), true, -1.0, true)
	draw_circle(middle, r, Color.WHITE, true, -1.0, true)
	draw_circle(middle, r * 0.93, Pal.INK, true, -1.0, true)
	draw_circle(middle, r * 0.71, Color("#fff7e6"), true, -1.0, true)
	var level := 1.0 - _shown if good_when_full else _shown
	var color := Color("#39d36a").lerp(Color("#ffc72e"), smoothstep(0.25, 0.55, level)).lerp(Color("#ff3f55"), smoothstep(0.6, 0.85, level))
	if _shown > 0.01:
		draw_arc(middle, r * 0.82, -PI * 0.5, -PI * 0.5 + TAU * _shown, 72, color, r * 0.17, true)
