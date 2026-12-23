extends Node
## Oyunun kendi bestelenmiş müzikleri (yumuşak geçişli) ve sentezlenmiş efekt sesleri.
## Anlatıcı konuşurken ve duraklatınca müzik kendiliğinden kısılır.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const VOICES := 16

var _music := {}
var _active_track := "none"
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _buses := {}
var _duck_tween: Tween
var _paused := false
var _soft := false
var _last_played := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Efektler üst üste gelince ses çatlamasın: ana hat biraz kısılır, tepeler yumuşakça sınırlanır.
	var limiter := AudioEffectHardLimiter.new()
	limiter.pre_gain_db = -2.5
	limiter.ceiling_db = -1.0
	limiter.release = 0.12
	AudioServer.add_bus_effect(0, limiter)
	for bus_name: String in ["Music", "SFX", "Voice"]:
		var index := AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
		_buses[bus_name] = index
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)
	apply_volumes()


func apply_volumes() -> void:
	_set_bus("Music", Quality.music_volume, _music_cut())
	_set_bus("SFX", Quality.sfx_volume)
	_set_bus("Voice", Quality.voice_volume)


func _set_bus(bus_name: String, volume: float, extra_db: float = 0.0) -> void:
	AudioServer.set_bus_volume_db(_buses[bus_name], linear_to_db(maxf(0.0001, volume)) + extra_db)
	AudioServer.set_bus_mute(_buses[bus_name], volume <= 0.001)


## Müziğin geçici olarak ne kadar kısıldığı (dB).
func _music_cut() -> float:
	return (-10.0 if _paused else 0.0) + (-7.5 if _soft else 0.0)


func _ease_music(seconds: float) -> void:
	if _duck_tween != null:
		_duck_tween.kill()
	_duck_tween = create_tween()
	var bus: int = _buses.Music
	var target := linear_to_db(maxf(0.0001, Quality.music_volume)) + _music_cut()
	_duck_tween.tween_method(func(value: float) -> void: AudioServer.set_bus_volume_db(bus, value), AudioServer.get_bus_volume_db(bus), target, seconds)


## Duraklatma menüsünde müziği kısar.
func duck(on: bool) -> void:
	_paused = on
	_ease_music(0.3)


## Anlatıcı konuşurken müziği kısar.
func soften(on: bool) -> void:
	if on == _soft:
		return
	_soft = on
	_ease_music(0.18 if on else 0.5)


func set_track(track_name: String) -> void:
	if track_name == _active_track:
		return
	if _music.has(_active_track):
		var old_name := _active_track
		var old: AudioStreamPlayer = _music[old_name]
		var fade_out := create_tween()
		fade_out.tween_property(old, "volume_db", -50.0, 0.7)
		fade_out.tween_callback(func() -> void:
			if _active_track != old_name:
				old.stop()
		)
	_active_track = track_name
	var player := _track(track_name)
	if player != null:
		player.volume_db = -30.0
		player.play(0.0)
		create_tween().tween_property(player, "volume_db", 0.0, 0.5)


func _track(track_name: String) -> AudioStreamPlayer:
	if track_name == "none":
		return null
	if not _music.has(track_name):
		var path := MUSIC_DIR + track_name + ".ogg"
		if not ResourceLoader.exists(path):
			return null
		var stream: AudioStream = load(path)
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = &"Music"
		add_child(player)
		_music[track_name] = player
	return _music[track_name]


## Çalan parçanın hoparlörden o an duyulan yeri (dansın vuruşa oturması için).
func music_time() -> float:
	if not _music.has(_active_track):
		return 0.0
	var player: AudioStreamPlayer = _music[_active_track]
	return maxf(0.0, player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())


func play_pop() -> void:
	play_sfx("burst", randf_range(0.95, 1.1), -1.0)
	play_sfx("pop", randf_range(0.9, 1.15))


func play_feedback(is_correct: bool) -> void:
	play_sfx("correct" if is_correct else "wrong")


func play_sfx(sfx_name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	# Aynı ses aynı anda üst üste binip patlamasın.
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sfx_name, -1000)) < 28:
		return
	_last_played[sfx_name] = now
	if not _streams.has(sfx_name):
		var path := SFX_DIR + sfx_name + ".wav"
		_streams[sfx_name] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = _streams[sfx_name]
	if stream == null:
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = maxf(0.05, pitch)
	player.volume_db = volume_db
	player.play()


## Kısa titreşim (destekleyen telefonda).
func buzz(milliseconds: int = 25, strength: float = 0.5) -> void:
	if Quality.haptics and OS.has_feature("mobile"):
		Input.vibrate_handheld(milliseconds, strength)
