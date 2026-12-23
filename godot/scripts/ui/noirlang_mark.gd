class_name NoirlangMark
extends TextureRect
## Noirlang logosunun arayüzdeki hâli: mor dolgulu beyaz harfler. Resmi art_src/brand.py üretir.


static func create(side: float = 300.0) -> NoirlangMark:
	var mark := NoirlangMark.new()
	mark.texture = load("res://assets/images/brand/noirlang.png")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.custom_minimum_size = Vector2(side, side)
	mark.size = mark.custom_minimum_size
	return mark
