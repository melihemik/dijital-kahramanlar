extends Node
## Oyunun kökü: açılış, gezegen, oyunlar, dolap ve albüm arasındaki akış.
## Sahne her zaman geçiş perdesi kapalıyken değişir; arkada boşluk hiç görünmez.

const PLANET := "planet"
const WARDROBE := "wardrobe"
const ALBUM := "album"
const BREAK := "break"

var transition: TransitionLayer
var overlay: CanvasLayer
var overlay_root: Control
var screen: Node
## Açık yer: planet, wardrobe, album, break ya da oyunun kimliği.
var place := ""
## Son moladan beri ekran başında geçen süre (saniye).
var screen_time := 0.0

var _switching := false
var _modal: Control
var _safe_area := Rect2i()
var _safe_wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = true
	get_tree().quit_on_go_back = false
	overlay = CanvasLayer.new()
	overlay.layer = 40
	add_child(overlay)
	overlay_root = Toy.layer_root()
	overlay.add_child(overlay_root)
	transition = TransitionLayer.new()
	add_child(transition)
	_boot()


func _boot() -> void:
	_switching = true
	var style := {"kind": 1, "a": Color.WHITE, "b": Color("#a77bff"), "c": Color("#3b1f8f")}
	transition.cover_now(style)
	var splash := SplashScreen.new()
	transition.add_child(splash)
	Warmup.flat(splash)
	Assets.preload_all()
	var started := Time.get_ticks_msec()
	while Assets.preload_progress() < 1.0 and Time.get_ticks_msec() - started < 20000:
		splash.set_progress(Assets.preload_progress())
		await get_tree().process_frame
	splash.set_progress(1.0)
	await splash.done()
	var planet := PlanetScreen.new()
	planet.from_space = true
	_put_screen(planet, PLANET)
	await Warmup.run(planet)
	await splash.leave()
	_screen_shown()
	await transition.reveal(style)
	_switching = false


func busy() -> bool:
	return _switching or transition.busy


# ---------------------------------------------------------------------------
# Yer değiştirme
# ---------------------------------------------------------------------------

## target: planet, wardrobe, album ya da oyun kimliği. focus: geçişin açıldığı ekran noktası (0..1).
func go(target: String, focus: Vector2 = Vector2(0.5, 0.5)) -> void:
	if _switching:
		return
	_switching = true
	if target == PLANET and _break_due():
		screen_time = 0.0
		target = BREAK
	Voice.stop()
	var style := _style_for(target, focus)
	await transition.cover(style)
	get_tree().paused = false
	Sound.duck(false)
	_put_screen(_make_screen(target), target)
	await Warmup.run(screen)
	_screen_shown()
	await transition.reveal(style, float(style.get("hold", 0.0)))
	_switching = false


func _make_screen(target: String) -> Node:
	match target:
		PLANET:
			return PlanetScreen.new()
		WARDROBE:
			return WardrobeScreen.new()
		ALBUM:
			return AlbumScreen.new()
		BREAK:
			return BreakScreen.new()
	Progress.last_game = target
	return GameInfo.create(target)


func _put_screen(next: Node, key: String) -> void:
	if is_instance_valid(screen):
		remove_child(screen)
		screen.queue_free()
	screen = next
	place = key
	add_child(screen)
	move_child(screen, 0)
	Sound.set_track(String(GameInfo.of(key).track) if GameInfo.INFO.has(key) else ("garden" if key == BREAK else "hub"))
	if screen is Level:
		var level := screen as Level
		level.pause_requested.connect(open_pause)
		level.leave_requested.connect(_on_level_left)
	elif screen is PlanetScreen:
		var planet := screen as PlanetScreen
		planet.game_chosen.connect(go)
		planet.wardrobe_requested.connect(go.bind(WARDROBE))
		planet.album_requested.connect(go.bind(ALBUM))
		planet.parents_requested.connect(open_parents)
	elif screen.has_signal("back_requested"):
		screen.connect("back_requested", go.bind(PLANET))


func _screen_shown() -> void:
	if screen.has_method("shown"):
		screen.call("shown")


func _on_level_left(action: String) -> void:
	match action:
		"again":
			go(place)
		"wardrobe":
			go(WARDROBE)
		_:
			go(PLANET)


func _style_for(target: String, focus: Vector2) -> Dictionary:
	if GameInfo.INFO.has(target):
		var paint: Array = Pal.PAINT[String(GameInfo.of(target).paint)]
		return {
			"kind": 1, "a": Color.WHITE, "b": paint[0], "c": paint[1], "focus": focus,
			"icon": String(GameInfo.of(target).icon), "hold": 0.95,
		}
	if target == WARDROBE:
		return {"kind": 0, "a": Color.WHITE, "b": Color("#ffa8d8"), "c": Color("#e0459b")}
	if target == ALBUM:
		return {"kind": 0, "a": Color.WHITE, "b": Color("#ffe27a"), "c": Color("#ff9d1f")}
	if target == BREAK:
		return {"kind": 0, "a": Color.WHITE, "b": Color("#b6f08a"), "c": Color("#2fae58")}
	return {"kind": 0, "a": Color.WHITE, "b": Color("#8fb8ff"), "c": Color("#6a35d8")}


# ---------------------------------------------------------------------------
# Üst katman: duraklatma ve ebeveyn köşesi
# ---------------------------------------------------------------------------

func _open(window: Control) -> void:
	_modal = window
	get_tree().paused = true
	Sound.duck(true)
	overlay_root.add_child(window)


func _close_modal() -> void:
	_modal = null
	get_tree().paused = false
	Sound.duck(false)


func open_pause() -> void:
	if _modal != null or _switching or not screen is Level:
		return
	var menu := PauseMenu.new()
	menu.closed.connect(func(action: String) -> void:
		_close_modal()
		match action:
			"restart":
				go(place)
			"planet":
				go(PLANET)
	)
	_open(menu)


## Gezegende geri hareketi oyunu hemen kapatmaz; çocuk kenardan kaydırırken yanlışlıkla çıkmasın.
func open_leave() -> void:
	if _modal != null or _switching:
		return
	var menu := PauseMenu.leaving()
	menu.closed.connect(func(action: String) -> void:
		Voice.stop()
		Voice.process_mode = Node.PROCESS_MODE_PAUSABLE
		_close_modal()
		if action == "leave":
			Progress.save_now()
			get_tree().quit()
	)
	_open(menu)
	# Oyun dururken anlatıcı da susar; bu soru yine de duyulsun.
	Voice.process_mode = Node.PROCESS_MODE_ALWAYS
	Voice.say("leave")


func open_parents() -> void:
	if _modal != null or _switching:
		return
	var corner := ParentsCorner.new()
	corner.closed.connect(func(restart: bool) -> void:
		_close_modal()
		if restart:
			go(PLANET)
	)
	_open(corner)


## Ebeveynin seçtiği süre dolduysa oyun arasında mola bahçesine uğranır.
func _break_due() -> bool:
	return Quality.break_minutes > 0 and screen_time >= Quality.break_minutes * 60.0 and place != BREAK


func _process(delta: float) -> void:
	if _modal == null and place != BREAK:
		screen_time += delta
	_safe_wait -= delta
	if _safe_wait <= 0.0:
		_safe_wait = 0.5
		_watch_notch(DisplayServer.get_display_safe_area())


## Telefon ters çevrilince çentik karşı kenara geçer ama ekran boyutu değişmez;
## kenar payları (Safe) bu yüzden boyut değişmiş gibi yenilenir.
func _watch_notch(area: Rect2i) -> void:
	if area == _safe_area:
		return
	_safe_area = area
	get_viewport().size_changed.emit()


# ---------------------------------------------------------------------------
# Telefonun geri tuşu ve arka plana geçiş
# ---------------------------------------------------------------------------

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()
		NOTIFICATION_APPLICATION_PAUSED:
			Voice.stop()
			_pause_if_playing()
		NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if OS.has_feature("mobile"):
				_pause_if_playing()


func _pause_if_playing() -> void:
	if screen is Level and (screen as Level).playing():
		open_pause()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var window := get_window()
		var full := window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
		window.mode = Window.MODE_MAXIMIZED if full else Window.MODE_FULLSCREEN


func go_back() -> void:
	if busy():
		return
	if _modal != null:
		_modal.call("close")
	elif screen is Level:
		if (screen as Level).playing():
			open_pause()
		else:
			go(PLANET)
	elif screen is PlanetScreen:
		if not (screen as PlanetScreen).back():
			open_leave()
	elif not (screen.has_method("back") and bool(screen.call("back"))):
		go(PLANET)
