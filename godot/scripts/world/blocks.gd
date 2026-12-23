class_name Blocks
## Harf / sayı / işaret küpleri (Şifre Kulesi).


static func create(letter: String, color: Color) -> Node3D:
	var cube := Assets.model("block")
	var body := cube.find_child("Cube", true, false) as MeshInstance3D
	body.set_surface_override_material(0, Assets.tinted("satin", color))
	for i in 4:
		var text := Label3D.new()
		text.text = letter
		text.font = Toy.BOLD
		text.font_size = 150
		text.pixel_size = 0.0047
		text.modulate = color.darkened(0.12)
		text.outline_size = 0
		text.double_sided = false
		text.position = Vector3(0, 0.02, 0.535).rotated(Vector3.UP, i * PI * 0.5)
		text.rotation.y = i * PI * 0.5
		cube.add_child(text)
	return cube


## Resimli küp: ad, doğum günü gibi herkesin tahmin edebileceği şeyler.
static func pictured(icon_name: String, color: Color) -> Node3D:
	var cube := create("", color)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.74, 0.74)
	for i in 4:
		var face := Shapes.instance(cube, quad, picture_paint(icon_name), Vector3(0, 0.02, 0.54).rotated(Vector3.UP, i * PI * 0.5))
		face.rotation.y = i * PI * 0.5
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cube


static func picture_paint(icon_name: String) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = Assets.picture(icon_name)
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.render_priority = 1
	return paint
