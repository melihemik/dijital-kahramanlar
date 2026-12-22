class_name ToyPanel
extends Control
## Shader ile çizilen oyuncak yüzey. İçine istenen kontroller eklenebilir.

const SHADER := preload("res://shaders/ui_panel.gdshader")

var paint := "cream"
var radius := 34.0
var depth := 12.0
var border := 6.0
var gloss := 0.3
var shadow := 22.0
var pattern := 0
var pattern_alpha := 0.10
var surface: ShaderMaterial
## Elle verilen renkler; yeniden çizimde boya adının renkleriyle ezilmez.
var _colors: Array[Color] = []


static func create(paint_name: String = "cream", options: Dictionary = {}) -> ToyPanel:
	var panel := ToyPanel.new()
	panel.paint = paint_name
	for key in options:
		panel.set(key, options[key])
	return panel


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface = ShaderMaterial.new()
	surface.shader = SHADER
	material = surface


func _ready() -> void:
	refresh()


func refresh() -> void:
	if _colors.is_empty():
		set_paint(paint)
	surface.set_shader_parameter("radius", radius)
	surface.set_shader_parameter("depth", depth)
	surface.set_shader_parameter("border", border)
	surface.set_shader_parameter("gloss", gloss)
	surface.set_shader_parameter("shadow_size", shadow)
	surface.set_shader_parameter("shadow_drop", shadow * 0.45)
	surface.set_shader_parameter("pattern", pattern)
	surface.set_shader_parameter("pattern_alpha", pattern_alpha)
	surface.set_shader_parameter("size", size)
	queue_redraw()


func set_paint(paint_name: String) -> void:
	paint = paint_name
	var colors: Array = Pal.PAINT.get(paint_name, Pal.PAINT.cream)
	set_colors(colors[0], colors[1], colors[2], colors[3])
	_colors.clear()


func set_colors(top: Color, bottom: Color, edge: Color, frame: Color) -> void:
	_colors = [top, bottom, edge, frame]
	surface.set_shader_parameter("top_color", top)
	surface.set_shader_parameter("bottom_color", bottom)
	surface.set_shader_parameter("edge_color", edge)
	surface.set_shader_parameter("border_color", frame)


func param(key: String, value: Variant) -> void:
	surface.set_shader_parameter(key, value)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		surface.set_shader_parameter("size", size)
		queue_redraw()


func _draw() -> void:
	var m := shadow * 1.6 + 34.0
	draw_rect(Rect2(-m, -m, size.x + m * 2.0, size.y + m * 2.0), Color.WHITE)
