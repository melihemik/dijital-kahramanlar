extends Node
## Müzik döngüleri ve sentezlenmiş efekt sesleri.
## Web sürümündeki WebAudio osilatör tonları burada önceden PCM olarak üretilir.

const MIX_RATE := 44100
const TONE_GAIN := 0.14

var _music := {}
var _active_track := "none"
var _pop: AudioStreamPlayer
var _sfx_streams := {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_player := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_music("gameplay", "res://assets/audio/gameplay-loop.mp3", 0.36)
	_add_music("tension", "res://assets/audio/tension-loop.mp3", 0.42)
	_add_music("winner", "res://assets/audio/winner-loop.mp3", 0.38)
	_pop = AudioStreamPlayer.new()
	_pop.stream = load("res://assets/audio/balloon-pop.mp3")
	_pop.volume_db = linear_to_db(0.95)
	add_child(_pop)
	for i in 10:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_sfx_players.append(player)
	_build_tones()


func _add_music(track_name: String, path: String, volume: float) -> void:
	var stream: AudioStream = load(path)
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	add_child(player)
	_music[track_name] = player


func set_track(track_name: String) -> void:
	if track_name == _active_track:
		return
	for key in _music:
		_music[key].stop()
	_active_track = track_name
	if _music.has(track_name):
		_music[track_name].play(0.0)


func play_pop() -> void:
	_pop.play(0.0)


func play_feedback(is_correct: bool) -> void:
	play_sfx("correct" if is_correct else "wrong")


func play_sfx(sfx_name: String) -> void:
	var stream: AudioStreamWAV = _sfx_streams.get(sfx_name)
	if stream == null:
		return
	var player := _sfx_players[_next_player]
	_next_player = (_next_player + 1) % _sfx_players.size()
	player.stream = stream
	player.play()


# ---------------------------------------------------------------------------
# Ton sentezi
# ---------------------------------------------------------------------------

func _build_tones() -> void:
	# [frekans, başlangıç, süre, dalga]
	_sfx_streams["correct"] = _render([
		[523.25, 0.0, 0.12, "square"],
		[659.25, 0.09, 0.12, "square"],
		[783.99, 0.18, 0.16, "square"],
	])
	_sfx_streams["wrong"] = _render([
		[150.0, 0.0, 0.18, "sawtooth"],
		[95.0, 0.15, 0.26, "sawtooth"],
	])
	_sfx_streams["intro"] = _render([
		[440.0, 0.0, 0.08, "triangle"],
		[660.0, 0.07, 0.08, "triangle"],
		[880.0, 0.14, 0.16, "triangle"],
	])
	_sfx_streams["waka_low"] = _render([[330.0, 0.0, 0.045, "triangle"]])
	_sfx_streams["waka_high"] = _render([[440.0, 0.0, 0.045, "triangle"]])
	_sfx_streams["power"] = _render([
		[587.33, 0.0, 0.08, "square"],
		[739.99, 0.07, 0.08, "square"],
		[880.0, 0.14, 0.14, "square"],
	])
	_sfx_streams["eat_virus"] = _render([
		[440.0, 0.0, 0.06, "square"],
		[660.0, 0.05, 0.06, "square"],
		[880.0, 0.1, 0.08, "square"],
		[1100.0, 0.15, 0.12, "square"],
	])
	_sfx_streams["death"] = _render([
		[440.0, 0.0, 0.08, "sawtooth"],
		[370.0, 0.07, 0.08, "sawtooth"],
		[311.0, 0.14, 0.08, "sawtooth"],
		[220.0, 0.21, 0.16, "sawtooth"],
	])
	_sfx_streams["flip"] = _render([[660.0, 0.0, 0.05, "triangle"], [990.0, 0.03, 0.05, "triangle"]])


static func _poly_blep(t: float, dt: float) -> float:
	if t < dt:
		var x := t / dt
		return x + x - x * x - 1.0
	if t > 1.0 - dt:
		var x := (t - 1.0) / dt
		return x * x + x + x + 1.0
	return 0.0


static func _oscillator(wave: String, phase: float, dt: float) -> float:
	match wave:
		"square":
			var value := 1.0 if phase < 0.5 else -1.0
			value += _poly_blep(phase, dt)
			value -= _poly_blep(fposmod(phase + 0.5, 1.0), dt)
			return value
		"sawtooth":
			return (2.0 * phase - 1.0) - _poly_blep(phase, dt)
		"triangle":
			return 1.0 - 4.0 * absf(phase - 0.5)
		_:
			return sin(TAU * phase)


func _render(tones: Array) -> AudioStreamWAV:
	var total := 0.0
	for tone in tones:
		total = maxf(total, float(tone[1]) + float(tone[2]) + 0.03)
	var frame_count := int(ceil(total * MIX_RATE))
	var buffer := PackedFloat32Array()
	buffer.resize(frame_count)
	for tone in tones:
		var frequency := float(tone[0])
		var start := float(tone[1])
		var duration := float(tone[2])
		var wave := String(tone[3])
		var first := int(start * MIX_RATE)
		var last := mini(frame_count, int((start + duration + 0.025) * MIX_RATE))
		var dt := frequency / MIX_RATE
		var phase := 0.0
		for i in range(first, last):
			var t := float(i) / MIX_RATE - start
			var gain := 0.0
			if t < 0.015:
				gain = TONE_GAIN * (t / 0.015)
			elif t < duration:
				var progress := (t - 0.015) / maxf(0.001, duration - 0.015)
				gain = TONE_GAIN * pow(0.001 / TONE_GAIN, progress)
			else:
				gain = 0.001 * maxf(0.0, 1.0 - (t - duration) / 0.025)
			buffer[i] += _oscillator(wave, phase, dt) * gain
			phase = fposmod(phase + dt, 1.0)
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	for i in frame_count:
		bytes.encode_s16(i * 2, int(clampf(buffer[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream
