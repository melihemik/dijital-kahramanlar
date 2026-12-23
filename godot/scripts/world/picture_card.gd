class_name PictureCard
extends Node3D
## Resimli 3B kart: üstte büyük simge, altında kısa yazı. Orijini alt kenarının ortasıdır.
## Köprü taşları, sır kartları ve kapı panosu kullanır.

var width := 2.6
var height := 2.8
var frame: MeshInstance3D
var face: MeshInstance3D
var icon: Sprite3D
var label: Label3D


## Seçenekler: width, height, letter, picture (simgenin boyu), color, border, depth, radius, back (arka yüzün simgesi).
static func create(icon_name: String, text: String, options: Dictionary = {}) -> PictureCard:
	var card := PictureCard.new()
	card._build(icon_name, text, options)
	return card


func _build(icon_name: String, text: String, options: Dictionary) -> void:
	width = float(options.get("width", 2.6))
	height = float(options.get("height", 2.8))
	var radius := float(options.get("radius", 0.34))
	var depth := float(options.get("depth", 0.22))
	var middle := Vector3(0, height * 0.5, 0)
	frame = Shapes.instance(self, Shapes.slab(Shapes.rounded(width, height, radius), depth, 0.06), Assets.tinted("satin", options.get("border", Color.WHITE)), middle)
	face = Shapes.instance(self, Shapes.slab(Shapes.rounded(width - 0.22, height - 0.22, radius - 0.08), 0.06, 0.02), Assets.glowing("satin", options.get("color", Color("#fff3d6")), 0.42), middle + Vector3(0, 0, depth * 0.5 + 0.012))
	var front := depth * 0.5 + 0.07
	var words := 0.0
	if text != "":
		var fitted := TextBoard.fit(text, width - 0.44, float(options.get("text_height", height * 0.32)), float(options.get("letter", 0.40)))
		words = float(fitted.lines) * float(fitted.letter) * TextBoard.LINE + 0.20
		label = TextBoard.written(fitted.text, fitted.letter, Pal.INK)
		label.position = Vector3(0, 0.11 + words * 0.5, front)
		add_child(label)
	var room := height - 0.30 - words
	var side := minf(float(options.get("picture", 9.0)), minf(room, width - 0.4))
	icon = Stickers.sprite(icon_name, side)
	icon.position = Vector3(0, words + 0.10 + room * 0.5, front + 0.01)
	add_child(icon)
	if options.has("back"):
		var mark := Stickers.sprite(String(options.back), minf(width, height) * 0.66)
		mark.position = middle + Vector3(0, 0, -depth * 0.5 - 0.02)
		mark.rotation.y = PI
		add_child(mark)


func set_face(color: Color, ink: Color = Pal.INK) -> void:
	face.material_override = Assets.glowing("satin", color, 0.42)
	if label != null:
		label.modulate = ink


func set_border(color: Color) -> void:
	frame.material_override = Assets.tinted("satin", color)


## Kartın ekranda kapladığı dikdörtgen.
func screen_area(cam: CameraRig, grow: float = 0.0) -> Rect2:
	var area := Rect2(cam.to_screen(to_global(Vector3(0, height * 0.5, 0))), Vector2.ZERO)
	for corner: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
		area = area.expand(cam.to_screen(to_global(Vector3(corner.x * width, corner.y * height, 0.1))))
	return area.grow(grow)


## Kısa bir "bana bak" zıplayışı.
func hop(amount: float = 0.16) -> void:
	var rest := scale
	var tween := create_tween()
	tween.tween_property(self, "scale", rest * (1.0 + amount), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", rest, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
