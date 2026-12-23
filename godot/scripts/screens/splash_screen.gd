class_name SplashScreen
extends Control
## Yükleme ekranı: 3B Noirlang logosu, modeller yüklendikçe alttan yukarı dolar.
## İlk karesi motorun açılış resmiyle aynıdır; düz mor, yavaşça oyunun geçiş perdesine döner.

const FLAT := Color("#3b1f8f")
## Logo, yükleme anında bitse bile en az bu kadar saniyede dolar.
const FILL_TIME := 1.7

var _stage: LogoStage
var _picture: TextureRect
var _veil: ColorRect
var _progress := 0.0
var _level := 0.0
var _time := 0.0
var _swing := 1.0
var _finished := false


func _ready() -> void:
	theme = Toy.theme()
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_veil = ColorRect.new()
	_veil.color = FLAT
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(_veil)
	add_child(_veil)
	_stage = LogoStage.new()
	add_child(_stage)
	_picture = TextureRect.new()
	_picture.texture = _stage.get_texture()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_picture.material = paint
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_picture.pivot_offset = _picture.size * 0.5
	create_tween().tween_property(_veil, "modulate:a", 0.0, 0.7).set_delay(0.15).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(0.35, true).timeout.connect(Sound.play_sfx.bind("noirlang"))


func set_progress(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)


func _process(delta: float) -> void:
	var step := minf(delta, 0.05)
	_time += step
	if _time > 0.3 and _level < 1.0:
		_level = move_toward(_level, _progress, step / FILL_TIME)
		_stage.letters.set_shader_parameter("level", _level)
		if _level >= 1.0:
			_finish()
	# Salınım durgun başlar; ilk kare açılış resmiyle birebir aynı kalır.
	var ease_in := smoothstep(0.0, 0.9, _time) * _swing
	_stage.holder.rotation = Vector3(0.10 * sin(_time * 1.7), 0.42 * sin(_time * 2.1), 0.03 * sin(_time * 1.3)) * ease_in
	_stage.holder.position.y = 0.05 * sin(_time * 2.6) * ease_in


## Logo doldu: parıltı geçer, logo sevinçle bir tur dönüp zıplar.
func _finish() -> void:
	Sound.play_sfx("sparkle")
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "_swing", 0.0, 0.35)
	tween.tween_method(func(value: float) -> void: _stage.letters.set_shader_parameter("gleam", value), 0.0, 1.0, 0.75).set_delay(0.45)
	tween.tween_property(_picture, "scale", Vector2(1.12, 0.88), 0.12).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_picture, "scale", Vector2(0.95, 1.07), 0.14).set_delay(0.12)
	tween.tween_property(_picture, "scale", Vector2.ONE, 0.5).set_delay(0.26).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_stage.logo, "rotation:y", TAU, 0.75).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	_finished = true


## Logo dolana ve sevinci bitene kadar bekler.
func done() -> void:
	while not _finished:
		await get_tree().process_frame


func leave() -> void:
	_veil.visible = false
	var tween := create_tween()
	tween.tween_property(_picture, "scale", Vector2.ONE * 1.1, 0.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_picture, "scale", Vector2.ZERO, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished
	queue_free()
