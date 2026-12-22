class_name SettingsScreen
extends Control
## Ayarlar: ses, görüntü ve geliştirici seçenekleri; balon, solucan ve boşluk doldurma
## soruları için ekleme/silme formları; özel puzzle görselleri.

signal closed

const TABS := [
	["general", "Genel", "gear", "blue"],
	["balloon", "Balon", "g_balloon", "pink"],
	["worm", "Solucan", "g_worm", "yellow"],
	["bridge", "Boşluk Doldurma", "g_bridge", "green"],
	["puzzle", "Puzzle", "g_puzzle", "purple"],
]
const QUALITY := [["auto", "Otomatik"], ["low", "Düşük"], ["medium", "Orta"], ["high", "Yüksek"]]

var _curtain: ColorRect
var _surface: ShaderMaterial
var _page: Control
var _tab_buttons := {}
var _pages := {}
var _active := ""
var _scroll: ScrollContainer
var _host: MarginContainer
var _cards: Array[QuestionCard] = []
var _dev_switch: ToySwitch
var _full_switch: ToySwitch
var _quality_buttons := {}
var _puzzle_count: Label
var _puzzle_grid: GridContainer
var _puzzle_status: Label
var _file_dialog: FileDialog
var _thumbs := {}
var _signature := ""
var _leaving := false


func _ready() -> void:
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_curtain = ColorRect.new()
	Toy.full(_curtain)
	_surface = ShaderMaterial.new()
	_surface.shader = load("res://shaders/transition.gdshader")
	_curtain.material = _surface
	_surface.set_shader_parameter("kind", 1)
	_surface.set_shader_parameter("color_b", Color("#8fb8ff"))
	_surface.set_shader_parameter("color_c", Color("#4a5fe0"))
	add_child(_curtain)
	resized.connect(_fit)
	_fit()

	var frame := Toy.margin(_build_page(), 46, 26, 46, 30)
	Toy.full(frame)
	add_child(frame)
	_page = frame
	_page.modulate.a = 0.0
	_open_tab("general")
	Game.session_changed.connect(_refresh)
	_refresh()
	_show()


func _fit() -> void:
	_surface.set_shader_parameter("view", size)


func _show() -> void:
	Sound.play_sfx("bubble")
	_surface.set_shader_parameter("leaving", 0.0)
	var tween := create_tween()
	tween.tween_method(_set_progress, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		_page.modulate.a = 1.0
		_page.pivot_offset = _page.size * 0.5
		Toy.pop_in(_page, 0.0, 0.36, 0.9)
	)


func _set_progress(value: float) -> void:
	_surface.set_shader_parameter("progress", value)


func close() -> void:
	if _leaving:
		return
	_leaving = true
	_page.visible = false
	_surface.set_shader_parameter("leaving", 1.0)
	var tween := create_tween()
	tween.tween_method(_set_progress, 0.0, 1.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
	closed.emit()
	queue_free()


# ---------------------------------------------------------------------------
# Sayfa düzeni
# ---------------------------------------------------------------------------

func _build_page() -> Control:
	var column := Toy.vbox(18, BoxContainer.ALIGNMENT_BEGIN)
	var header := Toy.hbox(18, BoxContainer.ALIGNMENT_BEGIN)
	column.add_child(header)
	header.add_child(Toy.icon("gear", 92))
	var title := Toy.title("AYARLAR", 70, Color.WHITE, Pal.INK, 0.24)
	title.custom_minimum_size.y = 96
	header.add_child(title)
	var filler := Toy.spacer()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(filler)
	var quit := ToyButton.round_icon("close", "red", 88, "Kapat (Esc)")
	quit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(close)
	header.add_child(quit)

	var tabs := Toy.hbox(14, BoxContainer.ALIGNMENT_BEGIN)
	column.add_child(tabs)
	for tab: Array in TABS:
		var button := ToyButton.create(tab[1], tab[3], tab[2], 32)
		button.padding = Vector2(28, 10)
		button.panel.radius = 28.0
		button.panel.depth = 9.0
		button.pressed.connect(_open_tab.bind(String(tab[0])))
		tabs.add_child(button)
		_tab_buttons[tab[0]] = button

	var body := PanelContainer.new()
	body.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(ToyPanel.create("cream", {"radius": 44.0, "depth": 14.0, "border": 7.0, "shadow": 26.0, "gloss": 0.0}))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(Toy.margin(_scroll, 34, 30, 26, 42))
	_host = MarginContainer.new()
	_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_host.add_theme_constant_override("margin_right", 18)
	_scroll.add_child(_host)
	column.add_child(body)
	return column


func _open_tab(key: String) -> void:
	if key == _active:
		return
	_active = key
	for other: String in _tab_buttons:
		var button: ToyButton = _tab_buttons[other]
		# Yalnızca zemin koyulaşır; yazılar her sekmede okunaklı kalır.
		button.panel.modulate = Color.WHITE if other == key else Color(0.76, 0.76, 0.86)
		button.panel.param("glow_color", Color(1.0, 0.95, 0.6, 0.9 if other == key else 0.0))
	if not _pages.has(key):
		_pages[key] = _make_tab(key)
		_host.add_child(_pages[key])
	for other: String in _pages:
		(_pages[other] as Control).visible = other == key
	_scroll.scroll_vertical = 0
	var shown: Control = _pages[key]
	shown.modulate.a = 0.0
	create_tween().tween_property(shown, "modulate:a", 1.0, 0.18)


func _make_tab(key: String) -> Control:
	match key:
		"general":
			return _general_tab()
		"puzzle":
			return _puzzle_tab()
	var row := Toy.hbox(26, BoxContainer.ALIGNMENT_BEGIN)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for group_key: String in ["A", "B"]:
		var card := QuestionCard.new(key, group_key)
		row.add_child(card)
		card.refresh()
		_cards.append(card)
	return row


func _option_row(icon_name: String, title: String, hint: String, control: Control) -> Control:
	var line := Toy.hbox(24, BoxContainer.ALIGNMENT_BEGIN)
	line.add_child(_round_mark(icon_name))
	var words := Toy.vbox(-8)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := Toy.label(title, 36)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(head)
	if hint != "":
		var small := Toy.label(hint, 24, Pal.INK_SOFT, false)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(small)
	line.add_child(words)
	line.add_child(control)
	var card := Toy.card(line, "white", Vector2(24, 12), {"radius": 30.0, "depth": 7.0, "border": 4.0, "shadow": 8.0, "gloss": 0.0})
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card


## Beyaz simgeler renkli yuvarlağa oturur.
func _round_mark(icon_name: String) -> Control:
	var well := ToyPanel.create("blue", {"radius": 40.0, "depth": 6.0, "border": 4.0, "shadow": 6.0})
	well.custom_minimum_size = Vector2(76, 82)
	well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var picture := Toy.icon(icon_name, 46)
	picture.position = Vector2(15, 14)
	well.add_child(picture)
	return well


func _general_tab() -> Control:
	var column := Toy.vbox(14, BoxContainer.ALIGNMENT_BEGIN)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item: Array in [["music", "Müzik", "music_volume", "purple"], ["speaker", "Sesler", "sfx_volume", "blue"]]:
		var slider := ToySlider.create(float(Quality.get(item[2])), item[3])
		slider.custom_minimum_size.x = 560
		slider.size_flags_horizontal = Control.SIZE_SHRINK_END
		var property := String(item[2])
		slider.value_changed.connect(func(value: float) -> void:
			Quality.set(property, value)
			Sound.apply_volumes()
			Quality.save_options()
		)
		column.add_child(_option_row(item[0], item[1], "", slider))
	_full_switch = ToySwitch.create(Quality.fullscreen)
	_full_switch.toggled.connect(func(on: bool) -> void:
		Quality.fullscreen = on
		Quality.save_options()
		get_window().mode = Window.MODE_EXCLUSIVE_FULLSCREEN if on else Window.MODE_MAXIMIZED
	)
	column.add_child(_option_row("screen", "Tam ekran", "F11 tuşu da açıp kapatır.", _full_switch))
	var choices := Toy.hbox(10)
	for option: Array in QUALITY:
		var button := ToyButton.create(option[1], "white", "", 27)
		button.padding = Vector2(24, 9)
		button.panel.radius = 24.0
		button.panel.depth = 7.0
		button.panel.border = 4.0
		button.panel.shadow = 8.0
		button.pressed.connect(func() -> void:
			Quality.set_mode(String(option[0]))
			_mark_quality()
		)
		choices.add_child(button)
		_quality_buttons[option[0]] = button
	column.add_child(_option_row("picture", "Görüntü kalitesi", "Otomatik, bilgisayarın hızına göre ayarlar.", choices))
	_mark_quality()
	_dev_switch = ToySwitch.create(bool(Game.data.settings.get("developerMode", false)))
	_dev_switch.toggled.connect(func(on: bool) -> void: Game.set_developer_mode(on))
	column.add_child(_option_row("wrench", "Geliştirici modu", "Her ekrana doğrudan atlayan kısayol paneli.", _dev_switch))
	return column


func _mark_quality() -> void:
	for key: String in _quality_buttons:
		(_quality_buttons[key] as ToyButton).set_paint("green" if key == Quality.mode else "white")


# ---------------------------------------------------------------------------
# Puzzle görselleri
# ---------------------------------------------------------------------------

func _puzzle_tab() -> Control:
	var column := Toy.vbox(16, BoxContainer.ALIGNMENT_BEGIN)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var choose := ToyButton.create("Dosya Seç", "green", "plus", 32)
	choose.padding = Vector2(30, 10)
	choose.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	choose.pressed.connect(_open_file_dialog)
	var row := _option_row("picture", "Puzzle görseli ekle", " ", choose)
	_puzzle_count = row.find_children("*", "Label", true, false)[1] as Label
	column.add_child(row)
	_puzzle_status = SettingsScreen.note("")
	_puzzle_status.visible = false
	column.add_child(_puzzle_status)
	_puzzle_grid = GridContainer.new()
	_puzzle_grid.columns = 6
	_puzzle_grid.add_theme_constant_override("h_separation", 18)
	_puzzle_grid.add_theme_constant_override("v_separation", 18)
	column.add_child(_puzzle_grid)
	_refresh_puzzles()
	return column


func _refresh_puzzles() -> void:
	if _puzzle_grid == null:
		return
	var puzzles: Array = Game.data.settings.get("customPuzzles", [])
	_puzzle_count.text = "%d özel puzzle görseli" % puzzles.size()
	for child in _puzzle_grid.get_children():
		child.queue_free()
	for puzzle: Dictionary in puzzles:
		var puzzle_id := String(puzzle.get("id", ""))
		var remove := SettingsScreen.small_button("Sil", "red", "trash")
		remove.pressed.connect(func() -> void: Game.remove_custom_puzzle(puzzle_id))
		_puzzle_grid.add_child(_picture_card(String(puzzle.get("imageUrl", "")), remove))
	# Oyunla gelen resimler de görünür; kilitlidir, silinmez.
	for group_key: String in QuestionBank.PUZZLE_IMAGE_POOLS:
		for path: String in QuestionBank.PUZZLE_IMAGE_POOLS[group_key]:
			var owner_row := Toy.hbox(10)
			owner_row.custom_minimum_size.y = 52
			owner_row.add_child(Toy.icon("avatar_%s" % group_key.to_lower(), 48))
			owner_row.add_child(SettingsScreen.note(Game.group_name(group_key), 26))
			owner_row.add_child(Toy.icon("lock", 34))
			_puzzle_grid.add_child(_picture_card(path, owner_row))


func _picture_card(path: String, footer: Control) -> Control:
	var column := Toy.vbox(12)
	var picture := TextureRect.new()
	picture.texture = _thumbnail(path)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.custom_minimum_size = Vector2(236, 236)
	column.add_child(picture)
	column.add_child(footer)
	return Toy.card(column, "white", Vector2(16, 16), {"radius": 26.0, "depth": 7.0, "border": 4.0, "shadow": 8.0, "gloss": 0.0})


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
		_file_dialog.canceled.connect(_restore_window)
		add_child(_file_dialog)
	# Sistemin dosya penceresi, özel tam ekranın arkasında kalmasın.
	if get_window().mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		get_window().mode = Window.MODE_FULLSCREEN
	_file_dialog.popup_centered_ratio(0.7)


func _restore_window() -> void:
	if Quality.fullscreen and get_window().mode == Window.MODE_FULLSCREEN:
		get_window().mode = Window.MODE_EXCLUSIVE_FULLSCREEN


func _on_puzzle_file(path: String) -> void:
	_restore_window()
	var saved := Game.add_custom_puzzle_from_file(path)
	_puzzle_status.text = "Puzzle görseli eklendi." if saved else "Puzzle eklenemedi."
	_puzzle_status.visible = true


# ---------------------------------------------------------------------------
# Yenileme
# ---------------------------------------------------------------------------

func _refresh() -> void:
	var settings: Dictionary = Game.data.settings
	var developer := bool(settings.get("developerMode", false))
	if _dev_switch != null and _dev_switch.button_pressed != developer:
		_dev_switch.sync(developer)
	# Listeler yalnızca özel sorular/görseller değişince yeniden kurulur (yazılan metin korunur).
	var signature := JSON.stringify([settings.get("customQuestions"), settings.get("customPuzzles")])
	if signature == _signature:
		return
	_signature = signature
	for card in _cards:
		card.refresh()
	_refresh_puzzles()


# ---------------------------------------------------------------------------
# Form parçaları
# ---------------------------------------------------------------------------

static func text_area(placeholder: String, rows: int) -> TextEdit:
	var area := TextEdit.new()
	area.placeholder_text = placeholder
	area.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	area.custom_minimum_size = Vector2(10, rows * 36 + 22)
	return area


static func line_edit(placeholder: String) -> LineEdit:
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.custom_minimum_size.x = 10
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return input


static func select(options: Array, selected: int) -> OptionButton:
	var button := OptionButton.new()
	for option in options:
		button.add_item(String(option))
	button.select(maxi(0, selected))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


## Başlıklı alan.
static func field(title: String, control: Control) -> VBoxContainer:
	var box := Toy.vbox(0, BoxContainer.ALIGNMENT_BEGIN)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := Toy.label(title, 24, Pal.INK_SOFT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(head)
	box.add_child(control)
	return box


static func note(text: String, font_size: float = 26.0, color: Color = Pal.INK) -> Label:
	var label := Toy.label(text, font_size, color, false)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


static func small_button(text: String, paint: String, icon_name: String = "") -> ToyButton:
	var button := ToyButton.create(text, paint, icon_name, 26)
	button.padding = Vector2(20, 7)
	button.panel.radius = 22.0
	button.panel.depth = 7.0
	button.panel.border = 4.0
	button.panel.shadow = 6.0
	return button


## Bir grup için soru ekleme formu ve kayıtlı soru listesi.
class QuestionCard extends VBoxContainer:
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

	func _init(game: String, group: String) -> void:
		game_id = game
		group_key = group
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_stretch_ratio = 1.0
		custom_minimum_size.x = 100
		add_theme_constant_override("separation", 16)
		var head := Toy.hbox(16, BoxContainer.ALIGNMENT_BEGIN)
		head.add_child(Toy.icon("avatar_%s" % group.to_lower(), 84))
		var title := Toy.label("%s Grubu" % group, 42, Pal.team(group, "dark"))
		head.add_child(title)
		_count = Toy.label("", 24, Pal.INK_SOFT, false)
		head.add_child(_count)
		add_child(head)
		var form := Toy.vbox(12, BoxContainer.ALIGNMENT_BEGIN)
		var sheet := Toy.card(form, "white", Vector2(24, 20), {"radius": 30.0, "depth": 7.0, "border": 4.0, "shadow": 8.0, "gloss": 0.0})
		add_child(sheet)
		match game_id:
			"balloon":
				_question = SettingsScreen.text_area("Soru metni (ör: Hangisi güçlü bir şifredir?)", 2)
				form.add_child(_question)
				_correct = SettingsScreen.line_edit("Doğru cevap (ör: k7!mP9x#)")
				form.add_child(SettingsScreen.field("Doğru Balon Seçeneği", _correct))
				var grid := GridContainer.new()
				grid.columns = 2
				grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_theme_constant_override("h_separation", 10)
				grid.add_theme_constant_override("v_separation", 10)
				for hint: String in ["Yanlış 1 (ör: 123456)", "Yanlış 2 (ör: advesoyad)", "Yanlış 3 (ör: 000000)", "Yanlış 4 (ör: dogumyili)"]:
					var input := SettingsScreen.line_edit(hint)
					grid.add_child(input)
					_wrongs.append(input)
				form.add_child(SettingsScreen.field("Yanlış Balon Seçenekleri (4 Adet)", grid))
			"worm":
				_question = SettingsScreen.text_area("Soru metni", 3)
				form.add_child(_question)
				var row := Toy.hbox(14)
				_answer = SettingsScreen.select(["Doğru", "Yanlış"], 0)
				row.add_child(SettingsScreen.field("Doğru Cevap", _answer))
				var values: Array = []
				for value: int in QuestionBank.WORM_VALUE_OPTIONS:
					values.append(str(value))
				_points = SettingsScreen.select(values, QuestionBank.WORM_VALUE_OPTIONS.find(20))
				row.add_child(SettingsScreen.field("Puan", _points))
				form.add_child(row)
			_:
				_question = SettingsScreen.text_area("Boşluklu cümle (ör: Güçlü bir ____ seçmeliyiz.)", 3)
				form.add_child(_question)
				_correct = SettingsScreen.line_edit("Örn: şifre")
				form.add_child(SettingsScreen.field("Doğru Seçenek", _correct))
				_wrong_list = SettingsScreen.line_edit("Örn: renk, oyuncak")
				form.add_child(SettingsScreen.field("Yanlış Seçenekler (virgülle)", _wrong_list))
		var submit := SettingsScreen.small_button("Balon Sorusu Ekle" if game_id == "balloon" else "Soru Ekle", "green", "plus")
		submit.pressed.connect(_submit)
		form.add_child(submit)
		_status = SettingsScreen.note("")
		_status.visible = false
		form.add_child(_status)
		_list = Toy.vbox(8, BoxContainer.ALIGNMENT_BEGIN)
		add_child(_list)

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
					"gameId": "worm", "groupKey": group_key, "questionText": question_text,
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
			_list.add_child(SettingsScreen.note("Kayıtlı soru yok."))
			return
		for question: Dictionary in questions:
			var question_id := String(question.get("id", ""))
			var custom_item := question_id.begins_with("custom-")
			_list.add_child(_item(String(question.get("question", "")), _details(question, custom_item), question_id if custom_item else ""))

	func _details(question: Dictionary, custom_item: bool) -> String:
		var source := "Kaynak: %s" % ("Özel" if custom_item else "Hazır")
		var choices := QuestionBank.answer_choices(question)
		if game_id == "worm":
			var answer := "Yanlış"
			for choice: Dictionary in choices:
				if choice.get("text", "") == "Doğru":
					answer = "Doğru" if choice.get("isCorrect", false) else "Yanlış"
					break
			return "%s | Cevap: %s | Puan: %d" % [source, answer, QuestionBank.worm_point_value(question, 0)]
		var correct: Variant = QuestionBank.correct_choice(question)
		var text := "%s | Doğru: %s" % [source, correct.get("text", "-") if correct else "-"]
		var others: Array = []
		for choice: Dictionary in choices:
			if not choice.get("isCorrect", false):
				others.append(String(choice.get("text", "")))
		if not others.is_empty():
			text += "\nYanlışlar: %s" % ", ".join(others)
		return text

	func _item(title: String, details: String, removable_id: String) -> Control:
		var row := Toy.hbox(14, BoxContainer.ALIGNMENT_BEGIN)
		var words := Toy.vbox(-4, BoxContainer.ALIGNMENT_BEGIN)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head := Toy.label(title, 25)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.label_settings.line_spacing = -10
		words.add_child(head)
		var small := SettingsScreen.note(details, 21, Pal.INK_SOFT)
		small.label_settings.line_spacing = -8
		words.add_child(small)
		row.add_child(words)
		if removable_id != "":
			var remove := SettingsScreen.small_button("Sil", "red", "trash")
			remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			remove.pressed.connect(_remove.bind(removable_id))
			row.add_child(remove)
		else:
			var lock := Toy.icon("lock", 38)
			lock.modulate = Pal.with_alpha(Pal.INK_SOFT, 0.7)
			lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(lock)
		var sheet := PanelContainer.new()
		sheet.add_theme_stylebox_override("panel", Toy._sheet(Color.WHITE, Color("#e5dbf5"), 3, 20, Vector2(18, 6)))
		sheet.add_child(row)
		return sheet
