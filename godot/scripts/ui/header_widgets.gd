class_name HeaderWidgets
## Oyun ekranı başlığındaki skor kutuları ve süre göstergesi.


class ScoreBox extends PanelContainer:
	var group_key := "A"
	var _style: InkBox
	var _name_label: Label
	var _score_label: Label

	func _init(key: String) -> void:
		group_key = key
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 88)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_style = InkBox.make(Pal.FG, 5.0, 8.0, Vector2(12, 12))
		add_theme_stylebox_override("panel", _style)
		var column := UI.vbox(2, BoxContainer.ALIGNMENT_CENTER)
		add_child(column)
		_name_label = UI.label("", 25.6)
		_score_label = UI.label("0", 44.8)
		column.add_child(_name_label)
		column.add_child(_score_label)

	func _ready() -> void:
		Game.session_changed.connect(refresh)
		refresh()

	func refresh() -> void:
		_name_label.text = Game.group_name(group_key)
		_score_label.text = str(Game.group_score(group_key))
		var active := Game.active_group() == group_key
		_style.bg = Pal.ACTIVE_SCORE if active else Pal.FG
		queue_redraw()


class TimerBox extends PanelContainer:
	var _label: Label

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(160, 88)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_theme_stylebox_override("panel", InkBox.make(Pal.FG, 5.0, 8.0, Vector2(24, 8)))
		_label = UI.label("0:00", 51.2)
		add_child(_label)

	func _process(_delta: float) -> void:
		_label.text = Game.format_time(Game.get_time_left())


static func build_header() -> HBoxContainer:
	var header := UI.hbox(24)
	header.custom_minimum_size = Vector2(0, 112)
	header.add_child(ScoreBox.new("A"))
	header.add_child(TimerBox.new())
	header.add_child(ScoreBox.new("B"))
	return header
