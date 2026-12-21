extends Node
## Görüntü kalitesi. "auto" iken kare hızını ölçer, gerekirse kademe düşürür.

signal changed(level: int)

const OPTIONS_PATH := "user://options.cfg"
const LEVELS := ["low", "medium", "high"]

var mode := "auto"
var level := 2
var music_volume := 1.0
var sfx_volume := 1.0
var fullscreen := true

var _worlds: Array[WorldEnvironment] = []
var _suns: Array[DirectionalLight3D] = []
var _grace := 1.5
var _sample_time := 0.0
var _sample_frames := 0
var _locked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_options()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("quality="):
			mode = argument.trim_prefix("quality=")
			_locked = true
	if mode != "auto" and LEVELS.has(mode):
		level = LEVELS.find(mode)
	apply()


func load_options() -> void:
	var config := ConfigFile.new()
	if config.load(OPTIONS_PATH) != OK:
		return
	mode = String(config.get_value("video", "quality", "auto"))
	level = clampi(int(config.get_value("video", "auto_level", 2)), 0, 2)
	fullscreen = bool(config.get_value("video", "fullscreen", true))
	music_volume = clampf(float(config.get_value("audio", "music", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx", 1.0)), 0.0, 1.0)


func save_options() -> void:
	if _locked:
		return
	var config := ConfigFile.new()
	config.set_value("video", "quality", mode)
	config.set_value("video", "auto_level", level)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.save(OPTIONS_PATH)


func set_mode(value: String) -> void:
	mode = value
	if LEVELS.has(value):
		level = LEVELS.find(value)
	else:
		level = 2
		restart_measuring()
	apply()
	save_options()


## Yeni sahne açılınca ölçümü baştan başlatır (yükleme takılmaları sayılmasın).
func restart_measuring() -> void:
	_grace = 1.5
	_sample_time = 0.0
	_sample_frames = 0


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
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.scaling_3d_scale = [0.7, 0.9, 1.0][level]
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
		world.environment.ssao_enabled = level >= 2
		world.environment.glow_enabled = level >= 1
	if is_instance_valid(sun):
		sun.shadow_blur = 1.6 if level >= 1 else 1.0


## Kalabalık süslemelerin (ot, konfeti) yoğunluk çarpanı.
func density() -> float:
	return [0.45, 0.75, 1.0][level]


func _process(delta: float) -> void:
	if _locked or mode != "auto" or level == 0 or get_tree().paused:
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
	if fps < 42.0:
		level -= 1
		restart_measuring()
		apply()
		save_options()
