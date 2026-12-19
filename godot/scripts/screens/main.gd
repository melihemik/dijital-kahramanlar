extends Control
## Kök sahne: oturum fazına göre ekranı kurar; ayarlar butonu, ayarlar penceresi
## ve geliştirici kısayollarını üst katmanda tutar.

var _screen_layer: Control
var _overlay_layer: Control
var _screen: Control
var _screen_key := ""
var _settings: Control
var _settings_button: PixelButton
var _dev_nav: Control


func _ready() -> void:
	theme = UI.theme()
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_layer = UI.full_rect(Control.new())
	_screen_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen_layer)
	_overlay_layer = UI.full_rect(Control.new())
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_layer)

	_settings_button = PixelButton.icon_button("gear", "settings", "Ayarlar")
	_settings_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_settings_button.offset_left = -72
	_settings_button.offset_right = -24
	_settings_button.offset_top = 24
	_settings_button.offset_bottom = 72
	_settings_button.pressed.connect(open_settings)
	_overlay_layer.add_child(_settings_button)

	Game.session_changed.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			var window := get_window()
			if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
				window.mode = Window.MODE_MAXIMIZED
			else:
				window.mode = Window.MODE_FULLSCREEN
			get_viewport().set_input_as_handled()


func _key() -> String:
	var data := Game.data
	return "%s|%d|%s|%s|%d" % [data.phase, int(data.activeGameIndex), data.activeGroup, str(Game.is_running()), Game.nonce]


func _refresh() -> void:
	var key := _key()
	if key != _screen_key:
		_screen_key = key
		_rebuild_screen()
	_update_overlay()


func _rebuild_screen() -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()
	_screen = _make_screen()
	_screen_layer.add_child(_screen)
	_apply_settings_visibility()


func _make_screen() -> Control:
	match String(Game.data.phase):
		"playing":
			match Game.active_game_id():
				"worm":
					return WormGame.new()
				"bridge":
					return BridgeGame.new()
				"cup":
					return CupGame.new()
				"match":
					return MatchGame.new()
				"maze":
					return MazeGame.new()
				"puzzle":
					return PuzzleGame.new()
				_:
					return BalloonGame.new()
		"puzzleSetup":
			return PuzzleSetupScreen.new()
		"winner":
			return WinnerScreen.new()
	return IntroScreen.new()


func _update_overlay() -> void:
	var developer := bool(Game.data.settings.get("developerMode", false))
	_settings_button.visible = not developer and _settings == null
	if developer and _dev_nav == null:
		_dev_nav = DeveloperNav.new()
		_dev_nav.settings_requested.connect(open_settings)
		_overlay_layer.add_child(_dev_nav)
	elif not developer and _dev_nav != null:
		_dev_nav.queue_free()
		_dev_nav = null
	if _dev_nav != null:
		_dev_nav.visible = _settings == null


func open_settings() -> void:
	if _settings != null:
		return
	_settings = SettingsScreen.new()
	_settings.closed.connect(close_settings)
	add_child(_settings)
	_apply_settings_visibility()
	_update_overlay()


func close_settings() -> void:
	if _settings == null:
		return
	_settings.queue_free()
	_settings = null
	_apply_settings_visibility()
	_update_overlay()


func _apply_settings_visibility() -> void:
	if not is_instance_valid(_screen):
		return
	var open := _settings != null
	_screen.visible = not open
	_screen.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
