extends SceneTree
## Duman denemesi: oyunun tamamını ekransız, hızlandırılmış biçimde kendisi oynar ve kuralları denetler.
##   godot --headless --path godot --fixed-fps 30 -s res://tests/smoke.gd
## Seçenekler ("--" sonrasında):
##   part=flow | part=games      yalnız ekranlar arası akış ya da yalnız oyunlar
##   games=maze,dance            yalnız bu oyunlar
##   levels=1,5                  yalnız bu zorluklar
##   seed=12                     başka bir rastgelelik
##   screen=1024x768             başka bir ekran (yazılmazsa uzun telefon ekranı: 1560x720)

const FPS := 30.0
const SAVE := "user://deneme_ilerleme.json"
## Kameranın iki karede hızını en çok bu kadar değiştirmesine izin verilir (sahne birimi).
const JOLT := 0.3
## Havada durması doğal olanlar: uçanlar, zıplayanlar, duvara asılanlar, pencereden bakan komşular, zeminin kendisi.
const AFLOAT := ["cloud_a", "cloud_b", "cloud_c", "bird", "butterfly", "fish", "hot_air_balloon", "rainbow", "island_m", "island_l", "island_sand", "room_window", "wall_shelf", "heart", "valance", "popup", "popup_bad", "match_board", "friend"]

var main: Node
var progress: Node
var quality: Node
var info: GDScript
var bot_script: GDScript
var warmup: GDScript
var catcher := Catcher.new()
var passed := 0
var fails := 0
var began := 0
var _seen: Node
var _watched: Camera3D
var _sight: Array[Vector3] = []
var _sight_step: Array[Vector3] = []
var _worst := 0.0
var _late := {}


## Oyun sırasında motorun yazdığı her hatayı yakalar.
class Catcher extends Logger:
	var errors: Array[String] = []
	var lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == ERROR_TYPE_WARNING:
			return
		lock.lock()
		errors.append("%s %s:%d %s" % [rationale if rationale != "" else code, file, line, function])
		lock.unlock()

	func drain() -> Array[String]:
		lock.lock()
		var list := errors.duplicate()
		errors.clear()
		lock.unlock()
		return list


func _initialize() -> void:
	OS.add_logger(catcher)
	began = Time.get_ticks_msec()
	seed(7)
	_run()


func _run() -> void:
	await process_frame
	progress = root.get_node("Progress")
	quality = root.get_node("Quality")
	info = load("res://scripts/core/game_info.gd")
	bot_script = load("res://tests/bot.gd")
	warmup = load("res://scripts/world/warmup.gd")
	quality.set("_locked", true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	progress.set("path", SAVE)
	progress.call("reset")
	var options := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=", true, 1)
		if parts.size() == 2:
			options[parts[0]] = parts[1]
	seed(int(options.get("seed", "7")))
	# Ekransız motorun penceresi 64x64'tür; dokunuşlar ve kadraj gerçek ekran oranında denenir.
	var screen := String(options.get("screen", "1560x720")).split("x")
	root.size = Vector2i(int(screen[0]), int(screen[1]))
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	main = current_scene
	var part := String(options.get("part", "all"))
	if part != "games" and not options.has("games"):
		await _flow()
	else:
		await _until(func() -> bool: return main.get("place") == "planet" and _settled(), 40, "açılış")
	if part != "flow":
		var games: Array = Array(String(options.games).split(",")) if options.has("games") else info.ORDER
		var levels: Array = Array(String(options.get("levels", "1,3,5")).split(","))
		for game_id: String in games:
			for level: String in levels:
				await _play(game_id, int(level), false)
				await _play(game_id, int(level), true)
	_errors("sonunda")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("duman denemesi: %d denetim geçti, %d hata, en sert kamera hareketi %.2f, %.0f sn" % [passed, fails, _worst, (Time.get_ticks_msec() - began) / 1000.0])
	quit(0 if fails == 0 else 1)


## Sahne yalnızca perde tamamen kapalıyken değişmeli ve her sahnenin gökyüzü ya da zemini olmalı.
func _process(_delta: float) -> bool:
	if main == null or not is_instance_valid(main):
		return false
	var screen: Node = main.get("screen")
	if screen != null and screen != _seen:
		_seen = screen
		check(_covered(), "perde kapanmadan sahne değişti: " + _name_of(screen))
	_watch_camera()
	if Engine.get_process_frames() % 10 == 0 and not _covered() and is_instance_valid(_seen):
		_watch_paints()
	return false


## Perde ekranı tamamen örtüyor mu? (Açılınca ilerleme yine 1'de kalır, o yüzden yönüne de bakılır.)
func _covered() -> bool:
	var layer: Node = main.get("transition")
	var surface: ShaderMaterial = layer.get("_surface")
	return (layer.get("_root") as Control).visible and float(surface.get_shader_parameter("leaving")) < 0.5 and float(surface.get_shader_parameter("progress")) >= 0.999


## Görünen her malzeme perde kapalıyken hazırlanmış olmalı; yoksa telefonda ilk göründüğü an oyun takılır.
func _watch_paints() -> void:
	var prepared: Dictionary = warmup.prepared
	for key: String in warmup.paints_in(_seen, true):
		if not prepared.has(key) and not _late.has(key):
			_late[key] = true
			check(false, "hazırlanmamış malzeme çizildi (%s): %s" % [_name_of(_seen), key])


## Kamera görünürken hiç sıçramamalı: bir karedeki adımı, bir önceki adımından çok farklı olamaz.
func _watch_camera() -> void:
	var cam := root.get_camera_3d()
	if cam == null or cam != _watched or _covered() or float(cam.get("_shake")) > 0.0:
		_watched = cam
		_sight.clear()
		return
	# Hedeflenen değil, ekrana gerçekten yansıyan konuma bakılır.
	var place := cam.global_transform
	var now: Array[Vector3] = [place.origin, place.origin - place.basis.z * 10.0, Vector3(cam.fov * 0.2, 0, 0)]
	if _sight.size() == 3:
		for i in 3:
			var step := now[i] - _sight[i]
			var jolt := (step - _sight_step[i]).length()
			if jolt > JOLT:
				check(false, "kamera sıçradı (%s): %s %.2f" % [_name_of(_seen), ["göz", "bakış", "açı"][i], jolt])
			_worst = maxf(_worst, jolt)
			_sight_step[i] = step
	else:
		_sight_step = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	_sight = now


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

func check(ok: bool, text: String) -> bool:
	if ok:
		passed += 1
	else:
		fails += 1
		print("  HATA: ", text)
	return ok


func _errors(where: String) -> void:
	var list := catcher.drain()
	check(list.is_empty(), "%s motor hatası: %s" % [where, "; ".join(list.slice(0, 3))])


func _wait(seconds: float) -> void:
	for i in maxi(1, int(seconds * FPS)):
		await process_frame


## Sahneler arka planda yüklenir ve deneme kareleri saatten hızlı akar; o yüzden en az 10 gerçek saniye de beklenir.
func _until(what: Callable, seconds: float, text: String) -> bool:
	var start := Time.get_ticks_msec()
	var frames := 0
	while frames < int(seconds * FPS) or Time.get_ticks_msec() - start < 10000:
		if what.call():
			return true
		await process_frame
		frames += 1
	return check(false, "beklenen olmadı: " + text)


func _settled() -> bool:
	return not bool(main.call("busy"))


func _screen() -> Node:
	return main.get("screen")


func _of_kind(from: Node, kind: String) -> Array[Node]:
	return from.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node.get_script() != null and _name_of(node) == kind)


func _name_of(node: Node) -> String:
	return node.get_script().get_global_name() if node != null else ""


## Yazısına ya da adına göre görünen düğmeye parmakla dokunur.
func _press(text: String, from: Node = root, finger: int = 0) -> bool:
	for node in from.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if not button.is_visible_in_tree() or button.disabled:
			continue
		var label: Variant = button.get("label")
		if button.name == text or (label is Label and (label as Label).text == text):
			var heard := [false]
			button.pressed.connect(func() -> void: heard[0] = true, CONNECT_ONE_SHOT)
			var at := button.get_global_transform_with_canvas() * (button.size * 0.5)
			for down: bool in [true, false]:
				_send_touch(finger, at, down)
			return check(heard[0], "düğme dokunuşu duymadı: " + text)
	return check(false, "düğme bulunamadı: " + text)


func _arrive(place: String, what: String) -> bool:
	return await _until(func() -> bool: return main.get("place") == place and _settled(), 20, what)


func _touch(at: Vector2) -> void:
	for down: bool in [true, false]:
		_send_touch(0, at, down)
		await process_frame
		await process_frame


## Tableti tutan baş parmak kenarda titrerken öteki elin parmağı kaydırır.
func _swipe(from: Vector2, to: Vector2) -> void:
	var thumb := Vector2(46, 560)
	_send_touch(0, thumb, true)
	await _wait(0.6)
	_send_touch(1, from, true)
	for i in 8:
		await process_frame
		_send_drag(0, thumb + Vector2(3.0 * (i % 3), -2.0 * (i % 2)), Vector2(3, -2))
		_send_drag(1, from.lerp(to, (i + 1) / 8.0), (to - from) / 8.0)
	await process_frame
	_send_touch(1, to, false)
	await _wait(0.2)
	_send_touch(0, thumb, false)
	await _wait(1.0)


func _send_drag(finger: int, at: Vector2, by: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	event.relative = root.get_final_transform().basis_xform(by)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _send_touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


# ---------------------------------------------------------------------------
# Oyunlar
# ---------------------------------------------------------------------------

## Tuzak Kapanı'nda duran iki pencerenin ekranda birbirini en çok ne kadar örttüğü (0..1).
func _covering(game: Node) -> float:
	var cam := root.get_camera_3d()
	var boxes: Array[Rect2] = []
	for window: RefCounted in game.get("_windows"):
		if bool(window.get("gone")) or window.get("key") == null or float(window.get("age")) < 0.6 or float(window.get("age")) > float(window.get("life")):
			continue
		var at: Vector3 = (window.get("node") as Node3D).global_position
		var middle := cam.unproject_position(at)
		var half := Vector2(1.42, 1.0) * (cam.unproject_position(at + cam.global_basis.x).x - middle.x)
		boxes.append(Rect2(middle - half, half * 2.0))
	var most := 0.0
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			most = maxf(most, boxes[i].intersection(boxes[j]).get_area() / minf(boxes[i].get_area(), boxes[j].get_area()))
	return most


## Bir oyunu baştan sona oynar. sloppy: arada yanlış yapan oyuncu.
func _play(game_id: String, level: int, sloppy: bool) -> void:
	var label := "%s %d%s" % [game_id, level, " (sakar)" if sloppy else ""]
	(progress.get("levels") as Dictionary)[game_id] = level
	# Peş peşe onlarca oyun mola süresini doldurur; mola ayrıca akış denemesinde denenir.
	main.set("screen_time", 0.0)
	# Öğretici yalnızca oyuna ilk girişte çıkar; burada her oyun için bir kez denenir.
	var first := level == 1 and not sloppy
	var learned: Array = progress.get("learned")
	learned.erase(game_id)
	if not first:
		progress.call("learn", game_id)
	main.call("go", game_id)
	if not await _arrive(game_id, label + " açılmadı"):
		return
	var game := _screen()
	check((game.get("_tutorial") != null) == first, label + " öğretici yalnız ilk girişte çıkmalı")
	if first:
		await _tutorial(game, label)
	check(int(game.get("skill")) == level, label + " zorluk")
	# Üst zorluklarda tableti tutan elin baş parmağı, hazırlıktan oyunun sonuna dek ekrana değer.
	var thumbed := not sloppy and level > 1
	var thumb := Vector2(46.0 if level == 3 else root.get_visible_rect().size.x - 46.0, 600.0)
	if thumbed:
		_send_touch(0, thumb, true)
	await _wait(1.4)
	if level == 1 and not sloppy:
		_standing(game, label)
	_press("OYNA", game, 1 if thumbed else 0)
	if not await _until(func() -> bool: return int(game.get("state")) == 2, 8, label + " başlamadı"):
		return
	var bot: RefCounted = bot_script.new(game)
	bot.set("clumsy", sloppy)
	# Doğru oyuncu gerçek parmak olaylarıyla oynar; üstteki bir denetim dokunuşu yutarsa oyun bitmez.
	if not sloppy:
		bot.set("window", root)
		if thumbed:
			bot.set("finger", 1)
			bot.set("thumb", thumb)
	if not sloppy and level == 1:
		await _finger(game, label)
	var stars: int = progress.get("stars")
	var frames := 0
	var covered := 0.0
	while int(game.get("state")) == 2 and frames < 240 * FPS:
		bot.call("tremble")
		bot.call("step", 1.0 / FPS)
		await process_frame
		frames += 1
		if game_id == "trap":
			covered = maxf(covered, _covering(game))
	bot.call("let_go")
	if game_id == "trap":
		check(covered < 0.05, label + " pencereler birbirini örttü (%.2f)" % covered)
	if thumbed:
		_send_touch(0, thumb, false)
	var seconds := frames / FPS
	if not check(int(game.get("state")) == 3, label + " bitmedi (%.0f/%.0f)" % [game.get("points"), game.get("goal")]):
		return
	await _wait(2.0)
	var earned: int = int(progress.get("stars")) - stars
	var mistakes: int = game.get("mistakes")
	check(earned >= 1 and earned <= 3, label + " yıldız sayısı %d" % earned)
	if sloppy:
		check(mistakes > 0, label + " yanlış sayılmadı")
	else:
		# Labirentteki deneme oyuncusu virüsten kaçmayı bilmez, yakalanabilir.
		check(mistakes == 0 or game_id == "maze", label + " doğru oyuncuya %d yanlış yazıldı" % mistakes)
		check(earned == 3, label + " doğru oyuncu %d yıldız aldı" % earned)
		check(game_id != "maze" or bool(bot.get("jailed")), label + " hiçbir virüs karantinaya girmedi")
	check(not bool(bot.get("shield_failed")), label + " kalkan açıkken virüs değdi")
	check(int((progress.get("plays") as Dictionary).get(game_id, 0)) > 0, label + " sayılmadı")
	print("  %-18s %5.1f sn  %d yıldız  %d yanlış" % [label, seconds, earned, mistakes])
	if level == 1:
		_press("BAŞKA OYUN" if sloppy else "TEKRAR", game)
		await _arrive("planet" if sloppy else game_id, label + " sonrası")
		if not sloppy:
			check(_screen() != game and int(_screen().get("state")) == 0, label + " tekrar baştan kurulmadı")
	_errors(label)


## Öğretici: her adımda cümle okunur, el oynar; son adımdan sonra hazırlık kartı gelir.
func _tutorial(game: Node, label: String) -> void:
	var guide: Node = game.get("_tutorial")
	if guide == null:
		return
	var steps: Array = (load("res://scripts/core/how_to.gd") as GDScript).call("of", game.get("game_id"))
	check(steps.size() >= 2, label + " öğreticisi kısa")
	game.call("_begin")
	check(int(game.get("state")) == 0, label + " öğretici açıkken oyun başladı")
	for i in steps.size():
		check(int(guide.get("step")) == i, label + " öğretici adımı atladı")
		await _wait(0.6)
		check(bool(root.get_node("Voice").call("talking")), label + " öğretici cümlesi okunmadı")
		_press("TAMAM" if i == steps.size() - 1 else "DEVAM", guide)
		await _wait(0.2)
	await _wait(1.0)
	check(game.get("_tutorial") == null and bool(progress.call("knows", game.get("game_id"))), label + " öğretici bitmedi")
	check((game.get("_card") as Control).visible, label + " öğreticiden sonra hazırlık kartı yok")
	_press("HowTo", game)
	await _wait(0.6)
	guide = game.get("_tutorial")
	if check(guide != null, label + " soru işareti öğreticiyi açmadı"):
		_press("Close", guide)
		await _wait(0.6)
		check(game.get("_tutorial") == null, label + " öğretici kapanmadı")


## Yere konan her süsün altı bir yüzeye değmeli; değmeyen havada asılı görünür.
func _standing(game: Node, label: String) -> void:
	var parts := {}
	for part: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if part.mesh != null and part.is_visible_in_tree():
			parts[part] = part.global_transform * part.get_aabb()
	for node: Node3D in game.find_children("*", "Node3D", true, false):
		var model := node.scene_file_path.get_file().get_basename()
		if model == "" or model in AFLOAT or model.begins_with("hat_"):
			continue
		var low := INF
		for part: Node in parts:
			if node.is_ancestor_of(part):
				low = minf(low, (parts[part] as AABB).position.y)
		if low == INF:
			continue
		# Dönen parçaların kutusu gerçeğinden büyüktür; o yüzden ayağın bulunduğu yerden de bakılır.
		var from := Vector3(node.global_position.x, maxf(low, node.global_position.y) + 0.5, node.global_position.z)
		var under := -INF
		for part: MeshInstance3D in parts:
			var box: AABB = parts[part]
			if node.is_ancestor_of(part) or box.end.y < under or not box.grow(0.01).intersects_segment(from, from + Vector3.DOWN * 12.0):
				continue
			var back := part.global_transform.affine_inverse()
			var hit := part.mesh.generate_triangle_mesh().intersect_segment(back * from, back * (from + Vector3.DOWN * 12.0))
			if not hit.is_empty():
				under = maxf(under, (part.global_transform * (hit.position as Vector3)).y)
		check(low - under < 0.08, "%s: %s havada duruyor: %s" % [label, model, node.global_position.snapped(Vector3.ONE * 0.1)])


## El işareti: anlatıcı konuşurken beklenmez, sonra çıkar, ekranda bir yeri gösterir, dokununca kaybolur.
func _finger(game: Node, label: String) -> void:
	var spot: Variant = null
	for i in int(12 * FPS):
		spot = game.call("hint_spot")
		if spot != null:
			break
		await process_frame
	if not check(spot != null, label + " el işareti yeri yok"):
		return
	var size := root.get_visible_rect().size
	check(Rect2(Vector2.ZERO, size).grow(-20).has_point(spot), label + " el işareti ekran dışında: %s" % spot)
	var voice := root.get_node("Voice")
	voice.call("say", "door_knock")
	var idle: float = game.get("_idle")
	for i in 5:
		await process_frame
	check(bool(voice.call("talking")) and is_equal_approx(float(game.get("_idle")), idle), label + " anlatıcı konuşurken el işareti için süre işledi")
	voice.call("stop")
	check(game.get("_hand") == null, label + " el işareti erken çıktı")
	for i in int(6 * FPS):
		if game.get("_hand") != null:
			break
		game.set("_idle", game.get("patience"))
		await process_frame
	if not check(game.get("_hand") != null, label + " beklenince el işareti çıkmadı"):
		return
	await _touch(game.get("_hand_spot"))
	check(float(game.get("_idle")) < 1.0 and game.get("_hand") == null, label + " dokununca el işareti gitmedi")


# ---------------------------------------------------------------------------
# Ekranlar arası akış
# ---------------------------------------------------------------------------

func _flow() -> void:
	# Öğreticiler oyun denemelerinde ayrıca denenir; burada görülmüş sayılır.
	for id: String in (load("res://scripts/core/game_info.gd") as GDScript).get("ORDER"):
		progress.call("learn", id)
	await _until(func() -> bool: return main.get("place") == "planet" and _settled(), 40, "açılış")
	var planet := _screen()
	check(int(planet.get("view")) == 0, "açılış uzaydan başlamalı")
	await _wait(1.8)
	_press("OYNA")
	await _until(func() -> bool: return int(planet.get("view")) == 2, 8, "gezegene iniş")
	await _wait(1.0)
	check(AudioServer.get_bus_effect_count(0) == 1, "ana ses hattında sınırlayıcı yok")
	var paces := [-1.0, 59.94, 60.0, 90.0, 120.0, 144.0, 240.0].map(func(rate: float) -> int: return quality.call("pace", rate))
	check(paces == [60, 68, 68, 98, 60, 72, 60], "ekran hızına göre kare sınırı yanlış: %s" % [paces])
	# Ortam gölgesi küçültülmüş 3B görüntüde yatay çizgiler bırakır: ancak tam ölçekte açık olabilir.
	var level: int = quality.get("level")
	for step in 3:
		quality.set("level", step)
		quality.call("apply")
		for node: WorldEnvironment in root.find_children("*", "WorldEnvironment", true, false):
			check(not node.environment.ssao_enabled or root.scaling_3d_scale >= 1.0, "kalite %d: küçültülmüş görüntüde ortam gölgesi açık" % step)
	quality.set("level", level)
	quality.call("apply")
	_errors("açılış")

	# Gezegen: bütün oyunlar sırayla öne gelir, başa döner.
	var first: int = planet.get("current")
	var met := {}
	for i in info.ORDER.size():
		planet.call("step", 1)
		await _wait(1.0)
		var game_id: String = info.ORDER[int(planet.get("current"))]
		met[game_id] = true
		check((planet.get("_name") as Label).text == String(info.call("title", game_id)), "gezegende ad yanlış: " + game_id)
	check(met.size() == info.ORDER.size() and int(planet.get("current")) == first, "gezegen bütün oyunları dolaşmadı")

	# Baş parmak ekranda dururken gezegen öteki elle çevrilir, dokunulan oyuna girilir.
	await _swipe(Vector2(1300, 520), Vector2(760, 520))
	var turned := posmod(int(planet.get("current")) - first, info.ORDER.size())
	check(turned in [1, 2, 3, 4], "baş parmak ekrandayken gezegen dönmedi: %d" % turned)
	check(main.get("place") == "planet" and _settled(), "gezegeni çevirmek bir oyun açtı")
	await _swipe(Vector2(760, 520), Vector2(1300, 520))
	check(int(planet.get("current")) == first, "gezegen geri çevrilemedi")

	# Bütün oyunlar listesi: karo seçilen oyunu açar, geri düğmesi gezegene döner.
	planet.call("_open_picker")
	await _wait(0.8)
	var picker: Node = planet.get("_picker")
	check(picker != null and _of_kind(picker, "PictureTile").size() == info.ORDER.size() + 1, "oyun listesinde her oyun ve sürpriz karosu yok")
	main.call("go_back")
	await _wait(0.6)
	check(not is_instance_valid(planet.get("_picker")), "geri tuşu oyun listesini kapatmadı")
	planet.call("_open_picker")
	await _wait(0.8)
	picker = planet.get("_picker")
	picker.emit_signal("chosen", "tower", Vector2(0.5, 0.5))
	await _arrive("tower", "listeden oyun açma")
	_press("Back")
	await _arrive("planet", "oyundan gezegene dönüş")
	check(info.ORDER[int(_screen().get("current"))] == "tower", "gezegen son oyunda açılmadı")
	_errors("oyun listesi")

	# Duraklatma, geri tuşu ve arka plana geçiş
	main.call("go", "cup")
	await _arrive("cup", "bardak oyunu")
	main.call("go_back")
	await _arrive("planet", "hazırlıkta geri tuşu")
	main.call("go", "cup")
	await _arrive("cup", "bardak oyunu")
	_screen().call("_begin")
	await _until(func() -> bool: return int(_screen().get("state")) == 2, 8, "bardak başlamadı")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.6)
	check(paused and main.get("_modal") != null, "geri tuşu duraklatmadı")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.6)
	check(not paused and main.get("_modal") == null, "geri tuşu duraklatmayı kapatmadı")
	main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _wait(0.6)
	check(paused, "arka plana geçince oyun durmadı")
	(main.get("_modal") as Node).call("close", "restart")
	await _wait(0.5)
	await _arrive("cup", "baştan başlatma")
	check(not paused and int(_screen().get("state")) == 0, "baştan başlatma hazırlığa dönmedi")
	_screen().call("_begin")
	await _until(func() -> bool: return int(_screen().get("state")) == 2, 8, "bardak başlamadı")
	main.call("open_pause")
	await _wait(0.5)
	(main.get("_modal") as Node).call("close", "planet")
	await _wait(0.5)
	await _arrive("planet", "duraklatmadan gezegene")
	check(not paused, "gezegende duraklatma sürüyor")

	# Gezegende geri hareketi oyunu kapatmaz, önce sorar.
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.7)
	check(paused and main.get("_modal") != null, "geri hareketi çıkış sorusunu açmadı")
	check(bool(root.get_node("Voice").call("talking")), "çıkış sorusu okunmadı")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.6)
	check(not paused and main.get("_modal") == null and String(main.get("place")) == "planet", "çıkış sorusu kapanmadı")
	_errors("duraklatma")

	# Dolap
	main.call("go", "wardrobe")
	await _arrive("wardrobe", "dolap")
	var tiles := _screen().find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is BaseButton)
	check(tiles.size() >= 13, "dolapta düğmeler eksik: %d" % tiles.size())
	progress.call("wear", "cap")
	check(progress.get("hat") == "", "kilitli şapka giyildi")
	progress.set("stars", 30)
	progress.call("wear", "cap")
	check(progress.get("hat") == "cap", "açık şapka giyilemedi")
	_screen().call("_choose_hero", "hero_b")
	check(progress.get("hero") == "hero_b", "kahraman değişmedi")
	await _wait(0.6)
	main.call("go_back")
	await _arrive("planet", "dolaptan dönüş")
	_errors("dolap")

	# Albüm
	progress.call("finish", "cup", 3)
	var owned: Array = progress.get("stickers")
	check(owned.size() == 1, "ilk bitirişte çıkartma gelmedi")
	main.call("go", "album")
	await _arrive("album", "albüm")
	var album := _screen()
	await _wait(1.0)
	var row: Node = album.get("_row")
	var slid: float = row.get("_offset")
	await _swipe(Vector2(700, 600), Vector2(1500, 600))
	check(float(row.get("_offset")) < slid - 300.0, "baş parmak ekrandayken albüm kaymadı: %.0f -> %.0f" % [slid, row.get("_offset")])
	check(album.get("_veil") == null, "albümü kaydırmak bir çıkartma açtı")
	var tip: Dictionary = (load("res://scripts/core/content.gd") as GDScript).call("tip", owned[0])
	album.call("_open", tip, true, Control.new())
	await _wait(0.5)
	check(album.get("_veil") != null, "çıkartma açılmadı")
	main.call("go_back")
	await _wait(0.5)
	check(main.get("place") == "album" and album.get("_veil") == null, "geri tuşu kartı kapatmadı")
	main.call("go_back")
	await _arrive("planet", "albümden dönüş")
	_errors("albüm")

	# Labirent: duran kahramanın üstüne inen kalkan alınır, yakalanan virüs karantinada bekler.
	main.call("go", "maze")
	await _arrive("maze", "labirent")
	var maze := _screen()
	maze.call("_begin")
	await _until(func() -> bool: return int(maze.get("state")) == 2, 8, "labirent başlamadı")
	await _wait(3.0)
	var player: Variant = maze.get("_player")
	check(not player.moving, "kahraman köşede durmadı")
	check(maze.call("hint_spot") != null, "labirentte el işareti yok")
	maze.set("_parcel_cell", player.cell)
	maze.set("_fall", 0.05)
	await _wait(0.4)
	check(float(maze.get("_shield_left")) > 0.0, "üstüne inen kalkan alınmadı")
	var virus: Variant = maze.get("_viruses")[0]
	maze.call("_catch", virus)
	await _wait(1.8)
	check(virus.status == "locked" and virus.in_den, "yakalanan virüs karantinaya gitmedi: " + String(virus.status))
	await _until(func() -> bool: return float(maze.get("_shield_left")) <= 0.0, 12, "kalkan bitmedi")
	check(virus.status == "locked", "virüs kalkan bitmeden karantinadan çıktı")
	await _until(func() -> bool: return virus.status == "normal", 8, "virüs karantinada kaldı")
	main.call("go_back")
	await _wait(0.5)
	(main.get("_modal") as Node).call("close", "planet")
	await _wait(0.5)
	await _arrive("planet", "labirentten dönüş")
	_errors("labirent kuralları")

	# Telefon ters çevrilince çentik payı yenilenir.
	var safe: GDScript = load("res://scripts/core/safe.gd")
	var hub: Control = _screen().get("_hub_ui")
	safe.set("_fake", 150.0)
	main.call("_watch_notch", Rect2i(1, 2, 3, 4))
	check(is_equal_approx(hub.offset_left, 150.0), "çentik payı uygulanmadı: %.0f" % hub.offset_left)
	safe.set("_fake", 0.0)
	main.call("_watch_notch", Rect2i(4, 3, 2, 1))
	check(hub.offset_left < 60.0, "çentik payı geri alınmadı: %.0f" % hub.offset_left)
	_errors("çentik")

	# Mola
	quality.set("break_minutes", 20)
	main.set("screen_time", 21.0 * 60.0)
	main.call("go", "planet")
	await _arrive("break", "mola")
	check(float(main.get("screen_time")) < 5.0, "mola süreyi sıfırlamadı")
	await _wait(45.0)
	check(int(_screen().get("_step")) == 4, "mola adımları bitmedi")
	_press("DEVAM")
	await _arrive("planet", "moladan dönüş")
	quality.set("break_minutes", 0)
	main.set("screen_time", 90.0 * 60.0)
	main.call("go", "planet")
	await _arrive("planet", "mola kapalıyken gezegen")
	quality.set("break_minutes", 20)
	main.set("screen_time", 0.0)
	_errors("mola")

	# Ebeveyn köşesi: yanlış cevap kapatır, doğru cevap ayarları açar, silme iki dokunuş ister.
	main.call("open_parents")
	await _wait(0.4)
	for i in 2:
		(main.get("_modal") as Node).call("_answer", false)
		await _wait(0.4)
	await _wait(0.5)
	check(main.get("_modal") == null and not paused, "iki yanlış cevap köşeyi kapatmadı")
	main.call("open_parents")
	await _wait(0.4)
	var corner: Node = main.get("_modal")
	corner.call("_answer", true)
	await _wait(0.6)
	# Ses sürgüsü parmakla kayar; araya giren ikinci parmak onu sıfıra savurmaz.
	var slider := _of_kind(corner, "ToySlider")[0] as Range
	var loud := slider.value
	var bar := slider.get_global_rect()
	_send_touch(0, bar.position + bar.size * Vector2(0.8, 0.5), true)
	await _wait(0.1)
	_send_drag(0, bar.get_center(), Vector2(-0.3 * bar.size.x, 0))
	await _wait(0.6)
	check(absf(slider.value - 0.5) < 0.08, "ses sürgüsü kaymadı: %.2f" % slider.value)
	_send_touch(1, Vector2(30, 540), true)
	_send_touch(1, Vector2(30, 540), false)
	_send_touch(0, bar.get_center(), false)
	await _wait(0.1)
	check(absf(slider.value - 0.5) < 0.08, "ikinci parmak sesi bozdu: %.2f" % slider.value)
	slider.value = loud
	_press("30 dk", corner)
	check(int(quality.get("break_minutes")) == 30, "mola süresi değişmedi")
	_press("İlerlemeyi sıfırla", corner)
	await _wait(0.2)
	check(int(progress.get("stars")) > 0, "tek dokunuş ilerlemeyi sildi")
	_press("Emin misiniz? Yine dokunun", corner)
	await _wait(0.2)
	check(int(progress.get("stars")) == 0 and (progress.get("stickers") as Array).is_empty(), "ilerleme sıfırlanmadı")
	corner.call("close")
	await _wait(0.5)
	await _arrive("planet", "ebeveyn köşesinden dönüş")
	quality.set("break_minutes", 20)
	_errors("ebeveyn köşesi")
	_storage()


## İlerleme kaydı: kurallar, yazıp okuma ve bozuk dosya.
func _storage() -> void:
	progress.call("reset")
	for i in 6:
		progress.call("finish", "maze", 3)
	check(int(progress.call("level_of", "maze")) == 5, "zorluk 5'te durmalı")
	check(int(progress.get("stars")) == 18, "yıldız toplamı")
	progress.call("finish", "maze", 1)
	check(int(progress.call("level_of", "maze")) == 4 and int(progress.call("best_of", "maze")) == 3, "zorlanınca kolaylaşmalı, en iyi kalmalı")
	var reward: Dictionary = progress.call("finish", "door", 3)
	check(bool(reward.new_tip) and String((reward.tip as Dictionary).id) != "", "yeni oyunda yeni öğüt")
	progress.call("wear", "party")
	progress.call("save_now")
	var before := [progress.get("stars"), progress.get("hat"), (progress.get("stickers") as Array).size(), progress.call("level_of", "maze")]
	var other: Node = (progress.get_script() as GDScript).new()
	other.set("path", SAVE)
	other.call("_load")
	var after := [other.get("stars"), other.get("hat"), (other.get("stickers") as Array).size(), other.call("level_of", "maze")]
	check(str(before) == str(after), "kayıt geri okunmadı: %s / %s" % [before, after])
	for text: String in ["{yarım", "[]", "{\"version\": 1, \"stars\": \"çok\", \"best\": 5, \"hat\": 7, \"stickers\": [3, \"yok\"]}", "{\"version\": 99}"]:
		var file := FileAccess.open(SAVE, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var fresh: Node = (progress.get_script() as GDScript).new()
		fresh.set("path", SAVE)
		fresh.call("_load")
		check(int(fresh.get("stars")) == 0 and fresh.get("hat") == "" and (fresh.get("stickers") as Array).is_empty(), "bozuk kayıt: " + text)
		fresh.free()
	other.free()
	progress.call("reset")
	_errors("kayıt")
