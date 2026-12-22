class_name SentenceBanner
extends QuestionBanner
## Boşluk doldurma afişi: cümlenin ortasında nefes alan boş kutu; doğru kelime içine oturur.

const BLANK := "____"

var word := ""
var _paper: Paper
var _slot_width := 220.0


class Paper extends Control:
	var lines: Array[Array] = []
	var letters := 46.0
	var step := 56.0
	var word := ""
	var fill := 0.0
	var time := 0.0
	var slot := Rect2()

	func _process(delta: float) -> void:
		time += delta
		queue_redraw()

	func _draw() -> void:
		var space := Toy.BOLD.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, int(letters)).x
		var y := letters * 0.86
		for line: Array in lines:
			var wide := -space
			for token: Dictionary in line:
				wide += float(token.width) + space
			var x := (size.x - wide) * 0.5
			for token: Dictionary in line:
				if token.blank:
					slot = Rect2(x, y - letters * 0.83, token.slot, letters * 1.12)
					_draw_slot()
					draw_string(Toy.BOLD, Vector2(x + float(token.slot) + 4.0, y), token.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(letters), Pal.INK)
				else:
					draw_string(Toy.BOLD, Vector2(x, y), token.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(letters), Pal.INK)
				x += float(token.width) + space
			y += step

	func _draw_slot() -> void:
		var beat := 0.5 + 0.5 * sin(time * 4.2)
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(int(letters * 0.34))
		box.anti_aliasing_size = 1.2
		var area := slot
		if word == "":
			box.bg_color = Color("#d8ecff").lerp(Color("#bfe0ff"), beat)
			box.set_border_width_all(5)
			box.border_color = Color("#4d9dff").lerp(Color("#2f7dff"), beat)
			area = area.grow(1.0 + 2.5 * beat)
		else:
			var pop := 1.0 + 0.28 * sin(clampf(fill, 0.0, 1.0) * PI)
			box.bg_color = Pal.GREEN
			box.border_width_bottom = 6
			box.border_color = Pal.GREEN_DARK
			area = Rect2(area.get_center() - area.size * 0.5 * pop, area.size * pop)
		draw_style_box(box, area)
		if word == "":
			for i in 3:
				var hop := maxf(0.0, sin(time * 5.0 - i * 0.7)) * letters * 0.12
				draw_circle(area.get_center() + Vector2((i - 1) * letters * 0.36, -hop), letters * 0.085, Color("#2f7dff"), true, -1.0, true)
		else:
			var wide := Toy.BOLD.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(letters)).x
			draw_string(Toy.BOLD, Vector2(area.get_center().x - wide * 0.5, slot.position.y + letters * 0.83), word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(letters), Color.WHITE)


static func make(paint: String, width: float = 1240.0, letters: float = 46.0) -> SentenceBanner:
	var banner := SentenceBanner.new()
	banner._paint = paint
	banner.max_width = width
	banner.font_size = letters
	return banner


func _ready() -> void:
	super()
	_label.visible = false
	_paper = Paper.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_paper)


## Boş kutu en uzun seçeneğe göre açılır ki kelime oturunca satırlar oynamasın.
func ask_blank(text: String, options: Array) -> void:
	_slot_width = 170.0
	for option in options:
		_slot_width = maxf(_slot_width, Toy.widest_line(String(option), font_size) + 44.0)
	ask(text)


func fill_in(answer: String) -> void:
	word = answer
	_paper.word = answer
	_paper.fill = 0.0
	create_tween().tween_property(_paper, "fill", 1.0, 0.34)


## Boş kutunun ekrandaki ortası.
func slot_center() -> Vector2:
	return _paper.get_global_transform() * _paper.slot.get_center()


func _fit(text: String) -> void:
	word = ""
	_paper.word = ""
	_paper.letters = font_size
	_paper.step = font_size * 1.28
	var space := Toy.widest_line(" ", font_size)
	var tokens: Array[Dictionary] = []
	for piece in text.split(" ", false):
		if piece.begins_with("__"):
			var tail := piece.lstrip("_")
			tokens.append({"blank": true, "text": tail, "slot": _slot_width, "width": _slot_width + 4.0 + Toy.widest_line(tail, font_size)})
		else:
			tokens.append({"blank": false, "text": piece, "width": Toy.widest_line(piece, font_size)})
	var limit := max_width - 200.0
	var lines := _wrap(tokens, limit, space)
	if lines.size() > 1:
		var low := limit / lines.size()
		var high := limit
		for i in 10:
			var middle := (low + high) * 0.5
			if _wrap(tokens, middle, space).size() <= lines.size():
				high = middle
			else:
				low = middle
		lines = _wrap(tokens, high, space)
	var widest := 0.0
	for line: Array in lines:
		var wide := -space
		for token: Dictionary in line:
			wide += float(token.width) + space
		widest = maxf(widest, wide)
	_paper.lines = lines
	var box := Vector2(maxf(420.0, widest + 200.0), 44.0 + (lines.size() - 1) * _paper.step + font_size * 1.18 + 14.0)
	_paper.size = Vector2(widest, box.y)
	_paper.position = Vector2(-box.x * 0.5 + 106.0 + (box.x - 200.0 - widest) * 0.5, 24.0)
	_panel.position = Vector2(-box.x * 0.5, 0)
	_panel.size = box
	_badge.position = Vector2(-box.x * 0.5 - 16, (box.y - 92) * 0.5)
	_holder.position = Vector2(0, TOP)
	_holder.pivot_offset = Vector2(0, box.y * 0.5)
	bottom = TOP + box.y


func _wrap(tokens: Array[Dictionary], limit: float, space: float) -> Array[Array]:
	var lines: Array[Array] = []
	var line: Array[Dictionary] = []
	var wide := -space
	for token in tokens:
		if not line.is_empty() and wide + space + float(token.width) > limit:
			lines.append(line)
			line = []
			wide = -space
		line.append(token)
		wide += space + float(token.width)
	if not line.is_empty():
		lines.append(line)
	return lines
