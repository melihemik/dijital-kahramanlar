class_name Level
extends Node
## Bütün oyunların ortak iskeleti. Dünya tek kez kurulur ve tur boyunca yaşar:
## hazırlık (tanıtım kartı) -> geri sayım -> oyun -> sonuç. Aralarda sahne kesilmez,
## yalnızca kamera süzülür ve arayüz değişir.

enum State { READY, COUNTDOWN, PLAYING, RESULT }

var state := State.READY
var group_key := "A"
var game: Dictionary = {}
var game_id := ""
var serial := 0
var world: Node3D
var cam: CameraRig
var ui_layer: CanvasLayer
var ui: Control
var play_ui: Control
var hud: Hud
var hero: Hero
var result: Dictionary = {}

var _card: Control
var _start_button: ToyButton
var _skip_result := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	group_key = Game.active_group()
	game = Game.active_game()
	game_id = Game.active_game_id()
	world = Node3D.new()
	add_child(world)
	cam = CameraRig.new()
	world.add_child(cam)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	ui = Toy.layer_root()
	ui_layer.add_child(ui)
	play_ui = Control.new()
	play_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(play_ui)
	ui.add_child(play_ui)
	hud = Hud.create(group_key)
	ui.add_child(hud)
	Game.turn_ended.connect(_on_turn_ended)
	build_world()
	_build_card()


# ---------------------------------------------------------------------------
# Alt sınıfların doldurduğu kısımlar
# ---------------------------------------------------------------------------

## Dünyayı, kahramanı ve kamerayı kurar.
func build_world() -> void:
	pass


## "BAŞLA" sonrası kamerayı oyun konumuna götürür (geri sayım süresince).
func go_to_play_view(_seconds: float) -> void:
	pass


## Süre işlemeye başladığı an.
func start_play() -> void:
	pass


## Tur bitti; girişler kapanır, sahne sonuç için hazırlanır.
func stop_play() -> void:
	pass


## Oyun sürerken her kare.
func tick(_delta: float) -> void:
	pass


## Her durumda her kare (süs animasyonları).
func ambient(_delta: float) -> void:
	pass


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func playing() -> bool:
	return state == State.PLAYING and Game.turn_serial == serial and Game.is_running()


func complete_turn() -> void:
	if state == State.PLAYING:
		Game.finish_turn_if(serial)


## Sahne görünmeye başlayınca Main çağırır.
func shown() -> void:
	hud.slide_in(0.1)
	_show_card()
	Quality.restart_measuring()


func _process(delta: float) -> void:
	ambient(delta)
	if state == State.PLAYING:
		tick(delta)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.READY and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_begin()
			return
	if state == State.RESULT and (event is InputEventMouseButton or event is InputEventKey) and event.pressed:
		_skip_result = true
	if state == State.PLAYING:
		play_input(event)


## Oyun sırasında arayüzün yakalamadığı girişler.
func play_input(_event: InputEvent) -> void:
	pass


func _build_card() -> void:
	var info := GameInfo.of(game_id)
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(_card)
	ui.add_child(_card)

	var top := Toy.vbox(0)
	_card.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 158
	top.name = "Top"
	var title_row := Toy.hbox(26)
	top.add_child(title_row)
	var badge := Toy.icon(String(info.icon), 138)
	title_row.add_child(badge)
	var title := PopText.create(GameInfo.upper(GameInfo.title(game)), 108, Color.WHITE, Pal.INK)
	title.wave = true
	title.name = "Title"
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(title)
	var turn_text := Toy.label("SIRA %sNDA" % GameInfo.upper(_genitive(Game.group_name(group_key))), 40, Color.WHITE)
	turn_text.label_settings.outline_color = Pal.team(group_key, "deep")
	turn_text.label_settings.outline_size = 10
	var ribbon := Toy.card(turn_text, Pal.team_paint(group_key), Vector2(46, -2), {"radius": 34.0, "depth": 8.0, "border": 5.0, "shadow": 14.0})
	ribbon.name = "Ribbon"
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	top.add_child(ribbon)

	var bottom := Toy.vbox(22, BoxContainer.ALIGNMENT_END)
	_card.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -420
	bottom.offset_bottom = -34
	bottom.name = "Bottom"
	var rules := Toy.hbox(20)
	var index := 0
	for rule: Array in info.rules:
		if index > 0:
			var arrow := Toy.icon("right", 40)
			arrow.modulate = Pal.team(group_key)
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rules.add_child(arrow)
		var step := Toy.hbox(16)
		step.add_child(_rule_icon(String(rule[0])))
		var words := Toy.label(String(rule[1]), 30, Pal.INK, true)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.label_settings.line_spacing = -14
		step.add_child(words)
		rules.add_child(step)
		index += 1
	var rules_card := Toy.card(rules, "cream", Vector2(38, 8), {"radius": 44.0, "depth": 10.0})
	rules_card.name = "Rules"
	rules_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(rules_card)
	_start_button = ToyButton.create("BAŞLA", "green", "play", 62)
	_start_button.padding = Vector2(76, 14)
	_start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_button.pressed.connect(_begin)
	bottom.add_child(_start_button)
	_card.visible = false


## Kural simgesi: beyaz olanlar renkli bir düğmeye oturur.
func _rule_icon(icon_name: String) -> Control:
	if not icon_name in ["question", "right", "play"]:
		return Toy.icon(icon_name, 92)
	var holder := ToyPanel.create(String(GameInfo.of(game_id).paint), {"radius": 26.0, "depth": 7.0, "border": 5.0, "shadow": 6.0})
	holder.custom_minimum_size = Vector2(84, 90)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var picture := Toy.icon(icon_name, 52)
	picture.position = Vector2(16, 14)
	holder.add_child(picture)
	return holder


func _genitive(team_name: String) -> String:
	return team_name if team_name.ends_with("Grubu") else team_name + " Grubu"


func _show_card() -> void:
	# Kutular yerleşene kadar bir kare saydam bekler.
	Toy.conceal(_card)
	_card.visible = true
	await get_tree().process_frame
	if not is_instance_valid(_card):
		return
	_card.modulate.a = 1.0
	(_card.find_child("Title", true, false) as PopText).pop_in(0.15)
	Toy.pop_in(_card.get_node("Top").get_child(0).get_child(0), 0.1)
	Toy.pop_in(_card.find_child("Ribbon", true, false), 0.45)
	Toy.pop_in(_card.find_child("Rules", true, false), 0.6)
	Toy.pop_in(_start_button, 0.8)
	await get_tree().create_timer(1.3, false).timeout
	if is_instance_valid(_start_button) and state == State.READY:
		_start_button.pulse = true
		_start_button.grab_focus()


func _begin() -> void:
	if state != State.READY:
		return
	state = State.COUNTDOWN
	_start_button.pulse = false
	_start_button.disabled = true
	(_card.find_child("Title", true, false) as PopText).pop_out(0.012)
	for node: Control in [_card.get_node("Top").get_child(0).get_child(0), _card.find_child("Ribbon", true, false), _card.find_child("Rules", true, false), _start_button]:
		Toy.pop_out(node, 0.24)
	go_to_play_view(1.5)
	await get_tree().create_timer(0.45, false).timeout
	_card.queue_free()
	for word: String in ["3", "2", "1"]:
		_flash_word(word, 330, 0.62, Pal.CONFETTI[int(word)])
		Sound.play_sfx("count", 0.8 + 0.12 * (3 - int(word)))
		await get_tree().create_timer(0.62, false).timeout
	_flash_word("BAŞLA!", 230, 0.8, Pal.GOLD)
	Sound.play_sfx("go")
	Game.start_turn()
	serial = Game.turn_serial
	state = State.PLAYING
	start_play()


## Ekranın ortasında büyüyüp kaybolan tek kelime.
func _flash_word(word: String, font_size: float, seconds: float, color: Color = Color.WHITE) -> void:
	var text := Toy.title(word, font_size, color.lightened(0.15), Pal.INK, 0.2)
	ui.add_child(text)
	text.size = Vector2(1400, font_size * 1.6)
	text.pivot_offset = text.size * 0.5
	text.position = ui.size * 0.5 - text.size * 0.5
	text.scale = Vector2(0.2, 0.2)
	text.rotation = -0.12
	var tween := text.create_tween()
	tween.tween_property(text, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(text, "rotation", 0.0, 0.22)
	tween.tween_interval(maxf(0.02, seconds - 0.40))
	tween.tween_property(text, "scale", Vector2(1.7, 1.7), 0.18).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(text, "modulate:a", 0.0, 0.18)
	tween.tween_callback(text.queue_free)


func _on_turn_ended(info: Dictionary) -> void:
	if state != State.PLAYING:
		return
	state = State.RESULT
	result = info
	if info.get("reason") == "time":
		_flash_word("SÜRE DOLDU!", 170, 1.0, Pal.GOLD)
		hud.dial.show_time(0.0, 1.0)
		Sound.play_sfx("alarm", 1.0, -4.0)
	stop_play()


## Sonuç düzeni: kahraman solda yakın planda, yazılar sağda.
## angle: kameranın kahramanın çevresindeki yönü (derece), rise: ne kadar yukarıdan baktığı.
func frame_hero(angle: float = 0.0, rise: float = 0.16, seconds: float = 1.1, near: float = 5.6) -> void:
	var size := hero.basis.get_scale().y
	var toward := Vector3(sin(deg_to_rad(angle)), 0, cos(deg_to_rad(angle)))
	var right := Vector3.UP.cross(toward)
	var far := near * size
	var middle := hero.position + Vector3(0, 0.98 * size, 0) + right * far * 0.27
	cam.glide(middle + toward * far + Vector3(0, far * rise, 0), middle, seconds, 34)
	hero.face_direction(toward + right * 0.22, 0.3)


## Sonuç balonu; bittiğinde Main sonraki sahneye geçer.
func show_result() -> void:
	if result.is_empty():
		return
	var earned := int(result.get("earned", 0))
	var word := "MUHTEŞEM!" if earned >= 60 else ("HARİKA!" if earned > 0 else "İYİ DENEMEYDİ!")
	# Süre bittiyse önce "SÜRE DOLDU!" yazısı ekrandan geçer.
	await get_tree().create_timer(1.0 if result.get("reason") == "time" else 0.35, false).timeout
	if hero != null and is_instance_valid(hero):
		hero.play(&"cheer" if earned > 0 else &"idle")
		hero.mood("happy", 6.0)
	var box := Toy.vbox(0)
	ui.add_child(box)
	# Kahraman solda durur; kutu ekranın sağ üçte ikisine ortalanır.
	box.anchor_left = 0.36
	box.anchor_right = 0.99
	box.anchor_bottom = 1.0
	box.offset_top = 10
	var room := ui.size.x * 0.61
	var banner := PopText.rainbow(word, minf(158.0, 158.0 * room / maxf(1.0, Toy.widest_line(word, 168))))
	banner.wave = true
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(banner)
	var stars := Toy.hbox(8)
	box.add_child(stars)
	var lit := 0 if earned <= 0 else (1 if earned < 30 else (2 if earned < 60 else 3))
	for i in 3:
		var star := Toy.icon("star" if i < lit else "star_off", 176 if i == 1 else 146)
		star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stars.add_child(star)
		Toy.pop_in(star, 0.55 + 0.16 * i)
	var row := Toy.hbox(18)
	row.add_child(Toy.icon("avatar_%s%s" % [group_key.to_lower(), "_happy" if earned > 0 else ""], 116))
	var line := Toy.title(("+%d PUAN" % earned) if earned > 0 else "%d PUAN" % earned, 82, Pal.GOLD.lightened(0.3), Pal.team(group_key, "deep"), 0.2)
	row.add_child(line)
	var card := Toy.card(row, Pal.team_paint(group_key), Vector2(48, 0), {"radius": 50.0})
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(card)
	Toy.conceal(card)
	await get_tree().process_frame
	banner.pop_in(0.0)
	card.modulate.a = 1.0
	Toy.pop_in(card, 0.35)
	if earned > 0:
		Sound.play_sfx("tada")
		Sound.play_sfx("cheer", 1.0, -4.0)
		var w := ui.size
		Confetti.burst(ui, [[Vector2(0, w.y), Vector2(0.55, -1)], [Vector2(w.x, w.y), Vector2(-0.55, -1)]], 130, 1700)
		for i in lit:
			get_tree().create_timer(0.6 + 0.16 * i, false).timeout.connect(Sound.play_sfx.bind("star", 1.0 + 0.12 * i))
	else:
		Sound.play_sfx("aww", 1.0, -5.0)
	_skip_result = false
	var waited := 0.0
	while waited < 2.9 and not (_skip_result and waited > 0.8):
		await get_tree().process_frame
		waited += get_process_delta_time()


## Sahneye bağlı gecikmeli çağrı; duraklatınca bekler, sahne silinince iptal olur.
func after(seconds: float, callback: Callable) -> void:
	var tween := create_tween()
	tween.tween_interval(maxf(0.001, seconds))
	tween.tween_callback(callback)


## Puan değişimini dünyadaki bir noktadan uçurur.
func pop_points(amount: int, at: Vector3) -> void:
	hud.fly_points(amount, cam.to_screen(at))
