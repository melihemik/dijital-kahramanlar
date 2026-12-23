extends Node
## Anlatıcı: yönerge, soru ve öğütleri sesli okur. Ses dosyaları assets/voice/<anahtar>.ogg;
## aynı adla konan yeni bir kayıt, kod değişmeden eskisinin yerini alır.

signal started(key: String, seconds: float)
signal finished

const DIR := "res://assets/voice/"

var _player: AudioStreamPlayer
var _queue: Array[String] = []
var _streams := {}
var _last_random := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_player = AudioStreamPlayer.new()
	_player.bus = &"Voice"
	add_child(_player)
	_player.finished.connect(_on_finished)


func _stream(key: String) -> AudioStream:
	if not _streams.has(key):
		var path := DIR + key + ".ogg"
		_streams[key] = load(path) if ResourceLoader.exists(path) else null
	return _streams[key]


func seconds(key: String) -> float:
	var stream := _stream(key)
	return stream.get_length() / _pitch() if stream != null else 0.0


func _pitch() -> float:
	return 1.07 if Progress.hero == "hero_b" else 1.0


## Söylenen cümleyi keser ve bunu okur. Süresini döner (dosya yoksa 0).
func say(key: String) -> float:
	_queue.clear()
	return _play(key)


## Şu anki cümle bitince okunacak cümle(ler).
func then(keys: Array) -> void:
	for key: String in keys:
		_queue.append(key)
	if not _player.playing and not _queue.is_empty():
		_play(_queue.pop_front())


## Konuşma sürüyorsa araya girmez.
func chirp(key: String) -> void:
	if not _player.playing and _queue.is_empty():
		_play(key)


## "praise" gibi numaralı cümlelerden rastgele biri; üst üste aynısı gelmez.
func random(prefix: String, count: int) -> String:
	var pick := randi_range(1, count)
	if count > 1 and pick == int(_last_random.get(prefix, 0)):
		pick = pick % count + 1
	_last_random[prefix] = pick
	return "%s_%d" % [prefix, pick]


func praise() -> void:
	chirp(random("praise", 8))


func oops() -> void:
	chirp(random("oops", 4))


func stop() -> void:
	_queue.clear()
	if _player.playing:
		_player.stop()
		_on_finished()


func talking() -> bool:
	return _player.playing


func _play(key: String) -> float:
	var stream := _stream(key)
	if stream == null:
		return 0.0
	_player.stop()
	_player.stream = stream
	_player.pitch_scale = _pitch()
	_player.play()
	Sound.soften(true)
	var length := stream.get_length() / _pitch()
	started.emit(key, length)
	return length


func _on_finished() -> void:
	if not _queue.is_empty():
		var next: String = _queue.pop_front()
		if _play(next) > 0.0:
			return
	Sound.soften(false)
	finished.emit()
