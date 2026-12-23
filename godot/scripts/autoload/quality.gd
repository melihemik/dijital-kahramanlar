extends Node
## Cihaz ayarları: görüntü kalitesi, ses düzeyleri, titreşim, mola süresi.
## Kalite "auto" iken kare hızını ölçer, akıcı değilse kademe düşürür.

signal changed(level: int)

const OPTIONS_PATH := "user://options.cfg"
const LEVELS := ["low", "medium", "high"]

var mode := "auto"
var level := 2
var music_volume := 0.8
var sfx_volume := 1.0
var voice_volume := 1.0
var haptics := true
## Kaç dakika oyundan sonra mola önerilir (0: kapalı).
var break_minutes := 20

var _worlds: Array[WorldEnvironment] = []
var _suns: Array[DirectionalLight3D] = []
var _grace := 1.5
var _sample_time := 0.0
var _sample_frames := 0
var _slow_samples := 0
## Düşük kademe de yetmezse (çok eski bilgisayar) 3B görüntü daha küçük çizilir.
var _lean := false
var _locked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.max_fps = pace(DisplayServer.screen_get_refresh_rate())
	if OS.has_feature("mobile"):
		level = 1
	load_options()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("quality="):
			mode = argument.trim_prefix("quality=")
			_lean = false
			_locked = true
	if mode != "auto" and LEVELS.has(mode):
		level = LEVELS.find(mode)
	apply()


## Ekranın yenileme hızına göre kare sınırı. 60 ve 90 Hz'te sınır ekrandan biraz yüksektir: ritmi ekran tutar,
## iki saat birbiriyle yarışıp kare atlatmaz. 120 Hz ve üstünde pil için her iki (ya da daha çok) yenilemede bir çizilir.
static func pace(rate: float) -> int:
	if rate < 45.0:
		return 60
	var every := maxi(1, floori(rate / 56.0))
	return ceili(rate) + 8 if every == 1 else roundi(rate / every)


func load_options() -> void:
	var config := ConfigFile.new()
	if config.load(OPTIONS_PATH) != OK:
		return
	mode = String(config.get_value("video", "quality", "auto"))
	level = clampi(int(config.get_value("video", "auto_level", level)), 0, 2)
	_lean = mode == "auto" and bool(config.get_value("video", "auto_lean", false))
	music_volume = clampf(float(config.get_value("audio", "music", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
	voice_volume = clampf(float(config.get_value("audio", "voice", 1.0)), 0.0, 1.0)
	haptics = bool(config.get_value("play", "haptics", true))
	break_minutes = clampi(int(config.get_value("play", "break_minutes", 20)), 0, 120)


func save_options() -> void:
	if _locked:
		return
	var config := ConfigFile.new()
	config.set_value("video", "quality", mode)
	config.set_value("video", "auto_level", level)
	config.set_value("video", "auto_lean", _lean)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("audio", "voice", voice_volume)
	config.set_value("play", "haptics", haptics)
	config.set_value("play", "break_minutes", break_minutes)
	config.save(OPTIONS_PATH)


func set_mode(value: String) -> void:
	mode = value
	_lean = false
	if LEVELS.has(value):
		level = LEVELS.find(value)
	else:
		level = 1 if OS.has_feature("mobile") else 2
		restart_measuring()
	apply()
	save_options()


## Yeni sahne açılınca ölçümü baştan başlatır (yükleme takılmaları sayılmasın).
func restart_measuring() -> void:
	_grace = 1.5
	_sample_time = 0.0
	_sample_frames = 0
	_slow_samples = 0


func register(world: WorldEnvironment, sun: DirectionalLight3D) -> void:
	_worlds.append(world)
	_suns.append(sun)
	world.tree_exiting.connect(func() -> void: _worlds.erase(world))
	sun.tree_exiting.connect(func() -> void: _suns.erase(sun))
	_apply_world(world, sun)


func apply() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	# Telefon ekran kartlarında 2x kenar yumuşatma neredeyse bedavadır; en düşük kademede de kalır.
	viewport.msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	# Uzaktaki modellerin kaç piksellik sapmayla sadeleştirileceği.
	viewport.mesh_lod_threshold = [6.0, 3.0, 1.0][level]
	viewport.scaling_3d_scale = 0.5 if _lean else [0.7, 0.9, 1.0][level]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([
		RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH,
	][level])
	for i in _worlds.size():
		_apply_world(_worlds[i], _suns[i] if i < _suns.size() else null)
	changed.emit(level)


func _apply_world(world: WorldEnvironment, sun: DirectionalLight3D) -> void:
	if is_instance_valid(world) and world.environment != null:
		world.environment.glow_enabled = level >= 1
		# Ortam gölgesi yalnız tam ölçekte doğru çalışır: 3B görüntü küçültülünce düz yüzeylerde yatay çizgiler bırakır.
		# Kıvrımlardaki yumuşak gölge modellerin renklerine zaten işlenmiştir; kapalıyken telefon da rahatlar.
		world.environment.ssao_enabled = level >= 2 and not _lean
	if is_instance_valid(sun):
		sun.shadow_blur = 1.6 if level >= 1 else 1.0
		# Gölge haritası inceldikçe ve kenarı yumuşadıkça pay büyür; az kalırsa düz zeminde dokuma gibi izler çıkar.
		sun.shadow_normal_bias = [2.0, 3.2, 4.5][level]


## Kalabalık süslemelerin (ot, konfeti) yoğunluk çarpanı.
func density() -> float:
	return [0.45, 0.75, 1.0][level]


func _process(delta: float) -> void:
	if _locked or mode != "auto" or _lean or get_tree().paused:
		return
	if not get_window().has_focus():
		# Arka plandaki pencere yavaşlatılır; bu sayılmaz.
		restart_measuring()
		return
	if _grace > 0.0:
		_grace -= delta
		return
	_sample_time += delta
	_sample_frames += 1
	if _sample_time < 2.0:
		return
	var fps := _sample_frames / _sample_time
	_sample_time = 0.0
	_sample_frames = 0
	# Hedef, ekranın yenileme hızının yüzde yetmişi (60 Hz ekranda 42 kare).
	var rate := DisplayServer.screen_get_refresh_rate()
	var goal := (clampf(rate, 30.0, 60.0) if rate > 0.0 else 60.0) * 0.7
	if fps >= goal:
		_slow_samples = 0
		return
	# Tek seferlik takılma kademe düşürmesin: iki ölçüm üst üste yavaş olmalı.
	_slow_samples += 1
	if _slow_samples < 2 and fps > goal * 0.55:
		return
	if level > 0:
		level -= 1
	else:
		_lean = true
	restart_measuring()
	apply()
	save_options()
