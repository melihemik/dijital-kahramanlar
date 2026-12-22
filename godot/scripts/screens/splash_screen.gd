class_name SplashScreen
extends Control
## Noirlang açılışı: gece mavisi üstünde konuşan ay işareti ve harf harf düşen ad.
## Arkada modeller yüklenir; ilerlemeyi alttaki yıldızlar gösterir.

const NIGHT := Color("#170b3d")
const LEAST := 2.3
const DOTS := 7

var _mark: Control
var _name: PopText
var _note: Label
var _dots: Array[TextureRect] = []
var _progress := 0.0
var _time := 0.0
var _sky: Array = []


func _ready() -> void:
	theme = Toy.theme()
	Toy.full(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 70:
		_sky.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(1.5, 4.5), rng.randf() * TAU])
	var middle := get_viewport().get_visible_rect().size * 0.5
	_mark = NoirlangMark.create()
	_mark.position = middle - _mark.size * 0.5
	add_child(_mark)
	_name = PopText.create("noirlang", 190, Color.WHITE, Color("#3a1f8a"))
	_name.wave = true
	_name.center_at(middle + Vector2(0, 120))
	add_child(_name)
	_note = Toy.title("sunar", 62, Color("#c9b6ff"), NIGHT, 0.2)
	_note.size = Vector2(600, 90)
	_note.position = middle + Vector2(-300, 215)
	_note.modulate.a = 0.0
	add_child(_note)
	for i in DOTS:
		var dot := Toy.icon("star_off", 62)
		dot.position = middle + Vector2((i - (DOTS - 1) * 0.5) * 78.0 - 31.0, 350)
		dot.modulate.a = 0.0
		add_child(dot)
		_dots.append(dot)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_mark, "position:y", _mark.position.y - 150.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT).set_delay(0.25)
	tween.tween_callback(Sound.play_sfx.bind("noirlang")).set_delay(0.45)
	tween.tween_callback(_name.pop_in.bind(0.0, 0.06)).set_delay(0.75)
	tween.tween_property(_note, "modulate:a", 1.0, 0.4).set_delay(1.4)
	for i in DOTS:
		tween.tween_property(_dots[i], "modulate:a", 1.0, 0.25).set_delay(1.0 + 0.05 * i)


func set_progress(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += minf(delta, 0.1)
	for i in DOTS:
		if _progress >= float(i + 1) / DOTS and _time > 1.1 + 0.1 * i and not _dots[i].has_meta("lit"):
			_dots[i].set_meta("lit", true)
			_dots[i].texture = Toy.icon_texture("star")
			Toy.bump(_dots[i], 1.5, 0.4)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	for item: Array in _sky:
		var glow := 0.35 + 0.3 * sin(_time * 2.2 + float(item[2]))
		draw_circle((item[0] as Vector2) * size, float(item[1]), Color(0.85, 0.8, 1.0, glow), true, -1.0, true)


## Yıldızların hepsi yanana ve ad okunana kadar bekler.
func done() -> void:
	while _time < LEAST or not _dots[DOTS - 1].has_meta("lit"):
		await get_tree().process_frame


func leave() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	await tween.finished
	queue_free()
