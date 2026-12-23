class_name PopText
extends Control
## Harf harf zıplayarak gelen başlık yazısı. pop_in çağrılana dek görünmez.

var text := ""
var font_size := 96.0
var wave := false
var letters: Array[Label] = []

var _base: Array[Vector2] = []
var _time := 0.0
var _width := 0.0


static func create(value: String, letter_size: float = 96.0, color: Color = Color.WHITE, outline: Color = Pal.INK) -> PopText:
	var node := PopText.new()
	node.text = value
	node.font_size = letter_size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node._build([color], outline)
	return node


## Harfleri sırayla farklı renklere boyar.
static func rainbow(value: String, letter_size: float = 96.0, colors: Array = Pal.CONFETTI, outline: Color = Pal.INK) -> PopText:
	var node := PopText.new()
	node.text = value
	node.font_size = letter_size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node._build(colors, outline)
	return node


func _build(colors: Array, outline: Color) -> void:
	var font := Toy.BOLD
	var pixels := int(font_size)
	var height := font_size * 1.25
	var used := 0
	for i in text.length():
		var from := font.get_string_size(text.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
		var to := font.get_string_size(text.substr(0, i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
		var spacing := font_size * 0.035 * i
		if text[i] == " ":
			continue
		var letter := Toy.title(text[i], font_size, colors[used % colors.size()], outline)
		used += 1
		letter.size = Vector2(maxf(to - from, 4.0), font.get_height(pixels))
		letter.pivot_offset = letter.size * 0.5
		letter.position = Vector2(from + spacing, (height - letter.size.y) * 0.5)
		letter.z_index = 0
		add_child(letter)
		letters.append(letter)
		_base.append(letter.position)
	_width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x + font_size * 0.035 * maxi(0, text.length() - 1)
	custom_minimum_size = Vector2(_width, height)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	modulate.a = 0.0
	set_process(false)


## Ekranın ya da kutunun ortasına oturtur.
func center_at(point: Vector2) -> PopText:
	position = point - size * 0.5
	return self


func _shift() -> float:
	return maxf(0.0, (size.x - _width) * 0.5)


func pop_in(delay: float = 0.0, step: float = 0.035) -> void:
	modulate.a = 1.0
	for i in letters.size():
		var letter := letters[i]
		var home := _base[i] + Vector2(_shift(), 0)
		letter.scale = Vector2(0.001, 0.001)
		letter.position = home + Vector2(0, font_size * 0.55)
		letter.rotation = -0.35 if i % 2 == 0 else 0.35
		var tween := letter.create_tween().set_parallel(true)
		var wait := delay + step * i
		tween.tween_property(letter, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
		tween.tween_property(letter, "position", home, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
		tween.tween_property(letter, "rotation", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
	if wave:
		var starter := create_tween()
		starter.tween_interval(delay + step * letters.size() + 0.55)
		starter.tween_callback(set_process.bind(true))


func pop_out(step: float = 0.02) -> void:
	set_process(false)
	for i in letters.size():
		var letter := letters[i]
		var tween := letter.create_tween().set_parallel(true)
		tween.tween_property(letter, "scale", Vector2(0.001, 0.001), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).set_delay(step * i)
		tween.tween_property(letter, "position:y", letter.position.y - font_size * 0.4, 0.22).set_delay(step * i)


func _process(delta: float) -> void:
	_time += delta
	for i in letters.size():
		var s := sin(_time * 3.4 - i * 0.45)
		letters[i].position = _base[i] + Vector2(_shift(), -maxf(0.0, s) * font_size * 0.10)
		letters[i].rotation = sin(_time * 2.2 - i * 0.6) * 0.035
