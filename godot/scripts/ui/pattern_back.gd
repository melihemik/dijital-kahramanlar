class_name PatternBack
extends ColorRect
## Hareketli desenli tam ekran zemin (albüm gibi düz ekranların arkası).


static func create(top: Color, bottom: Color) -> PatternBack:
	var back := PatternBack.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/pattern_back.gdshader")
	paint.set_shader_parameter("color_a", top)
	paint.set_shader_parameter("color_b", bottom)
	back.material = paint
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(back)
	return back


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and material != null:
		(material as ShaderMaterial).set_shader_parameter("size", size)
