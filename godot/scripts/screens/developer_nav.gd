class_name DeveloperNav
extends Control
## Geliştirici kısayolları: sol alttaki anahtar düğmesi, her ekrana atlayan paneli açar.

signal settings_requested
signal jump_requested(key: String)

const LINKS := [
	["intro", "Başlık", "home", "purple"],
	["balloon", "Balon", "g_balloon", "pink"],
	["worm", "Solucan", "g_worm", "yellow"],
	["bridge", "Boşluk", "g_bridge", "blue"],
	["cup", "Bardak", "g_cup", "purple"],
	["match", "Eşleştir", "g_match", "orange"],
	["maze", "Virüs Avı", "g_maze", "red"],
	["puzzleSetup", "Puzzle Seç", "picture", "teal"],
	["puzzle", "Puzzle", "g_puzzle", "purple"],
	["winner", "Kazanan", "trophy", "yellow"],
]

var _drawer: Control
var _open := false


func _ready() -> void:
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var toggle := ToyButton.round_icon("wrench", "night", 68, "Geliştirici kısayolları")
	toggle.focus_mode = Control.FOCUS_NONE
	add_child(toggle)
	toggle.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	toggle.offset_left = 22
	toggle.offset_right = 90
	toggle.offset_top = -98
	toggle.offset_bottom = -22
	toggle.modulate.a = 0.85
	toggle.pressed.connect(func() -> void: _set_open(not _open))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	for link: Array in LINKS:
		grid.add_child(_link(link[1], link[3], link[2], func() -> void: jump_requested.emit(String(link[0]))))
	var column := Toy.vbox(10)
	column.add_child(grid)
	column.add_child(_link("Ayarlar", "night", "gear", settings_requested.emit))
	_drawer = Toy.card(column, "cream", Vector2(22, 18), {"radius": 34.0, "depth": 10.0})
	add_child(_drawer)
	_drawer.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_drawer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_drawer.offset_left = 22
	_drawer.offset_bottom = -112
	_drawer.offset_top = -112
	_drawer.visible = false


func _link(text: String, paint: String, icon_name: String, action: Callable) -> ToyButton:
	var button := ToyButton.create(text, paint, icon_name, 24)
	button.padding = Vector2(18, 8)
	button.min_size = Vector2(196, 0)
	button.panel.radius = 22.0
	button.panel.depth = 7.0
	button.panel.border = 4.0
	button.panel.shadow = 8.0
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void:
		_set_open(false)
		action.call()
	)
	return button


func _set_open(value: bool) -> void:
	_open = value
	if value:
		_drawer.visible = true
		_drawer.pivot_offset = Vector2(40, _drawer.size.y)
		Toy.pop_in(_drawer, 0.0, 0.32, 0.3)
	else:
		_drawer.visible = false
