class_name StarRoad
extends Control
## Yıldız yolu: oyundaki ilerleme. Çubuk doldukça üzerindeki üç yıldız sırayla yanar.

signal star_lit(index: int)

const SIDE := Vector2(700, 112)
## Yıldızların çubuktaki yeri; oyun sonunda kazanılan yıldız sayısı da budur.
const MARKS := [0.3, 0.6, 0.9]
const FROM := 34.0
const TO := 666.0
const MIDDLE := 58.0

var value := 0.0
var lit := 0

var _shown := 0.0
var _glow := 0.0
var _stars: Array[TextureRect] = []
var _tween: Tween


## Verilen orana karşılık gelen yıldız sayısı (0..3).
static func stars_for(fraction: float) -> int:
	var count := 0
	for mark: float in MARKS:
		if fraction >= mark - 0.0001:
			count += 1
	return count


func _init() -> void:
	custom_minimum_size = SIDE
	size = SIDE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for i in 3:
		var side := 92.0 + 10.0 * i
		var star := Toy.icon("star_off", side)
		star.position = Vector2(_x(MARKS[i]) - side * 0.5, MIDDLE - side * 0.5)
		add_child(star)
		_stars.append(star)


func _x(fraction: float) -> float:
	return lerpf(FROM, TO, fraction)


## Çubuğun dolu ucunun ekrandaki yeri; kazanılan parıltılar buraya uçar.
func head() -> Vector2:
	return get_global_transform() * Vector2(_x(_shown), MIDDLE)


func set_value(target: float) -> void:
	value = clampf(target, 0.0, 1.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_show, _shown, value, 0.35 + 0.3 * absf(value - _shown)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func glow() -> void:
	_glow = 1.0


func _show(fraction: float) -> void:
	_shown = fraction
	while lit < 3 and _shown >= MARKS[lit] - 0.0001:
		_light(lit)
		lit += 1
	queue_redraw()


func _light(index: int) -> void:
	var star := _stars[index]
	star.texture = Toy.icon_texture("star")
	Toy.bump(star, 1.7, 0.7)
	Sound.play_sfx("star", 1.0 + 0.14 * index)
	Sound.buzz(35)
	star_lit.emit(index)


func _process(delta: float) -> void:
	if _glow > 0.0:
		_glow = maxf(0.0, _glow - delta * 3.0)
		queue_redraw()


func _pill(from: float, to: float, thick: float, color: Color, drop: float = 0.0) -> void:
	var r := thick * 0.5
	var y := MIDDLE + drop
	draw_circle(Vector2(from, y), r, color, true, -1.0, true)
	draw_circle(Vector2(to, y), r, color, true, -1.0, true)
	draw_rect(Rect2(from, y - r, to - from, thick), color)


func _draw() -> void:
	_pill(FROM, TO, 62, Color(0.10, 0.05, 0.25, 0.28), 8)
	_pill(FROM, TO, 62, Color.WHITE)
	_pill(FROM, TO, 48, Pal.INK)
	_pill(FROM, TO, 40, Color("#4a3a8f"), 3)
	if _shown > 0.004:
		var end := _x(_shown)
		_pill(FROM, end, 40, Color("#ff9d1f"), 1)
		_pill(FROM, end, 32, Color("#ffd93b").lerp(Color.WHITE, _glow * 0.7), -2)
		_pill(FROM + 2, maxf(FROM + 2, end - 4), 9, Color(1, 1, 1, 0.55), -10)
