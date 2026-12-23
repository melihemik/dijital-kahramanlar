class_name Level
extends Node
## Bütün oyunların ortak iskeleti. Dünya tek kez kurulur ve oyun boyunca yaşar:
## hazırlık (sesli tanıtım) -> oyun -> sonuç. Aralarda sahne kesilmez, yalnızca kamera süzülür.
## Kaybetme ve eksi puan yoktur: doğru her hareket yıldız yolunu doldurur.

signal pause_requested
## "again" (tekrar), "planet" (gezegen) ya da "wardrobe" (dolap)
signal leave_requested(action: String)

enum State { READY, COUNTDOWN, PLAYING, RESULT }

var state := State.READY
var game_id := "balloon"
## Zorluk 1..5; çocuk üç yıldız aldıkça artar.
var skill := 1
## Yıldız yolunun tamamı kaç doğru hareket eder.
var goal := 10.0
## Yıldız yolu dolunca sonuç ekranına kadar geçen süre (son sevincin görülmesi için).
var finale := 1.0
var points := 0.0
var mistakes := 0
var streak := 0
## Sıra çocuktayken bu kadar saniye dokunulmazsa el işareti çıkar. Cevabı gösterdiği oyunlarda daha uzundur.
var patience := 7.0
## 0 ise süre yoktur; oyun bitirilince sona erer.
var time_limit := 0.0
var time_left := 0.0
var world: Node3D
var cam: CameraRig
var ui_layer: CanvasLayer
var ui: Control
var play_ui: Control
var hud: Hud
var hero: Hero
## "Tekrar dinle" düğmesinin okuyacağı son yönerge.
var last_line := ""
## Sürükleme ve yönlendirme oyunlarında açılır: yalnız sırası gelen parmak sayılır (bkz. Fingers).
var follows_finger := false

var _card: Control
var _start_button: ToyButton
var _ending := false
var _idle := 0.0
var _hand: TextureRect
var _hand_spot := Vector2.ZERO
var _hand_time := 0.0
var _tutorial: Tutorial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	skill = Progress.level_of(game_id)
	last_line = game_id + "_intro"
	setup()
	time_left = time_limit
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
	hud = Hud.create(time_limit > 0.0)
	hud.pause_requested.connect(func() -> void: pause_requested.emit())
	hud.hint_requested.connect(repeat_line)
	ui.add_child(hud)
	hud.dial.show_time(time_left, time_limit)
	Voice.started.connect(_on_voice)
	build_world()
	_build_card()


# ---------------------------------------------------------------------------
# Alt sınıfların doldurduğu kısımlar
# ---------------------------------------------------------------------------

## Zorluğa göre goal, time_limit gibi değerleri belirler (dünya kurulmadan önce).
func setup() -> void:
	pass


## Dünyayı, kahramanı ve kamerayı kurar. Hazırlık görünümünde kahraman solda durur.
func build_world() -> void:
	pass


## "OYNA" sonrası kamerayı oyun konumuna götürür.
func go_to_play_view(_seconds: float) -> void:
	pass


## Oyunun başladığı an.
func start_play() -> void:
	pass


## Oyun bitti; girişler kapanır, sahne sonuç için hazırlanır.
func stop_play() -> void:
	pass


## Oyun sürerken her kare.
func tick(_delta: float) -> void:
	pass


## Her durumda her kare (süs animasyonları).
func ambient(_delta: float) -> void:
	pass


## Oyun alanına dokunma, sürükleme ve bırakma. id parmağın sırasıdır (fare ve follows_finger: 0).
## Sürükleme yarıda kesilirse release'e Vector2.INF gelir.
func press(_id: int, _at: Vector2) -> void:
	pass


func drag(_id: int, _at: Vector2) -> void:
	pass


func release(_id: int, _at: Vector2) -> void:
	pass


## Klavye (masaüstünde deneme ve erişilebilirlik için).
func key_down(_key: Key) -> void:
	pass


## Oyun sürerken kurulan, başta sahnede bulunmayan özel malzemeler. Perde kapalıyken hazırlanırlar (bkz. Warmup).
func later_paints() -> Array[Material]:
	return []


## Çocuk bir süre dokunmazsa el işaretinin göstereceği ekran noktası (yoksa null).
func hint_spot() -> Variant:
	return null


# ---------------------------------------------------------------------------
# Akış
# ---------------------------------------------------------------------------

func playing() -> bool:
	return state == State.PLAYING and not _ending


## Sahne görünmeye başlayınca Main çağırır.
func shown() -> void:
	Quality.restart_measuring()
	# Oyuna ilk kez girilince önce nasıl oynandığı gösterilir.
	if not Progress.knows(game_id):
		open_tutorial()
		return
	_show_card()
	after(0.7, func() -> void:
		if state == State.READY and _tutorial == null:
			Voice.say(game_id + "_intro")
	)


## Öğretici; hazırlık kartındaki soru işaretiyle yeniden açılabilir.
func open_tutorial() -> void:
	if _tutorial != null or state != State.READY:
		return
	_tutorial = Tutorial.create(game_id)
	_tutorial.closed.connect(func() -> void:
		_tutorial = null
		Progress.learn(game_id)
		if not _card.visible:
			_show_card()
	)
	ui.add_child(_tutorial)


func _process(delta: float) -> void:
	ambient(delta)
	if not playing():
		_drop_hand()
		return
	tick(delta)
	_offer_hand(delta)
	if time_limit > 0.0 and playing():
		time_left = maxf(0.0, time_left - delta)
		hud.dial.show_time(time_left, time_limit, true)
		if time_left <= 0.0:
			_flash_word("SÜRE BİTTİ!", 180, 1.0, Pal.GOLD)
			Sound.play_sfx("alarm", 1.0, -6.0)
			Voice.say("time_up")
			finish(1.1)


## Ekranın herhangi bir yerine (düğmelere de) dokunulunca yardım eli kaybolur.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		_idle = 0.0
		_drop_hand()


func _unhandled_input(event: InputEvent) -> void:
	if state == State.READY and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			if _tutorial != null:
				_tutorial.forward()
			elif _card.visible:
				_begin()
			return
	if not playing():
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			_idle = 0.0
			key_down(event.keycode if event.keycode != KEY_NONE else event.physical_keycode)
	elif event is InputEventScreenTouch:
		# Dokunma oyunlarında her parmak ayrı sayılır: iki elle balon patlatılabilir.
		if event.pressed and not follows_finger:
			press(event.index, event.position)
	elif event is InputEventMouse and (follows_finger or event.device != InputEvent.DEVICE_ID_EMULATION):
		_one_finger(event)


func _one_finger(event: InputEventMouse) -> void:
	var gone := Fingers.is_gone(event.position)
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT and not gone:
			drag(0, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(0, event.position)
		else:
			release(0, Vector2.INF if gone else event.position)


## Çocuk uzun süre dokunmazsa ne yapılacağını bir el gösterir. Önce dinlesin, sonra düşünsün diye
## anlatıcı konuşurken ve yapılacak bir şey yokken bekleme süresi işlemez.
func _offer_hand(delta: float) -> void:
	var spot: Variant = hint_spot()
	if spot == null:
		_drop_hand()
		return
	if not Voice.talking():
		_idle += delta
	if _idle < patience:
		return
	# Gösterilecek yer değişince el oraya sıçramaz: eskisi kapanır, yenisi orada açılır.
	if _hand != null and _hand_spot.distance_to(spot) > 90.0:
		_drop_hand()
	if _hand == null:
		_hand = Toy.icon("tap", 190)
		_hand.pivot_offset = Vector2(82, 48)
		play_ui.add_child(_hand)
		Toy.pop_in(_hand, 0.12, 0.3)
	_hand_spot = spot
	_hand_time += delta
	_hand.position = _hand_spot - Vector2(82, 40) + Vector2(0, 16.0 + 16.0 * sin(_hand_time * 6.0))


func _drop_hand() -> void:
	if _hand != null:
		Toy.pop_out(_hand, 0.16).finished.connect(_hand.queue_free)
		_hand = null


## Doğru hareket: yıldız yolu ilerler, parıltı uçar. Yol dolunca oyun biter.
func gain(amount: float = 1.0, at: Vector3 = Vector3.INF, sparks: int = 1) -> void:
	if not playing():
		return
	points = minf(goal, points + amount)
	streak += 1
	if at != Vector3.INF:
		hud.fly_star(cam.to_screen(at), sparks)
	hud.road.set_value(points / goal)
	if points >= goal - 0.001:
		finish(finale)


## Yanlış hareket: puan silinmez; sarsılır, kısa bir ses çıkar.
func miss() -> void:
	mistakes += 1
	streak = 0
	Sound.play_sfx("wrong")
	Sound.buzz(60, 0.7)
	cam.shake(0.16, 0.25)


func stars_earned() -> int:
	return maxi(1, StarRoad.stars_for(points / goal))


## Oyunu bitirir; delay, son hareketin görülmesi için beklenen süredir.
func finish(delay: float = 0.6) -> void:
	if not playing():
		return
	_ending = true
	after(delay, func() -> void:
		state = State.RESULT
		stop_play()
		hud.slide_out()
		_show_result()
	)


## "Tekrar dinle" düğmesi.
func repeat_line() -> void:
	Voice.say(last_line)


## Yönergeyi okur ve tekrar dinlenebilsin diye aklında tutar.
func tell(key: String) -> float:
	last_line = key
	return Voice.say(key)


func _on_voice(_key: String, seconds: float) -> void:
	if is_instance_valid(hero):
		hero.talk(seconds)


# ---------------------------------------------------------------------------
# Hazırlık kartı
# ---------------------------------------------------------------------------

func _build_card() -> void:
	var info := GameInfo.of(game_id)
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(Safe.fit(_card))
	var column := Toy.vbox(34)
	column.name = "Column"
	_card.add_child(column)
	# Kahraman solda durur; başlık ve kurallar ekranın sağ üçte ikisindedir.
	column.anchor_left = 0.33
	column.anchor_right = 1.0
	column.anchor_bottom = 1.0
	var room := ui.get_viewport().get_visible_rect().size.x * 0.64
	var name_text := GameInfo.upper(String(info.title))
	var letters := minf(136.0, 136.0 * room / maxf(1.0, Toy.widest_line(name_text, 144)))
	var title := PopText.create(name_text, letters, Color.WHITE, Pal.INK)
	title.wave = true
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(title)
	var rules := rules_view(info.rules)
	rules.name = "Rules"
	column.add_child(rules)
	_start_button = ToyButton.create("OYNA", "green", "play", 92)
	_start_button.padding = Vector2(104, 20)
	_start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_button.pressed.connect(_begin)
	column.add_child(_start_button)
	# Vazgeçen çocuk gezegene dönebilsin.
	var back := ToyButton.round_icon("left", "purple", 124)
	back.name = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: leave_requested.emit("planet"))
	_card.add_child(back)
	back.size = back.get_combined_minimum_size()
	var listen := ToyButton.round_icon("speaker", "blue", 124)
	listen.name = "Listen"
	listen.focus_mode = Control.FOCUS_NONE
	listen.pressed.connect(repeat_line)
	_card.add_child(listen)
	listen.size = listen.get_combined_minimum_size()
	listen.position = Vector2(0, 152)
	var how := ToyButton.round_icon("ask", "orange", 124)
	how.name = "HowTo"
	how.focus_mode = Control.FOCUS_NONE
	how.pressed.connect(open_tutorial)
	_card.add_child(how)
	how.size = how.get_combined_minimum_size()
	how.position = Vector2(0, 304)
	_card.visible = false


## Başlığın altındaki bölüm: iki resimli kural (Yapboz burada resim seçtirir).
func rules_view(rules: Array) -> Control:
	var row := Toy.hbox(40)
	for rule: Array in rules:
		var step := Toy.vbox(-2)
		var picture := Toy.icon(String(rule[0]), 176)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		step.add_child(picture)
		var words := Toy.label(String(rule[1]), 46, Pal.INK)
		words.label_settings.line_spacing = -20
		step.add_child(words)
		var tile := Toy.card(step, "cream", Vector2(28, 14), {"radius": 52.0, "depth": 12.0})
		tile.custom_minimum_size.x = 352
		row.add_child(tile)
	return row


func _show_card() -> void:
	# Kutular yerleşene kadar bir kare saydam bekler.
	Toy.conceal(_card)
	_card.visible = true
	await get_tree().process_frame
	if not is_instance_valid(_card):
		return
	_card.modulate.a = 1.0
	(_card.find_child("Title", true, false) as PopText).pop_in(0.15)
	var tiles := _card.find_child("Rules", true, false).get_children()
	for i in tiles.size():
		Toy.pop_in(tiles[i], 0.45 + 0.14 * i)
	Toy.pop_in(_start_button, 0.8)
	Toy.pop_in(_card.get_node("Back"), 0.3)
	Toy.pop_in(_card.get_node("Listen"), 0.4)
	Toy.pop_in(_card.get_node("HowTo"), 0.5)
	await get_tree().create_timer(1.3, false).timeout
	if is_instance_valid(_start_button) and state == State.READY:
		_start_button.pulse = true


func _begin() -> void:
	if state != State.READY or _tutorial != null:
		return
	state = State.COUNTDOWN
	_start_button.pulse = false
	_start_button.disabled = true
	Voice.stop()
	(_card.find_child("Title", true, false) as PopText).pop_out(0.01)
	for node: Control in _card.find_child("Rules", true, false).get_children() + [_start_button, _card.get_node("Back"), _card.get_node("Listen"), _card.get_node("HowTo")]:
		Toy.pop_out(node, 0.22)
	go_to_play_view(1.3)
	hud.slide_in(0.35)
	await get_tree().create_timer(0.4, false).timeout
	_card.queue_free()
	_flash_word("HAZIR?", 250, 0.75, Pal.CONFETTI[3])
	Sound.play_sfx("count", 0.9)
	await get_tree().create_timer(0.8, false).timeout
	_flash_word("BAŞLA!", 270, 0.8, Pal.GOLD)
	Sound.play_sfx("go")
	state = State.PLAYING
	start_play()


## Ekranın ortasında büyüyüp kaybolan tek kelime.
func _flash_word(word: String, font_size: float, seconds: float, color: Color = Color.WHITE) -> void:
	var text := Toy.title(word, font_size, color.lightened(0.15), Pal.INK, 0.2)
	ui.add_child(text)
	text.size = Vector2(1500, font_size * 1.6)
	text.pivot_offset = text.size * 0.5
	text.position = ui.size * 0.5 - text.size * 0.5
	text.scale = Vector2(0.2, 0.2)
	text.rotation = -0.12
	var tween := text.create_tween()
	tween.tween_property(text, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(text, "rotation", 0.0, 0.22)
	tween.tween_interval(maxf(0.02, seconds - 0.40))
	# Kenarlıklı yazı saydamlaşırken kirli görünür; bunun yerine küçülüp yıldız yoluna uçar.
	tween.tween_property(text, "scale", Vector2.ONE * 0.001, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(text, "position:y", text.position.y - ui.size.y * 0.16, 0.2).set_ease(Tween.EASE_IN)
	tween.tween_callback(text.queue_free)


# ---------------------------------------------------------------------------
# Sonuç
# ---------------------------------------------------------------------------

## Sonuç düzeni: kahraman solda yakın planda, yazılar sağda.
## angle: kameranın kahramanın çevresindeki yönü (derece), rise: ne kadar yukarıdan baktığı.
func frame_hero(angle: float = 0.0, rise: float = 0.16, seconds: float = 1.1, near: float = 5.6, turn: bool = true) -> void:
	var size := hero.basis.get_scale().y
	var toward := Vector3(sin(deg_to_rad(angle)), 0, cos(deg_to_rad(angle)))
	var right := Vector3.UP.cross(toward)
	var far := near * size
	var middle := hero.position + Vector3(0, 0.98 * size, 0) + right * far * 0.27
	cam.glide(middle + toward * far + Vector3(0, far * rise, 0), middle, seconds, 34)
	if turn:
		hero.face_direction(toward + right * 0.22, 0.3)


## Kahraman sonuç için boş bir yere zıplar; kamera varacağı yere ve boya göre kadraj kurar.
func frame_hero_at(spot: Vector3, size: float, angle: float = 0.0, rise: float = 0.16, seconds: float = 1.1, near: float = 5.6) -> void:
	var from := hero.position
	var was := hero.scale
	hero.position = spot
	hero.scale = Vector3.ONE * size
	frame_hero(angle, rise, seconds, near, false)
	hero.position = from
	hero.scale = was
	hero.hop_to(spot, 0.8, 0.6, Vector3(sin(deg_to_rad(angle)), 0, cos(deg_to_rad(angle))) + Vector3(0.2, 0, 0))
	hero.create_tween().tween_property(hero, "scale", Vector3.ONE * size, 0.6).set_trans(Tween.TRANS_SINE)


func _show_result() -> void:
	var earned := stars_earned()
	var reward := Progress.finish(game_id, earned)
	if is_instance_valid(hero):
		hero.play(&"cheer")
		hero.mood("happy", 8.0)
	var panel := ResultPanel.create(earned, reward, play_note())
	ui.add_child(panel)
	panel.chosen.connect(func(action: String) -> void: leave_requested.emit(action))
	var w := ui.size
	after(0.35, func() -> void:
		Sound.play_sfx("tada")
		Sound.play_sfx("cheer", 1.0, -4.0)
		Confetti.burst(ui, [[Vector2(0, w.y), Vector2(0.55, -1)], [Vector2(w.x, w.y), Vector2(-0.55, -1)]], 130, 1700)
	)


## Sonuç kartında gösterilecek oyuna özel kısa not (ör. kurulan şifre). Boş olabilir.
func play_note() -> String:
	return ""


## Sahneye bağlı gecikmeli çağrı; duraklatınca bekler, sahne silinince iptal olur.
## Tween değil zamanlayıcı kullanılır: tween içinden kurulan yeni bir tween ilk adımını ancak sonraki karede atar,
## o bir karede yeni nesne yanlış yerde ve boyda görünürdü.
func after(seconds: float, callback: Callable) -> void:
	if is_inside_tree():
		get_tree().create_timer(maxf(0.001, seconds), false).timeout.connect(_call_later.bind(callback))


func _call_later(callback: Callable) -> void:
	if is_inside_tree() and callback.is_valid():
		callback.call()
