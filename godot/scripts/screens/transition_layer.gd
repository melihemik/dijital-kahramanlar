class_name TransitionLayer
extends CanvasLayer
## Sahneler arası geçiş. Ekran tamamen kapalıyken sahne değişir; arkada hiçbir şey görünmez.

var busy := false

var _root: Control
var _curtain: ColorRect
var _surface: ShaderMaterial
var _content: Control
## Perde kapandığından beri geçen süre.
var _closed_for := 0.0


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Toy.layer_root()
	add_child(_root)
	_curtain = ColorRect.new()
	Toy.full(_curtain)
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	_surface = ShaderMaterial.new()
	_surface.shader = load("res://shaders/transition.gdshader")
	_curtain.material = _surface
	_root.add_child(_curtain)
	_content = Control.new()
	Toy.full(_content)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_content)
	_root.visible = false


func _process(delta: float) -> void:
	_closed_for += delta


func _paint(style: Dictionary) -> void:
	_surface.set_shader_parameter("kind", int(style.get("kind", 0)))
	_surface.set_shader_parameter("view", _root.size)
	_surface.set_shader_parameter("focus", style.get("focus", Vector2(0.5, 0.5)))
	_surface.set_shader_parameter("color_a", style.get("a", Color.WHITE))
	_surface.set_shader_parameter("color_b", style.get("b", Color("#a77bff")))
	_surface.set_shader_parameter("color_c", style.get("c", Color("#6a35d8")))


## Açılışta ekranı hiç animasyonsuz kapatır (ilk kare bile boş görünmesin).
func cover_now(style: Dictionary = {}) -> void:
	busy = true
	_root.visible = true
	_paint(style)
	_surface.set_shader_parameter("leaving", 0.0)
	_surface.set_shader_parameter("progress", 1.0)


## Ekranı kapatır. style: kind, a/b/c renkleri, title, icon, avatar.
func cover(style: Dictionary) -> void:
	busy = true
	_root.visible = true
	_paint(style)
	_surface.set_shader_parameter("leaving", 0.0)
	_surface.set_shader_parameter("progress", 0.0)
	Sound.play_sfx("whoosh")
	var tween := create_tween()
	tween.tween_method(_set_progress, 0.0, 1.0, 0.55 if int(style.get("kind", 0)) == 0 else 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	_closed_for = 0.0
	if _show_content(style):
		# Yeni dünya kurulurken takılmasın diye önce yazı ve yüz yerine otursun.
		await get_tree().create_timer(0.6, true).timeout


func _set_progress(value: float) -> void:
	_surface.set_shader_parameter("progress", value)


## Perdenin üstündeki takım kartı; gösterilecek bir şey varsa true döner.
func _show_content(style: Dictionary) -> bool:
	for child in _content.get_children():
		child.queue_free()
	var center := _content.size * 0.5
	var title := String(style.get("title", ""))
	var picture := String(style.get("avatar", style.get("icon", "")))
	if picture != "":
		var face := Toy.icon(picture, 330)
		face.position = center - Vector2(165, 300 if title != "" else 165)
		_content.add_child(face)
		Toy.pop_in(face, 0.0, 0.5)
		var hop := face.create_tween().set_loops()
		var home := face.position.y
		hop.tween_property(face, "position:y", home - 34.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(face, "position:y", home, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if title != "":
		var words := PopText.create(title, 122.0, Color.WHITE, style.get("outline", Pal.INK))
		words.center_at(center + Vector2(0, 140))
		_content.add_child(words)
		words.pop_in(0.06, 0.025)
	var note := String(style.get("note", ""))
	if note != "":
		var line := Toy.title(note, 52, Color("#fff3b8"), style.get("outline", Pal.INK), 0.22)
		line.size = Vector2(_content.size.x, 90)
		line.position = Vector2(0, center.y + 215)
		line.pivot_offset = line.size * 0.5
		_content.add_child(line)
		Toy.pop_in(line, 0.30, 0.4)
	return picture != "" or title != "" or note != ""


## Yeni sahne kurulduktan sonra: en az `hold` saniye bekler, birkaç kare çizilsin diye oyalanır, açılır.
func reveal(style: Dictionary, hold: float = 0.0) -> void:
	for i in 4:
		await get_tree().process_frame
	if hold > _closed_for:
		await get_tree().create_timer(hold - _closed_for, true).timeout
	for child in _content.get_children():
		if child is PopText:
			(child as PopText).pop_out(0.012)
		else:
			Toy.pop_out(child as CanvasItem, 0.2)
	if _content.get_child_count() > 0:
		await get_tree().create_timer(0.2, true).timeout
	_surface.set_shader_parameter("leaving", 1.0)
	_surface.set_shader_parameter("progress", 0.0)
	_surface.set_shader_parameter("focus", style.get("focus", Vector2(0.5, 0.5)))
	Sound.play_sfx("whoosh_out")
	var tween := create_tween()
	tween.tween_method(_set_progress, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Sahne görünmeye başladığı an kontroller açılır.
	get_tree().create_timer(0.3, true).timeout.connect(func() -> void: _curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE)
	await tween.finished
	for child in _content.get_children():
		child.queue_free()
	_root.visible = false
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	busy = false
