class_name UI
## Ortak arayüz yardımcıları: yazı tipi, etiketler, tema, çizim ve yumuşatma fonksiyonları.

const FONT_PATH := "res://assets/fonts/Jersey15-Regular.ttf"
const BG_SHADER := preload("res://shaders/bg_grid.gdshader")

static var _font: Font
static var _theme: Theme


static func font() -> Font:
	if _font == null:
		_font = load(FONT_PATH)
	return _font


## CSS text-transform: uppercase (lang="tr") karşılığı.
static func tr_upper(value: String) -> String:
	return value.replace("i", "İ").replace("ı", "I").to_upper()


static func label(text: String, font_size: float, color: Color = Pal.INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", int(round(font_size)))
	node.add_theme_color_override("font_color", color)
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func wrap_label(text: String, font_size: float, color: Color = Pal.INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var node := label(text, font_size, color, align)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.custom_minimum_size.x = 10
	return node


static func panel(style: StyleBox) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", style)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func full_rect(node: Control) -> Control:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node


static func center_in(parent: Control, child: Control) -> CenterContainer:
	var center := CenterContainer.new()
	full_rect(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(child)
	parent.add_child(center)
	return center


static func vbox(separation: int = 0, align: BoxContainer.AlignmentMode = BoxContainer.ALIGNMENT_BEGIN) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.alignment = align
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func hbox(separation: int = 0, align: BoxContainer.AlignmentMode = BoxContainer.ALIGNMENT_BEGIN) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.alignment = align
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func spacer(min_size: Vector2 = Vector2.ZERO, expand: bool = true) -> Control:
	var node := Control.new()
	node.custom_minimum_size = min_size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node


## Izgaralı bej arka plan (isteğe bağlı sıcak parıltı).
static func background(glow: bool = false) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Pal.BG
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_rect(rect)
	var material := ShaderMaterial.new()
	material.shader = BG_SHADER
	material.set_shader_parameter("glow_enabled", glow)
	rect.material = material
	var update_size := func() -> void:
		material.set_shader_parameter("rect_size", rect.size)
	rect.resized.connect(update_size)
	return rect


static func ink_style(bg: Color, border: float = 5.0, shadow: float = 8.0, padding: Vector2 = Vector2(12, 12)) -> InkBox:
	return InkBox.make(bg, border, shadow, padding)


static func flat_style(bg: Color, border: int = 0, border_color: Color = Pal.INK, radius: int = 0, padding: Vector2 = Vector2(8, 6)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_border_width_all(border)
	style.border_color = border_color
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding.x + border
	style.content_margin_right = padding.x + border
	style.content_margin_top = padding.y + border
	style.content_margin_bottom = padding.y + border
	return style


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 22
	t.set_color("font_color", "Label", Pal.INK)
	var field := flat_style(Pal.PANEL, 3, Pal.INK, 0, Vector2(10, 6))
	var field_focus := flat_style(Color.WHITE, 3, Color("#2d6fb7"), 0, Vector2(10, 6))
	for type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, field)
		t.set_stylebox("focus", type, field_focus)
		t.set_stylebox("read_only", type, field)
		t.set_color("font_color", type, Pal.INK)
		t.set_color("font_placeholder_color", type, Color(0.169, 0.086, 0.075, 0.45))
		t.set_color("caret_color", type, Pal.INK)
		t.set_color("selection_color", type, Color(0.176, 0.435, 0.718, 0.35))
		t.set_font_size("font_size", type, 22)
	var option_normal := flat_style(Pal.PANEL, 3, Pal.INK, 0, Vector2(10, 6))
	var option_hover := flat_style(Color("#ffe9c9"), 3, Pal.INK, 0, Vector2(10, 6))
	t.set_stylebox("normal", "OptionButton", option_normal)
	t.set_stylebox("hover", "OptionButton", option_hover)
	t.set_stylebox("pressed", "OptionButton", option_hover)
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_color("font_color", "OptionButton", Pal.INK)
	t.set_color("font_hover_color", "OptionButton", Pal.INK)
	t.set_color("font_pressed_color", "OptionButton", Pal.INK)
	t.set_font_size("font_size", "OptionButton", 22)
	var popup := flat_style(Pal.PANEL, 3, Pal.INK, 0, Vector2(6, 6))
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("hover", "PopupMenu", flat_style(Color("#ffe07c"), 0, Pal.INK, 0, Vector2(6, 4)))
	t.set_color("font_color", "PopupMenu", Pal.INK)
	t.set_color("font_hover_color", "PopupMenu", Pal.INK)
	t.set_font_size("font_size", "PopupMenu", 22)
	var scroll_bg := flat_style(Color(0.169, 0.086, 0.075, 0.12), 0, Pal.INK, 0, Vector2(4, 4))
	var grabber := flat_style(Color("#8f171b"), 0, Pal.INK, 0, Vector2(6, 6))
	var grabber_hover := flat_style(Color("#d72d2d"), 0, Pal.INK, 0, Vector2(6, 6))
	t.set_stylebox("scroll", "VScrollBar", scroll_bg)
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("grabber_highlight", "VScrollBar", grabber_hover)
	t.set_stylebox("grabber_pressed", "VScrollBar", grabber_hover)
	t.set_stylebox("panel", "TooltipPanel", flat_style(Pal.INK, 0, Pal.INK, 0, Vector2(8, 4)))
	t.set_color("font_color", "TooltipLabel", Pal.FG)
	_theme = t
	return t


## CSS cubic-bezier(x1, y1, x2, y2) zamanlama fonksiyonu.
static func cubic_bezier(t: float, x1: float, y1: float, x2: float, y2: float) -> float:
	t = clampf(t, 0.0, 1.0)
	if t <= 0.0 or t >= 1.0:
		return t
	var u := t
	for i in 8:
		var x := _bezier(u, x1, x2) - t
		var dx := _bezier_derivative(u, x1, x2)
		if absf(x) < 0.0005:
			break
		if absf(dx) < 0.000001:
			break
		u = clampf(u - x / dx, 0.0, 1.0)
	return _bezier(u, y1, y2)


static func _bezier(u: float, p1: float, p2: float) -> float:
	var inv := 1.0 - u
	return 3.0 * inv * inv * u * p1 + 3.0 * inv * u * u * p2 + u * u * u


static func _bezier_derivative(u: float, p1: float, p2: float) -> float:
	var inv := 1.0 - u
	return 3.0 * inv * inv * p1 + 6.0 * inv * u * (p2 - p1) + 3.0 * u * u * (1.0 - p2)


static func ease_css(t: float) -> float:
	return cubic_bezier(t, 0.25, 0.1, 0.25, 1.0)


static func smoothstep01(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func ease_in_out_cubic(x: float) -> float:
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) / 2.0


## Ayarlar dişlisi (web: radial + conic gradient).
static func draw_gear(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var scale := radius / 12.0
	var tooth_starts := [0.0, 44.0, 88.0, 132.0, 176.0, 220.0, 264.0, 308.0, 352.0]
	for start in tooth_starts:
		var end: float = minf(start + 14.0, 360.0)
		var points := PackedVector2Array([center])
		var steps := 4
		for i in steps + 1:
			var deg: float = lerpf(start, end, float(i) / steps)
			var angle := deg_to_rad(deg - 90.0)
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		canvas.draw_colored_polygon(points, color)
	canvas.draw_arc(center, 7.0 * scale, 0.0, TAU, 32, color, 4.0 * scale)
	canvas.draw_circle(center, 4.0 * scale, color)


## Küçük konfeti patlaması (web: .mini-confetti).
static func burst(parent: Control, at: Vector2) -> void:
	var node := ConfettiBurst.new()
	node.position = at
	parent.add_child(node)
