class_name MatchGame
extends GameScreen
## Eşleştirme: kartlar 2 sn gösterilir, sonra kapanır; aynı iki kartı bulan takım puan alır.

const PERSPECTIVE := 900.0
const FLIP_SECONDS := 0.26


## Perspektifli 3B çevrilen kart (CSS: perspective 900px + rotateY, 260ms ease).
class MatchCard extends Control:
	signal picked(card: MatchCard)

	var data: Dictionary = {}
	var icon: Texture2D
	var matched := false
	var pickable := false
	var label_size := 14.0
	var mark_size := 76.8
	var _open := false
	var _angle := 0.0
	var _from := 0.0
	var _to := 0.0
	var _t := 1.0
	var _stripes_cache_size := Vector2(-1, -1)
	var _stripes: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func is_open() -> bool:
		return _open

	func set_open(value: bool, animate: bool = true) -> void:
		_open = value
		var target := 180.0 if value else 0.0
		if is_equal_approx(target, _to) and (_t >= 1.0 or not animate):
			if not animate:
				_angle = target
				_t = 1.0
				queue_redraw()
			return
		_from = _angle
		_to = target
		_t = 0.0 if animate else 1.0
		if not animate:
			_angle = target
		queue_redraw()

	func set_pickable(value: bool) -> void:
		pickable = value
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value and not _open else Control.CURSOR_ARROW

	func _process(delta: float) -> void:
		if _t < 1.0:
			_t = minf(1.0, _t + delta / FLIP_SECONDS)
			_angle = lerpf(_from, _to, UI.ease_css(_t))
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var pressed: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
		if pressed and pickable and not _open:
			picked.emit(self)
			accept_event()

	# --- perspektif ---------------------------------------------------------

	func _project(p: Vector2, rotation_rad: float) -> Vector2:
		var x := p.x * cos(rotation_rad)
		var z := -p.x * sin(rotation_rad)
		var k := PERSPECTIVE / (PERSPECTIVE - z)
		return size * 0.5 + Vector2(x * k, p.y * k)

	func _poly(points: PackedVector2Array, rotation_rad: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for point in points:
			out.append(_project(point, rotation_rad))
		return out

	func _rect_points(rect: Rect2) -> PackedVector2Array:
		return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])

	func _fill(rect: Rect2, color: Color, rotation_rad: float) -> void:
		draw_colored_polygon(_poly(_rect_points(rect), rotation_rad), color)

	func _gradient(rect: Rect2, top: Color, bottom: Color, rotation_rad: float) -> void:
		draw_polygon(_poly(_rect_points(rect), rotation_rad), PackedColorArray([top, top, bottom, bottom]))

	## Metin ve simgeler kartın dikey ekseninde ortalı olduğundan, yerel ölçek (cos, 1)
	## ile çizmek perspektife çok yakın sonuç verir.
	func _begin_local(center_local: Vector2, rotation_rad: float) -> void:
		var origin := _project(center_local, rotation_rad)
		draw_set_transform(origin, 0.0, Vector2(cos(rotation_rad), 1.0))

	func _draw() -> void:
		# Uygulama düzeni: kart, ızgaradaki hücresinin tamamını kaplar (kare olmak zorunda değil).
		var face := Rect2(-size * 0.5, size)
		var a := deg_to_rad(_angle)
		if cos(a) >= 0.0:
			_draw_back(face, a)
		else:
			_draw_front(face, a + PI)

	func _draw_face_frame(face: Rect2, rotation_rad: float) -> void:
		_fill(Rect2(face.position + Vector2(6, 6), face.size), Color(0.169, 0.086, 0.075, 0.2), rotation_rad)
		_fill(face, Pal.INK, rotation_rad)

	func _draw_back(face: Rect2, rotation_rad: float) -> void:
		_draw_face_frame(face, rotation_rad)
		var inner := face.grow(-4.0)
		_fill(inner, Color("#b63833"), rotation_rad)
		var light := Color(1.0, 0.953, 0.875, 0.13)
		for stripe in _stripe_polygons(inner):
			draw_colored_polygon(_poly(stripe, rotation_rad), light)
		var font := UI.font()
		var fs := int(round(mark_size))
		var text_size := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		_begin_local(Vector2.ZERO, rotation_rad)
		var baseline := (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
		var pos := Vector2(-text_size.x * 0.5, baseline)
		draw_string(font, pos + Vector2(3, 3), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.169, 0.086, 0.075, 0.48))
		draw_string(font, pos, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.FG)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## CSS: linear-gradient(135deg, açık 0-24%, boş 24-50%, açık 50-74%, boş) / 22px döşeme
	func _stripe_polygons(inner: Rect2) -> Array:
		if _stripes_cache_size.is_equal_approx(inner.size):
			return _stripes
		_stripes_cache_size = inner.size
		_stripes = []
		var rect_poly := _rect_points(inner)
		var origin := inner.position
		var span := inner.size.x + inner.size.y
		var k := 0
		while k * 22.0 < span:
			var s0 := k * 22.0
			var s1 := s0 + 22.0 * 0.48
			# x + y = s doğruları arasındaki şerit (köşegen)
			var band := PackedVector2Array([
				origin + Vector2(s0, 0) + Vector2(-span, span), origin + Vector2(s0, 0) + Vector2(span, -span),
				origin + Vector2(s1, 0) + Vector2(span, -span), origin + Vector2(s1, 0) + Vector2(-span, span),
			])
			for piece in Geometry2D.intersect_polygons(rect_poly, band):
				_stripes.append(piece)
			k += 1
		return _stripes

	func _draw_front(face: Rect2, rotation_rad: float) -> void:
		_draw_face_frame(face, rotation_rad)
		var inner := face.grow(-4.0)
		if matched:
			_gradient(inner, Color("#d9f0c6"), Color("#9ed077"), rotation_rad)
		else:
			_gradient(inner, Color("#fff8ec"), Color("#e7d3b1"), rotation_rad)
		# İçerik kutusu: padding 8px 6px 7px; satırlar [1fr simge, auto etiket], aralık 5px
		var content := Rect2(inner.position + Vector2(6, 8), inner.size - Vector2(12, 15))
		var label_height := label_size * 2.4
		var icon_row := Rect2(content.position, Vector2(content.size.x, content.size.y - label_height - 5.0))
		var box_size := minf(content.size.x * 0.72, icon_row.size.y)
		var box := Rect2(icon_row.get_center() - Vector2(box_size, box_size) * 0.5, Vector2(box_size, box_size))
		_fill(Rect2(box.position + Vector2(4, 4), box.size), Color(0.169, 0.086, 0.075, 0.18), rotation_rad)
		_fill(box, Color("#1f1714"), rotation_rad)
		var box_inner := box.grow(-4.0)
		_fill(box_inner, Color("#285a86"), rotation_rad)
		var g := box_inner.size.x * 0.76
		draw_polygon(_poly(PackedVector2Array([box_inner.position, box_inner.position + Vector2(g, 0), box_inner.position + Vector2(0, g)]), rotation_rad),
			PackedColorArray([Color(1, 1, 1, 0.18), Color(1, 1, 1, 0), Color(1, 1, 1, 0)]))
		var shade := Color(0.102, 0.071, 0.063, 0.24)
		_fill(Rect2(Vector2(box_inner.end.x - 7.0, box_inner.position.y), Vector2(7.0, box_inner.size.y)), shade, rotation_rad)
		_fill(Rect2(Vector2(box_inner.position.x, box_inner.end.y - 7.0), Vector2(box_inner.size.x - 7.0, 7.0)), shade, rotation_rad)
		if icon:
			var icon_size := box_inner.size.x * 0.78
			var icon_rect := Rect2(box_inner.get_center() - Vector2(icon_size, icon_size) * 0.5, Vector2(icon_size, icon_size))
			_draw_texture_projected(Rect2(icon_rect.position + Vector2(2, 2), icon_rect.size), Color(0.102, 0.071, 0.063, 0.42), rotation_rad)
			_draw_texture_projected(icon_rect, Color.WHITE, rotation_rad)
		else:
			_draw_centered_lines([String(data.get("label", ""))], Vector2(0, box.get_center().y), int(round(label_size)), Pal.FG, rotation_rad)
		var label_center := Vector2(0, content.end.y - label_height * 0.5)
		var lines := _wrap(String(data.get("label", "")), int(round(label_size)), content.size.x)
		_draw_centered_lines(lines, label_center, int(round(label_size)), Pal.INK, rotation_rad)

	func _draw_texture_projected(rect: Rect2, modulate_color: Color, rotation_rad: float) -> void:
		var steps := 4
		for i in steps:
			for j in steps:
				var u0 := float(i) / steps
				var u1 := float(i + 1) / steps
				var v0 := float(j) / steps
				var v1 := float(j + 1) / steps
				var p := PackedVector2Array([
					rect.position + rect.size * Vector2(u0, v0), rect.position + rect.size * Vector2(u1, v0),
					rect.position + rect.size * Vector2(u1, v1), rect.position + rect.size * Vector2(u0, v1),
				])
				draw_polygon(_poly(p, rotation_rad), PackedColorArray([modulate_color, modulate_color, modulate_color, modulate_color]),
					PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]), icon)

	func _wrap(text: String, fs: int, width: float) -> PackedStringArray:
		var font := UI.font()
		var lines := PackedStringArray()
		var current := ""
		for word in text.split(" ", false):
			var candidate := word if current == "" else current + " " + word
			if current != "" and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
				lines.append(current)
				current = word
			else:
				current = candidate
		if current != "":
			lines.append(current)
		return lines

	func _draw_centered_lines(lines: Array, center: Vector2, fs: int, color: Color, rotation_rad: float) -> void:
		var font := UI.font()
		var line_height := fs * 1.05
		_begin_local(Vector2(0, center.y), rotation_rad)
		for i in lines.size():
			var line := String(lines[i])
			var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var y := (i - (lines.size() - 1) * 0.5) * line_height + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
			draw_string(font, Vector2(-width * 0.5, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


var _pair_count := 10
var _preview_seconds := 2.0
var _points := 5
var _phase := "idle"
var _cards: Array[MatchCard] = []
var _open_ids: Array = []
var _matched_icons: Array = []
var _busy := false
var _completed := false
var _grid: GridContainer
var _meta: VBoxContainer
var _chip_label: Label
var _status_label: Label


func build_game() -> void:
	_pair_count = clampi(int(QuestionBank.as_number(game.get("pairCount"), 10)), 1, 10)
	_preview_seconds = maxf(1.0, QuestionBank.as_number(game.get("previewSeconds"), 2.0))
	_points = int(QuestionBank.as_number(game.get("pointsPerCorrect"), 5))

	var column := UI.vbox(10)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_bottom = -18
	stage.add_child(column)
	var meta := UI.vbox(6)
	_meta = meta
	column.add_child(meta)
	var chip := PanelContainer.new()
	var chip_style := InkBox.make(Pal.BLUE, 4.0, 5.0, Vector2(10, 2))
	chip_style.shadow_color = Color(0.169, 0.086, 0.075, 0.18)
	chip.add_theme_stylebox_override("panel", chip_style)
	chip.custom_minimum_size = Vector2(120, 42)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_chip_label = UI.label("0 / %d" % _pair_count, 23.2, Pal.FG)
	chip.add_child(_chip_label)
	meta.add_child(chip)
	_status_label = UI.label("", 21.6, Color(0.169, 0.086, 0.075, 0.86))
	_status_label.custom_minimum_size = Vector2(0, 29)
	meta.add_child(_status_label)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_grid)

	for card_data in QuestionBank.create_matching_cards(group_key, _pair_count):
		var card := MatchCard.new()
		card.data = card_data
		var path := String(card_data.get("iconPath", ""))
		if path != "" and ResourceLoader.exists(path):
			card.icon = load(path)
		card.picked.connect(_pick)
		_grid.add_child(card)
		_cards.append(card)

	var reset := add_corner_reset(stage, 0.0, 0.0)
	reset.z_index = 8
	stage.resized.connect(_layout)
	_layout.call_deferred()

	_phase = "preview"
	_status_label.text = "Kartları ezberle (%d sn)" % int(_preview_seconds)
	for card in _cards:
		card.set_open(true, false)
	_refresh_cards()
	after(_preview_seconds, func() -> void:
		_phase = "play"
		_status_label.text = "Aynı iki kartı seç."
		_refresh_cards()
	)


func _layout() -> void:
	var view := get_viewport_rect().size
	# Uygulama düzeni: 5 sütunluk ızgara sahnenin tüm genişliğini, satırlar da kalan
	# yüksekliği kaplar; kartlar hücrelerini doldurur.
	var columns := _grid.columns
	var rows := ceili(float(_cards.size()) / columns)
	var gap := int(round(clampf(stage.size.x * 0.0075, 8.0, 16.0)))
	_grid.add_theme_constant_override("h_separation", gap)
	_grid.add_theme_constant_override("v_separation", gap)
	var available_height := stage.size.y - _meta.get_combined_minimum_size().y - 10.0 - 18.0
	var card_width := floorf((stage.size.x - gap * (columns - 1)) / columns)
	var card_height := floorf((available_height - gap * (rows - 1)) / maxi(1, rows))
	card_height = clampf(card_height, 92.0, card_width)
	var label_size := clampf(card_height * 0.12, 10.56, 26.0)
	var mark_size := clampf(card_height * 0.45, 44.8, 112.0)
	for card in _cards:
		card.custom_minimum_size = Vector2(card_width, card_height)
		card.label_size = label_size
		card.mark_size = mark_size
		card.queue_redraw()
	_status_label.add_theme_font_size_override("font_size", int(round(clampf(view.x * 0.014, 17.6, 21.6))))


func _refresh_cards() -> void:
	_chip_label.text = "%d / %d" % [_matched_icons.size(), _pair_count]
	var can_pick := _phase == "play" and is_turn_active() and not _busy
	for card in _cards:
		var is_matched := _matched_icons.has(card.data.get("iconId"))
		var is_open := _phase == "preview" or _open_ids.has(card.data.get("id")) or is_matched
		if card.matched != is_matched:
			card.matched = is_matched
			card.queue_redraw()
		if card.is_open() != is_open:
			card.set_open(is_open)
		card.set_pickable(can_pick and not is_open)


## Geliştirme/test yardımcısı: ilk kartın eşini açar (ekran görüntüsü aracında kullanılır).
func _pick_first_two() -> void:
	if _cards.size() < 2:
		return
	_pick(_cards[0])
	for card in _cards:
		if card != _cards[0] and card.data.get("iconId") == _cards[0].data.get("iconId"):
			_pick(card)
			return


func _pick(card: MatchCard) -> void:
	var card_id: Variant = card.data.get("id")
	var icon_id: Variant = card.data.get("iconId")
	if not is_turn_active() or _phase != "play" or _busy or _open_ids.has(card_id) or _matched_icons.has(icon_id):
		return
	if _open_ids.is_empty():
		_open_ids = [card_id]
		_status_label.text = "İkinci kartı seç."
		_refresh_cards()
		return
	if _open_ids.size() != 1:
		return
	var first: MatchCard = null
	for candidate in _cards:
		if candidate.data.get("id") == _open_ids[0]:
			first = candidate
	if first == null:
		_open_ids = [card_id]
		_refresh_cards()
		return
	var is_match: bool = first.data.get("iconId") == icon_id
	_busy = true
	_open_ids = [first.data.get("id"), card_id]
	_phase = "checking"
	_refresh_cards()
	if not is_match:
		Sound.play_feedback(false)
		_status_label.text = "Eşleşmedi."
		after(0.7, func() -> void:
			_open_ids = []
			_phase = "play"
			_status_label.text = "%d/%d çift bulundu." % [_matched_icons.size(), _pair_count]
			_busy = false
			_refresh_cards()
		)
		return
	_status_label.text = "%s eşleşti (+%d)" % [String(card.data.get("label", "")), _points]
	UI.burst(self, stage.global_position - global_position + stage.size * 0.5)
	Game.add_score(_points)
	after(0.45, func() -> void:
		_matched_icons.append(icon_id)
		_open_ids = []
		_busy = false
		if _matched_icons.size() >= _pair_count and not _completed:
			_completed = true
			_phase = "complete"
			_status_label.text = "Tüm çiftler bulundu."
			_refresh_cards()
			after(0.65, complete_turn)
			return
		_phase = "play"
		_status_label.text = "%d/%d çift bulundu." % [_matched_icons.size(), _pair_count]
		_refresh_cards()
	)
