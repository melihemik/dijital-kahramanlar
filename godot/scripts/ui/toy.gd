class_name Toy
## Arayüz yapı taşları: yazı, simge, panel ve yerleşim yardımcıları.

const BOLD := preload("res://assets/fonts/Baloo2-ExtraBold.ttf")
const SEMI := preload("res://assets/fonts/Baloo2-SemiBold.ttf")

static var _theme: Theme


static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = SEMI
		_theme.default_font_size = 30
		_theme.set_color("font_color", "Label", Pal.INK)
		var tip := StyleBoxFlat.new()
		tip.bg_color = Pal.INK
		tip.set_corner_radius_all(14)
		tip.set_content_margin_all(12)
		_theme.set_stylebox("panel", "TooltipPanel", tip)
		_theme.set_color("font_color", "TooltipLabel", Pal.CREAM)
		_theme.set_font_size("font_size", "TooltipLabel", 24)
		_dress_forms(_theme)
	return _theme


static func _sheet(color: Color, border: Color, thickness: int = 4, radius: int = 18, padding: Vector2 = Vector2(18, 8)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(thickness)
	box.set_corner_radius_all(radius)
	box.anti_aliasing_size = 1.2
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	return box


## Yazı alanı, seçim kutusu, kaydırma çubuğu gibi hazır denetimlerin oyuncak görünümü.
static func _dress_forms(target: Theme) -> void:
	var quiet := _sheet(Color.WHITE, Color("#cbbfe8"))
	var active := _sheet(Color.WHITE, Color("#2f7dff"))
	for type: String in ["LineEdit", "TextEdit"]:
		target.set_stylebox("normal", type, quiet)
		target.set_stylebox("focus", type, active)
		target.set_color("font_color", type, Pal.INK)
		target.set_color("font_placeholder_color", type, Color("#a59bc4"))
		target.set_color("caret_color", type, Pal.INK)
		target.set_color("selection_color", type, Color("#bfe0ff"))
		target.set_font_size("font_size", type, 26)
	target.set_constant("line_spacing", "TextEdit", -10)
	var held := _sheet(Color("#f1ebff"), Color("#2f7dff"))
	target.set_stylebox("normal", "OptionButton", quiet)
	target.set_stylebox("hover", "OptionButton", held)
	target.set_stylebox("pressed", "OptionButton", held)
	target.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	for tone: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		target.set_color(tone, "OptionButton", Pal.INK)
	target.set_font_size("font_size", "OptionButton", 26)
	target.set_constant("arrow_margin", "OptionButton", 14)
	target.set_stylebox("panel", "PopupMenu", _sheet(Color.WHITE, Color("#cbbfe8"), 4, 16, Vector2(10, 8)))
	target.set_stylebox("hover", "PopupMenu", _sheet(Color("#e4f0ff"), Color.TRANSPARENT, 0, 10, Vector2(8, 4)))
	target.set_color("font_color", "PopupMenu", Pal.INK)
	target.set_color("font_hover_color", "PopupMenu", Pal.INK)
	target.set_font_size("font_size", "PopupMenu", 26)
	var rail := _sheet(Color("#e6dcf7"), Color.TRANSPARENT, 0, 9, Vector2(9, 0))
	target.set_stylebox("scroll", "VScrollBar", rail)
	target.set_stylebox("scroll_focus", "VScrollBar", rail)
	target.set_stylebox("grabber", "VScrollBar", _sheet(Color("#a77bff"), Color.TRANSPARENT, 0, 9, Vector2(9, 0)))
	target.set_stylebox("grabber_highlight", "VScrollBar", _sheet(Color("#8d57f5"), Color.TRANSPARENT, 0, 9, Vector2(9, 0)))
	target.set_stylebox("grabber_pressed", "VScrollBar", _sheet(Color("#7440dd"), Color.TRANSPARENT, 0, 9, Vector2(9, 0)))


static func icon(icon_name: String, side: float = 64.0) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = Assets.picture(icon_name)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.custom_minimum_size = Vector2(side, side)
	rect.size = Vector2(side, side)
	rect.pivot_offset = Vector2(side, side) * 0.5
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func settings(font_size: float, color: Color = Pal.INK, outline: Color = Color.TRANSPARENT, outline_size: float = 0.0, bold: bool = true) -> LabelSettings:
	var s := LabelSettings.new()
	s.font = BOLD if bold else SEMI
	s.font_size = int(font_size)
	s.font_color = color
	if outline_size > 0.0:
		s.outline_color = outline
		s.outline_size = int(outline_size)
	return s


static func label(text: String, font_size: float = 32.0, color: Color = Pal.INK, bold: bool = true) -> Label:
	var node := Label.new()
	node.text = text
	node.label_settings = settings(font_size, color, Color.TRANSPARENT, 0.0, bold)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Kalın konturlu, gölgeli oyun yazısı.
static func title(text: String, font_size: float = 72.0, color: Color = Color.WHITE, outline: Color = Pal.INK, thickness: float = 0.26) -> Label:
	var node := label(text, font_size, color)
	node.label_settings.outline_color = outline
	node.label_settings.outline_size = int(font_size * thickness)
	node.label_settings.shadow_color = Pal.with_alpha(outline.darkened(0.25), 0.55)
	node.label_settings.shadow_size = int(font_size * thickness)
	node.label_settings.shadow_offset = Vector2(0, font_size * 0.07)
	return node


static func wrapped(text: String, font_size: float, color: Color, width: float, bold: bool = false) -> Label:
	var node := label(text, font_size, color, bold)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.custom_minimum_size.x = width
	return node


## Metni verilen genişliğe sığan, boyları birbirine yakın satırlara böler.
static func balance(text: String, width: float, font_size: float, font: Font = BOLD) -> String:
	var words := text.split(" ", false)
	var pixels := int(font_size)
	var lines := _fill(words, width, pixels, font)
	if lines.size() < 2:
		return text
	var low := width / lines.size()
	var high := width
	for i in 10:
		var middle := (low + high) * 0.5
		if _fill(words, middle, pixels, font).size() <= lines.size():
			high = middle
		else:
			low = middle
	return "\n".join(_fill(words, high, pixels, font))


static func _fill(words: PackedStringArray, width: float, pixels: int, font: Font) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for word in words:
		var longer := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width:
			lines.append(line)
			line = word
		else:
			line = longer
	if line != "":
		lines.append(line)
	return lines


## Hazır bölünmüş metnin en geniş satırı.
static func widest_line(text: String, font_size: float, font: Font = BOLD) -> float:
	var widest := 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(font_size)).x)
	return widest


static func full(node: Control) -> Control:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node


static func layer_root() -> Control:
	var root := Control.new()
	root.theme = theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(root)
	return root


static func vbox(separation: float = 12.0, alignment: int = BoxContainer.ALIGNMENT_CENTER) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(separation))
	box.alignment = alignment as BoxContainer.AlignmentMode
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func hbox(separation: float = 12.0, alignment: int = BoxContainer.ALIGNMENT_CENTER) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", int(separation))
	box.alignment = alignment as BoxContainer.AlignmentMode
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func margin(child: Control, left: float, top: float, right: float, bottom: float) -> MarginContainer:
	var box := MarginContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("margin_left", int(left))
	box.add_theme_constant_override("margin_top", int(top))
	box.add_theme_constant_override("margin_right", int(right))
	box.add_theme_constant_override("margin_bottom", int(bottom))
	box.add_child(child)
	return box


static func spacer(width: float = 0.0, height: float = 0.0) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(width, height)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## İçeriğe göre büyüyen panel: arkasına oyuncak yüzey yerleştirir.
static func card(child: Control, paint: String = "cream", padding: Vector2 = Vector2(44, 30), options: Dictionary = {}) -> Control:
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := ToyPanel.create(paint, options)
	panel.name = "Panel"
	holder.add_child(panel)
	holder.add_child(margin(child, padding.x, padding.y, padding.x, padding.y + panel.depth))
	holder.resized.connect(func() -> void: holder.pivot_offset = holder.size * 0.5)
	return holder


## Aynı düğümün süren açılışını ya da kapanışını keser; ikisi birbirini bozmasın.
static func _pop_tween(node: CanvasItem) -> Tween:
	if node.has_meta(&"pop"):
		(node.get_meta(&"pop") as Tween).kill()
	var tween := node.create_tween()
	node.set_meta(&"pop", tween)
	return tween


## Yaylanarak belirme. Sırası gelene kadar görünmez kalır.
static func pop_in(node: CanvasItem, delay: float = 0.0, seconds: float = 0.5, from: float = 0.0) -> Tween:
	var alpha := node.modulate.a if node.modulate.a > 0.0 else 1.0
	conceal(node)
	var tween := _pop_tween(node)
	tween.tween_interval(maxf(0.001, delay))
	tween.tween_callback(func() -> void:
		node.modulate.a = alpha
		node.set("scale", Vector2.ONE * maxf(from, 0.001))
	)
	tween.tween_property(node, "scale", Vector2.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


## Sahneye çıkana dek gizler. Kutular çocuklarının ölçeğini sıfırladığı için saydamlıkla gizlenir.
static func conceal(node: CanvasItem) -> void:
	node.modulate.a = 0.0


static func pop_out(node: CanvasItem, seconds: float = 0.22) -> Tween:
	var from: Vector2 = node.get("scale")
	var tween := _pop_tween(node)
	tween.tween_method(func(t: float) -> void: node.set("scale", from * Toyland.fold(t)), 0.0, 1.0, seconds)
	tween.tween_callback(conceal.bind(node))
	return tween


static func bump(node: CanvasItem, amount: float = 1.22, seconds: float = 0.38) -> void:
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2.ONE * amount, seconds * 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector2.ONE, seconds * 0.75).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


static func shake(node: Control, amount: float = 14.0, seconds: float = 0.4) -> void:
	var home := node.position
	var tween := node.create_tween()
	tween.tween_method(func(t: float) -> void:
		node.position = home + Vector2(sin(t * 46.0) * amount * (1.0 - t), 0)
	, 0.0, 1.0, seconds)
	tween.tween_callback(func() -> void: node.position = home)
