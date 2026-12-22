class_name Frost
## Arkadaki oyunu bulanıklaştıran renkli cam (duraklatma, ebeveyn köşesi, hediye).


static func cover(owner: Control, seconds: float = 0.3, top: Color = Color(0.52, 0.33, 1.0), bottom: Color = Color(0.22, 0.36, 0.98)) -> ShaderMaterial:
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/frost.gdshader")
	glass.set_shader_parameter("tint_top", top)
	glass.set_shader_parameter("tint_bottom", bottom)
	glass.set_shader_parameter("amount", 0.0)
	var shade := ColorRect.new()
	shade.material = glass
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Toy.full(shade)
	owner.add_child(shade)
	owner.create_tween().tween_method(set_amount.bind(glass), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return glass


static func clear(owner: Control, glass: ShaderMaterial, seconds: float = 0.22) -> void:
	owner.create_tween().tween_method(set_amount.bind(glass), 1.0, 0.0, seconds)


static func set_amount(value: float, glass: ShaderMaterial) -> void:
	glass.set_shader_parameter("amount", value)
