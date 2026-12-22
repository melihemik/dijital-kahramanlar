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


func _build(text: String, options: Dictionary) -> void:
	width = float(options.get("width", 2.4))
	var pad := float(options.get("pad", 0.16))
	var tallest := float(options.get("max_height", 1.25))
	var inner := width - pad * 2.0
	letter = float(options.get("letter", 0.36))
	var lines := 1
	var broken := text
	# En büyük punto: en uzun kelime sığmalı, satırlar kartın boyunu aşmamalı.
	while true:
		var limit := inner * PIXELS / letter
		var filled := Toy._fill(text.split(" ", false), limit, PIXELS, Toy.BOLD)
		lines = filled.size()
		broken = "\n".join(filled)
		if letter <= 0.13 or (Toy.widest_line(broken, PIXELS) <= limit and lines * letter * LINE + pad * 1.6 <= tallest):
			broken = Toy.balance(text, limit, PIXELS)
			break
		letter -= 0.01
	height = maxf(float(options.get("min_height", 0.62)), lines * letter * LINE + pad * 1.6)
	var radius := float(options.get("radius", 0.2))
	var depth := float(options.get("depth", 0.16))
	frame = Shapes.instance(self, Shapes.slab(Shapes.rounded(width + 0.12, height + 0.12, radius + 0.06), depth, 0.045), Assets.tinted("satin", options.get("border", Color.WHITE)))
	face = Shapes.instance(self, Shapes.slab(Shapes.rounded(width, height, radius), 0.06, 0.02), Assets.glowing("satin", options.get("color", Color("#fff3d6")), 0.42), Vector3(0, 0, depth * 0.5 + 0.012))
	label = Label3D.new()
	label.text = broken
	label.font = Toy.BOLD
	label.font_size = PIXELS
	label.outline_size = 0
	label.pixel_size = letter / PIXELS
	label.line_spacing = (LINE - 1.603) * PIXELS
	label.modulate = options.get("ink", Pal.INK)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.position = Vector3(0, -letter * 0.035, depth * 0.5 + 0.05)
	label.render_priority = 2
	add_child(label)


func set_face(color: Color, ink: Color = Pal.INK) -> void:
	face.material_override = Assets.glowing("satin", color, 0.42)
	label.modulate = ink


func set_border(color: Color) -> void:
	frame.material_override = Assets.tinted("satin", color)
