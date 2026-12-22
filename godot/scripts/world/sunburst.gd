class_name Sunburst
extends MeshInstance3D
## Seçilenin ya da kazananın arkasında dönen ışık demeti (düzlemi kameraya bakar).

var spin := 0.35


static func create(radius: float, color: Color, rays: int = 12, alpha: float = 0.55) -> Sunburst:
	var node := Sunburst.new()
	var sheet := ImmediateMesh.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	paint.render_priority = -1
	sheet.surface_begin(Mesh.PRIMITIVE_TRIANGLES, paint)
	for i in rays:
		var middle := TAU * i / rays
		var half := TAU / rays * 0.27
		sheet.surface_set_color(Color(color.r, color.g, color.b, alpha))
		sheet.surface_add_vertex(Vector3.ZERO)
		for side: float in [half, -half]:
			sheet.surface_set_color(Color(color.r, color.g, color.b, 0.0))
			sheet.surface_add_vertex(Vector3(cos(middle + side), sin(middle + side), 0) * radius)
	sheet.surface_end()
	node.mesh = sheet
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _process(delta: float) -> void:
	rotation.z += spin * delta
