extends Node
## Oyunun kökü. Ekranlar arası akışı yönetir: oturum değiştikçe önce sonuç,
## sonra geçiş animasyonu, gerekiyorsa dünya haritası ve yeni sahne gelir.
## Sahne değişimi her zaman geçiş perdesi kapalıyken yapılır.

const TITLE_KEY := "title"

var transition: TransitionLayer
var overlay: CanvasLayer
var overlay_root: Control
var screen: Node
var showing_title := true

var _screen_key := ""
var _place := {}
var _switching := false
var _pause_menu: PauseMenu
var _settings: SettingsScreen
var _dev_nav: DeveloperNav


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = true
	_apply_window_mode()
	overlay = CanvasLayer.new()
	overlay.layer = 40
	add_child(overlay)
	overlay_root = Toy.layer_root()
	overlay.add_child(overlay_root)
	transition = TransitionLayer.new()
	add_child(transition)
	Game.session_changed.connect(_refresh)
	Game.on_title = true
	_boot()


func _apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--windowed") or OS.has_feature("movie"):
		return
	if not Quality.fullscreen:
		get_window().mode = Window.MODE_MAXIMIZED


func _boot() -> void:
	_switching = true
	var style := _title_style()
	transition.cover_now(style)
	var loader := LoadingBadge.new()
	transition.add_child(loader)
	Assets.preload_models(Assets.all_model_names())
	var started := Time.get_ticks_msec()
	while Assets.preload_progress() < 1.0 and Time.get_ticks_msec() - started < 15000:
		loader.set_progress(Assets.preload_progress())
		await get_tree().process_frame
	loader.set_progress(1.0)
	_put_screen(IntroScreen.new(), TITLE_KEY)
	await loader.leave()
	_update_overlay()
	_screen_shown()
	await transition.reveal(style)
	_switching = false
	_refresh()


# ---------------------------------------------------------------------------
# Ekran akışı
# ---------------------------------------------------------------------------

func _current_place() -> Dictionary:
	var data := Game.data
	return {
		"phase": TITLE_KEY if showing_title or data.phase == "intro" else String(data.phase),
		"index": int(data.activeGameIndex),
		"group": String(data.activeGroup),
		"nonce": Game.nonce,
	}


func _key_of(place: Dictionary) -> String:
	if place.phase == TITLE_KEY:
		return TITLE_KEY
	return "%s|%d|%s|%d" % [place.phase, place.index, place.group, place.nonce]


func _refresh() -> void:
	_update_overlay()
	if not _switching and _key_of(_current_place()) != _screen_key:
		_switch()


func _switch() -> void:
	_switching = true
	while _key_of(_current_place()) != _screen_key:
		var from := _place
		if screen is Level and from.get("nonce") == Game.nonce and not showing_title:
			await (screen as Level).show_result()
		var to := _current_place()
		if to.phase == "intro" or Game.data.phase == "intro":
			showing_title = true
			to = _current_place()
		Game.on_title = to.phase == TITLE_KEY
		if _wants_map(from, to):
			await _visit_map(from, to)
			if _key_of(_current_place()) != _key_of(to):
				continue
		var style := _style_for(from, to)
		await transition.cover(style)
		to = _current_place()
		_put_screen(_make_screen(to), _key_of(to))
		_place = to
		_update_overlay()
		_screen_shown()
		await transition.reveal(style, float(style.get("hold", 0.0)))
	_switching = false
	_update_overlay()


func _wants_map(from: Dictionary, to: Dictionary) -> bool:
	if to.phase == TITLE_KEY or not Game.map_trip:
		return false
	if from.get("phase", TITLE_KEY) == TITLE_KEY:
		return to.phase != "winner" and to.group == "A"
	if from.nonce != to.nonce:
		return false
	return to.phase == "winner" or (to.index != from.index and to.phase != "winner")


func _visit_map(from: Dictionary, to: Dictionary) -> void:
	var style := _plain_style()
	await transition.cover(style)
	var map := MapScreen.new()
	map.goal = Game.data.games.size() if to.phase == "winner" else int(to.index)
	map.start = -1 if from.get("phase", TITLE_KEY) == TITLE_KEY and map.goal == 0 else maxi(0, map.goal - 1)
	_put_screen(map, "map")
	_update_overlay()
	await transition.reveal(style)
	await map.travel()


func _make_screen(place: Dictionary) -> Node:
	match String(place.phase):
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


func _put_screen(next: Node, key: String) -> void:
	if is_instance_valid(screen):
		remove_child(screen)
		screen.queue_free()
	screen = next
	_screen_key = key
	add_child(screen)
	move_child(screen, 0)
	if screen is Level:
		(screen as Level).hud.pause_requested.connect(open_pause)
	elif screen is IntroScreen:
		var intro := screen as IntroScreen
		intro.start_requested.connect(_start_new)
		intro.continue_requested.connect(_continue)
		intro.settings_requested.connect(open_settings)
		intro.quit_requested.connect(quit_game)
	elif screen.has_signal("pause_requested"):
		screen.connect("pause_requested", open_pause)


func _screen_shown() -> void:
	if screen.has_method("shown"):
		screen.call("shown")


# ---------------------------------------------------------------------------
# Geçiş biçimleri
# ---------------------------------------------------------------------------

func _title_style() -> Dictionary:
	return {"kind": 1, "a": Color.WHITE, "b": Color("#a77bff"), "c": Color("#6a35d8")}


func _plain_style() -> Dictionary:
	return {"kind": 0, "a": Color.WHITE, "b": Color("#ffcf33"), "c": Color("#ff5f8f")}


func _style_for(from: Dictionary, to: Dictionary) -> Dictionary:
	if to.phase == "playing":
		var group_key := String(to.group)
		var style := {
			"kind": 0, "a": Color.WHITE, "b": Pal.team(group_key, "light"), "c": Pal.team(group_key),
			"outline": Pal.team(group_key, "deep"),
		}
		var same_game: bool = from.get("phase") == "playing" and from.get("index") == to.index and from.get("nonce") == to.nonce
		if same_game:
			style.merge({"avatar": "avatar_%s_happy" % group_key.to_lower(), "title": GameInfo.upper(Game.group_name(group_key)), "note": "HAZIR OL, SIRA SENDE!", "hold": 1.35})
		else:
			style.merge({"kind": 1})
		return style
	if to.phase == "winner":
		return {"kind": 1, "a": Color.WHITE, "b": Color("#ffe27a"), "c": Color("#ff9d1f")}
	if to.phase == "puzzleSetup":
		return {"kind": 1, "a": Color.WHITE, "b": Color("#7df0dc"), "c": Color("#17b8a6")}
	return _title_style()


# ---------------------------------------------------------------------------
# Başlık ekranı istekleri
# ---------------------------------------------------------------------------

func _start_new() -> void:
	if _switching:
		return
	showing_title = false
	Game.start_session()


func _continue() -> void:
	if _switching:
		return
	showing_title = false
	_refresh()


func quit_game() -> void:
	if _switching:
		return
	_switching = true
	await transition.cover(_title_style())
	get_tree().quit()


# ---------------------------------------------------------------------------
# Üst katman: duraklatma, ayarlar, geliştirici
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key := event as InputEventKey
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		get_viewport().set_input_as_handled()
		toggle_fullscreen()
	elif key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _settings != null:
			_settings.close()
		elif _pause_menu != null:
			_pause_menu.close()
		elif not _switching:
			open_pause()


func toggle_fullscreen() -> void:
	var window := get_window()
	var full := window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	window.mode = Window.MODE_MAXIMIZED if full else Window.MODE_EXCLUSIVE_FULLSCREEN
	Quality.fullscreen = not full
	Quality.save_options()


func open_pause() -> void:
	if _pause_menu != null or _settings != null or _switching:
		return
	Game.set_paused(true)
	_pause_menu = PauseMenu.create(screen is IntroScreen)
	overlay_root.add_child(_pause_menu)
	_pause_menu.closed.connect(func(action: String) -> void:
		_pause_menu = null
		_after_pause(action)
	)


func _after_pause(action: String) -> void:
	if action == "settings":
		open_settings()
		_settings.closed.connect(open_pause, CONNECT_DEFERRED)
		return
	Game.set_paused(false)
	match action:
		"restart":
			Game.restart_turn()
		"title":
			showing_title = true
			Game.leave_to_title()
		"quit":
			quit_game()


func open_settings() -> void:
	if _settings != null:
		return
	Game.set_paused(true)
	_settings = SettingsScreen.new()
	overlay_root.add_child(_settings)
	_settings.closed.connect(func() -> void:
		_settings = null
		Game.set_paused(false)
		_update_overlay()
	)
	_update_overlay()


func _update_overlay() -> void:
	var developer := bool(Game.data.settings.get("developerMode", false))
	if developer and _dev_nav == null:
		_dev_nav = DeveloperNav.new()
		overlay_root.add_child(_dev_nav)
		_dev_nav.jump_requested.connect(_developer_jump)
		_dev_nav.settings_requested.connect(open_settings)
	elif not developer and _dev_nav != null:
		_dev_nav.queue_free()
		_dev_nav = null
	if _dev_nav != null:
		_dev_nav.visible = _settings == null and _pause_menu == null


func _developer_jump(key: String) -> void:
	showing_title = key == "intro"
	Game.jump_to_scene(key)
