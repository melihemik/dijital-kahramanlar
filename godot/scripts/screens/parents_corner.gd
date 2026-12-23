class_name ParentsCorner
extends Control
## Ebeveyn köşesi. Önce küçük çocuğun geçemeyeceği bir çarpma sorusu, sonra ayarlar ve bilgi.

## restart: ilerleme silindiyse gezegen yeniden kurulur.
signal closed(restart: bool)

var _glass: ShaderMaterial
var _content: Control
var _leaving := false
var _tries := 0
var _erased := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_glass = Frost.cover(self, 0.28, Color(0.16, 0.42, 0.78), Color(0.24, 0.18, 0.62))
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Safe.fit(_content))
	var back := ToyButton.round_icon("close", "red", 124)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(close)
	_content.add_child(back)
	back.size = back.get_combined_minimum_size()
	Sound.play_sfx("bubble")
	_show_gate()


func _page() -> Control:
	var old := _content.get_node_or_null("Page") as Control
	if old != null:
		# Eski sayfa solup çekilirken düğmeleri artık basılmaz.
		old.name = "Old"
		for button: BaseButton in old.find_children("*", "BaseButton", true, false):
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		old.pivot_offset = old.size * 0.5
		var out := old.create_tween().set_parallel(true)
		out.tween_property(old, "modulate:a", 0.0, 0.16)
		out.tween_property(old, "scale", Vector2.ONE * 0.92, 0.16)
		out.chain().tween_callback(old.queue_free)
	var page := Control.new()
	page.name = "Page"
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(page)
	_content.add_child(page)
	_content.move_child(page, 0)
	return page


func _add_title(column: Control, letters: float) -> void:
	var title := Toy.title("EBEVEYN KÖŞESİ", letters, Color.WHITE, Pal.INK, 0.2)
	column.add_child(title)
	# Kutular iki karede yerine oturur; başlık o zamana dek görünmez.
	Toy.pop_in(title, 0.06, 0.4, 0.5)


# ---------------------------------------------------------------------------
# Kapı
# ---------------------------------------------------------------------------

func _show_gate() -> void:
	var column := Toy.vbox(34)
	Toy.full(column)
	_page().add_child(column)
	var a := randi_range(6, 9)
	var b := randi_range(6, 9)
	_add_title(column, 104)
	var body := Toy.vbox(6)
	body.add_child(Toy.label("Devam etmek için sonucu seçin", 48, Pal.INK_SOFT))
	body.add_child(Toy.label("%d × %d = ?" % [a, b], 130, Pal.INK))
	var card := Toy.card(body, "cream", Vector2(90, 14), {"radius": 60.0})
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(card)
	Toy.pop_in(card, 0.05)
	var answers: Array = [a * b, a * b + randi_range(1, 4), a * b - randi_range(2, 6), (a + 1) * b + randi_range(1, 3)]
	answers.shuffle()
	var row := Toy.hbox(30)
	column.add_child(row)
	for i in answers.size():
		var button := ToyButton.create(str(answers[i]), "blue", "", 78)
		button.min_size = Vector2(230, 170)
		button.pressed.connect(_answer.bind(int(answers[i]) == a * b))
		row.add_child(button)
		Toy.pop_in(button, 0.12 + 0.05 * i)


func _answer(right: bool) -> void:
	if right:
		Sound.play_sfx("unlock")
		_show_settings()
		return
	Sound.play_sfx("wrong")
	_tries += 1
	if _tries >= 2:
		close()
	else:
		_show_gate()


# ---------------------------------------------------------------------------
# Ayarlar
# ---------------------------------------------------------------------------

func _show_settings() -> void:
	var page := _page()
	var column := Toy.vbox(22)
	Toy.full(column)
	page.add_child(column)
	_add_title(column, 88)
	var row := Toy.hbox(28)
	column.add_child(row)
	var left := Toy.vbox(12)
	for item: Array in [["Müzik", "music", "music_volume", "blue"], ["Efektler", "speaker", "sfx_volume", "pink"], ["Anlatıcı", "megaphone", "voice_volume", "green"]]:
		var slider := ToySlider.create(float(Quality.get(String(item[2]))), String(item[3]))
		slider.custom_minimum_size.x = 400
		slider.value_changed.connect(func(value: float) -> void:
			Quality.set(String(item[2]), value)
			Quality.save_options()
			Sound.apply_volumes()
			if item[2] == "voice_volume":
				Voice.chirp("praise_1")
		)
		left.add_child(_line(String(item[0]), String(item[1]), String(item[3]), slider))
	var buzz := ToySwitch.create(Quality.haptics)
	buzz.toggled.connect(func(on: bool) -> void:
		Quality.haptics = on
		Quality.save_options()
		Sound.buzz(60)
	)
	left.add_child(_line("Titreşim", "phone", "purple", buzz))
	row.add_child(Toy.card(left, "cream", Vector2(44, 16), {"radius": 50.0}))
	var right := Toy.vbox(10)
	right.add_child(_heading("Mola hatırlatması", "reminder"))
	right.add_child(_choices([["15 dk", 15], ["20 dk", 20], ["30 dk", 30], ["Kapalı", 0]], Quality.break_minutes, func(value: Variant) -> void:
		Quality.break_minutes = int(value)
		Quality.save_options()
	))
	right.add_child(_heading("Görüntü", "screen"))
	right.add_child(_choices([["Otomatik", "auto"], ["Hızlı", "low"], ["Orta", "medium"], ["En iyi", "high"]], Quality.mode, func(value: Variant) -> void: Quality.set_mode(String(value))))
	var erase := ToyButton.create("İlerlemeyi sıfırla", "red", "trash", 42)
	erase.padding = Vector2(36, 12)
	erase.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	erase.pressed.connect(_erase.bind(erase))
	right.add_child(erase)
	row.add_child(Toy.card(right, "cream", Vector2(44, 16), {"radius": 50.0}))
	var about := Toy.hbox(34)
	var mark := NoirlangMark.create(150)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	about.add_child(mark)
	var version := String(ProjectSettings.get_setting("application/config/version", ""))
	var words := Toy.vbox(-10)
	words.add_child(_left("Dijital Kahramanlar %s — Bir Noirlang oyunu, bir UNİDES projesi" % version, 46, Color("#7a3df0"), true))
	words.add_child(_left("İnternet gerekmez. Reklam ve satın alma yoktur. Hiçbir kişisel bilgi toplanmaz;", 40, Pal.INK, false))
	words.add_child(_left("yıldızlar ve çıkartmalar yalnızca bu cihazda saklanır.", 40, Pal.INK, false))
	about.add_child(words)
	var foot := Toy.card(about, "white", Vector2(40, 0), {"radius": 50.0})
	foot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(foot)
	Toy.pop_in(row.get_child(0), 0.02)
	Toy.pop_in(row.get_child(1), 0.08)
	Toy.pop_in(foot, 0.14)


func _left(text: String, letters: float, color: Color, bold: bool) -> Label:
	var line := Toy.label(text, letters, color, bold)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return line


func _line(text: String, icon: String, paint: String, control: Control) -> Control:
	var row := Toy.hbox(24, BoxContainer.ALIGNMENT_BEGIN)
	row.custom_minimum_size.y = 108
	var disc := ToyPanel.create(paint, {"radius": 50.0, "depth": 6.0, "border": 6.0, "shadow": 6.0})
	disc.custom_minimum_size = Vector2(96, 102)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var picture := Toy.icon(icon, 62)
	picture.position = Vector2(17, 16)
	disc.add_child(picture)
	row.add_child(disc)
	var words := _left(text, 50, Pal.INK, true)
	words.custom_minimum_size.x = 230
	row.add_child(words)
	row.add_child(control)
	return row


func _heading(text: String, icon: String) -> Control:
	var row := Toy.hbox(16)
	row.add_child(Toy.icon(icon, 72))
	row.add_child(Toy.label(text, 50, Pal.INK))
	return row


func _choices(items: Array, current: Variant, apply: Callable) -> Control:
	var row := Toy.hbox(12)
	for item: Array in items:
		var button := ToyButton.create(String(item[0]), "green" if item[1] == current else "purple", "", 42)
		button.padding = Vector2(26, 12)
		button.pressed.connect(func() -> void:
			apply.call(item[1])
			for other: ToyButton in row.get_children():
				other.set_paint("green" if other == button else "purple")
		)
		row.add_child(button)
	return row


## Silmeden önce ikinci bir dokunuş ister.
func _erase(button: ToyButton) -> void:
	if not button.has_meta("sure"):
		button.set_meta("sure", true)
		button.set_text("Emin misiniz? Yine dokunun")
		Toy.bump(button)
		return
	if _erased:
		return
	_erased = true
	Progress.reset()
	Sound.play_sfx("trash")
	button.set_icon("check")
	button.set_text("Sıfırlandı")
	button.set_paint("green")


func close() -> void:
	if _leaving:
		return
	_leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Frost.clear(self, _glass, 0.2)
	var tween := create_tween()
	tween.tween_property(_content, "modulate:a", 0.0, 0.18)
	await tween.finished
	closed.emit(_erased)
	queue_free()
