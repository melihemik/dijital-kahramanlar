class_name PixelButton
extends BaseButton
## Web sürümündeki .pixel-button: basamaklı sekizgen, mürekkep çerçeve, iç gölgeler,
## üzerine gelince (3,3) kayma ve daha açık dolgu.

const SIZES := {
	"normal": {"corner": 22.0, "step": 8.0, "min": Vector2(0, 62), "pad": Vector2(30, 16), "font": 32},
	"start": {"corner": 28.0, "step": 10.0, "min": Vector2(260, 92), "pad": Vector2(52, 24), "font": 48},
	"small": {"corner": 16.0, "step": 6.0, "min": Vector2(148, 54), "pad": Vector2(20, 12), "font": 22},
	"tiny": {"corner": 12.0, "step": 5.0, "min": Vector2(92, 44), "pad": Vector2(12, 10), "font": 18},
	"icon": {"corner": 8.0, "step": 3.0, "min": Vector2(48, 48), "pad": Vector2.ZERO, "font": 0},
}

const PLAY_ICON := [
	Rect2(2, 1, 2, 14), Rect2(4, 2, 2, 12), Rect2(6, 3, 2, 10), Rect2(8, 4, 2, 8),
	Rect2(10, 5, 2, 6), Rect2(12, 6, 2, 4), Rect2(14, 7, 2, 2),
]
const RESET_ICON := [
	Rect2(9, 1, 2, 6), Rect2(11, 2, 2, 4), Rect2(13, 3, 2, 2), Rect2(4, 2, 5, 2),
	Rect2(2, 4, 2, 2), Rect2(1, 6, 2, 4), Rect2(2, 10, 2, 2), Rect2(4, 12, 6, 2),
	Rect2(10, 10, 2, 2), Rect2(11, 7, 2, 3),
]

var text := "":
	set(value):
		text = value
		update_minimum_size()
		queue_redraw()
var size_kind := "normal"
var palette := "red":
	set(value):
		palette = value
		queue_redraw()
var icon_name := ""
var uppercase := true
var font_size := 32
var corner := 22.0
var step := 8.0
var min_box := Vector2(0, 62)
var pad := Vector2(30, 16)
var pulse := false
## Animasyonlar için içerik (yazı/ikon) kaydırma ve saydamlığı.
var text_offset := Vector2.ZERO
var text_alpha := 1.0
var icon_offset := Vector2.ZERO
var icon_alpha := 1.0
var icon_scale := 1.0
var show_icon_with_text := false
## Basılı görünümü zorla (ör. giriş animasyonu).
var force_pressed_look := false
## Metin sığmazsa kelime kelime alt satıra geçer (CSS'teki gibi buton yüksekliği büyür).
var wrap_text := false
## En küçük genişlik yalnızca min_box.x (CSS grid minmax(0, 1fr) sütunları için).
var compact := false

var _pulse_up := false
var _icon_angle := 0.0


static func create(label: String, kind: String = "normal", palette_name: String = "red") -> PixelButton:
	var button := PixelButton.new()
	button.configure(label, kind, palette_name)
	return button


static func icon_button(icon: String, palette_name: String, tooltip: String = "") -> PixelButton:
	var button := PixelButton.new()
	button.configure("", "icon", palette_name)
	button.icon_name = icon
	button.tooltip_text = tooltip
	return button


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func configure(label: String, kind: String, palette_name: String) -> PixelButton:
	var spec: Dictionary = SIZES.get(kind, SIZES.normal)
	size_kind = kind
	corner = spec.corner
	step = spec.step
	min_box = spec.min
	pad = spec.pad
	font_size = spec.font
	pulse = kind == "start"
	palette = palette_name
	text = label
	set_process(pulse or kind == "icon")
	return self


func set_font_size(value: int) -> PixelButton:
	font_size = value
	update_minimum_size()
	queue_redraw()
	return self


func _display_text() -> String:
	return UI.tr_upper(text) if uppercase else text


func _get_minimum_size() -> Vector2:
	if size_kind == "icon":
		return min_box
	if compact:
		var height := min_box.y
		if wrap_text and size.x > 0.0:
			var lines := _wrapped_lines(font_size, maxf(10.0, size.x - pad.x * 2.0))
			height = maxf(height, lines.size() * font_size + pad.y * 2.0)
		return Vector2(min_box.x, height)
	var font := UI.font()
	var text_size := font.get_string_size(_display_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	return Vector2(maxf(min_box.x, ceilf(text_size.x) + pad.x * 2.0), maxf(min_box.y, font_size + pad.y * 2.0))


func _process(delta: float) -> void:
	if pulse:
		var up := fmod(Time.get_ticks_msec() / 1000.0, 1.4) >= 0.7
		if up != _pulse_up:
			_pulse_up = up
			queue_redraw()
	if icon_name == "reset":
		var mode := get_draw_mode()
		var target := 0.0
		if mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED:
			target = PI
		elif mode == DRAW_HOVER:
			target = PI / 4.0
		if not is_equal_approx(target, _icon_angle):
			_icon_angle = move_toward(_icon_angle, target, delta * PI / 0.2)
			queue_redraw()


static func octagon(rect: Rect2, c: float, s: float) -> PackedVector2Array:
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.end.x
	var y1 := rect.end.y
	c = minf(c, minf(rect.size.x, rect.size.y) * 0.5)
	s = minf(s, c)
	return PackedVector2Array([
		Vector2(x0 + c, y0), Vector2(x1 - c, y0), Vector2(x1 - c, y0 + s), Vector2(x1 - s, y0 + s),
		Vector2(x1 - s, y0 + c), Vector2(x1, y0 + c), Vector2(x1, y1 - c), Vector2(x1 - s, y1 - c),
		Vector2(x1 - s, y1 - s), Vector2(x1 - c, y1 - s), Vector2(x1 - c, y1), Vector2(x0 + c, y1),
		Vector2(x0 + c, y1 - s), Vector2(x0 + s, y1 - s), Vector2(x0 + s, y1 - c), Vector2(x0, y1 - c),
		Vector2(x0, y0 + c), Vector2(x0 + s, y0 + c), Vector2(x0 + s, y0 + s), Vector2(x0 + c, y0 + s),
	])


func _draw_clipped(shape: PackedVector2Array, rects: Array, color: Color) -> void:
	for rect in rects:
		var r: Rect2 = rect
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		for piece in Geometry2D.intersect_polygons(shape, poly):
			if piece.size() >= 3:
				draw_colored_polygon(piece, color)


func _draw_gloss(shape: PackedVector2Array, inner: Rect2, alpha: float) -> void:
	var bottom := inner.position.y + inner.size.y * 0.42
	var band := PackedVector2Array([
		inner.position, Vector2(inner.end.x, inner.position.y),
		Vector2(inner.end.x, bottom), Vector2(inner.position.x, bottom),
	])
	for piece in Geometry2D.intersect_polygons(shape, band):
		if piece.size() < 3:
			continue
		var colors := PackedColorArray()
		for point in piece:
			var t := clampf((point.y - inner.position.y) / maxf(1.0, bottom - inner.position.y), 0.0, 1.0)
			colors.append(Color(1.0, 0.953, 0.875, alpha * (1.0 - t)))
		draw_polygon(piece, colors)


func _draw() -> void:
	var mode := get_draw_mode()
	var active := not disabled and (force_pressed_look or mode == DRAW_HOVER or mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED)
	var offset := Vector2(3, 3) if active else Vector2.ZERO
	if pulse and not active and _pulse_up:
		offset.y -= 4.0
	var colors: Array = Pal.BUTTONS.get(palette, Pal.BUTTONS.red)
	var fill: Color = colors[1] if active else colors[0]
	var dark: Color = colors[2]
	var rect := Rect2(offset, size)
	var ink := Pal.INK
	var content_alpha := 0.7 if disabled else 1.0
	if disabled:
		ink = Pal.with_alpha(ink, 0.7)
		fill = Pal.with_alpha(fill, 0.7)
		dark = Pal.with_alpha(dark, 0.7)
	draw_colored_polygon(octagon(rect, corner, step), ink)
	var inner := rect.grow(-7.0)
	if inner.size.x > 4.0 and inner.size.y > 4.0:
		var shape := octagon(inner, corner, step)
		draw_colored_polygon(shape, fill)
		_draw_gloss(shape, inner, (0.26 if active else 0.22) * content_alpha)
		_draw_clipped(shape, [
			Rect2(inner.position, Vector2(inner.size.x, 6)),
			Rect2(inner.position + Vector2(0, 6), Vector2(6, inner.size.y - 6)),
		], Color(1.0, 0.953, 0.875, 0.22 * content_alpha))
		_draw_clipped(shape, [
			Rect2(inner.end.x - 8.0, inner.position.y, 8.0, inner.size.y),
			Rect2(inner.position.x, inner.end.y - 8.0, inner.size.x - 8.0, 8.0),
		], dark)
	var center := rect.get_center()
	if icon_name != "" and (size_kind == "icon" or show_icon_with_text):
		_draw_icon(center + icon_offset, dark, content_alpha * icon_alpha)
	if text != "" and size_kind != "icon":
		_draw_label(center + text_offset, dark, content_alpha * text_alpha)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and wrap_text and compact:
		update_minimum_size()


func _wrapped_lines(fs: int, available: float) -> PackedStringArray:
	var font := UI.font()
	var lines := PackedStringArray()
	var current := ""
	for word in _display_text().split(" ", false):
		var candidate := word if current == "" else current + " " + word
		if current != "" and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > available:
			lines.append(current)
			current = word
		else:
			current = candidate
	if current != "":
		lines.append(current)
	return lines


func _draw_label(center: Vector2, shadow: Color, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var font := UI.font()
	var label := _display_text()
	var fs := font_size
	var available := maxf(10.0, size.x - pad.x * 2.0)
	if wrap_text:
		var lines := _wrapped_lines(fs, available)
		if lines.size() > 1:
			var widest := 0.0
			for line in lines:
				widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
			if widest > available:
				fs = maxi(10, int(floor(fs * available / widest)))
			var shadow_color := Pal.with_alpha(shadow, shadow.a * alpha)
			for i in lines.size():
				var line_width := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var line_center := center.y + (i - (lines.size() - 1) * 0.5) * fs
				var line_pos := Vector2(center.x - line_width * 0.5, line_center + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
				draw_string(font, line_pos + Vector2(3, 3), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, shadow_color)
				draw_string(font, line_pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.with_alpha(Pal.FG, alpha))
			return
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if width > available and size_kind != "start":
		fs = maxi(10, int(floor(fs * available / width)))
		width = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var baseline := center.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
	var pos := Vector2(center.x - width * 0.5, baseline)
	draw_string(font, pos + Vector2(3, 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.with_alpha(shadow, shadow.a * alpha))
	draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.with_alpha(Pal.FG, alpha))


func _draw_icon(center: Vector2, _shadow: Color, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var fg := Pal.with_alpha(Pal.FG, alpha)
	match icon_name:
		"play":
			var unit := 38.0 / 16.0 * icon_scale
			draw_set_transform(center - Vector2(8, 8) * unit, 0.0, Vector2(unit, unit))
			for r in PLAY_ICON:
				draw_rect(r, fg)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"reset":
			var unit := 22.0 / 16.0
			var xform := Transform2D(_icon_angle, center) * Transform2D(0.0, Vector2(unit, unit), 0.0, -Vector2(8, 8) * unit)
			draw_set_transform_matrix(xform)
			var shadow_offset := Vector2(1, 1) / unit
			for r in RESET_ICON:
				draw_rect(Rect2(r.position + shadow_offset, r.size), Color(0, 0, 0, 0.3 * alpha))
			for r in RESET_ICON:
				draw_rect(r, fg)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"gear":
			UI.draw_gear(self, center, 12.0, fg)
		"close":
			var unit := 3.0
			draw_set_transform(center - Vector2(8, 8) * unit * 0.5, 0.0, Vector2(unit, unit) * 0.5)
			for i in 8:
				draw_rect(Rect2(i * 2, i * 2, 4, 2), fg)
				draw_rect(Rect2(12 - i * 2, i * 2, 4, 2), fg)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
