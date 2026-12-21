class_name PuzzleSetupScreen
extends Control
## Puzzle öncesi zorluk seçimi (web: PuzzleSetupScreen). Basit 3x3 / Orta 4x4 / Zor 5x5;
## seçili olan yeşil (true-answer-button), diğerleri kırmızı. "Devam Et" puzzle turunu açar.

var _panel: PanelContainer
var _title: Label
var _options: Array[PixelButton] = []


func _ready() -> void:
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.background())

	_panel = PanelContainer.new()
	var style := InkBox.make(Color(1.0, 0.953, 0.875, 0.9), 5.0, 10.0, Vector2(24, 24))
	style.shadow_color = Color(0.169, 0.086, 0.075, 0.22)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.center_in(self, _panel)

	var column := UI.vbox(20, BoxContainer.ALIGNMENT_CENTER)
	_panel.add_child(column)
	_title = UI.wrap_label("Puzzle Zorluğunu Seç", 48)
	column.add_child(_title)

	# Üç eşit sütun (web: grid-template-columns: repeat(3, minmax(0, 1fr)); gap 14px)
	var options := UI.hbox(14)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(options)
	for option in QuestionBank.PUZZLE_DIFFICULTY_OPTIONS:
		var button := PixelButton.create(String(option.label), "small")
		button.compact = true
		button.wrap_text = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_stretch_ratio = 1.0
		var key := String(option.key)
		button.set_meta("key", key)
		button.pressed.connect(func() -> void: Game.set_puzzle_difficulty(key))
		options.add_child(button)
		_options.append(button)

	var actions := UI.vbox(10, BoxContainer.ALIGNMENT_CENTER)
	column.add_child(actions)
	var start := PixelButton.create("Devam Et", "start")
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(Game.continue_to_puzzle)
	actions.add_child(start)
	var reset := PixelButton.icon_button("reset", "reset", "Sıfırla")
	reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reset.pressed.connect(Game.reset_progress)
	actions.add_child(reset)

	Game.session_changed.connect(_refresh)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_refresh()


func _layout() -> void:
	var viewport_size := get_viewport_rect().size
	# Uygulama düzeni: panel, oyun ekranlarındaki gibi 28px kenar boşlukları arasındaki
	# tüm genişliği kaplar.
	_panel.custom_minimum_size.x = maxf(320.0, viewport_size.x - 56.0)
	_title.add_theme_font_size_override("font_size", int(clampf(viewport_size.x * 0.04, 32.0, 48.0)))


func _refresh() -> void:
	var active := String(Game.data.gameState.get("transition", {}).get("puzzleDifficulty", "medium"))
	for button in _options:
		button.palette = "green" if String(button.get_meta("key")) == active else "red"
