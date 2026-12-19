class_name DeveloperNav
extends PanelContainer
## Geliştirici kısayolları (web: DeveloperQuickNav): sol üstte iki sütunlu küçük panel;
## ayarlar dişlisi ve her ekrana doğrudan atlama butonları.

signal settings_requested

const LINKS := [
	["intro", "Ana"],
	["balloon", "Balon"],
	["worm", "Yılan"],
	["bridge", "Boşluk"],
	["cup", "Bardak"],
	["match", "Eşleştir"],
	["maze", "Virüs Avı"],
	["puzzleSetup", "Puzzle Seç"],
	["puzzle", "Puzzle"],
	["winner", "Kazanan"],
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(24, 24)
	var style := InkBox.make(Color(1.0, 0.953, 0.875, 0.88), 4.0, 8.0, Vector2(10, 10))
	style.border_color = Color(0.169, 0.086, 0.075, 0.7)
	style.shadow_color = Color(0.169, 0.086, 0.075, 0.2)
	add_theme_stylebox_override("panel", style)

	# web: grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)

	var gear := PixelButton.icon_button("gear", "settings", "Ayarlar")
	gear.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	gear.pressed.connect(func() -> void: settings_requested.emit())
	grid.add_child(gear)

	var buttons: Array[PixelButton] = []
	for link in LINKS:
		var button := PixelButton.create(String(link[1]), "tiny")
		button.size_flags_horizontal = Control.SIZE_FILL
		var key := String(link[0])
		button.pressed.connect(func() -> void: Game.jump_to_scene(key))
		grid.add_child(button)
		buttons.append(button)

	# Eşit sütunlar: her buton en geniş butonun genişliğini alır.
	var widest := 0.0
	for button in buttons:
		widest = maxf(widest, button.get_combined_minimum_size().x)
	for button in buttons:
		button.custom_minimum_size.x = widest
