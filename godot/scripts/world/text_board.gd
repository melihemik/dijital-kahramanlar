class_name TextBoard
extends Node3D
## Üzerinde yazı olan oyuncak levha: balonların cevap kartı, köprünün kelime tabelası.

const PIXELS := 72
const LINE := 1.10

var width := 2.4
var height := 1.0
var letter := 0.3
var frame: MeshInstance3D
var face: MeshInstance3D
var label: Label3D


## Seçenekler: width, max_height, min_height, letter (en büyük harf boyu), color, ink, border.
static func create(text: String, options: Dictionary = {}) -> TextBoard:
	var board := TextBoard.new()
	board._build(text, options)
	return board


## En büyük harf boyu: en uzun kelime sığmalı, satırlar verilen boyu aşmamalı.
static func fit(text: String, inner: float, tallest: float, largest: float) -> Dictionary:
	var size := largest
	while true:
		var limit := inner * PIXELS / size
		var filled := Toy._fill(text.split(" ", false), limit, PIXELS, Toy.BOLD)
		var broken := "\n".join(filled)
		if size <= 0.13 or (Toy.widest_line(broken, PIXELS) <= limit and filled.size() * size * LINE <= tallest):
			return {"text": Toy.balance(text, limit, PIXELS), "letter": size, "lines": filled.size()}
		size -= 0.01
	return {}


## Kart üstündeki yazı düğümü (TextBoard ve PictureCard ortak kullanır).
static func written(text: String, size: float, color: Color) -> Label3D:
	var node := Label3D.new()
	node.text = text
	node.font = Toy.BOLD
	node.font_size = PIXELS
	node.outline_size = 0
	node.pixel_size = size / PIXELS
	node.line_spacing = (LINE - 1.603) * PIXELS
	node.modulate = color
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	node.render_priority = 2
	node.double_sided = false
	return node


func _build(text: String, options: Dictionary) -> void:
	width = float(options.get("width", 2.4))
	var pad := float(options.get("pad", 0.16))
	var fitted := fit(text, width - pad * 2.0, float(options.get("max_height", 1.25)) - pad * 1.6, float(options.get("letter", 0.36)))
	letter = fitted.letter
	var lines: int = fitted.lines
	height = maxf(float(options.get("min_height", 0.62)), lines * letter * LINE + pad * 1.6)
	var radius := float(options.get("radius", 0.2))
	var depth := float(options.get("depth", 0.16))
	frame = Shapes.instance(self, Shapes.slab(Shapes.rounded(width + 0.12, height + 0.12, radius + 0.06), depth, 0.045), Assets.tinted("satin", options.get("border", Color.WHITE)))
	face = Shapes.instance(self, Shapes.slab(Shapes.rounded(width, height, radius), 0.06, 0.02), Assets.glowing("satin", options.get("color", Color("#fff3d6")), 0.42), Vector3(0, 0, depth * 0.5 + 0.012))
	label = written(fitted.text, letter, options.get("ink", Pal.INK))
	label.position = Vector3(0, -letter * 0.035, depth * 0.5 + 0.05)
	add_child(label)


func set_face(color: Color, ink: Color = Pal.INK) -> void:
	face.material_override = Assets.glowing("satin", color, 0.42)
	label.modulate = ink


func set_border(color: Color) -> void:
	frame.material_override = Assets.tinted("satin", color)
