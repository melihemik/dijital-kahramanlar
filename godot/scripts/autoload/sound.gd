extends Node
## Müzik döngüleri (yumuşak geçişli) ve oyunun kendi sentezlenmiş efekt sesleri.

const SFX_DIR := "res://assets/audio/sfx/"
const TRACKS := {
	"gameplay": ["res://assets/audio/gameplay-loop.mp3", 0.30],
	"tension": ["res://assets/audio/tension-loop.mp3", 0.36],
	"winner": ["res://assets/audio/winner-loop.mp3", 0.34],
}
const VOICES := 14

var _music := {}
var _active_track := "none"
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music_bus := 0
var _sfx_bus := 0
var _duck_tween: Tween
var _last_played := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_bus = _add_bus("Music")
	_sfx_bus = _add_bus("SFX")
	for track_name in TRACKS:
		var stream: AudioStream = load(TRACKS[track_name][0])
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = &"Music"
		player.volume_db = -60.0
		add_child(player)
		_music[track_name] = player
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)
	_streams["pop_balloon"] = load("res://assets/audio/balloon-pop.mp3")
	apply_volumes()


func _add_bus(bus_name: String) -> int:
	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")
	return index


func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(_music_bus, linear_to_db(maxf(0.0001, Quality.music_volume)))
	AudioServer.set_bus_mute(_music_bus, Quality.music_volume <= 0.001)
	AudioServer.set_bus_volume_db(_sfx_bus, linear_to_db(maxf(0.0001, Quality.sfx_volume)))
	AudioServer.set_bus_mute(_sfx_bus, Quality.sfx_volume <= 0.001)


func set_track(track_name: String) -> void:
	if track_name == _active_track:
		return
	if _music.has(_active_track):
		var old: AudioStreamPlayer = _music[_active_track]
		var fade_out := create_tween()
		fade_out.tween_property(old, "volume_db", -50.0, 0.7)
		fade_out.tween_callback(func() -> void:
			if _active_track != _music.find_key(old):
				old.stop()
		)
	_active_track = track_name
	if _music.has(track_name):
		var player: AudioStreamPlayer = _music[track_name]
		player.volume_db = -30.0
		player.play(0.0)
		create_tween().tween_property(player, "volume_db", linear_to_db(float(TRACKS[track_name][1])), 0.5)


## Duraklatma menüsünde müziği kısar.
func duck(on: bool) -> void:
	if _duck_tween != null:
		_duck_tween.kill()
	_duck_tween = create_tween()
	var target := linear_to_db(maxf(0.0001, Quality.music_volume)) - (11.0 if on else 0.0)
	_duck_tween.tween_method(func(value: float) -> void: AudioServer.set_bus_volume_db(_music_bus, value), AudioServer.get_bus_volume_db(_music_bus), target, 0.3)


func play_pop() -> void:
	play_sfx("pop_balloon", randf_range(0.95, 1.1), -1.0)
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
