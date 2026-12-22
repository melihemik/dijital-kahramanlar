class_name LoadingBadge
extends Control
## Açılış yüklemesi: zıplayan kahramanlar ve dolan çubuk.

var _bar: ToyPanel
var _fill: ToyPanel
var _faces: Array[TextureRect] = []
var _time := 0.0
var _progress := 0.0
var _shown := 0.0


func _ready() -> void:
	theme = Toy.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(self)
	for picture: String in ["avatar_a", "avatar_b"]:
		var face := Toy.icon(picture, 210)
		add_child(face)
		_faces.append(face)
	_bar = ToyPanel.create("night", {"radius": 26.0, "depth": 0.0, "border": 6.0, "gloss": 0.0, "shadow": 12.0})
	add_child(_bar)
	_fill = ToyPanel.create("yellow", {"radius": 18.0, "depth": 0.0, "border": 0.0, "gloss": 0.5, "shadow": 0.0})
	add_child(_fill)
	_fill.param("shadow_color", Color(0, 0, 0, 0))
	_layout()


func set_progress(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)


func _layout() -> void:
	var c := size * 0.5
	for i in _faces.size():
		var hop := absf(sin(_time * 5.2 + i * PI * 0.5)) * 46.0
		_faces[i].position = c + Vector2(-220 + i * 230, -190 - hop)
	_bar.position = c + Vector2(-250, 60)
	_bar.size = Vector2(500, 52)
	_fill.position = _bar.position + Vector2(9, 9)
	_fill.size = Vector2(maxf(36.0, 482.0 * _shown), 34)


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, _progress, delta * 3.0)
	_layout()


func leave() -> void:
	while _shown < 0.999:
		await get_tree().process_frame
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	queue_free()
