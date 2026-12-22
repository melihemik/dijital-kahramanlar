class_name Stickers
## 3B sahnede kullanılan düz simgeler (kart, pencere, pano üstü).


## side: dünya birimi olarak kenar uzunluğu.
static func sprite(icon_name: String, side: float) -> Sprite3D:
	var node := Sprite3D.new()
	node.texture = Toy.icon_texture(icon_name)
	if node.texture != null:
		node.pixel_size = side / float(node.texture.get_width())
	node.shaded = false
	node.double_sided = false
	node.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
