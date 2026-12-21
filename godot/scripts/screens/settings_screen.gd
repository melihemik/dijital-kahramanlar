class_name SettingsScreen
extends Control
## Ayarlar (web: SettingsScreen): geliştirici modu; balon, yılan ve boşluk doldurma
## soruları için ekleme/silme formları; özel puzzle görselleri.

signal closed

const CARD_BG := Color(1.0, 0.953, 0.875, 0.82)
const TOGGLE_BG := Color(1.0, 0.953, 0.875, 0.78)
const ITEM_BG := Color(1.0, 0.973, 0.925, 0.9)
const ITEM_BORDER := Color(0.169, 0.086, 0.075, 0.7)
const MUTED := Color(0.169, 0.086, 0.075, 0.82)
const LOCK_COLOR := Color(0.169, 0.086, 0.075, 0.8)
const FIELD_FONT := 19

var _scroll: ScrollContainer
var _panel: VBoxContainer
var _title: Label
var _dev_check: PixelCheck
var _cards: Array[QuestionCard] = []
var _card_rows: Array[HBoxContainer] = []
var _puzzle_count: Label
var _puzzle_grid: GridContainer
var _puzzle_status: Label
var _file_dialog: FileDialog
var _thumbs := {}
var _signature := ""


# ---------------------------------------------------------------------------
# Küçük bileşenler
# ---------------------------------------------------------------------------

## Piksel tarzı onay kutusu ve yanındaki "Açık/Kapalı" yazısı (web: label.settings-toggle).
class PixelCheck extends BaseButton:
	const BOX := 26.0
	const FONT_SIZE := 23

	func _init() -> void:
		toggle_mode = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		toggled.connect(func(_on: bool) -> void:
			update_minimum_size()
			queue_redraw()
		)

	func _text() -> String:
		return "Açık" if button_pressed else "Kapalı"

	func _get_minimum_size() -> Vector2:
		var width := UI.font().get_string_size("Kapalı", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		return Vector2(BOX + 10.0 + ceilf(width), 32)

	func _draw() -> void:
		var box := Rect2(Vector2(0, (size.y - BOX) * 0.5), Vector2(BOX, BOX))
		var hover := get_draw_mode() == DRAW_HOVER or get_draw_mode() == DRAW_HOVER_PRESSED
		draw_rect(box, Pal.GREEN if button_pressed else (Color.WHITE if hover else Pal.PANEL))
		draw_rect(box.grow(-1.5), Pal.INK, false, 3.0)
		if button_pressed:
			var o := box.position
			draw_polyline(PackedVector2Array([o + Vector2(6, 13), o + Vector2(11, 18), o + Vector2(20, 7)]), Pal.FG, 4.0)
		var font := UI.font()
		var baseline := (size.y - font.get_height(FONT_SIZE)) * 0.5 + font.get_ascent(FONT_SIZE)
		draw_string(font, Vector2(BOX + 10.0, baseline), _text(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Pal.INK)


## Bir grup için soru ekleme kartı (web: BalloonQuestionAdder / QuestionAdder / FillBlankQuestionAdder).
class QuestionCard extends PanelContainer:
	var game_id := "balloon"
	var group_key := "A"
	var _count: Label
	var _question: TextEdit
	var _correct: LineEdit
	var _wrongs: Array[LineEdit] = []
	var _wrong_list: LineEdit
	var _answer: OptionButton
	var _points: OptionButton
	var _status: Label
	var _list: VBoxContainer

	func _init(game: String, group: String, title: String) -> void:
		game_id = game
		group_key = group
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", UI.flat_style(SettingsScreen.CARD_BG, 4, Pal.INK, 0, Vector2(14, 14)))
		var column := UI.vbox(10)
		add_child(column)
		column.add_child(UI.label(title, 28.8, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT))
		_count = UI.label("", 17.6, SettingsScreen.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		column.add_child(_count)

		match game_id:
			"balloon":
				_question = SettingsScreen.text_area("Soru metni (ör: Hangisi güçlü bir şifredir?)", 2)
				column.add_child(_question)
				_correct = SettingsScreen.line_edit("Doğru cevap (ör: k7!mP9x#)")
				column.add_child(SettingsScreen.field("Doğru Balon Seçeneği", _correct))
				var grid := GridContainer.new()
				grid.columns = 2
				grid.add_theme_constant_override("h_separation", 8)
				grid.add_theme_constant_override("v_separation", 8)
				for hint in ["Yanlış 1 (ör: 123456)", "Yanlış 2 (ör: advesoyad)", "Yanlış 3 (ör: 000000)", "Yanlış 4 (ör: dogumyili)"]:
					var input := SettingsScreen.line_edit(hint)
					input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					grid.add_child(input)
					_wrongs.append(input)
				column.add_child(SettingsScreen.field("Yanlış Balon Seçenekleri (4 Adet)", grid))
			"worm":
				_question = SettingsScreen.text_area("Soru metni", 3)
				column.add_child(_question)
				var row := UI.hbox(10)
				_answer = SettingsScreen.select(["Doğru", "Yanlış"], 0)
				var answer_field := SettingsScreen.field("Doğru Cevap", _answer)
				answer_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(answer_field)
				var values: Array = []
				for value in QuestionBank.WORM_VALUE_OPTIONS:
					values.append(str(value))
				_points = SettingsScreen.select(values, QuestionBank.WORM_VALUE_OPTIONS.find(20))
				var points_field := SettingsScreen.field("Puan", _points)
				points_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(points_field)
				column.add_child(row)
			_:
				_question = SettingsScreen.text_area("Boşluklu cümle (ör: Güçlü bir ____ seçmeliyiz.)", 3)
				column.add_child(_question)
				_correct = SettingsScreen.line_edit("Örn: şifre")
				column.add_child(SettingsScreen.field("Doğru Seçenek", _correct))
				_wrong_list = SettingsScreen.line_edit("Örn: renk, oyuncak")
				column.add_child(SettingsScreen.field("Yanlış Seçenekler (virgülle)", _wrong_list))

		var submit := PixelButton.create("Balon Sorusu Ekle" if game_id == "balloon" else "Soru Ekle", "small")
		submit.size_flags_horizontal = Control.SIZE_FILL
		submit.pressed.connect(_submit)
		column.add_child(submit)
		_status = UI.wrap_label("", 20, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
		_status.visible = false
		column.add_child(_status)
		_list = UI.vbox(8)
		column.add_child(_list)

	func _set_status(text: String) -> void:
		_status.text = text
		_status.visible = text != ""

	func _submit() -> void:
		var question_text := _question.text.strip_edges()
		match game_id:
			"balloon":
				var correct_text := _correct.text.strip_edges()
				var wrong_texts: Array = []
				for input in _wrongs:
					var value := input.text.strip_edges()
					if value != "":
						wrong_texts.append(value)
				if question_text == "" or correct_text == "":
					_set_status("Soru metni ve doğru seçenek zorunludur.")
					return
				if wrong_texts.is_empty():
					_set_status("En az bir yanlış seçenek giriniz (önerilen: 4 seçenek).")
					return
				var saved := Game.add_custom_question({
					"gameId": "balloon", "groupKey": group_key, "questionText": question_text,
					"correctOptionText": correct_text, "wrongOptionTexts": wrong_texts,
				})
				if saved:
					_question.text = ""
					_correct.text = ""
					for input in _wrongs:
						input.text = ""
					_set_status("Balon sorusu başarıyla eklendi.")
				else:
					_set_status("Soru eklenemedi.")
			"worm":
				var saved := Game.add_custom_question({
					"gameId": "worm", "groupKey": group_key, "questionText": _question.text,
					"correctAnswer": _answer.get_item_text(_answer.selected),
					"pointValue": int(_points.get_item_text(_points.selected)),
				})
				if saved:
					_question.text = ""
					_set_status("Soru eklendi.")
				else:
					_set_status("Lütfen soru metni gir.")
			_:
				var correct_text := _correct.text.strip_edges()
				var wrong_texts: Array = []
				for part in _wrong_list.text.split(","):
					var value := part.strip_edges()
					if value != "":
						wrong_texts.append(value)
				if question_text == "" or correct_text == "":
					_set_status("Cümle ve doğru seçenek zorunlu.")
					return
				var saved := Game.add_custom_question({
					"gameId": "bridge", "groupKey": group_key, "questionText": question_text,
					"correctOptionText": correct_text, "wrongOptionTexts": wrong_texts,
				})
				if saved:
					_question.text = ""
					_correct.text = ""
					_wrong_list.text = ""
					_set_status("Soru eklendi.")
				else:
					_set_status("Soru eklenemedi.")

	func _remove(question_id: String) -> void:
		var removed := Game.remove_custom_question(game_id, group_key, question_id)
		_set_status("Soru silindi." if removed else "Soru silinemedi.")

	## Özel soru sayısı ve kayıtlı soru listesi (hazır + özel).
	func refresh() -> void:
		var custom: Array = Game.custom_questions()[game_id][group_key]
		_count.text = ("%d özel balon sorusu" if game_id == "balloon" else "%d özel soru") % custom.size()
		for child in _list.get_children():
			_list.remove_child(child)
			child.queue_free()
		var questions := Game.questions_for(game_id, group_key)
		if questions.is_empty():
			_list.add_child(SettingsScreen.empty_item("Kayıtlı soru yok."))
			return
		for question in questions:
			var question_id := String(question.get("id", ""))
			var custom_item := question_id.begins_with("custom-")
			var source := "Kaynak: %s" % ("Özel" if custom_item else "Hazır")
			var choices := QuestionBank.answer_choices(question)
			var lines: Array = []
			match game_id:
				"balloon":
					var correct: Variant = QuestionBank.correct_choice(question)
					lines.append("%s | Doğru: %s" % [source, correct.get("text", "-") if correct else "-"])
					var wrong_texts: Array = []
					for choice in choices:
						if not choice.get("isCorrect", false):
							wrong_texts.append(String(choice.get("text", "")))
					if not wrong_texts.is_empty():
						lines.append("Yanlışlar: %s" % ", ".join(wrong_texts))
				"worm":
					var answer := "Yanlış"
					for choice in choices:
						if choice.get("text", "") == "Doğru":
							answer = "Doğru" if choice.get("isCorrect", false) else "Yanlış"
							break
					lines.append("%s | Cevap: %s | Puan: %d" % [source, answer, QuestionBank.worm_point_value(question, 0)])
				_:
					var correct: Variant = QuestionBank.correct_choice(question)
					lines.append("%s | Doğru: %s" % [source, correct.get("text", "-") if correct else "-"])
					var texts: Array = []
					for choice in choices:
						texts.append(String(choice.get("text", "")))
					lines.append("Şıklar: %s" % " | ".join(texts))
			var remove := Callable()
			if custom_item:
				remove = _remove.bind(question_id)
			_list.add_child(SettingsScreen.saved_item(String(question.get("question", "")), lines, remove))


# ---------------------------------------------------------------------------
# Form parçaları (web: .settings-form-card textarea/input/select, label, .saved-item)
# ---------------------------------------------------------------------------

static func text_area(placeholder: String, rows: int) -> TextEdit:
	var area := TextEdit.new()
	area.placeholder_text = placeholder
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.add_theme_font_size_override("font_size", FIELD_FONT)
	var style := UI.flat_style(Pal.PANEL, 3, Pal.INK, 0, Vector2(12, 10))
	area.add_theme_stylebox_override("normal", style)
	var focus := UI.flat_style(Color.WHITE, 3, Color("#2d6fb7"), 0, Vector2(12, 10))
	area.add_theme_stylebox_override("focus", focus)
	area.custom_minimum_size = Vector2(10, rows * 24 + 26)
	return area


static func line_edit(placeholder: String) -> LineEdit:
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.add_theme_font_size_override("font_size", FIELD_FONT)
	input.add_theme_stylebox_override("normal", UI.flat_style(Pal.PANEL, 3, Pal.INK, 0, Vector2(12, 10)))
	input.add_theme_stylebox_override("focus", UI.flat_style(Color.WHITE, 3, Color("#2d6fb7"), 0, Vector2(12, 10)))
	input.custom_minimum_size.x = 10
	return input


static func select(options: Array, selected: int) -> OptionButton:
	var button := OptionButton.new()
	for option in options:
		button.add_item(String(option))
	button.select(maxi(0, selected))
	button.add_theme_font_size_override("font_size", FIELD_FONT)
	button.add_theme_stylebox_override("normal", UI.flat_style(Pal.PANEL, 3, Pal.INK, 0, Vector2(12, 10)))
	button.add_theme_stylebox_override("hover", UI.flat_style(Color("#ffe9c9"), 3, Pal.INK, 0, Vector2(12, 10)))
	button.add_theme_stylebox_override("pressed", UI.flat_style(Color("#ffe9c9"), 3, Pal.INK, 0, Vector2(12, 10)))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


## Başlıklı alan (web: .settings-field-group label / .settings-row label; 1.25rem, 6px aralık).
static func field(title: String, control: Control) -> VBoxContainer:
	var box := UI.vbox(6)
	box.add_child(UI.label(title, 20, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(control)
	return box


static func empty_item(text: String) -> PanelContainer:
	var item := PanelContainer.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_stylebox_override("panel", UI.flat_style(ITEM_BG, 3, ITEM_BORDER, 0, Vector2(8, 8)))
	item.add_child(UI.wrap_label(text, 18.4, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT))
	return item


static func saved_item(title: String, lines: Array, on_remove: Callable) -> PanelContainer:
	var item := PanelContainer.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_stylebox_override("panel", UI.flat_style(ITEM_BG, 3, ITEM_BORDER, 0, Vector2(8, 8)))
	var row := UI.hbox(8)
	item.add_child(row)
	var content := UI.vbox(3)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	var strong := UI.wrap_label(title, 19.2, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	strong.add_theme_constant_override("line_spacing", 4)
	content.add_child(strong)
	for line in lines:
		content.add_child(UI.wrap_label(String(line), 16, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT))
	if on_remove.is_valid():
		var remove := PixelButton.create("Sil", "tiny")
		remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		remove.pressed.connect(on_remove)
		row.add_child(remove)
	else:
		var lock := UI.label("Kilitli", 16.8, LOCK_COLOR)
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lock)
	return item


# ---------------------------------------------------------------------------
# Ekran
# ---------------------------------------------------------------------------

func _ready() -> void:
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UI.background())

	_scroll = ScrollContainer.new()
	UI.full_rect(_scroll)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	_scroll.add_child(margin)
	var page := UI.vbox(14)
	margin.add_child(page)

	# Başlık satırı: "Ayarlar" ve "Kapat"
	var header := UI.hbox(20)
	page.add_child(header)
	_title = UI.label("Ayarlar", 48, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var close := PixelButton.create("Kapat", "small")
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: closed.emit())
	header.add_child(close)

	# Uygulama düzeni: içerik, kenar boşlukları arasındaki tüm genişliği kaplar.
	_panel = UI.vbox(14)
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(_panel)
	page.add_child(UI.spacer(Vector2(0, 26), false))

	_build_toggle_row()
	_build_question_section("Balon Oyunu Soruları", "balloon")
	_build_question_section("Yılan Oyunu Soruları", "worm")
	_build_question_section("Boşluk Doldurma Soruları", "bridge")
	_build_puzzle_section()

	Game.session_changed.connect(_refresh)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _section_title(text: String) -> Label:
	var label := UI.label(text, 32, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.custom_minimum_size.y = 40  # web: h3 margin-top 4px
	return label


func _build_toggle_row() -> void:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override("panel", UI.flat_style(TOGGLE_BG, 4, Pal.INK, 0, Vector2(16, 16)))
	var line := UI.hbox(16)
	row.add_child(line)
	var label := UI.label("Geliştirici Modu", 27.2, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	_dev_check = PixelCheck.new()
	_dev_check.set_pressed_no_signal(bool(Game.data.settings.get("developerMode", false)))
	_dev_check.toggled.connect(func(on: bool) -> void: Game.set_developer_mode(on))
	line.add_child(_dev_check)
	_panel.add_child(row)


func _build_question_section(title: String, game_id: String) -> void:
	_panel.add_child(_section_title(title))
	var row := UI.hbox(12)
	_panel.add_child(row)
	_card_rows.append(row)
	for group_key in ["A", "B"]:
		var card := QuestionCard.new(game_id, group_key, "%s Grubu" % group_key)
		row.add_child(card)
		_cards.append(card)


func _build_puzzle_section() -> void:
	_panel.add_child(_section_title("Puzzle Görseli Ekle"))
	var upload := PanelContainer.new()
	upload.mouse_filter = Control.MOUSE_FILTER_IGNORE
	upload.add_theme_stylebox_override("panel", UI.flat_style(CARD_BG, 4, Pal.INK, 0, Vector2(14, 14)))
	var column := UI.vbox(12)
	upload.add_child(column)
	var picker := UI.vbox(6)
	picker.add_child(UI.label("Görsel Seç", 20, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT))
	var choose := PixelButton.create("Dosya Seç", "small")
	choose.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	choose.pressed.connect(_open_file_dialog)
	picker.add_child(choose)
	column.add_child(picker)
	_puzzle_count = UI.label("", 16, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	column.add_child(_puzzle_count)
	_panel.add_child(upload)

	_puzzle_grid = GridContainer.new()
	_puzzle_grid.add_theme_constant_override("h_separation", 10)
	_puzzle_grid.add_theme_constant_override("v_separation", 10)
	_puzzle_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_puzzle_grid)
	_puzzle_status = UI.wrap_label("", 20, Pal.INK, HORIZONTAL_ALIGNMENT_LEFT)
	_puzzle_status.visible = false
	_panel.add_child(_puzzle_status)


func _panel_width() -> float:
	# Kenar boşlukları ve dikey kaydırma çubuğu dışındaki tüm genişlik.
	var scrollbar := _scroll.get_v_scroll_bar().get_combined_minimum_size().x if _scroll != null else 0.0
	return maxf(320.0, get_viewport_rect().size.x - 56.0 - scrollbar)


func _layout() -> void:
	var view := get_viewport_rect().size
	var width := _panel_width()
	_panel.custom_minimum_size.x = width
	_title.add_theme_font_size_override("font_size", int(round(clampf(view.x * 0.04, 32.0, 48.0))))
	for card in _cards:
		card.custom_minimum_size.x = floorf((width - 12.0) / 2.0)
	_layout_puzzles()


func _layout_puzzles() -> void:
	var width := _panel_width()
	var columns := maxi(1, int(floor((width + 10.0) / 190.0)))
	_puzzle_grid.columns = columns
	var item_width := floorf((width - 10.0 * (columns - 1)) / columns)
	for child in _puzzle_grid.get_children():
		if child.has_meta("thumb"):
			child.custom_minimum_size.x = item_width
			var picture: TextureRect = child.get_meta("thumb")
			var side := item_width - 2.0 * (8.0 + 3.0) - 4.0
			picture.custom_minimum_size = Vector2(side, side)
		else:
			child.custom_minimum_size.x = item_width


func _refresh() -> void:
	var settings: Dictionary = Game.data.settings
	_dev_check.set_pressed_no_signal(bool(settings.get("developerMode", false)))
	_dev_check.queue_redraw()
	# Listeler yalnızca özel sorular/görseller değişince yeniden kurulur (yazılan metin korunur).
	var signature := JSON.stringify([settings.get("customQuestions"), settings.get("customPuzzles")])
	if signature == _signature:
		return
	_signature = signature
	for card in _cards:
		card.refresh()
	_refresh_puzzles()


func _refresh_puzzles() -> void:
	var puzzles: Array = Game.data.settings.get("customPuzzles", [])
	_puzzle_count.text = "%d özel puzzle görseli" % puzzles.size()
	for child in _puzzle_grid.get_children():
		_puzzle_grid.remove_child(child)
		child.queue_free()
	if puzzles.is_empty():
		_puzzle_grid.add_child(empty_item("Kayıtlı puzzle görseli yok."))
	for puzzle in puzzles:
		var path := String(puzzle.get("imageUrl", ""))
		var item := PanelContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_theme_stylebox_override("panel", UI.flat_style(ITEM_BG, 3, ITEM_BORDER, 0, Vector2(8, 8)))
		var column := UI.vbox(8)
		item.add_child(column)
		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var frame_style := StyleBoxFlat.new()
		frame_style.bg_color = Color.TRANSPARENT
		frame_style.draw_center = false
		frame_style.set_border_width_all(2)
		frame_style.border_color = ITEM_BORDER
		frame.add_theme_stylebox_override("panel", frame_style)
		var picture := TextureRect.new()
		picture.texture = _thumbnail(path)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.clip_contents = true
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(picture)
		column.add_child(frame)
		var remove := PixelButton.create("Sil", "tiny")
		remove.size_flags_horizontal = Control.SIZE_FILL
		var puzzle_id := String(puzzle.get("id", ""))
		remove.pressed.connect(func() -> void: Game.remove_custom_puzzle(puzzle_id))
		column.add_child(remove)
		item.set_meta("thumb", picture)
		_puzzle_grid.add_child(item)
	_layout_puzzles()


func _thumbnail(path: String) -> Texture2D:
	if _thumbs.has(path):
		return _thumbs[path]
	var texture: Texture2D = null
	if path.begins_with("res://"):
		texture = load(path)
	else:
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	_thumbs[path] = texture
	return texture


func _open_file_dialog() -> void:
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.use_native_dialog = true
		_file_dialog.title = "Puzzle Görseli Seç"
		_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.bmp ; Görseller"])
		_file_dialog.file_selected.connect(_on_puzzle_file)
		add_child(_file_dialog)
	_file_dialog.popup_centered_ratio(0.7)


func _on_puzzle_file(path: String) -> void:
	var saved := Game.add_custom_puzzle_from_file(path)
	_puzzle_status.text = "Puzzle görseli eklendi." if saved else "Puzzle eklenemedi."
	_puzzle_status.visible = true
